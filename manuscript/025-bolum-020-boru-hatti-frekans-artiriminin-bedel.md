# Bölüm 20 — Boru Hattı: Frekans Artırımının Bedeli

Bölüm 11.2'de kavramsal olarak tanıtılan boru hattına ayırma, burada kaynak dersteki somut bir örnek ve bir Vivado zamanlama hatası senaryosuyla derinleştiriliyor.
Kaynak derste zamanlama ihlali örneği olarak kullanılan modülün hedef frekansta negatif slack verdiği Vivado raporuyla gösterilir; çözüm Bölüm 21'de ele alınır.

## 20.1 Çamaşırhane Benzetmesi: Throughput vs Latency

Her aşama (yıkama, kurutma, katlama) 1'er saat sürsün; bir çamaşırı
yıkayıp kurutup katlamak sırayla 3 saat eder. Bir çamaşır bitmeden sonrakine başlanmazsa (tek makine) 10 çamaşır 30 saat sürer. Ama yıkama/kurutma/katlama işi üç
ayrı istasyona bölünüp aynı anda 3 farklı çamaşır 3 farklı aşamada
işlenirse (biri yıkanırken diğeri kuruyor, üçüncüsü katlanıyor), ilk
çamaşır yine 3. saatin sonunda çıkar, ondan sonra her saat bir çamaşır
tamamlanır — 10 çamaşır artık 30 saat değil, 3 + 9 = 12 saat sürer. Donanıma çevirisi: her istasyon bir flip-flop
sınırıyla ayrılmış kombinasyonel blok; aynı anda birden fazla veri
seti boru hattının farklı aşamalarında ilerler.

## 20.2 Boru Hattı Gecikmeyi Azaltmaz (Hatta Artırabilir)

Kritik bir ayrım: boru hattına ayırma, en uzun yazmaçlar arası yolu
kısalttığı için daha yüksek saat frekansına izin verir; bu kazanç ideal
durumda aşama sayısı kadardır, pratikte ise yazmaç yükü ve aşama
dengesizliği nedeniyle bunun altında kalır. Boru hattı dolduktan sonra her çevrimde bir sonuç çıktığından **throughput** (sonuç/saniye) sayısal olarak saat frekansına eşit olur.
Çamaşırhanede kararlı durumda 3 saatte bir yerine saatte bir çamaşır çıkar; bu, ideal 3 katlık kazançtır.
10 çamaşırın 30 yerine 12 saatte bitmesi (2,5 kat) ise on çamaşırlık işin toplam hızlanmasıdır: ilk 2 saat boru hattının dolmasıyla geçer ve iş sayısı arttıkça bu oran 3'e yaklaşır.
Ancak boru hattı latency'yi
azaltmaz: tek bir çamaşırın baştan sona bitme süresi (**latency**)
çamaşırhane örneğinde yine 3 saattir. Bu sabit 3 saat, aşamaların eşit
sürdüğü ve yazmaçların (istasyonlar arası aktarmanın) maliyetsiz olduğu
ideal durumdur. Donanımda gecikme, aşama sayısı × saat periyodudur;
periyot en yavaş aşamaya göre seçilir ve araya eklenen her yazmaç `Tcq`
gecikmesiyle (Bölüm 16.3) birlikte setup süresi yükü getirir. Bu yüzden
latency, boru hattı olmayan tasarıma göre genellikle bir miktar **uzar**.
Buradaki tuzak, boru hattı işi hızlandırdığı için tek bir verinin
gecikmesinin de azaldığını sanmaktır.

## 20.3 Müşteri İsteri: Frekansı Düşürmek Her Zaman Seçenek Değil

