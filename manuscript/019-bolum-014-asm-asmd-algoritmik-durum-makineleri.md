# Bölüm 14 — ASM/ASMD: Algoritmik Durum Makineleri ve Veri Yolu

Bu bölümde ASM/ASMD gösterimi, hocanın gerçek hayattan esinlenerek
kurduğu bir İHA irtifa otopilotu senaryosu üzerinden ele alınır.
Senaryonun depodaki Verilog uygulaması 14.7'de incelenir.

## 14.1 Mülakat Gerçekliği: Senaryodan Donanım Mimarisine

Hocanın vurgusu net: "RTL Designer" ilanlarında aranan asıl beceri
Verilog söz dizimini ezberlemek değil, sözlü/yazılı bir senaryoyu
(İHA uçuş kontrolü gibi) okuyup ondan bir donanım blok şeması
çıkarabilmek. Mülakatlarda adaya boş kâğıt verilip "bu senaryonun
donanım mimarisini çiz" denildiğini örnek veriyor; kâğıt üzerindeki
düşünme, kod yazmaktan önce gelen bir adım olarak vurgulanır.

## 14.2 FSM Yetersiz Kaldığında: ASM/ASMD'ye Geçiş

Bölüm 11–13'ün durum diyagramları durumları (baloncuklar), geçişleri (oklar) ve çıkışları gösterir.
İşin içine **yazmaçlar arası veri aktarımı** girdiğinde (hata
sayacını 1 artırmak, iki sensör değerini toplayıp ortalamasını almak
gibi), baloncuk diyagramının okunması zorlaşır. Bu durumda durum, karar
ve koşullu çıkış kutularından oluşan **ASM (Algorithmic State Machine)**
diyagramı kullanılır. ASM diyagramı yine bir FSM'yi tanımlar; veri işlemlerini ve koşullu çıkışları akış biçiminde daha okunur gösteren bir notasyondur. Veri yolu (datapath) içeren hâline **ASMD (Algorithmic State Machine with Datapath)** denir; bu gösterimde yazmaç aktarımları kutuların içine yazılır.

## 14.3 ASM Diyagram Notasyonu: Dikdörtgen=Moore, Oval=Mealy

Bölüm 11.5–11.6'nın Moore/Mealy ayrımı, ASM diyagramında görsel bir
karşılığa oturuyor:

- **Dikdörtgen (State) kutusu:** içine yazılan çıkışlar her zaman
  **Moore** tipi — sadece o duruma bağlı.
- **Eşkenar dörtgen (Decision) kutusu:** bir giriş ya da veri yolu koşulunu (ör. bir sayaç değerini) sınar ve sonuca göre dallardan birini seçer; kendisi çıkış üretmez. Oval kutu her zaman bir karar kutusunun dalında yer alır.
- **Oval (Conditional) kutusu:** içine yazılan çıkışlar **Mealy**
  tipi — hem duruma hem karar koşuluna (o anki girişe) bağlı. ASMD'de aynı kutuya `<-` ile yazılan koşullu yazmaç aktarımları ise Mealy çıkışı değildir; izleyen etkin saat kenarında uygulanır (aşağıdaki örnekte olduğu gibi).

ASM diyagramındaki her kutu tipi HDL'de belirli bir kalıba karşılık geldiği için diyagram, tasarımcı tarafından elle, kutu kutu ve sistematik biçimde Verilog'a çevrilebilir: dikdörtgendeki çıkışlar yalnızca duruma, ovaldeki çıkışlar duruma ve girişe bağlı atamalar olur. Sentezleyici de bu HDL kodundan ilgili donanımı üretir. Şekil her çıkışın türünü ayrı ayrı belirler; bu yüzden aynı tasarımda Moore ve Mealy çıkışlar birlikte bulunabilir.

Aşağıdaki örnek, otopilotun `S_YUKSEKLIK_BEKLE` durumuna ait bir ASMD bloğudur.

