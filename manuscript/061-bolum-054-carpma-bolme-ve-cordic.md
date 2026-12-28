# Bölüm 54 — Çarpma, Bölme ve CORDIC

Toplama ve çıkarma, ikinci operandın her bitine eklenen bir XOR kapısı
ve elde girişi sayesinde aynı devreye sığıyordu.
Çarpma öyle değil: hem çok daha pahalı, hem de RV32I'nın temel buyruk
kümesinde **hiç yok**. Bu bölüm, o maliyetin nereden geldiğini ve
FPGA'ların bu işi nasıl kolaylaştırdığını gösteriyor.

## 54.1 Çarpmanın boyutu ve RISC-V'teki karşılığı

Slaydın açılış tespiti temel bir kısıt: **32-bit × 32-bit = 64-bit.**
Sonuç, çarpanların iki katı genişliktedir.

Ama RV32'de yazmaçlar 32 bit. Bu yüzden `M` uzantısı çarpmayı tek
bir buyruğa sığdırmak yerine dört ayrı buyruğa bölüyor:

| Buyruk | Ne yazar | Operandlar |
|--------|----------|-----------|
| `mul` | Sonucun **alt** 32 biti | fark etmez (alt 32 bit iki yorumda da aynı) |
| `mulh` | Sonucun **üst** 32 biti | ikisi de işaretli |
| `mulhu` | Sonucun üst 32 biti | ikisi de işaretsiz |
| `mulhsu` | Sonucun üst 32 biti | `rs1` işaretli, `rs2` işaretsiz |

Tam 64 bitlik sonuca ihtiyacı olan bir program iki buyruk kullanır:
üst yarı için operandların işaretine göre `mulh`, `mulhu` ya da
`mulhsu`, alt yarı için `mul`. RISC-V belirtimi bu çiftin üst yarı
buyruğu önce gelecek biçimde yazılmasını önerir; bazı işlemciler art
arda gelen bu iki buyruğu tek bir çarpma işleminde birleştirebilir.
Tek bir sonuç için iki buyruk gerekmesi, Bölüm 47.7'deki başarım
denkleminin ilk çarpanının — buyruk sayısının — ISA tasarımıyla nasıl
şekillendiğinin somut bir örneği.

## 54.2 İşaretsiz çarpma: kaydır ve topla

Slayt algoritmayı ilkokul çarpmasıyla anlatıyor. Dört bit × dört bit:

```
          1 1 1 0     (14)
      ×   1 0 1 0     (10)
    ───────────────
          0 0 0 0
        1 1 1 0
      0 0 0 0
+   1 1 1 0
  ─────────────────
  1 0 0 0 1 1 0 0     (140)
```

Her kısmi çarpım (partial product), çarpanın bir bitiyle çarpılanın
AND'lenmesi ve sonucun o bitin konumu kadar sola kaydırılmasıdır.
Sonra hepsi toplanır.

Genişlik hesabı: dört bitlik iki işaretsiz sayı 0–15
aralığındadır, en büyük çarpım 15 × 15 = **225**'tir ve
0–225 aralığında 226 farklı değer olduğundan `ceil(log₂(226)) = 8`
bit gerekir. Genel kural: N bit × N bit için 2N bit her zaman
yeterlidir.

`week5/multu.v` iki gövde içerir; hangisinin derleneceğini `USE_DSP`
makrosu belirler (Bölüm 54.3). Makro tanımsızken seçilen gövde tam
olarak bu algoritmayı yazıyor:

```verilog
integer i, j;
reg [2*N-1:0] temp, pp;

always@* begin
    temp = 0;
    for (i=0; i<N; i=i+1) begin
        pp = 0;
        for (j=0; j<N; j=j+1) begin
            pp[j] = a_i[j] & b_i[i];     // kısmi çarpım
        end
        pp = pp << i;                    // konumuna kaydır
        temp = temp + pp;                // biriktir
    end
end

assign mul_o = temp;
```

Dış döngü çarpanın bitlerinde, iç döngü kısmi çarpımın bitlerinde
dolaşıyor. `pp << i` satırı, Bölüm 43.3'teki "sola kaydırma = ikiyle
çarpma" kuralının doğrudan kullanımı. Bu algoritmayla N bitlik bir
çarpma, N² AND işlemini ve N kısmi çarpımın toplanmasını gerektirir;
32 bit için bu, 1.024 AND işlemi ve 32 kısmi çarpım demektir.

### Bu `for`, Bölüm 49.7'deki `generate for` değil

Önemli bir ayrım. Bölüm 49.7'de `generate for`'un yazılım döngüsü
olmadığı, "bu bloktan N tane kopyala" demek olduğu vurgulanmıştı.
Buradaki `for` ise **`generate` içinde değil, `always@*` bloğunun
içinde** — yani sıradan bir prosedürel döngü.

