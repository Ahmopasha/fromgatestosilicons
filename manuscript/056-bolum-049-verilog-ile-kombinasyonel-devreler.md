# Bölüm 49 — Verilog ile Kombinasyonel Devreler

Kitabın ilk yedi bölümünde tek satır kod çalıştırılmadı. Bu bölümle
birlikte deponun `verilog/week3` klasörü devreye giriyor ve buradan
sonra her iddia derlenip çalıştırılıyor.

Hoca dersin girişinde ilk üç haftayı özetleyip artık soyut mimariden
mantık kapıları seviyesine indiklerini söylüyor. Kitap açısından da
geçiş noktası burası.

> **Mantıksal Devre Tasarımı kitabıyla örtüşme.** Yöntem ve Kaynaklar bölümünde
> anlatıldığı gibi bu konu orada ayrıntılı işlenmişti. Burada tanımlar
> kısa tutulup ağırlık **depodaki kodun doğrulanmasına** ve
> **gecikmeye** verilmiştir — ikincisi bu derse özgüdür ve doğrudan
> Bölüm 47'daki saat periyodu çarpanına bağlanır.

## 49.1 Birleşik ve ardışıl devre ayrımı

Slaydın tanımları:

**Combinational (birleşik):** Çıkış sinyalleri yalnızca o anki giriş
sinyallerinin değerine bağlıdır. Devrede durum (state) belirten bir
bellek yoktur. Giriş değişir değişmez çıkışa etki eder.

**Sequential (ardışıl):** Çıkış sinyalleri hem girişlere hem de devrede
durum belirten bellek değerine bağlıdır. Girişin değişimi her zaman
çıkışa etki etmez; devrenin durumuna bağlıdır.

Hocanın sözlü olarak eklediği benzetme, "durum" kavramını sezdirmek
için kurulmuş: kombinasyonel devre, sorduğunuz soruya anında ve her zaman
aynı cevabı veren, hafızasız bir varlığa benzer. Ardışıl devre ise aynı
soruya o anki durumuna göre farklı cevaplar verebilen bir insana
benzer.

Bu ayrım bu bölümün sınırını çiziyor: burada yalnızca birinci tür var.
Saat sinyali, flip-flop ve durum, Bölüm 50'nin konusu.

## 49.2 Bool fonksiyonları: iki yazım, tek devre

Slayt iki fonksiyonla başlıyor:

```
F1 = x + y'z
F2 = x'y'z + x'yz + xy'
```

ve doğruluk tablosunu veriyor. Depodaki iki dosya aynı fonksiyonları
iki farklı üslupla yazıyor.

**Tek ifadeyle** (`week3/bool_func.v`):

```verilog
assign f1_o =   x_i | (!y_i & z_i);
assign f2_o =   (!x_i & !y_i & z_i) |
                (!x_i &  y_i & z_i) |
                ( x_i & !y_i);
```

**Ara sinyallerle, kapı kapı** (`week3/bool_func_wire.v`):

```verilog
wire w1,w2,w3,w4,w5,w6;

assign w1 = !y_i;
assign w2 = w1 & z_i;
assign w3 = !x_i;
assign w4 = w3 & w1 & z_i;
assign w5 = w3 & y_i & z_i;
assign w6 = x_i & w1;

assign f1_o = x_i | w2;
assign f2_o = w4 | w5 | w6;
```

İkinci sürüm, slayttaki kapı şemasının birebir karşılığı: her `wire`
şemadaki bir düğüme, her `assign` bir kapıya denk geliyor. Birincisi
aynı devreyi tek satırda tarif ediyor.

**Doğrulama.** Sekiz girişin tamamı için iki modül çalıştırılıp
karşılaştırıldı:

```
  x y z |  F1 F2   (her iki modül de aynı)
  0 0 0 |   0  0
  0 0 1 |   1  1
  0 1 0 |   0  0
  0 1 1 |   0  1
  1 0 0 |   1  1
  1 0 1 |   1  1
  1 1 0 |   1  0
  1 1 1 |   1  0

  -> bool_func ile bool_func_wire arasında 0 fark (8 girişin tamamı)
```

Çıkan tablo slayttaki doğruluk tablosuyla birebir aynı.

