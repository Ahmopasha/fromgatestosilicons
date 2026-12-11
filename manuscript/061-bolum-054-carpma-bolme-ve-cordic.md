# Bölüm 54 — Çarpma, Bölme ve CORDIC

Toplama ve çıkarma bir XOR kapısı farkıyla aynı devreye sığıyordu.
Çarpma öyle değil: hem çok daha pahalı, hem de RV32I'nın temel buyruk
kümesinde **hiç yok**. Bu bölüm, o maliyetin nereden geldiğini ve
FPGA'ların bu işi nasıl kolaylaştırdığını gösteriyor.

## 54.1 Çarpmanın boyutu ve RISC-V'teki karşılığı

Slaydın açılış tespiti temel bir kısıt: **32-bit × 32-bit = 64-bit.**
Sonuç, çarpanların iki katı genişliktedir.

Ama RISC-V'te yazmaçlar 32 bit. Bu yüzden `M` uzantısı çarpmayı tek
bir buyruğa sığdırmak yerine dört ayrı buyruğa bölüyor:

| Buyruk | Ne yazar | Operandlar |
|--------|----------|-----------|
| `mul` | Sonucun **alt** 32 biti | — |
| `mulh` | Sonucun **üst** 32 biti | ikisi de işaretli |
| `mulhu` | Sonucun üst 32 biti | ikisi de işaretsiz |
| `mulhsu` | Sonucun üst 32 biti | biri işaretli, biri işaretsiz |

Tam 64 bitlik sonuca ihtiyacı olan bir program, aynı çarpmayı iki kez
yapar: bir kez `mul`, bir kez `mulh`. Bu, Bölüm 47.7'deki başarım
denkleminin ilk çarpanının — buyruk sayısının — ISA tasarımıyla nasıl
şekillendiğinin somut bir örneği.

## 54.2 İşaretsiz çarpma: kaydır ve topla

Slayt algoritmayı ilkokul çarpmasıyla anlatıyor. Dört bit × dört bit:

```
        1 1 1 0     (14)
    ×   1 0 1 0     (10)
    ─────────────
        0 0 0 0
      1 1 1 0
    0 0 0 0
+ 1 1 1 0
  ─────────────────
  1 0 0 0 1 1 0 0   (140)
```

Her kısmi çarpım (partial product), çarpanın bir bitiyle çarpılanın
AND'lenmesi ve sonucun o bitin konumu kadar sola kaydırılmasıdır.
Sonra hepsi toplanır.

Slaydın genişlik hesabı: dört bitlik iki işaretsiz sayı 0–15
aralığındadır, en büyük çarpım 15 × 15 = **225**'tir ve
`ceil(log₂(225)) = 8` bit gerekir. Doğrulandı. Genel kural: N bit ×
N bit için 2N bit.

`week5/multu.v`'nin `USE_DSP` tanımsız olduğundaki gövdesi tam olarak
bu algoritmayı yazıyor:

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
çarpma" kuralının doğrudan kullanımı.

### Bu `for`, Bölüm 49.7'deki `generate for` değil

Önemli bir ayrım. Bölüm 49.7'de `generate for`'un yazılım döngüsü
olmadığını, "bu bloktan N tane kopyala" demek olduğunu vurgulamıştık.
Buradaki `for` ise **`generate` içinde değil, `always@*` bloğunun
içinde** — yani sıradan bir prosedürel döngü.

Farkı şu: prosedürel döngüde `temp = temp + pp` satırı **blocking**
atamayla yazılmış ve döngü, tek bir zaman adımı içinde sırayla
işleniyor. Yani `temp`'in her turdaki değeri bir öncekine bağlı.
Sentez aracı bunu N adet toplayıcının **kaskad** bağlanmış hâline
dönüştürür — paralel değil, ardışık bir toplayıcı zinciri.

İki döngü türünü ayırt etmenin pratik kuralı:

| | `generate for` | `always` içindeki `for` |
|---|---|---|
| Nerede | `generate ... endgenerate` | prosedürel blok içinde |
| Sayaç tipi | `genvar` | `integer` |
| Ne üretir | N ayrı modül/atama örneği | tek bir blok içinde açılmış mantık |
| Örnek | Bölüm 49.7, ripple-carry | bu bölüm, `multu` |

İkisi de sentezlenebilir ve ikisi de donanıma dönüşür; ama kod
okurken hangisine baktığınızı bilmek gerekir.

**Doğrulama.** Kaydır-topla gövdesi ve `*` operatörü gövdesi ayrı ayrı
derlenip karşılaştırıldı:

```
  multu (kaydır-topla): 10 x 4 = 40,  1556 x 20489 = 31880884
                        max x max = 18446744065119617025  ✔
                        -> 0 mismatch over 5000 random vectors

  multu (DSP / '*'):    aynı sonuçlar, 0 mismatch
```

Slayttaki dört bitlik el örneği de modülle yeniden üretildi:

```
  14 x 10 = 140   (ikilik: 10001100)
```

Slayttaki uzun çarpma tablosunun sonucuyla birebir aynı.

