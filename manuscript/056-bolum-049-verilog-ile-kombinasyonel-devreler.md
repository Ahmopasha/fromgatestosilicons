# Bölüm 49 — Verilog ile Kombinasyonel Devreler

Kısım III'ün ilk yedi bölümünde (Bölüm 42–48) kod örneği yer almadı; bu
bölümle birlikte deponun `verilog/week3` klasörü devreye giriyor. Bu
bölümden itibaren örnekler depodaki kodla birlikte incelenir. Dosya
yolları deponun `verilog/` klasörüne göre verilir; komutlar da bu
klasörden çalıştırılır.

Hoca dersin girişinde ilk üç haftayı özetleyip artık soyut mimariden
mantık kapıları seviyesine indiklerini söylüyor. Kitap açısından da
geçiş noktası burası.

> **Kısım I ile örtüşme.** Kombinasyonel devreler Kısım I'de ayrıntılı
> işlenmişti (bkz. Yöntem ve Kaynaklar bölümü). Burada tanımlar
> kısa tutulup ağırlık **depodaki kodun incelenmesine** ve
> **gecikmeye** verilmiştir — ikincisi bu derse özgüdür ve doğrudan
> Bölüm 47'deki saat periyodu çarpanına bağlanır.

## 49.1 Kombinasyonel ve ardışıl devre ayrımı

Slayttaki tanımlar, netleştirilmiş hâliyle:

**Kombinasyonel (combinational):** Çıkış sinyalleri yalnızca o anki giriş
sinyallerinin değerine bağlıdır. Devrede durum (state) belirten bir
bellek yoktur. Çıkış, girişlerin o anki değerine göre (49.6'ya kadar
ihmal edilen kapı gecikmesi kadar sonra) belirlenir; geçmiş değerlerin
etkisi yoktur.

**Ardışıl (sequential):** Çıkış, devrenin durumunu tutan bellek değerine
ve genel olarak o anki girişlere bağlıdır; aynı giriş, devrenin durumuna
göre farklı çıkış verebilir.

Hocanın sözlü olarak eklediği benzetme, "durum" kavramını sezdirmek
için kurulmuş: kombinasyonel devre, sorulan soruya anında ve her zaman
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
aynı devreyi her çıkış için tek bir ifadeyle tarif ediyor.