Buradaki ders şu: **Verilog'da bir devreyi tarif etmenin tek doğru
yolu yoktur.** Sentez aracı ikisinden de aynı kapıları çıkarır.
Ara sinyalli sürüm okunabilirlik ve şemayla eşleşme sağlar; tek
ifadeli sürüm daha kısadır. Aynı ikilik, Bölüm 53'te CLA toplayıcıyı
incelerken çok daha büyük ölçekte karşımıza çıkacak.

## 49.3 Multiplexer: üç ayrı yazım biçimi

2x1 çoklayıcının Bool ifadesi slaytta veriliyor:

```
out = sel' · I0 + I1 · sel
```

Depoda bunun **üç ayrı gerçeklenmesi** var ve üçü Verilog'un üç farklı
modelleme üslubunu temsil ediyor.

**1) Kapı düzeyi / dataflow** (`mux_2_1.v`):

```verilog
wire w1,w2;
assign w1    = i0_i & !sel_i;
assign w2    = i1_i &  sel_i;
assign out_o = w1 | w2;

// conditional assignment
// assign out_o = (sel_i == 1'b0) ? i0_i : i1_i;
```

Son iki satır dosyada **yorum satırı olarak** duruyor — slaytta da
öyle. Yani üçlü koşul operatörüyle yazım bir alternatif olarak
gösteriliyor ama etkin değil.

**2) Davranışsal, ayrı `reg` ile** (`mux_2_1_behav.v`):

```verilog
// reg data type must be used for assignments in a behavioral assignment block (always)
reg out;

always@(i0_i or i1_i or sel_i) begin
    if (sel_i == 1'b0) begin
        out = i0_i;
    end
    else begin
        out = i1_i;
    end
end

assign out_o = out;
```

**3) Davranışsal, `output reg` ile** (`mux_2_1_behav_reg.v`):

```verilog
output reg out_o
...
always@(i0_i or i1_i or sel_i) begin
    if (sel_i == 1'b0) out_o = i0_i;
    else               out_o = i1_i;
end
```

İkisi arasındaki fark yalnızca üsluptur. Bir `always` bloğu içinde
atama yapılan sinyalin `reg` tipinde olması gerekir; ikinci sürüm bunun
için ayrı bir `out` sinyali tanımlayıp sonunda `assign` ile çıkışa
bağlıyor, üçüncü sürüm ise doğrudan çıkışı `output reg` ilan ediyor.
Üçüncüsü daha kısa.

> **Yaygın bir kafa karışıklığı.** Verilog'daki `reg` anahtar sözcüğü
> "bu bir yazmaçtır, saat gerektirir" anlamına **gelmez.** Yalnızca
> "bu sinyale bir prosedürel blok içinde atama yapılacak" demektir.
> Yukarıdaki üç modülün üçü de tamamen kombinasyonel devredir; hiçbirinde
> saat yok. Gerçek yazmaç Bölüm 50'nin konusu.

**Doğrulama.** Sekiz girişin tamamında üç gerçeklenme karşılaştırıldı:

```
  sel i1 i0 | kapı  behav  behav_reg
   0   0  0 |  0      0        0
   0   0  1 |  1      1        1
   0   1  0 |  0      0        0
   0   1  1 |  1      1        1
   1   0  0 |  0      0        0
   1   0  1 |  0      0        0
   1   1  0 |  1      1        1
   1   1  1 |  1      1        1

  -> üç 2x1 mux gerçeklenmesi arasında 0 fark
```

Üçü de `sel ? i1 : i0` davranışını veriyor.

## 49.4 4x1 multiplexer ve okunabilirlik tuzağı

`week3/mux_4_1.v` iç içe koşul operatörü kullanıyor:

```verilog
assign out_o =  (sel0_i == 1'b0) ?
                (sel1_i == 1'b0) ? i0_i : i2_i :
                (sel1_i == 1'b0) ? i1_i : i3_i;
```

Koşuldaki ilk kontrol `sel0_i` olduğu için, koda hızlıca bakan biri
`sel0_i`'yi daha anlamlı bit sanabilir. Simülasyon tersini söylüyor:

```
  sel1 sel0 | seçilen
   0    0   |  i0
   0    1   |  i1
   1    0   |  i2
   1    1   |  i3
```