## 54.3 DSP blokları: 1069 LUT'tan 47 LUT'a

Bölüm 53.3'te toplayıcılar için yaptığı deneyi, hoca çarpıcılar için
de yapıyor — ve buradaki fark çok daha çarpıcı.

`multu` iki kez sentezlenmiş: bir kez kaydır-topla gövdesiyle (saf
LUT mantığı), bir kez `*` operatörüyle. İkincisinde Vivado, FPGA'nın
içindeki hazır **DSP** bloklarını kullanıyor.

| Ölçüt | Kaydır-topla (LUT) | `*` operatörü (DSP) | Oran |
|-------|-------------------|---------------------|------|
| Slice LUT | **1069** | **47** | 0.04× |
| Slice | 290 | 12 | 0.04× |
| Net | 2287 | 539 | 0.24× |
| Leaf Cell | 1650 | 195 | 0.12× |
| **DSP** | 0 | **4** | — |
| Mantık katmanı | 19 | 17 | 0.89× |
| Kritik yol | 25.161 ns | 21.154 ns | 0.84× |

**LUT kullanımı 22.7 kat azalıyor** — 1069'dan 47'ye — ve devre üstelik
%19 daha hızlı oluyor (39.7 MHz → 47.3 MHz). Bedeli, dört adet DSP
bloğu.

Bu tablo Bölüm 53.3'tekinden farklı bir ders veriyor. Orada gerçek bir
takas vardı: hız istiyorsan alan ver. Burada takas neredeyse yok —
DSP kullanmak hem küçültüyor hem hızlandırıyor. Tek "maliyet", sınırlı
sayıdaki DSP bloğundan dördünü harcamak (bu cihazda 240 tane var).

Sebebi Bölüm 53.3'teki CARRY4 açıklamasıyla aynı: modern FPGA'lar saf
mantık dizisi değildir; içlerinde çarpma, toplama ve biriktirme için
tasarlanmış sabit fonksiyonlu **sert bloklar (hard blocks)** vardır.
Sentez aracına `*` yazarak niyetinizi söylediğinizde bu blokları
kullanır; elle kapı kapı yazarsanız kullanamaz.

Deponun bu tercihi `defines.vh`'de yapılmış:

