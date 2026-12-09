# Bölüm 14 — ASM/ASMD: Algoritmik Durum Makineleri ve Veri Yolu

Bu bölümün örneği (İHA irtifa otopilotu) hocanın kendi kurduğu, gerçek
hayattan esinlenmiş bir senaryo — repoda `week7` altında tam karşılığı
yok. Mimariyi ve öğretilen teknikleri doğru aktarıyorum; datapath'in her
detayını (tam durum sayısı, tüm eşik değerleri) elimde olmadığı için
uydurup tam modülü "bu budur" diye sunmuyorum. Kaydırmayla ortalama
alma tekniğini ayrıca doğruladım, o kısım gerçek çalışan kod.

## 14.1 Mülakat Gerçekliği: Senaryodan Donanım Mimarisine

Hocanın vurgusu net: "RTL Designer" ilanlarında aranan asıl beceri
Verilog söz dizimini ezberlemek değil, sözlü/yazılı bir senaryoyu
(İHA uçuş kontrolü gibi) okuyup ondan bir donanım blok şeması
çıkarabilmek. Mülakatlarda adaya boş kağıt verilip "bu senaryonun
donanım mimarisini çiz" denildiğini örnek veriyor — kağıt üzerindeki
düşünme kod yazmaktan önce gelen, atlanamaz bir adım.

## 14.2 FSM Yetersiz Kaldığında: ASM/ASMD'ye Geçiş

Bölüm 11–13'ün FSM'i sadece durum geçişlerini (baloncuklar) gösterir.
İşin içine **yazmaçlar arası veri aktarımı** girdiğinde (hata
sayacını 1 artırmak, iki sensör değerini toplayıp ortalamasını almak
gibi), baloncuk diyagramı yetersiz kalır — yerini dikdörtgen kutularla
**ASM (Algorithmic State Machine)** diyagramı alır. Veri yolu (datapath)
içeren hâline **ASMD** denir.

## 14.3 ASM Diyagram Notasyonu: Dikdörtgen=Moore, Oval=Mealy

Bölüm 11.5–11.6'nın Moore/Mealy ayrımı, ASM diyagramında görsel bir
karşılığa oturuyor:
- **Dikdörtgen (State) kutusu:** içine yazılan çıkışlar her zaman
  **Moore** tipi — sadece o duruma bağlı.
- **Oval (Conditional) kutusu:** içine yazılan çıkışlar **Mealy**
  tipi — hem duruma hem o anki girişe bağlı.

Hocanın notu: sentezleyici bu ayrımı diyagramdan doğrudan koda
dökebiliyor — diyagramdaki şekil, üretilecek donanımın Moore mu Mealy
mi olacağını zaten kodluyor.

## 14.4 Veri Yolu (Datapath) Tekniği: Kaydırmayla Ortalama

Datapath modülünün somut bir parçası — iki sensör okumasının
ortalaması, Bölüm 1.4'ün kuralını doğrudan kullanıyor:

```verilog
assign mean_val = (s1 + s2) >> 1;   // sağa kaydır = 2'ye böl
```

Doğruladım:
```
s1  s2 | ortalama
10  20 |   15    (beklenen)
10  11 |   10    <- tek sayı toplamı, 10.5 değil 10'a yuvarlanıyor
100 100|  100
```
İkinci satır önemli: kaydırma bölmesi tam sayı bölmesi, **her zaman
aşağı yuvarlar** — Bölüm 1.3'ün "hassasiyet kaybı" konusunun datapath'te
somutlaşmış hâli. Bir irtifa kontrolcüsünde bu 0.5 birimlik sürekli
kayıp, tasarım gereksinimlerine göre önemli olabilir ya da olmayabilir;
en azından bilerek göze alınmalı.

Anlatılan diğer teknik — iki sensör arasındaki fark eşiği (10) aşarsa
küçük/güvenli olanı seçmek — bir karşılaştırıcı + mux kalıbı
(`fark>eşik ? güvenli_deger : ortalama`); tam eşik mantığı slayda özgü
olduğu için burada kod olarak iddia etmiyorum, sadece deseni not
ediyorum.

## 14.5 Saat Gecikmesi: "Neden Anında Değil, Bir Sonraki Kenarda?"

Simülasyon dalga formunu incelerken hoca bilerek soruyor: hedef
irtifaya ulaşıldığı an değil, neden bir sonraki saat vuruşunda yeşil
LED yanıp motor duruyor? Cevap, Bölüm 10.4'ün ta kendisi: her yazmaç
ataması (`q<=d`) bir sonraki yükselen kenarı bekler, donanımda "anında
(0 ns)" iş bitirme diye bir şey yok. Senkron tasarımın bedeli bu —
her karar en az bir saat periyodu gecikmeyle yürürlüğe girer.

## 14.6 Mimari: Datapath + Control Unit + Top Module

Tasarım üç parçaya bölünüyor:
- **Datapath:** sayısal işlemler (toplama, kaydırma, karşılaştırma) —
  hem kombinasyonel hem (sayaç gibi) ardışıl parçalar içerebilir.
- **Control Unit (FSM):** `IDLE`, `BEKLE`, `UÇUŞ`, `HATA` gibi durumları
  yönetir; datapath'e "sayacı sıfırla", "motoru aç", "sensörü oku" gibi
  komut sinyalleri gönderir — Bölüm 13'ün FSM'i, artık kendi başına
  değil bir veri yolunu yöneten bir denetleyici olarak.
- **Top Module:** ikisini birleştirir.

Bu ayrım (kontrol mantığı ↔ veri işleme mantığı) büyük tasarımlarda
tekrar tekrar karşımıza çıkacak temel bir mimari kalıp.

## 14.7 Ek: Gerçek Otopilot Kodu Bulundu

Ders16'yı hazırlarken `week8`'e bakınca fark ettim — `fsm_otopilot.v`,
üstelik kendi testbench'iyle birlikte, tam olarak bu dersin örneği.
Repodaki hâliyle üç durumlu (`S_YUKSEKLIK_BEKLE`, `S_ACIL_DURUS`,
`S_UCUS`), 14.4'te "desen" diye anlattığım sensör güvenlik mantığı
gerçekte şöyleymiş:

```verilog
if (sensor_fark > 9)  sensor_ortalama = gnss_i;              // uyuşmazlık -> GNSS'e güven
else                    sensor_ortalama = (gnss_i+altimetre_i) >> 1;  // uyuşuyorlar -> ortala
```
(14.4'te tahmin ettiğim "küçük/güvenli olanı seç" değil, "uyuşmazlıkta
tek bir sensöre güven" şeklindeymiş — ikisi de makul sensör-füzyon
stratejisi, ama farklı. Kod olmadan tahmin etmemek iyi ki işe yaramış.)

Ayrıca hedef yükseklik girişi için bir **doğrulama + hata sayacı**
mekanizması var: değer 10–100 aralığı dışındaysa hata sayılıyor, 2
hatadan sonra `S_ACIL_DURUS`'a (acil durdurma) geçiliyor — Bölüm 12.5–12.6'nın sayaç tekniğinin burada girdi-doğrulama için kullanılmış
hâli. Reponun kendi testbench'iyle çalıştırdım, hatasız derlendi.

---

*Bölüm 14 kaynağı: Ders 15 ve (14.7) `week8/fsm_otopilot.v` +
`tb_fsm_otopilot.v` — çalıştırıldı, doğrulandı. ASM notasyonu ve
saat-gecikmesi gösterimi hâlâ videoya özgü. 14.4'teki tahmini
güvenlik-seçim deseni artık gerçek kodla düzeltildi.*

---