Yani seçim indeksi `{sel1_i, sel0_i}`'dir — **`sel1_i` MSB,
`sel0_i` LSB.** Dıştaki koşulun `sel0_i` olması bunu değiştirmiyor;
belirleyici olan dalların hangi girişe bağlandığı.

Bu, kodun yanlış değil ama yanıltıcı olduğu bir durum. Aynı devreyi
`case ({sel1_i, sel0_i})` ile yazmak niyeti çok daha açık gösterirdi.
Kitap boyunca bu tür yerleri işaretleyeceğiz: sentez sonucu doğru olsa
bile, okuyanın yanlış anlayacağı kod bir hata kaynağıdır.

## 49.5 Half adder ve tam toplayıcı

Slayttaki denklemler:

```
Half Adder:  S    = A ⊕ B
             Cout = A · B

Full Adder:  S    = A ⊕ B ⊕ Cin
             Cout = A·B + A·Cin + B·Cin
```

`week3/half_adder.v` bunu doğrudan yazıyor:

```verilog
assign s_o    = a_i ^ b_i;
assign cout_o = a_i & b_i;
```

Tam toplayıcı ise depoda **iki ayrı biçimde** var, ve aradaki fark bu
bölümün en öğretici kısmı.

**Aritmetik operatörle** (`full_adder.v`):

```verilog
assign {cout_o,s_o} = a_i + b_i + cin_i;
```

Tek satır. Üç biti topluyor ve iki bitlik sonucu `{cout_o, s_o}`
birleşimine yazıyor. Kapı denklemleri hiç yazılmamış; sentez aracına
"topla" denmiş.

**Hiyerarşik olarak, iki yarım toplayıcıyla** (`full_adder_hier.v`):

```verilog
wire ha1_s, ha1_cout, ha2_cout;

half_adder HA1 (.a_i(a_i),   .b_i(b_i),   .s_o(ha1_s), .cout_o(ha1_cout));
half_adder HA2 (.a_i(ha1_s), .b_i(cin_i), .s_o(s_o),   .cout_o(ha2_cout));

assign cout_o = ha2_cout | ha1_cout;
```

Bu, slayttaki şemanın birebir karşılığı: iki yarım toplayıcı kutusu ve
onları birleştiren bir OR kapısı.

Dikkat edilmesi gereken bir nokta var. Hiyerarşik sürümün ürettiği
taşıma ifadesi slayttaki denklemle **aynı görünmüyor**:

```
Slayt:        Cout = A·B + A·Cin + B·Cin
Hiyerarşik:   Cout = (A ⊕ B)·Cin + A·B
```

İkisi cebirsel olarak denktir. `A=B=1` olduğunda ilk ifade 1 verir;
ikincisinde `(A⊕B)=0` ama `A·B=1`, yine 1. `A≠B` olduğunda ilk ifade
`Cin` verir; ikincisinde `(A⊕B)=1` olduğu için yine `Cin`. Simülasyon
bunu da doğruluyor.

**Doğrulama.** Sekiz girişin tamamı:

```
  A B Cin | HA(s,c) | FA(s,c) | FA_hier(s,c)
  0 0  0  |  0,0    |  0,0    |  0,0
  0 0  1  |  0,0    |  1,0    |  1,0
  0 1  0  |  1,0    |  1,0    |  1,0
  0 1  1  |  1,0    |  0,1    |  0,1
  1 0  0  |  1,0    |  1,0    |  1,0
  1 0  1  |  1,0    |  0,1    |  0,1
  1 1  0  |  0,1    |  0,1    |  0,1
  1 1  1  |  0,1    |  1,1    |  1,1

  -> full_adder / full_adder_hier / aritmetik toplam arasında 0 fark
```

Üç yol — aritmetik operatör, hiyerarşik kapı yapısı ve Verilog'un
kendi `+` işlemi — birebir aynı sonucu veriyor.

> **Derleme notu.** `full_adder_hier.v` tek başına derlenmez:
>
> ```
> error: Unknown module type: half_adder
> ```
>
> Icarus otomatik dosya araması yapmaz; alt modülün dosyasını da komut
> satırına eklemek gerekir:
>
> ```bash
> iverilog -g2005 -o fah.out week3/full_adder_hier.v week3/half_adder.v
> ```
>
> Yöntem ve Kaynaklar bölümünde anlatılan tuzağın ilk somut örneği bu.

## 49.6 Gecikme: sıfır zamanın sonu