```
[ ] durum kutusu   < > karar kutusu   ( ) koşullu kutu

[ S_YUKSEKLIK_BEKLE ]
        |
< yukseklik_bilgisi_i == 1 ? >
   | hayır -> S_YUKSEKLIK_BEKLE'de kal
   | evet
< 10 <= hedef_yukseklik_i <= 100 ? >
   | evet  -> ( atanan_yukseklik <- hedef_yukseklik_i ) -> S_UCUS
   | hayır
< hata_sayaci == 2 ? >
   | evet  -> ( kirmizi_led <- 1 ) -> S_ACIL_DURUS
   | hayır -> ( hata_sayaci <- hata_sayaci + 1 ) -> S_YUKSEKLIK_BEKLE'de kal
```
Bu bloktaki kararların hepsi aynı durum bloğuna aittir ve aynı çevrimde değerlendirilir. Oval kutulara `<-` ile yazılanlar Mealy çıkışı değil, koşullu yazmaç aktarımlarıdır: koşul aynı çevrimde değerlendirilir, aktarım izleyen etkin saat kenarında uygulanır. `kirmizi_led` de girişe aynı çevrimde tepki veren kombinasyonel bir çıkış değildir; `S_ACIL_DURUS`'a geçişle aynı kenarda yüklenen bir yazmaçtır (bkz. 14.5).

## 14.4 Veri Yolu (Datapath) Tekniği: Kaydırmayla Ortalama

Veri yolunun somut bir parçası — iki sensör okumasının
ortalaması, Bölüm 1.4'ün kuralını doğrudan kullanıyor:

```verilog
wire [15:0] s1, s2;                 // işaretsiz, 16 bit
wire [15:0] mean_val;               // işaretsiz, 16 bit
assign mean_val = (s1 + s2) >> 1;   // sağa kaydır = 2'ye böl
```

Burada `s1`, `s2` ve `mean_val` 16 bit işaretsizdir ve toplam da 16 bitlik bağlamda hesaplanır; bu yüzden satır yalnızca `s1 + s2` 65.536'dan küçükken doğru ortalamayı verir. Taşan elde biti atılır: aynı kalıp 8 bitte kurulsaydı 200 + 100 = 300 sonucu 8 bite sığmaz, 44'e düşer ve ortalama 150 yerine 22 çıkardı. Birkaç yüzlük irtifa değerlerinde bu önkoşul sağlanır.

16 bitlik örneğin simülasyon sonuçları:
```
s1  s2 | ortalama
10  20 |   15
10  11 |   10    <- tek sayı toplamı, 10,5 değil 10'a yuvarlanıyor
100 100|  100
```
İkinci satır önemli: işaretsiz ve toplamı taşmayan değerlerde sağa kaydırma, kalanı atan tam sayı bölmesidir. Toplam tek olduğunda sonuç 0,5 birim aşağı yuvarlanır; çift olduğunda hata oluşmaz. (İşaretli sayılarda işlenenler `signed` bildirilmeli ve `>>>` kullanılmalıdır; `>>>` yalnızca kaydırılan ifade işaretli olarak değerlendiriliyorsa aritmetik kaydırma yapar; dönüşüm uygulanmamış `s1 + s2` toplamında işlenenlerden biri bile işaretsizse toplam işaretsiz sayılır ve `>>>` mantıksal kaydırma yapar. Kaydırma miktarının işaretliliği sonucu etkilemez. Taşmayan negatif tek toplamda sonuç `/ 2` bölmesinden farklıdır: -3 için `>>> 1` -2, `/ 2` ise -1 verir.) Bu, Bölüm 1.3'ün "hassasiyet kaybı" konusunun datapath'te
somutlaşmış hâli. Bir irtifa kontrolcüsünde bu yuvarlama, tasarım gereksinimlerine göre önemli olabilir ya da olmayabilir;
en azından bilerek göze alınmalı.

Depodaki kodda kullanılan diğer teknik, iki sensör arasındaki farka göre seçim yapmaktır: iki sensörün farkı 10 ya da daha büyükse (`sensor_fark > 9`) yalnızca GNSS değeri kullanılır, aksi hâlde ortalama alınır. Bu bir karşılaştırıcı + mux kalıbıdır (şematik olarak `sensor_fark > 9 ? gnss_i : (gnss_i + altimetre_i) >> 1`; depodaki kod aynı seçimi `if`/`else` ile yazar); kodu 14.7'dedir.

## 14.5 Saat Gecikmesi: "Neden Anında Değil, Bir Sonraki Kenarda?"

Simülasyon dalga formunda şu soru öne çıkar: hedef
irtifaya ulaşıldığı an değil, neden bir sonraki saat vuruşunda yeşil
LED yanıp motor duruyor? Cevap Bölüm 10.4'tedir: yazmaç çıkışları, asenkron reset dışında, yalnızca etkin saat kenarında güncellenir; `always @(posedge clk)` bloğundaki `q <= d` ataması, `d`'nin o kenardaki değerini yakalar. Hedef irtifa koşulu bir kenardan sonra oluştuğu için ona bağlı yazmaçlı çıkışlar (yeşil LED, motor), koşul izleyen etkin kenarda hâlâ sağlanıyorsa o kenarda değişir; gecikme, koşulun oluştuğu andan izleyen etkin kenara kadar sürer (en çok bir saat periyodu) ve girişler bir kenarın hemen ardından değiştiğinde dalga formunda yaklaşık bir çevrim olarak görünür.