Zamanlama raporunda setup ihlali görüldüğünde en kolay çözüm saat frekansını düşürmektir (Bölüm 16.3'teki setup süresi ihlaline yönelik çözüm). Ama müşteri 200 MHz (5 ns periyot) istiyorsa bu seçenek
yok — mühendis kritik yolu (critical path) bulup araya flip-flop
yerleştirerek (pipelining) o yolu kısaltabilir; bu, tek yöntem olmasa da
en yaygın çözümlerden biridir ve bedeli latency'nin çevrim sayısı olarak
artmasıdır. Teorinin gerçek mühendislik kısıtlarıyla buluştuğu nokta bu.

## 20.4 Bit Genişliği Best Practice: Örtük Genişletmeye Güvenmeyin

`wire [9:0] d = a + b;` (a, b işaretsiz 8 bit) yazıldığında Verilog
otomatik genişletme yapar, ama derste (VHDL kökenli bir alışkanlıkla)
bunun açıkça yazılması önerilir:
```verilog
wire [9:0] d = {2'b00, a} + {2'b00, b};
```
İki 8 bitlik değerin toplamı 9 bite sığar; hedefin 10 bit olması 20.5'teki
modülle bağlantılıdır: oradaki formüllerden biri dört 8 bitlik değeri toplar (en fazla 1.020), bu da 10 bit ister; toplama ve çıkarma içeren öteki üç formülün sonuçları da (−510 ile 510 arası) 2'ye tümleyen gösterimde 10 bit ister.
Birleştirme sonucu işaretsizdir; işaretli işlenenlerde
sıfırla değil işaretle genişletme gerekir (`{{2{a[7]}}, a}`).
Bu ifade doğru bit örüntüsünü verir ama türü yine işaretsizdir; sonucun işaretli değerlendirilmesi gereken yerde (ör. karşılaştırma) `$signed({{2{a[7]}}, a})` biçiminde sarılması gerekir; karşılaştırmanın işaretli yapılması için öteki işlenenin de işaretli olması gerekir, işlenenlerden biri işaretsizse Verilog karşılaştırmayı işaretsiz yapar.
VHDL'de atamadaki genişlik uyuşmazlığı örtük olarak giderilmez, hata olarak raporlanır (araca göre analiz, elaborasyon ya da simülasyon sırasında); bu yüzden tasarımcı genişletmeyi açıkça yazmak zorunda kalır.
Örneğin a, b ve c 8 bitken `(a + b) > c` karşılaştırmasında toplama 8 bitte yapılır ve elde biti kaybolur; açık genişletme bu tür durumları önler.
Bu disiplini Verilog'a taşımak, örtük
genişletmeden kaynaklanan hata riskini azaltan bir best practice.

## 20.5 Somut Örnek: Timing'i Kilitleyen Ağır Modül

`week11/pipeline.v` — girişleri kaydedip (input yazmaç), kontrol
sinyallerine göre üç olası formülden birini seçip çıkışı hesaplayan,
**tüm hesabın giriş yazmaçları ile çıkış yazmaçları arasında, tek bir
saat çevriminde (tek aşamada) tamamlandığı** bir devre. İlk `always`
bloğu kontrol sinyallerini kombinasyonel olarak üretir; ikincisi saat
kenarında yazmaçları günceller. Derste bu tasarımın hedef frekansta
(depodaki `constr_pipeline.xdc` kısıtına göre 5 ns periyot, yani 200 MHz)
negatif slack verdiği Vivado raporuyla gösterilir. Açık kaynak akışla yapılan
ölçüm de aynı sonucu verdi (Bölüm 21.6). Burada depodaki
`week11/pipeline.v` esas alınmıştır; modül yalnızca toplama, çıkarma, karşılaştırma ve bit düzeyi mantık işlemleri ile bunlar arasında seçim içerir.

```verilog
input  [7:0] a_i, b_i, c_i, d_i;   // işaretsiz
input  [7:0] ctrl1_i, ctrl2_i;
output [9:0] e_o, f_o;
// clk, rst_n ve diğer satırlar kısaltılmıştır

reg [9:0] e, f;
reg [7:0] a, b, c, d;
reg [7:0] ctrl1, ctrl2;
reg [8:0] ctrl_result;
reg       gr, sm;

always @(*) begin
    if (ctrl1 > ctrl2) ctrl_result = ctrl1 - ctrl2;
    else               ctrl_result = ctrl1 | ctrl2;
    gr = 1'b0;
    sm = 1'b0;
    if (ctrl_result > 9'd355)      gr = 1'b1;
    else if (ctrl_result < 9'd355) sm = 1'b1;
end

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        // ... tüm yazmaçlar (a,b,c,d,ctrl1,ctrl2,e,f) 0'a çekilir ...
    end else begin
        // ... a,b,c,d,ctrl1,ctrl2 kaydı ...
        if (gr)      begin e <= (a+b)+(c+d);  f <= (a+b)-(c+d);          end
        else if (sm) begin e <= (a-b)+(c-d);  f <= (-a+b)+(-c+d);        end
        else         begin e <= {2'b00,(a^b)|(c^d)}; f <= {2'b11,(a&b)^(c&d)}; end
    end
end
```

Koddan okunabilen iki uzun kombinasyonel yol vardır.
Biri `ctrl1`/`ctrl2` yazmaçlarından başlar: 8 bitlik karşılaştırma → çıkarma ile OR arasında seçim → sonucun 355 ile karşılaştırılması → `e`/`f`'ye giden dalın seçimi.
Öteki `a`..`d` yazmaçlarından çıkan zincirleme toplama/çıkarmadır.
İki yol dal seçicide birleşip `e` ve `f` yazmaçlarında biter.
Hangisinin kritik yol olduğunu ancak zamanlama raporu gösterir; 20.6'da anlatılan budama gerçekleşirse kontrol yolu sentezlenen devrede kalmayabilir.

Depoda bu modül için testbench yoktur; aşağıdaki değerler kitap için yazılan bir testbench ile alındı.
Modülün girişlerine `a_i=10, b_i=3, c_i=20, d_i=5, ctrl1_i=100, ctrl2_i=50` test vektörü
uygulandığında (`ctrl_result` = 50 < 355, sm yolu seçilir) `e=22` ve `f=1002` çıkar: e = (10−3)+(20−5) = 22, f = (−10+3)+(−20+5) = −22. −22'nin 10 bitlik 2'ye tümleyen örüntüsü (1.024 − 22 = 1.002, yani 0x3EA) işaretsiz okunduğunda 1.002'dir; `f` işaretsiz bildirildiğinden yazmaçtaki değer 1.002 olarak görünür.
Depo kodu genişletmeyi örtük bırakır; atama hedefi 10 bit olduğundan Verilog işlenenleri önce 10 bite genişletir ve tekli eksi dahil tüm işlemleri 10 bitte yapar; `f`'nin 1.002 çıkması bundandır.
Girdi ilk yükselen kenardan önce uygulanır, o kenarda giriş
yazmaçlarına alınır, sonuç izleyen kenarda `e` ve `f`'ye kaydedilir; yani sonuç, girdinin uygulanmasından sonraki ikinci yükselen kenarda çıkış yazmaçlarında görünür: girişin örneklendiği kenar ile sonucun kaydedildiği kenar arasında bir saat periyodu geçer.
```
1. kenar sonrası  e=0  f=0      (reset değeri)
2. kenar sonrası  e=22 f=1002   (f: −22)
```
İlk satırdaki 0'lar reset değeridir: asenkron reset tüm yazmaçları
(`e` ve `f` dahil) 0'a çeker; 1. kenarda `e` ve `f`'ye yazılan değer de
sıfırlanmış giriş yazmaçlarından hesaplandığı için 0 kalır.

## 20.6 Bir Gözlem: Ulaşılamayan Bir Dal

`ctrl1`, `ctrl2` `reg [7:0]` olarak bildirildiği için (20.5'teki
bildirimler) 9 bitlik `ctrl_result` en fazla 255 olabilir: çıkarma yalnızca `ctrl1 > ctrl2` iken seçildiğinden sonucu 1 ile 255 arasındadır; OR sonucu da 8 bitlik olduğundan en fazla 255'tir.
Dolayısıyla hiçbir girişte `ctrl_result` 355'e ulaşmaz, `gr=1` olmaz.
65.536 `(ctrl1, ctrl2)` kombinasyonunun tamamı simülasyonla da tarandı: `gr` bir kez bile 1 olmadı, `ctrl_result` hiç 355'e eşit çıkmadı, en büyük değeri 255'ti.
Yani 8 bitlik kontrol girişleriyle `gr` dalı ve `ctrl_result == 355` durumundaki son `else` dalı hiçbir zaman seçilmez: kod derlenir ve yazıldığı gibi çalışır, ama bu iki dal ölü koddur ve modül her zaman `sm` formülünü kullanır.
Üç formülün de seçilebilmesi amaçlandıysa bu bir tasarım kusurudur: 8 bitlik kontrol girişleri 355 eşiğine ulaşmaya yetmez; tam da bir code review'da yakalanacak türden bir gözlem.
Sentez aracı bu sabit koşulları görüp kullanılmayan mantığı budayabilir. Yosys 0.33'te sonuç kullanılan seçeneğe bağlı çıktı: 7 serisi hedefinin varsayılan ayarıyla `ctrl1` ve `ctrl2` yazmaçları dahil 68 flip-flop'un hepsi kaldı ve devre 115 LUT tuttu; `-abc9` seçeneğiyle bu iki yazmaç (16 flip-flop) ve arkalarındaki mantık kalktı, geriye 52 flip-flop ve 50 LUT kaldı.
Bu, modülün işlevini değiştirmez ama alanı ve zamanlama sonucunu etkileyebilir. Budamanın yapılıp yapılmadığı ve kapsamı araca, araç sürümüne ve sentez ayarlarına bağlıdır; bu nedenle okurun kendi sentezinde göreceği kritik yol ve slack, derste gösterilen rapordan farklı olabilir.

*Bu bölüm Mantıksal Devre Tasarımı, Ders 21'e ve github.com/mbaykenar/digital-logic-design deposundaki verilog/week11/ klasörüne (pipeline.v ve constr_pipeline.xdc) dayanır.*