Buraya kadar her şey "giriş değişince çıkış değişir" varsayımıyla
ilerledi. Slayt bu varsayımı kaldırıyor.

Gerçek donanımda sinyaller elektronların fiziksel hareketiyle taşınır;
bir kapının çıkışının değişmesi ve o değerin bir sonraki kapıya
ulaşması zaman alır. Slayt 25 °C için şu varsayımları koyuyor:

| Öge | Gecikme |
|-----|---------|
| AND ve OR kapıları | 0.3 ns |
| XOR kapısı | 0.5 ns |
| Bağlantı (net) | 0.1 ns |

Bu değerlerle, 49.5'teki hiyerarşik tam toplayıcının girişten çıkışa
bütün yolları hesaplanabilir:

| Yol | Bileşenler | Toplam |
|-----|-----------|--------|
| A/B → XOR1 → XOR2 → S | 0.1+0.5+0.1+0.5+0.1 | **1.3 ns** |
| Cin → XOR2 → S | 0.1+0.5+0.1 | 0.7 ns |
| A/B → XOR1 → AND1 → OR → Cout | 0.1+0.5+0.1+0.3+0.1+0.3+0.1 | **1.5 ns** |
| Cin → AND1 → OR → Cout | 0.1+0.3+0.1+0.3+0.1 | 0.9 ns |
| A/B → AND2 → OR → Cout | 0.1+0.3+0.1+0.3+0.1 | 0.9 ns |

Slaytta iki sayı işaretli: S çıkışı için **1.3 ns**, Cout çıkışı için
**1.5 ns**. İkisi de doğrulandı; tablodaki diğer üç yol bu kitabın
eklemesidir.

**Kritik yol (critical path)**, bu yolların en uzunudur: 1.5 ns. Devrenin
hızını belirleyen budur — en kısa yol değil, en uzun yol. Hocanın sözlü
vurgusu da tam bu noktada.

Sebep basit: devre, *bütün* çıkışları kararlı hâle gelene kadar
sonucun okunmasına izin veremez. En yavaş yol bitmeden okuma yaparsanız
Cout hâlâ eski değerinde olabilir.

### Bunun başarım denklemine bağlanması

Bu tek sayı, Bölüm 47.7'deki denklemin üçüncü çarpanıdır. Yalnız bu
blok bir saat çevrimine sığdırılacaksa:

```
f_max = 1 / 1.5 ns = 666.7 MHz
```

Karşılaştırma için: Bölüm 47.2'de gördüğümüz gibi 4 GHz'de bir çevrim
250 ps sürer. Bu tek bitlik tam toplayıcı 1500 ps sürüyor — yani
4 GHz'lik bir periyoda **altı kat sığmıyor**.

Daha çarpıcısı şu. Bölüm 53'te 32-bitlik ripple-carry toplayıcıyı
inceleyeceğiz; orada taşıma biti 32 tam toplayıcıdan sırayla geçer:

```
32 × 1.5 ns = 48 ns  →  f_max ≈ 20.8 MHz
```

Yirmi megahertz. Bir işlemcinin ALU'su böyle kurulursa saat hızı
buraya kilitlenir. Carry-lookahead toplayıcının neden icat edildiği
sorusunun cevabı bu sayıdır — ve Bölüm 53'te deponun CLA
gerçeklenmesini incelerken buraya geri döneceğiz.

Not: bu hesap yalnızca kombinasyonel yolu kapsıyor. Gerçek bir
tasarımda flip-flop kurulum (setup) ve tutma (hold) süreleri de
eklenir; o bütünlüklü hesap Bölüm 52'nin konusu.

## 49.7 Parametrik ripple-carry adder: `generate for`

Ders 7'nin açılışı, tam toplayıcıdan çok bitli toplayıcıya geçiyor.
Konu kombinasyonel devre olduğu için kitapta buraya, gecikme
tartışmasının hemen ardına yerleştirildi — 49.6'da hesapladığımız
"32 × 1.5 ns" sayısının kaynağı tam olarak bu devre.

Fikir, ilkokulda öğrenilen elde mantığının donanım karşılığı: her
basamağın taşıması bir sonraki basamağın taşıma girişine bağlanır.
`FA0`'ın `cout`'u `FA1`'in `cin`'i olur, ve zincir böyle sürer.
"Ripple" (dalga) adı buradan geliyor.