Depodaki kodda, `S_UCUS`'a girişte ayrıca görülen ikinci bir gecikme vardır: `fsm_otopilot.v`'de `motor` ve `yesil_led`, `S_UCUS` dalında kombinasyonel `motor_ac` kararına (durum `S_UCUS` iken `sensor_ortalama`, `atanan_yukseklik`'ten küçükse 1, aksi hâlde 0 olan karar) göre atanan yazmaçlardır; bu karar ilk kez `S_UCUS`'a giriş kenarından sonraki çevrimde oluşur ve yazmaçlara izleyen etkin kenarda işlenir, yani bu çıkışlar `S_UCUS`'a giriş kenarına göre bir saat çevrimi gecikmelidir. O kenarda `motor`, `motor_ac`'a göre atanır; `yesil_led` ise yalnızca hedefe ulaşma koşulu (`sensor_ortalama` ≥ `atanan_yukseklik`) sağlanmışsa 1 olur. `kirmizi_led` ise `S_ACIL_DURUS`'a geçişle aynı koşul dalında atandığı için durumla aynı kenarda güncellenir. Buna karşılık girişe kombinasyonel olarak bağlı (Mealy) çıkışlar, girişe aynı çevrim içinde tepki verebilir.

## 14.6 Mimari: Datapath + Control Unit + Top Module

Bu tür bir tasarım mimari olarak üç parçaya ayrılır:

- **Datapath:** sayısal işlemler (toplama, kaydırma, karşılaştırma) —
  hem kombinasyonel hem (sayaç gibi) ardışıl parçalar içerebilir;
  karşılaştırma ve sayaç sonuçlarını (hedef irtifaya ulaşıldı, sensör
  farkı eşiği aştı, hata sayacı sınırda gibi) durum sinyalleri olarak
  kontrol birimine geri bildirir.
- **Control Unit (FSM):** `S_YUKSEKLIK_BEKLE`, `S_UCUS`, `S_ACIL_DURUS`
  durumlarını yönetir; datapath'e "hata sayacını artır" gibi
  komut sinyalleri gönderir — Bölüm 11–13'te işlenen türden bir FSM, artık kendi başına
  değil bir veri yolunu yöneten bir denetleyici olarak.
- **Top Module:** ikisini birleştirir.

Bu ayrım (kontrol mantığı ↔ veri işleme mantığı) büyük tasarımlarda
tekrar tekrar karşımıza çıkacak temel bir mimari kalıp. Buradaki ayrım kavramsaldır: depodaki `fsm_otopilot.v` kontrol birimini ve veri yolunu ayrı modüllere bölmez, ikisini tek modülde gerçekler. Listedeki "hata sayacını artır" komutu kavramsal bir örnektir ve depoda ayrı bir sinyal olarak bulunmaz; `hata_sayaci`, saatli blokta `S_YUKSEKLIK_BEKLE` dalında koşullu atamayla doğrudan güncellenir. Modüldeki iki `always` bloğu kontrol/veri yolu ayrımına değil, kombinasyonel/ardışıl ayrımına karşılık gelir: sensör farkı, sensör seçimi, hedef aralık denetimi ve `motor_ac` kararı kombinasyonel `always @(*)` bloğunda; durum yazmacı, `hata_sayaci`, `atanan_yukseklik` ile LED ve motor yazmaçları saatli bloktadır.

## 14.7 Ek: Depodaki Otopilot Kodu

Depodaki `fsm_otopilot.v` modülü üç durumludur: `S_YUKSEKLIK_BEKLE`,
`S_ACIL_DURUS`, `S_UCUS`. 14.4'te anlatılan sensör seçim mantığı,
kombinasyonel bir `always @(*)` bloğunda yer alır. Bu blokta önce iki
sensör okumasının mutlak farkı `sensor_fark` hesaplanır (`gnss_i > altimetre_i`
ise `gnss_i - altimetre_i`, değilse `altimetre_i - gnss_i`), ardından aynı
blokta seçim yapılır (sadeleştirilmiş):

```verilog
if (sensor_fark > 9)  sensor_ortalama = gnss_i;              // uyuşmazlık -> GNSS'ye güven
else                    sensor_ortalama = (gnss_i+altimetre_i) >> 1;  // uyuşuyorlar -> ortala
```
Durum yazmacı ile LED ve motor yazmaçları ise ayrı, saatli bir blokta
güncellenir (asenkron, active-low reset). `gnss_i` ve `altimetre_i` 16 bit işaretsiz girişlerdir; toplam 16 bitlik bağlamda hesaplandığından ancak `gnss_i + altimetre_i` 65.536'ya ulaşırsa taşar, birkaç yüzlük gerçekçi irtifa değerlerinde bu olmaz. `S_UCUS`'tan çıkış yoktur, makine bu durumda kalır (yalnızca reset ile çıkılır): `sensor_ortalama` `atanan_yukseklik`'ten küçükken `motor` 1 olur; `sensor_ortalama` `atanan_yukseklik`'e ulaşınca ya da onu geçince `motor` 0, `yesil_led` 1 olur ve `yesil_led` sonra sıfırlanmaz.

Ayrıca hedef yükseklik girişi için bir **doğrulama + hata sayacı**
mekanizması var: `hedef_yukseklik_i` 10'dan küçük ya da 100'den büyükse hata sayılır; 10 ve 100 geçerlidir. 2 bitlik `hata_sayaci`, `S_YUKSEKLIK_BEKLE` durumunda `yukseklik_bilgisi_i` (1 iken `hedef_yukseklik_i`'nin denetlenmesini etkinleştiren işaret; hedefin 10–100 aralığında olup olmadığını göstermez, aralık ayrıca sınanır) 1 iken geçersiz hedefin görüldüğü her etkin saat kenarında, sayaç 2'den küçükse bir artar; sayaç 2'deyken görülen geçersiz hedefte (üçüncü hata) sayaç artmaz, makine `S_ACIL_DURUS`'a (acil durdurma) geçer ve `kirmizi_led` yanar. Geçerli giriş durumu `S_UCUS`'a götürür ama sayacı sıfırlamaz; sayaç yalnızca `rst_n` ile sıfırlanır, `S_ACIL_DURUS`'tan da yalnızca reset ile çıkılır. Bu, Bölüm 12.5–12.6'nın sayaç tekniğinin girdi doğrulama için kullanılmış hâlidir. Depodaki `tb_fsm_otopilot.v` testbench'i kendini denetlemez; yalnızca uyartım uygular ve davranış dalga biçiminde izlenir. 20 ns periyotlu saatle, resetten sonra art arda üç geçersiz hedef (5, 7, 9) verilir; bu senaryo, üçüncü geçersiz girişte acil duruşa geçişi gözlemek içindir. Testbench `yukseklik_bilgisi_i`'yi tek çevrimlik darbe olarak değil sürekli 1 tutar ve hedefi bir saat periyodunda (20 ns) bir değiştirir; bu yüzden hedef giriş başına değil, işaret 1 iken her etkin saat kenarında denetlenir: geçersiz hedefin görüldüğü ilk iki kenar sayacı artırır, üçüncüsü acil duruşu tetikler. Yeniden resetten sonra geçersiz hedef 110 verilir; reset bırakıldığında `yukseklik_bilgisi_i` hâlâ 1, hedef de hâlâ 9 olduğu için sayaç önce 9, sonra 110 ile artar ve 2'de kalır, acil duruşa geçilmez. Bir reset daha ardından da geçerli hedef 50 ile birlikte farkı 9'dan küçük ve büyük sensör çiftleri (4/6, 8/16, 20/36, 36/20, 45/45, 56/72 gibi) uygulanır. 56/72 çiftinde fark 16 > 9 olduğundan `sensor_ortalama` = `gnss_i` = 56 olur; bu değer hedef 50'den büyük olduğu için hedefe ulaşma koşulu da sınanır. Testbench kitap için çalıştırıldığında bu sıra gözlendi: üçüncü geçersiz hedefin görüldüğü kenarda durum `S_ACIL_DURUS` ve `kirmizi_led` 1 oldu; ortalama 50'nin altındayken `motor` 1 kaldı, 56'da `motor` 0 ve `yesil_led` 1 oldu, ortalama yeniden 46'ya düşünce `motor` tekrar 1 olurken `yesil_led` sönmedi.

*Bu bölüm Mantıksal Devre Tasarımı, Ders 15'e dayanır; otopilot kodu ve testbench'i github.com/mbaykenar/digital-logic-design deposunun verilog/week8/ klasöründedir (fsm_otopilot.v, tb_fsm_otopilot.v).*