**Simülasyon çıktısı.** Sekiz giriş bileşiminin tamamı için:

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
```

Tablo slayttaki doğruluk tablosuyla birebir aynı.

Buradaki ders şu: **Verilog'da bir devreyi tarif etmenin tek doğru
yolu yoktur.** İki yazım işlevsel olarak denktir; sentez aracı ikisinden
de işlevsel olarak eşdeğer donanım üretir (FPGA'da LUT, ASIC'te standart
hücre) ve bu kadar küçük bir devrede sonucun aynı ya da çok benzer olması
beklenir. Ara sinyalli sürüm okunabilirlik ve şemayla eşleşme sağlar; tek
ifadeli sürüm daha kısadır. Aynı ikilik, Bölüm 53'te CLA toplayıcı
incelenirken çok daha büyük ölçekte yeniden görülecek.

## 49.3 Multiplexer: üç ayrı yazım biçimi

2x1 çoklayıcının Bool ifadesi slaytta veriliyor:

```
out = sel' · I0 + I1 · sel
```

Depoda bunun **üç ayrı gerçeklenmesi** var: biri veri akışı (dataflow),
ikisi davranışsal (behavioral) üslupta.

**1) Dataflow (`assign` ile)** (`week3/mux_2_1.v`):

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

**2) Davranışsal, ayrı `reg` ile** (`week3/mux_2_1_behav.v`):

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

**3) Davranışsal, `output reg` ile** (`week3/mux_2_1_behav_reg.v`):

```verilog
output reg out_o
...
always@(i0_i or i1_i or sel_i) begin
    if (sel_i == 1'b0) out_o = i0_i;
    else               out_o = i1_i;
end
```

İkisi arasındaki fark yalnızca üsluptur. Bir `always` bloğu içinde
atama yapılan sinyal `wire` gibi bir net olamaz; değişken tipinde
olmalıdır ve burada olduğu gibi çoğunlukla `reg` olarak bildirilir.
İkinci sürüm bunun için ayrı bir `out` sinyali tanımlayıp sonunda `assign` ile çıkışa
bağlıyor, üçüncü sürüm ise doğrudan çıkışı `output reg` ilan ediyor.
Üçüncüsü daha kısa.

> **Yaygın bir kafa karışıklığı.** Verilog'daki `reg` anahtar sözcüğü
> "bu bir yazmaçtır, saat gerektirir" anlamına **gelmez.** Yalnızca
> "bu sinyale bir prosedürel blok içinde atama yapılacak" demektir.
> Yukarıdaki üç modülün üçü de tamamen kombinasyonel devredir; hiçbirinde
> saat yok. Gerçek yazmaç Bölüm 50'nin konusu.

**Simülasyon çıktısı.** Sekiz giriş bileşiminin tamamında üç
gerçeklenme:

```
  sel i1 i0 | dataflow  behav  behav_reg
   0   0  0 |    0        0        0
   0   0  1 |    1        1        1
   0   1  0 |    0        0        0
   0   1  1 |    1        1        1
   1   0  0 |    0        0        0
   1   0  1 |    0        0        0
   1   1  0 |    1        1        1
   1   1  1 |    1        1        1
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
`sel0_i`'yi daha anlamlı bit sanabilir. Kod dal dal izlendiğinde tersi
görülür:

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
Bu tür yerler kitap boyunca işaretlenir: sentez sonucu doğru olsa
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

**Aritmetik operatörle** (`week3/full_adder.v`):

```verilog
assign {cout_o,s_o} = a_i + b_i + cin_i;
```

Tek satır. Üç biti topluyor ve iki bitlik sonucu `{cout_o, s_o}`
birleşimine yazıyor. Kapı denklemleri hiç yazılmamış; sentez aracına
"topla" denmiş.

**Hiyerarşik olarak, iki yarım toplayıcıyla** (`week3/full_adder_hier.v`):

```verilog
wire ha1_s, ha1_cout, ha2_cout;

half_adder HA1 (.a_i(a_i),   .b_i(b_i),   .s_o(ha1_s), .cout_o(ha1_cout));
half_adder HA2 (.a_i(ha1_s), .b_i(cin_i), .s_o(s_o),   .cout_o(ha2_cout));

assign cout_o = ha2_cout | ha1_cout;
```

Bu, slayttaki şemanın birebir karşılığı: iki yarım toplayıcı kutusu ve
onları birleştiren bir OR kapısı.

Dikkat edilmesi gereken bir nokta var. Hiyerarşik sürümün ürettiği
taşıma (carry) ifadesi slayttaki denklemle **aynı görünmüyor**:

```
Slayt:        Cout = A·B + A·Cin + B·Cin
Hiyerarşik:   Cout = (A ⊕ B)·Cin + A·B
```

İkisi cebirsel olarak denktir. `A=B=1` olduğunda ilk ifade 1 verir;
ikincisinde `(A⊕B)=0` ama `A·B=1`, yine 1. `A≠B` olduğunda ilk ifade
`Cin` verir; ikincisinde `(A⊕B)=1` olduğu için yine `Cin`. `A=B=0`
olduğunda iki ifade de 0 verir. Bu üç durum bütün giriş bileşimlerini
kapsar.

**Simülasyon çıktısı.** Sekiz giriş bileşiminin tamamı için:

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
```

İki gerçeklenme — `+` operatörüyle yazılan `full_adder` ve iki yarım
toplayıcıdan kurulan `full_adder_hier` — sekiz giriş bileşiminin
tamamında aynı sonucu verir; bu sonuç slayttaki denklemlerle de uyuşur.

> **Derleme notu.** `week3/full_adder_hier.v` tek başına derlenmez; bu
> durumda Icarus Verilog 12.0'ın verdiği hata:
>
> ```
> full_adder_hier.v:12: error: Unknown module type: half_adder
> ```
>
> Icarus varsayılan olarak alt modül dosyalarını aramaz; dosya komut
> satırına eklenmeli ya da `-y` seçeneğiyle klasör gösterilmelidir:
>
> ```bash
> iverilog -g2005 -o fah.out week3/full_adder_hier.v week3/half_adder.v
> ```
>
> Alt modül dosyasının derleme komutuna ayrıca eklenmesi gerekliliği,
> Yöntem ve Kaynaklar bölümünde anlatılan tuzağın ilk somut örneğidir.

## 49.6 Gecikme: sıfır zamanın sonu

Buraya kadar her şey "giriş değişince çıkış değişir" varsayımıyla
ilerledi. Slayt bu varsayımı kaldırıyor.

Gerçek donanımda bir düğümün gerilimi anında değişmez; transistörlerin
anahtarlaması ve kapı ile hat sığalarının dolup boşalması zaman alır. Bu
yüzden bir kapının çıkışının değişmesi ve yeni değerin sonraki kapıya
ulaşması gecikmelidir. Slayt 25 °C için şu varsayımları koyuyor:

| Öge | Gecikme |
|-----|---------|
| AND ve OR kapıları | 0,3 ns |
| XOR kapısı | 0,5 ns |
| Bağlantı (net) | 0,1 ns |

Bu değerlerle, 49.5'teki hiyerarşik tam toplayıcının girişten çıkışa
bütün yolları hesaplanabilir. Tablodaki adlar slayttaki şemayı izler:
XOR1 ve AND2, A ile B'yi alan `HA1`'in kapılarıdır; XOR2 ve AND1,
`HA1`'in toplamı ile Cin'i alan `HA2`'nin kapılarıdır; OR, iki taşıma
çıkışını birleştiren kapıdır.

| Yol | Bileşenler | Toplam |
|-----|-----------|--------|
| A/B → XOR1 → XOR2 → S | 0,1+0,5+0,1+0,5+0,1 | **1,3 ns** |
| Cin → XOR2 → S | 0,1+0,5+0,1 | 0,7 ns |
| A/B → XOR1 → AND1 → OR → Cout | 0,1+0,5+0,1+0,3+0,1+0,3+0,1 | **1,5 ns** |
| Cin → AND1 → OR → Cout | 0,1+0,3+0,1+0,3+0,1 | 0,9 ns |
| A/B → AND2 → OR → Cout | 0,1+0,3+0,1+0,3+0,1 | 0,9 ns |

Slaytta iki sayı işaretli: S çıkışı için **1,3 ns**, Cout çıkışı için
**1,5 ns**. İkisi de tablodaki toplamlarla tutarlıdır; diğer üç yol bu
kitabın eklemesidir.

**Kritik yol (critical path)**, bu yolların en uzunudur: 1,5 ns. Devrenin
hızını belirleyen budur — en kısa yol değil, en uzun yol. Hocanın sözlü
vurgusu da tam bu noktada.

Sebep basit: saat periyodu, *bütün* çıkışlar kararlı hâle gelecek kadar
uzun seçilmelidir. En yavaş yol tamamlanmadan örnekleme yapılırsa Cout
hâlâ eski ya da geçici bir değerde olabilir.

### Bunun başarım denklemine bağlanması

Bu kritik yol, Bölüm 47.7'deki denklemin üçüncü çarpanı olan saat
periyoduna alt sınır koyar. Yalnız bu blok bir saat çevrimine
sığdırılacaksa:

```
f_max = 1 / 1,5 ns = 666,7 MHz
```

Karşılaştırma için: Bölüm 47.2'de gösterildiği gibi 4 GHz'de bir çevrim
250 ps sürer. Slaytın varsayımsal gecikmeleriyle bu tek bitlik tam
toplayıcı 1.500 ps sürer; bu, 4 GHz'lik bir periyodun altı katıdır. Bu
değerler öğretim amaçlı varsayımlardır; gerçek kapı gecikmeleri üretim
teknolojisine bağlıdır ve güncel teknolojilerde çok daha küçüktür.

Daha çarpıcısı şu. 49.7'de kurulan ripple-carry toplayıcının 32 bitlik
sürümünde taşıma biti 32 tam toplayıcıdan sırayla geçer; bu sürüm Bölüm
53'te yeniden ele alınır. Her basamağın 49.5'teki hiyerarşik kapı
yapısıyla kurulduğu varsayılırsa ilk basamakta A/B → Cout yolu 1,5 ns sürer. Kalan 31 basamakta taşıma
yalnızca AND1 → OR üzerinden ilerler ve basamaklar arası bağlantı tek net
sayıldığında basamak başına 0,3+0,1+0,3+0,1 = 0,8 ns ekler. İlk basamak
farklıdır, çünkü sonraki basamaklarda XOR1 çıkışı taşıma gelmeden
hazırdır:

```
Kritik yol:      1,5 + 31 × 0,8 = 26,3 ns  →  f_max ≈ 38 MHz
Kaba üst sınır:  32 × 1,5 ns = 48 ns
```

48 ns, her basamağa en kötü yol olan 1,5 ns'nin yazılmasıyla elde edilen
kaba bir üst sınırdır; gerçek kritik yol daha kısadır, çünkü ilk
basamaktan sonra taşıma yalnızca 0,8 ns'lik Cin → Cout yolundan geçer.

> **Simülasyonla denetim.** Kitap için, her kapısı ve bağlantısı
> yukarıdaki gecikmeleri taşıyan bir model kuruldu. Tek tam toplayıcıda
> S en geç 1,3 ns'de, Cout en geç 1,5 ns'de değişti; 32 bitlik zincirde
> taşımayı baştan sona taşıyan geçişte son çıkış 26,3 ns'de oturdu.
> Buna karşılık rastgele seçilen 20.000 geçişte görülen en geç değişim
> 13,5 ns'de kaldı: rastgele girişler en kötü yolu denemedi. Kritik yolun
> simülasyonla değil, bütün yolları tek tek sayan statik zamanlama
> analiziyle aranmasının nedeni budur (Bölüm 52).

Yaklaşık otuz sekiz megahertz. Bir işlemcinin ALU'su böyle kurulursa bu
varsayımlarla saat hızı bu düzeyde sınırlanır. Carry-lookahead
toplayıcının neden icat edildiği sorusunun cevabı, gecikmenin bit
sayısıyla doğrusal büyümesidir — ve Bölüm 53'te deponun CLA
gerçeklenmesi incelenirken bu noktaya dönülecek.

Not: Bu hesap yalnızca kombinasyonel yolu kapsar. Gerçek bir tasarımda
saat periyoduna gönderen flip-flop'un saat-çıkış (clk-to-q) gecikmesi ve
alan flip-flop'un setup süresi de eklenir; hold süresi ise periyottan
bağımsız, en kısa yola ilişkin ayrı bir koşuldur. Bütünlüklü hesap Bölüm
52'nin konusudur.

## 49.7 Parametrik ripple-carry adder: `generate for`

Ders 7'nin açılışı, tam toplayıcıdan çok bitli toplayıcıya geçiyor.
Konu kombinasyonel devre olduğu için kitapta buraya, gecikme
tartışmasının hemen ardına yerleştirildi. 49.6'da hesaplanan 26,3 ns, bu
devrenin 32 bitlik hâli için, her basamağın hiyerarşik tam toplayıcıyla
kurulduğu varsayımına dayanır; depodaki modül ise `+` ile yazılmış
`full_adder`'ı örnekler.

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
N ayrı örnek oluştur"** demektir. Ortada döngü yoktur; elaboration
(tasarım hiyerarşisinin açılması) sonrasında tasarımda `N` ayrı
`full_adder` örneği bulunur (sentez aracı bunları düzleştirip
eniyileyebilir). Hepsi aynı anda vardır; ancak doğru sonuç, taşıma
bitinin zincir boyunca ilerlemesiyle oluşur.

Adsız generate blokları modüldeki sıralarına göre `genblk1`, `genblk2` …
diye adlandırılır; bu modülde tek blok olduğu için örnekler
`genblk1[0].full_adder_inst` … `genblk1[3].full_adder_inst` adını alır.
Ders notundaki Vivado şemasında da `N=4` için dört ayrı kutu bu adlarla
görünür. Yani döngü indeksi, çalışma zamanı değişkeni değil, **örnek adının bir
parçası**.

`genvar` anahtar sözcüğü de bunu vurgular: sıradan bir `integer`
değil; yalnızca elaboration sırasında var olan, simülasyonda ve
sentezlenen devrede bulunmayan bir sayaçtır.

### Parametrik tasarım

Hocanın ikinci sözlü vurgusu: donanım modülü yazarken genişliği
`4` veya `8` diye sabitlemek (hardcoded) yerine `parameter`
kullanmak yaygın ve önerilen bir uygulamadır. Böylece aynı dosya, kod
değiştirilmeden farklı projelerde yeniden kullanılabilir.

Depoda dosyanın iki kopyası vardır ve yalnızca varsayılan parametreleri
farklıdır; oysa tek dosya, örnekleme sırasında `#(.N(32))` verilerek iki
genişlikte de kullanılabilirdi:

```
week4/ripple_carry_adder.v :  #(parameter N = 4)
week5/ripple_carry_adder.v :  #(parameter N = 32)
```

4\. haftadaki kopya 4 bitlik örnekte, 5. haftadaki kopya 32 bitlik
ripple-carry toplayıcıyı CLA toplayıcıyla karşılaştırmak için
kullanılıyor (Bölüm 53).

**Simülasyon sonucu.** Modül 512 giriş bileşiminin tamamında (iki 4 bitlik sayı ve `cin_i`) doğru toplamı verdi. Bir örnek:

```
  4'b1001 + 4'b0111 = {cout=1, s=0000} = 16
```

İşaretsiz yorumda (`cin_i = 0` iken) `9 + 7 = 16`; dört bitlik toplam
`0000` çıkar ve doğru sonuç ancak `cout` ile birlikte okununca elde
edilir. Aynı bitler 2'ye tümleyen yorumunda −7 + 7 = 0'dır ve taşma
yoktur; işaretli taşma `cout`'tan ayrı bir koşuldur. Bölüm 44.3'teki
taşma tartışması bu ayrımla birlikte okunmalıdır.

> **Derleme notu.** Bu modül de tek başına derlenmez; `full_adder`
> **başka bir klasörde**:
>
> ```bash
> iverilog -g2005 -o rca.out week4/ripple_carry_adder.v week3/full_adder.v
> ```

## 49.8 SystemVerilog notu

Hoca derste sözlü olarak donanım tanımlama dillerinin tarihini anlatırken
VHDL ve Verilog'un ardından **SystemVerilog**'un geldiğini söylüyor; dilin
ilk IEEE standardı (IEEE 1800) 2005'te yayımlandı.
Eklediği kariyer notuna göre SystemVerilog, uluslararası çip tasarım
ekosisteminde, özellikle **doğrulama (verification)** süreçlerinde
fiilen endüstri standardı hâline gelmiştir; hoca, Verilog bilen birinin
bunu kısa sürede öğrenebileceğini de ekliyor.

Bu kısımda incelenen Verilog kodları Verilog-2005 ile yazılmıştır ve
SystemVerilog gerektirmez (bkz. Yöntem ve Kaynaklar bölümü).

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture)
serisinin 6. dersine ve 7. dersin açılışına dayanır; slaytlar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture03.pdf ve lecture04.pdf ders notlarından, kodlar aynı
deponun verilog/week3, verilog/week4 ve verilog/week5 klasörlerindendir.*