`week4/ripple_carry_adder.v` bunu **parametrik** olarak kuruyor:

```verilog
module ripple_carry_adder
#(parameter N = 4)
(
input  [N-1:0] a_i,
input  [N-1:0] b_i,
input          cin_i,
output [N-1:0] s_o,
output         cout_o
);

wire [N:0] carry;

genvar i;
generate
for (i=0; i<N; i=i+1) begin
    full_adder full_adder_inst
    (
        .a_i    (a_i[i]),
        .b_i    (b_i[i]),
        .cin_i  (carry[i]),
        .s_o    (s_o[i]),
        .cout_o (carry[i+1])
    );
end
endgenerate

assign carry[0] = cin_i;
assign cout_o   = carry[N];

endmodule
```

Zincirin kurulduğu yer `carry` sinyalidir: `N` bitlik bir toplayıcı
için `N+1` taşıma düğümü gerekir. `carry[0]` dışarıdan gelen `cin_i`,
`carry[N]` dışarı çıkan `cout_o`, aradakiler ise komşu tam
toplayıcıların bağlantı noktaları.

### `generate for`, yazılımdaki `for` değildir

Hocanın bu derste en sert vurguladığı nokta bu, ve slaytta yazmıyor.

C veya Python'da `for` döngüsü **"bir işi sırayla N kere yap"**
demektir; tek bir donanım vardır, zaman içinde tekrar tekrar
kullanılır. Verilog'daki `generate for` ise **"bu donanım bloğundan
fiziksel olarak yan yana N tane kopyala ve silikona diz"** demektir.
Ortada döngü yoktur; sentez sonrası devrede `N` adet ayrı tam
toplayıcı bulunur ve hepsi aynı anda çalışır.

Bunun kanıtı slaytta duruyor: `N=4` için Vivado'nun ürettiği şemada
dört ayrı `full_adder` kutusu görünüyor ve isimleri
`genblk1[0].full_adder_inst` … `genblk1[3].full_adder_inst`. Yani
döngü indeksi, çalışma zamanı değişkeni değil, **örnek adının bir
parçası**.

`genvar` anahtar sözcüğü de bunu vurgular: sıradan bir `integer`
değil, yalnızca üretim (elaboration) sırasında var olan, sentez sonrası
ortadan kaybolan bir sayaçtır.

### Parametrik tasarım

Hocanın ikinci sözlü vurgusu: donanım modülü yazarken genişliği
`4` veya `8` diye sabitlemek (hardcoded) yerine `parameter`
kullanmak profesyonel bir zorunluluktur. Böylece aynı dosya, kod
değiştirilmeden farklı projelerde yeniden kullanılabilir.

Deponun kendisi bunun kanıtını taşıyor. `ripple_carry_adder.v` iki
klasörde birden var ve aralarındaki **tek fark varsayılan
parametredir**:

```
week4/ripple_carry_adder.v :  #(parameter N = 4)
week5/ripple_carry_adder.v :  #(parameter N = 32)
```

Geri kalan yirmi küsur satır birebir aynı. 4. haftada 4 bitlik örnek
için, 5. haftada 32 bitlik toplayıcıyla karşılaştırma için
kullanılıyor. Zaten varsayılanı değiştirmeye de gerek yoktu; örnekleme
sırasında `#(.N(32))` demek yeterli.

**Doğrulama.** Modül iki genişlikte de sınandı:

```
  4-bit RCA : 512 kombinasyonun tamamı tarandı  -> 0 hata
  32-bit RCA: 20000 rastgele vektör             -> 0 hata

  örnek: 4'b1001 + 4'b0111 = {cout=1, s=0000} = 16
```

Dört bit için `a`, `b` ve `cin`'in bütün 512 kombinasyonu tarandı;
32 bit için rastgele vektörler kullanıldı. İkisinde de sonuç
Verilog'un kendi `+` işlemiyle birebir uyuşuyor.

> **Derleme notu.** Bu modül de tek başına derlenmez; `full_adder`
> **başka bir klasörde**:
>
> ```bash
> iverilog -g2005 -o rca.out week4/ripple_carry_adder.v week3/full_adder.v
> ```
>
> Yöntem ve Kaynaklar bölümü'deki tabloda bu dosyanın notu buradan geliyor.