```verilog
`define USE_DSP
```

Yani depo, varsayılan olarak DSP sürümünü seçiyor.

> Bu tablodaki değerler de **slayttan alınmıştır ve bu ortamda
> doğrulanamamıştır** (Vivado yok). Icarus ile yapılan doğrulama iki
> gövdenin *işlevsel* olarak denk olduğunu gösterir; kaynak kullanımı
> ve zamanlama farkı yalnızca sentezle ölçülebilir.

## 54.4 İşaretli çarpma

`week5/mults.v` işaretsiz sürümün aksine tek satır:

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

Fark, `signed` anahtar sözcüğünde. Verilog'da bir sinyal `signed`
ilan edilirse, aritmetik işlemler ikiye tümleyen kurallarına göre
yapılır ve genişletmeler **işaret genişletmesi (sign extension)**
olur. `signed` olmasaydı aynı bitler işaretsiz sayı gibi yorumlanır
ve negatif operandlarda sonuç tamamen değişirdi.

Slayttaki `tb_mults` testbench'i sekiz vektör deniyor. Aynı vektörler
bu ortamda yeniden çalıştırıldı:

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

Slayttaki Vivado dalga formundaki değerlerle birebir aynı. (Dalga
formunda yedi bölme görünüyor, sekiz değil; çünkü ardışık iki `−40`
tek bir segment olarak birleşiyor.)

Dört işaret kombinasyonunun dördü de doğru: `(−)×(+)` ve `(+)×(−)`
negatif, `(−)×(−)` pozitif.

## 54.5 Bölme, karekök ve CORDIC — isim düzeyinde

Slaytlar bu üç konuyu tanıtıyor ama gerçeklemiyor; algoritma adları
veriliyor ve geçiliyor. Depoda da bunlara ait kod yok.

**Farklı çarpıcı algoritmaları:** Wallace Tree Multiplier, Dadda
Multiplier, Booth's Multiplication Algorithm.

**Bölme (Division):** Goldschmidt, Newton-Raphson, restoring ve
non-restoring bölme.

**Karekök (Square Root):** aynı üç aile — Goldschmidt,
Newton-Raphson, restoring/non-restoring.

**CORDIC (Coordinate Rotation Digital Computer):** tek bir kaydır-topla
çekirdeğiyle çok sayıda işlevi hesaplayabilen algoritma ailesi:

- Trigonometrik fonksiyonlar (sinüs, kosinüs, tanjant…)
- Hiperbolik fonksiyonlar (sinh, cosh, tanh…)
- Karekök
- Üstel fonksiyonlar
- Logaritma

CORDIC'in donanım açısından çekiciliği, hiç çarpıcı kullanmamasıdır:
yalnızca kaydırma, toplama ve önceden hesaplanmış bir açı tablosuyla
çalışır. Bölüm 54.3'teki DSP tablosuna bakıldığında bunun neden
önemli olduğu görülür — çarpıcı pahalıdır, kaydır-topla ucuzdur.

Hoca dersi bu noktada "CORDIC, çarpma ve bölme dahil bütün aritmetik
işlemlerden bahsetmiş olduk, aritmetik kısmını kapattık" diyerek
bitiriyor.

## 54.6 Videoya özgü: canlı Vivado oturumu

Bu ders, serideki ilk **canlı kodlama** dersi. Önceki dokuz ders
tamamen slayt üzerindeyken, burada hoca Vivado'yu açıp `add_sub`
modülünü sıfırdan yeniden yazıyor: önce `defines.vh` başlık dosyasını
oluşturuyor, sonra `` `include ``, `` `ifdef ``, `` `elsif `` ve
`` `else `` bloklarını satır satır kuruyor.

İki şey slaytlarda yok ve kaydetmeye değer.

**Birincisi, derleyici direktiflerinin sektördeki değeri.** Hocanın
vurgusu: aynı kodun içine `` `define ``/`` `ifdef `` makroları koymak,
ASIC ve FPGA projelerinde tasarımcının modülün gövdesine ya da
örneklendiği yerlere hiç dokunmadan, yalnızca başlık dosyasındaki bir
satırı değiştirerek hedef teknolojiye uygun mimariyi seçmesini sağlar
— 130 nm ASIC için bir gövde, Xilinx FPGA için başka bir gövde.

Bölüm 53.3'teki CARRY4 bulgusu bu tezin kanıtı: `+` operatörü FPGA'da
en hızlısıydı, çünkü CARRY4 bloklarına eşleniyordu. ASIC'te böyle bir
blok olmadığı için aynı sıralama geçerli olmayabilir. Aynı modülün
iki gövdesi olması bu yüzden gereklidir.

**İkincisi, canlı hata ayıklama.** Hoca `+` operatörlü gövdeyi
yazarken bir `carry_out` hatası alıyor, Vivado arayüzünde hatayı bulup
`wire` bağlantılarını düzeltiyor ve kod sentezlenebilir hâle gelene
kadar devam ediyor. Kendi ifadesiyle: sektörde de tam olarak böyle
çalışılıyor — yazılıyor, sentezleniyor, hata alınıyor, düzeltiliyor.

Bu, kitabın Bölüm 50.4'teki `register.v` bulgusuyla aynı çizgide:
derleyici hatası utanılacak bir şey değil, akışın normal parçası.

---

**Bölüm 54 kaynak notu**

- **54.1** — `lecture05.pdf` s.17. 32×32=64 bit tespiti ve
  `mul`/`mulh`/`mulhu`/`mulhsu` ayrımı slayttadır.
- **54.2** — s.18 (görsel olarak okundu). Dört bitlik el örneği,
  genişlik hesabı (`ceil(log2(225)) = 8`) ve Verilog kodu slayttadır;
  kod deponun `week5/multu.v` dosyasının `USE_DSP` tanımsız
  gövdesiyle birebir aynıdır. 5000 vektörlük tarama, `max × max`
  sınaması ve slayttaki `14 × 10` örneğinin yeniden üretimi bu
  ortamda yapıldı. `generate for` ile prosedürel `for` arasındaki
  karşılaştırma tablosu bu kitabın eklemesidir.
- **54.3** — s.19 ve s.21 (Vivado ekran görüntüleri, görsel olarak
  okundu). Bütün kaynak ve zamanlama değerleri slayttan okunmuştur,
  **bu ortamda doğrulanamamıştır**. Oranlar ve frekans karşılıkları
  bu kitapta hesaplanmıştır. Sert blok (hard block) açıklaması
  Bölüm 53.3'teki CARRY4 anlatımının devamıdır.
- **54.4** — s.22 (görsel olarak okundu). Kod ve testbench slayttadır,
  depodaki `mults.v` ile aynıdır. Sekiz vektörün tamamı bu ortamda
  yeniden çalıştırılıp slayttaki dalga formuyla karşılaştırıldı.
- **54.5** — s.23-27. Bütün algoritma adları slayttan alınmıştır;
  hiçbiri derste gerçeklenmiyor ve depoda kodu yok. CORDIC'in çarpıcı
  kullanmamasına dair yorum bu kitabın eklemesidir.
- **54.6** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kapsam notu.** Ders 10'un video özeti, başlığında "Multipliers"
  geçmesine rağmen ağırlığı Vivado sentez karşılaştırmasına vermiş ve
  çarpıcı bölümünü ayrıntılandırmamıştır. Bu bölümün 13.1-13.5
  kısımları büyük ölçüde **slaytlardan ve depodaki koddan**
  kurulmuştur; hocanın bu slaytlar üzerindeki sözlü anlatımı kitaba
  yansımamış olabilir.
- **Kod durumu:** `week5/multu.v` (her iki gövde) ve `mults.v`
  derlendi ve çalıştırıldı ✔. Bölme, karekök ve CORDIC için depoda kod
  yok (—).
