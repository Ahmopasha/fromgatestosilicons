# Bölüm 20 — Boru Hattı: Frekans Artırımının Bedeli

Bölüm 11.2'de boru hattına ayırmayı kavramsal olarak tanıtmıştık — burada
hocanın kendi verdiği somut örnek ve gerçek bir Vivado timing-hatası
senaryosuyla derinleşiyoruz. Bu ders bilerek **yarım** bırakılıyor:
hoca, bu bölümde göstereceğimiz ağır modülü kasten timing hatası
versin diye yazıyor ve düzeltmeyi bir sonraki derse (Ders 22) bırakıyor
— "düzeltemezsem bu anlattıklarım işe yaramıyor demektir" diyerek kendi
kendine bir meydan okuma koyuyor. Repoda `pipeline_solved.v` ve
`pipeline_shared.v` zaten duruyor ama bilerek açmadım — çözümü asıl
yerinde (Ders 22) görmek daha anlamlı.

## 20.1 Çamaşırhane Benzetmesi: Throughput vs Latency

Bir çamaşırı yıkayıp kurutup katlamak sırayla 3 saat sürsün. Tek
makineyle 10 çamaşır = 30 saat. Ama yıkama/kurutma/katlama işini üç
ayrı istasyona bölüp aynı anda 3 farklı çamaşırı 3 farklı aşamada
işlerseniz (biri yıkanırken diğeri kuruyor, üçüncüsü katlanıyor), bir
saat sonra yeni bir çamaşır bitmeye başlar — 10 çamaşır artık 30 saat
değil, 12 saat sürer. Donanıma çevirisi: her istasyon bir flip-flop
sınırıyla ayrılmış kombinasyonel blok; aynı anda birden fazla veri
seti boru hattının farklı aşamalarında ilerler.

## 20.2 Boru Hattı Gecikmeyi Azaltmaz (Hatta Artırabilir)

Kritik bir ayrım: boru hattına ayırma **throughput/frekansı** devasa artırır,
ama tek bir çamaşırın baştan sona bitme süresi (**latency**) aynı
kalır — çamaşırhane örneğinde ilk çamaşır yine 3 saatte çıkar,
boru hattı olmadan da öyleydi. Üstelik araya eklenen her flip-flop kendi
`Tcq` gecikmesini (Bölüm 16.3) ekler, yani latency boru hattı olmadan
hâline göre hafifçe bile **uzayabilir**. "Boru Hattı hızlandırır ama
geciktirmeyi azaltmaz" tuzağı burada.

## 20.3 Müşteri İsteri: Frekansı Düşürmek Her Zaman Seçenek Değil

Vivado "Timing Failed" verdiğinde en kolay çözüm saati düşürmek (Bölüm 16.3'ün setup-time çözümü). Ama müşteri 200 MHz istiyorsa bu seçenek
yok — mühendis kritik yolu (critical path) bulup araya flip-flop
yerleştirerek (pipelining) o yolu kısaltmak zorunda. Teorinin gerçek
mühendislik kısıtlarıyla buluştuğu nokta bu.

## 20.4 Bit Genişliği Best Practice: Örtük Genişletmeye Güvenmeyin

`wire [9:0] d = a + b;` (a,b 8-bit) yazıldığında Verilog otomatik
genişletme yapar, ama hoca (VHDL kökenli bir alışkanlıkla) bunu açıkça
yazmayı öneriyor:
```verilog
wire [9:0] d = {2'b00, a} + {2'b00, b};
```
VHDL "strongly typed" olduğu için bu tür örtük dönüşümlere izin
vermez; bu disiplini Verilog'a taşımak, genişlik hatalarını sıfıra
indiren bir best practice.

## 20.5 Somut Örnek: Timing'i Kilitleyen Ağır Modül

`week11/pipeline.v` — girişleri kaydedip (input yazmaç), kontrol
sinyallerine göre üç olası formülden birini seçip çıkışı hesaplayan,
**tek bir `always` bloğunda tamamı biten** bir devre:

```verilog
always @(*) begin
    ctrl_result = (ctrl1 > ctrl2) ? (ctrl1 - ctrl2) : (ctrl1 | ctrl2);
    gr = (ctrl_result > 9'd355);
    sm = (ctrl_result < 9'd355);
end

always @(posedge clk, negedge rst_n) begin
    // ... a,b,c,d,ctrl1,ctrl2 kaydı ...
    if (gr)      begin e <= (a+b)+(c+d);  f <= (a+b)-(c+d);          end
    else if (sm) begin e <= (a-b)+(c-d);  f <= (-a+b)+(-c+d);        end
    else         begin e <= {2'b00,(a^b)|(c^d)}; f <= {2'b11,(a&b)^(c&d)}; end
end
```

Fonksiyonel olarak doğruladım — `a=10,b=3,c=20,d=5, ctrl1=100,ctrl2=50`
(sm yolu seçilir) girdisiyle, girişten çıkışa **2 saat kenarı**
gecikmeyle (giriş kaydı + hesaplama kaydı) `e=22, f=-22` — elle
hesapladığımla birebir:
```
1. kenar sonrası  e=0  f=0     (henüz yerleşmedi)
2. kenar sonrası  e=22 f=-22   <- doğru değer burada
```
(Gemini'nin özeti "4 çarpma" diyordu — repodaki gerçek dosyada çarpma
yok, sadece toplama/çıkarma/XOR/AND/OR var; muhtemelen slaytta ayrı,
daha ağır bir örnek de gösterilmiş olabilir, ya da özet sırasında
işlemler abartılı tarif edilmiş. Elimdeki, çalışan gerçek dosya bu.)

## 20.6 Bir Gözlem: Ulaşılamayan Bir Dal

`ctrl1`, `ctrl2` 8-bit olduğu için `ctrl_result` (ister çıkarma ister
OR'dan gelsin) en fazla 255 olabilir — 355'i asla geçemez. Bunu 65.536
`(ctrl1,ctrl2)` kombinasyonunun **tamamını** tarayarak doğruladım:
görülen en büyük `ctrl_result` 255, `gr=1` olan kombinasyon sayısı 0.
Yani `gr` dalı (ve `ctrl_result==355` durumundaki "else" dalı) bu
haliyle **hiçbir zaman çalışmıyor** — modül pratikte her zaman "sm"
formülünü kullanıyor. Bu bir hata değil (kod doğru derleniyor, doğru
çalışıyor) ama muhtemelen 355 eşiği daha geniş bir kontrol sinyali
düşünülerek seçilmiş, 8-bit'e küçülünce ulaşılamaz kalmış olabilir —
tam da bir code review'da yakalanacak türden bir gözlem.

---

*Bölüm 20 kaynağı: Ders 21 ve `week11/pipeline.v` — bu kitap için
yazılan testbench ile fonksiyonel doğruluk ve 2 kenarlık gecikme
doğrulandı; `gr` dalının ulaşılamazlığı 65.536 kombinasyonun tam
taramasıyla kanıtlandı. Timing Failure'ın kendisi (−0.244 ns slack,
Vivado raporu) doğrulanamadı — sentez aracı yok. Çamaşırhane
benzetmesi, latency uyarısı ve VHDL-kökenli best-practice notu videoya
özgü. `pipeline_shared.v`/`pipeline_solved.v` bilerek açılmadı.*

---