Fark, döngünün ne zaman ve nasıl açıldığındadır: `generate for`
ayrıntılandırma (elaboration) sırasında N ayrı örnek/atama üretir;
prosedürel `for` ise tek bir `always` bloğunun içinde sentez aracınca
açılır. Yapıyı veri bağımlılığı belirler: iç `j` döngüsünün turları
birbirinden bağımsızdır ve yan yana AND kapılarına dönüşür; dış `i`
döngüsünde ise **blocking** atamayla yazılan `temp` her turda bir
önceki değerine bağlıdır, yani kod kısmi çarpımların sırayla
biriktirildiği bir toplamayı tanımlar. Sentez aracı işlevi koruyarak
toplayıcıları yeniden düzenleyebilir; sonuç saat içermeyen,
kombinasyonel bir devredir.

İki döngü türünü ayırt etmenin pratik kuralı:

| | `generate for` | `always` içindeki `for` |
|---|---|---|
| Nerede | modül düzeyinde, prosedürel blokların dışında (`generate ... endgenerate` sözcükleri isteğe bağlı) | prosedürel blok içinde |
| Sayaç tipi | `genvar` | `integer` |
| Ne üretir | N ayrı modül/atama örneği | tek bir blok içinde açılmış mantık |
| Örnek | Bölüm 49.7, ripple-carry | bu bölüm, `multu` |

İkisi de donanıma dönüşür; prosedürel `for` için koşul, tur sayısının
sentez sırasında sabit olarak belirlenebilmesidir (burada sınır, N
parametresidir). Kod okurken hangisine bakıldığını bilmek gerekir.

**Simülasyon sonuçları.** Kaydır-topla gövdesi ile `*` operatörü
gövdesi 20.000 rastgele girişte aynı sonucu verdi; N = 4 seçildiğinde
256 giriş çiftinin tamamı da doğru çıktı. Aşağıdaki değerler N = 32 için
her iki gövdeden alınmıştır. `max`, 32 bitlik en büyük işaretsiz
sayıdır: 2³² − 1 = 4.294.967.295.

```
  10 x 4       = 40
  1556 x 20489 = 31880884
  max x max    = 18446744065119617025
```

Dört bitlik el örneğinin sonucu:

```
  14 x 10 = 140   (ikilik: 10001100)
```

El çarpmasının sonucuyla aynıdır.

## 54.3 DSP blokları: 1.069 LUT'tan 47 LUT'a

Bölüm 53.3'te toplayıcılar için yaptığı deneyi, hoca çarpıcılar için
de yapıyor — ve buradaki fark çok daha çarpıcı.

`multu`, Vivado'da iki kez sentezlenip implementation aşamasından
geçirilmiş: bir kez kaydır-topla gövdesiyle (DSP bloğu kullanmayan,
LUT tabanlı mantık), bir kez `*` operatörüyle. İkincisinde Vivado, FPGA'nın
içindeki hazır **DSP** bloklarını kullanıyor. Hedef cihaz: Xilinx
Artix-7 xc7a100tcsg324-1.

| Ölçüt | Kaydır-topla (LUT) | `*` operatörü (DSP) | Oran |
|-------|-------------------|---------------------|------|
| Slice LUT | **1.069** | **47** | 0,04× |
| Slice | 290 | 12 | 0,04× |
| Net | 2.287 | 539 | 0,24× |
| Leaf Cell | 1.650 | 195 | 0,12× |
| **DSP** | 0 | **4** | — |
| Mantık katmanı | 19 | 17 | 0,89× |
| Kritik yol | 25,161 ns | 21,154 ns | 0,84× |

**LUT kullanımı 22,7 kat azalıyor** — 1.069'dan 47'ye — ve bu raporda
kritik yol da yaklaşık %16 kısalıyor (25,161 ns → 21,154 ns; kaba 1/T
hesabıyla 39,7 MHz → 47,3 MHz). Bedeli, dört adet DSP bloğu.

Bu tablo Bölüm 53.3'tekinden farklı bir ders veriyor. Orada gerçek bir
takas vardı: hız için alandan ödün verilir. Bu ölçümde takas neredeyse
görünmüyor: `*` operatörlü sürüm çok daha az LUT kullanıyor, kritik
yolu da daha kısa. Gecikmedeki kazanç mantık gecikmesinden değil, net
gecikmesinin (hücreler arasındaki bağlantı hatlarının gecikmesi)
azalmasından geliyor (alt bölümün sonundaki nota bakılabilir); zamanlama kısıtı verilmiş bir tasarımda fark
değişebilir. Tek "maliyet", sınırlı
sayıdaki DSP bloğundan dördünü harcamak (bu cihazda 240 DSP bloğu
vardır).