Son örnekteki sonuç da bir hatırlatma: `9 + 7 = 16`, ama dört bitlik
toplam `0000` çıkıyor ve gerçek cevap ancak `cout` ile birlikte
okununca ortaya geliyor. Bölüm 44.3'teki taşma tartışmasının donanım
tarafındaki karşılığı bu.

## 49.8 Videoya özgü: SystemVerilog notu

Hoca donanım tanımlama dillerinin tarihini anlatırken VHDL ve
Verilog'un ardından 2005'te **SystemVerilog**'un çıktığını söylüyor.
Sözlü olarak eklediği kariyer notu şu: uluslararası çip tasarım
ekosisteminde, özellikle **doğrulama (verification)** süreçlerinde
SystemVerilog fiilen endüstri standardı hâline gelmiş durumda ve
Verilog bilen birinin bunu kısa sürede öğrenebileceğini söylüyor.

Bu kitaptaki kodun tamamı Verilog-2005'tir ve SystemVerilog'a ihtiyaç
duymaz (bkz. Yöntem ve Kaynaklar bölümü).

---

**Bölüm 49 kaynak notu**

- **49.1** — `lecture03.pdf` s.28. Tanımlar slayttadır; "hafızasız
  robot / ruh hâline göre cevap veren insan" benzetmesi **hocanın
  sözlü anlatımından**.
- **49.2** — s.31-32. Fonksiyonlar, doğruluk tablosu ve iki Verilog
  sürümü slayttadır (s.32 görsel olarak okundu). Kod, deponun
  `week3/bool_func.v` ve `bool_func_wire.v` dosyalarıyla birebir
  aynıdır. Sekiz girişlik tam tarama ve iki sürümün denkliği bu
  ortamda Icarus Verilog ile çalıştırılarak doğrulandı.
- **49.3** — s.33-36. Üç gerçeklenme de slayttadır ve depoyla
  aynıdır. Üçünün sekiz giriş üzerinde denk olduğu doğrulandı.
  `reg`'in yazmaç anlamına gelmediğine dair uyarı bu kitabın
  eklemesidir.
- **49.4** — s.37-38 ve `week3/mux_4_1.v`. `{sel1_i, sel0_i}` indeks
  sırası simülasyonla belirlendi; okunabilirlik uyarısı bu kitaba
  aittir.
- **49.5** — s.39-42. Denklemler ve her iki Verilog sürümü slayttadır
  (s.42 görsel olarak okundu), depoyla birebir aynıdır. Sekiz
  girişlik tam tarama yapıldı. İki farklı `Cout` ifadesinin cebirsel
  denkliğine dair açıklama bu kitabın eklemesidir. Derleme tuzağı bu
  ortamda gözlendi.
- **49.6** — s.43. Gecikme varsayımları (0.3 / 0.5 / 0.1 ns) ve iki
  sonuç (1.3 ns, 1.5 ns) slayttadır; beş yolun tamamı bu kitapta
  hesaplandı. `f_max`, 4 GHz karşılaştırması ve 32-bit ripple-carry
  çıkarımı bu kitabın eklemesidir — slayt bu adımları atmıyor.
  "Kritik yol, en uzun yoldur" vurgusu **hocanın sözlü anlatımından**.
- **49.7** — `lecture04.pdf` s.2-3 (Ders 7). Verilog kodu ve 2/4 bitlik
  blok şemaları s.2'de, Vivado'nun ürettiği `genblk1[i]` şeması
  s.3'te; ikisi de görsel olarak okundu. Kod deponun
  `week4/ripple_carry_adder.v` dosyasıyla birebir aynıdır. İki
  klasördeki sürümün yalnızca varsayılan parametrede farklılaştığı
  bu kitapta `diff` ile saptandı. 512 kombinasyonluk tam tarama ve
  32-bit rastgele tarama bu ortamda çalıştırıldı. `generate for` ile
  yazılım döngüsü arasındaki fark ve parametrik tasarım zorunluluğu
  **hocanın sözlü anlatımından**; slaytta kod var, gerekçe yok.
- **49.8** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** `week3` klasöründeki dokuz dosyanın tamamı ve
  `week4/ripple_carry_adder.v` derlendi ve çalıştırıldı; hepsi ✔.