LUT sayısındaki düşüşün sebebi Bölüm 53.3'teki CARRY4 açıklamasıyla
aynı: modern FPGA'lar saf mantık dizisi değildir; içlerinde çarpma, toplama ve biriktirme için
tasarlanmış sabit fonksiyonlu **sert bloklar (hard blocks)** vardır.
`*` operatörü, sentez aracına çarpmayı DSP bloğuna eşleme olanağı
verir; araç bu kararı operand genişliğine ve ayarlara göre alır.
Kısmi çarpımları ve toplamaları tek tek yazılmış bir çarpıcı ise
(Bölüm 54.2'deki kaydır-topla gövdesi gibi) genellikle LUT'larla
gerçeklenir.

Deponun bu tercihi `defines.vh`'de yapılmış:

```verilog
`define USE_DSP
```

`USE_DSP` deponun kendi makrosudur; tanımlı olduğunda `*` operatörlü
gövde seçilir.

> Bu tablodaki kaynak ve zamanlama değerleri dersteki Vivado
> implementation raporlarından alınmıştır; cihaza, araç sürümüne ve
> ayarlara göre değişir. Gecikmeler, zamanlama kısıtı verilmemiş
> yollarda (Unconstrained Paths) giriş pininden çıkış pinine kadardır;
> frekanslar yalnızca kaba bir 1/T göstergesidir. DSP sürümünde mantık
> gecikmesi 8,266 ns'den 11,341 ns'ye çıkar, net gecikmesi 16,895
> ns'den 9,813 ns'ye iner. `*` operatörlü gövde Yosys 0.33 ile
> sentezlendiğinde de aynı sayılar çıktı: 4 DSP bloğu ve 47 LUT.
> Kaydır-topla gövdesinde ise Yosys 2.448 LUT kullandı; bu gövdede
> sonuç, aracın toplama zincirini ne kadar iyi düzenlediğine çok bağlıdır.
> Açık kaynak yerleştirmede (Bölüm 17.5; yazmaçtan yazmaca, sekiz yerleştirmenin
> ortancası) kaydır-topla 15,67 ns, `*` 11,46 ns sürdü. Kazancın kaynağı da
> aynıdır: yolun bağlantılarda geçen payı %87'den %28'e iner.
> Simülasyon yalnızca iki gövdenin *işlevsel*
> olarak denk olduğunu gösterebilir; kaynak kullanımı ve zamanlama
> farkı yalnızca hedef FPGA için sentez ve implementation ile ölçülür.

## 54.4 İşaretli çarpma

`week5/mults.v`, `multu`'nun kaydır-topla gövdesinin aksine çarpmayı
tek bir `*` satırıyla yazıyor:

```verilog
module mults
#(parameter N = 32)
(
input  signed [N-1:0]   a_i,
input  signed [N-1:0]   b_i,
output signed [2*N-1:0] mul_o
);

assign mul_o = a_i * b_i;

endmodule
```

`multu`'nun `*` operatörlü gövdesinden farkı, `signed` anahtar
sözcüğüdür. Verilog'da bir aritmetik ifade, ancak bütün operandları `signed` ise işaretli (2'ye tümleyen
kurallarıyla) değerlendirilir ve genişletmeler **işaret genişletmesi
(sign extension)** olur. Buradaki genişletme şudur: `mul_o` 64 bit
olduğundan 32 bitlik operandlar çarpmadan önce 64 bite genişletilir;
ifade işaretliyse işaret bitiyle, işaretsizse sıfırla doldurulur.
Operandlardan biri bile işaretsizse ifadenin
tamamı işaretsiz sayılır; `mults` modülünde `a_i` ve `b_i`
girişlerinin ikisinin de `signed` ilan edilmesinin nedeni budur.
`signed` olmasaydı aynı bitler işaretsiz sayı gibi yorumlanırdı;
sonucun alt 32 biti aynı kalır, üst 32 biti ise negatif operandlarda
farklı çıkabilirdi. Bölüm 54.1'de alt yarı için tek bir `mul`, üst
yarı için ayrı `mulh`/`mulhu`/`mulhsu` bulunmasının nedeni de budur.

Slayttaki `tb_mults` testbench'i sekiz vektör deniyor. Testbench
çalıştırıldığında çıkan sonuçlar:

```
     a       b   |  mul_o (onluk) |  mul_o (hex)
     10       4  |             40 | 0000000000000028
    -10       4  |            -40 | ffffffffffffffd8
     10      -4  |            -40 | ffffffffffffffd8
    -10      -4  |             40 | 0000000000000028
      6       7  |             42 | 000000000000002a
     -6       7  |            -42 | ffffffffffffffd6
   1556   20489  |       31880884 | 0000000001e676b4
  -1556   20489  |      -31880884 | fffffffffe19894c
```

Bu değerler derste gösterilen dalga formundakilerle örtüşür.

Sonuçlarda dört işaret kombinasyonu da kurala uyar:
`(+)×(+)` ve `(−)×(−)` pozitif, `(−)×(+)` ve `(+)×(−)` negatif.

## 54.5 Bölme, karekök ve CORDIC — isim düzeyinde

Slaytlar, alternatif çarpıcı algoritmalarının yanı sıra bölme, karekök
ve CORDIC'i de tanıtıyor ama gerçeklemiyor; algoritma adları veriliyor
ve geçiliyor. Depoda da bunlara ait kod yok.

**Farklı çarpıcı algoritmaları:** Wallace Tree Multiplier, Dadda
Multiplier, Booth's Multiplication Algorithm.

**Bölme (Division):** Goldschmidt, Newton-Raphson, restoring ve
non-restoring bölme.

**Karekök (Square Root):** bölmedekiyle aynı yöntem adları —
Goldschmidt, Newton-Raphson, restoring ve non-restoring.

**CORDIC (Coordinate Rotation Digital Computer):** tek bir kaydır-topla
çekirdeğiyle çok sayıda işlevi hesaplayabilen algoritma ailesi:

- Trigonometrik fonksiyonlar (sinüs, kosinüs, tanjant…)
- Hiperbolik fonksiyonlar (sinh, cosh, tanh…)
- Karekök
- Üstel fonksiyonlar
- Logaritma

CORDIC'in donanım açısından çekiciliği, yineleme adımlarında genel
amaçlı çarpıcı gerektirmemesidir: her adım kaydırma, toplama/çıkarma
ve önceden hesaplanmış bir açı tablosuyla çalışır; ortaya çıkan sabit
ölçek çarpanı çoğu zaman başlangıç değeri önceden ölçeklenerek
giderilir. CORDIC'in bir adımı yalnızca birkaç toplayıcı ve kaydırma
gerektirir; Bölüm 54.3'teki 1.069 LUT'luk devre ise 32 kısmi çarpımı
tek bir kombinasyonel devrede toplayan tam bir çarpıcıdır. CORDIC, tek
adımlık donanımını yineleyerek kullanabilir; bedeli daha çok adımdır.

Hoca aritmetik konusunu, CORDIC, çarpma ve bölme dahil bütün aritmetik
işlemlerden söz edilmiş olduğunu belirterek kapatıyor.

## 54.6 Canlı Vivado oturumu

Bu kısım slaytlarda yer almaz; hocanın derste canlı olarak gösterdiği
konudur. Dersin başında `add_sub` modülünün hazır iki dalını (ripple-carry ve CLA),
`defines.vh` başlık dosyasını ve bu dosyanın `` `include `` ile nasıl
alındığını açıklıyor. Dersin sonuna doğru modüle canlı olarak üçüncü bir dal
ekliyor: `` `elsif `` ile seçilen, `+` ve `-` operatörlü gövde.

İki şey slaytlarda yok ve kaydetmeye değer.

**Birincisi, derleyici direktiflerinin sektördeki değeri.** Hocanın
vurgusu: aynı kodun içine `` `define ``/`` `ifdef `` direktifleri koymak,
tasarımcının modülün gövdesine ya da
örneklendiği yerlere hiç dokunmadan, yalnızca başlık dosyasındaki bir
satırı değiştirerek hedefe uygun mimariyi seçmesini sağlar. Örneği aynı
üreticinin iki mikrodenetleyicisidir: küçük olanında ripple-carry, daha
gelişmiş bir teknolojide üretilen hızlı olanında CLA kullanılır; kod aynı
kalır, bir kez doğrulanır.

Bölüm 53.3'teki CARRY4 açıklaması bu yaklaşımın FPGA tarafındaki
gerekçesine bir örnektir: `+` operatörü FPGA'da hazır CARRY4
bloklarına eşlenebilir. ASIC'te böyle sabit bir taşıma bloğu yoktur,
sentez aracı toplayıcıyı standart hücrelerle kurar; hedefe göre
seçilebilen iki gövde bu durumda yararlı olur.

**İkincisi, canlı hata ayıklama.** Hoca `+` operatörlü gövdeyi
yazarken bir `carry_out` hatası alıyor, Vivado arayüzünde hatayı bulup
`wire` bağlantılarını düzeltiyor ve kod sentezlenebilir hâle gelene
kadar devam ediyor. Kendi ifadesiyle: sektörde de tam olarak böyle
çalışılıyor — yazılıyor, sentezleniyor, hata alınıyor, düzeltiliyor.

Bu, kitabın Bölüm 50.4'teki `register.v` bulgusuyla aynı çizgide:
derleyici hatası utanılacak bir şey değil, akışın normal parçası.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 10. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture05.pdf ders notundan, kodlar aynı deponun verilog/week5 klasöründendir.*
