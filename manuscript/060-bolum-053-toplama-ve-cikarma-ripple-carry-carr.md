# Bölüm 53 — Toplama ve Çıkarma: Ripple-Carry, Carry-Lookahead, Add/Sub

Bölüm 49.7'de ripple-carry toplayıcı kurulmuş, 49.6'da da onun neden
yavaş olduğu hesaplanmıştı: 32 bitlik bir zincirde taşıma 32 tam
toplayıcıdan sırayla geçiyor ve el hesabıyla kritik yol 26,3 ns
çıkıyordu (kaba üst sınır 48 ns). Bu bölüm o sorunu çözüyor.

## 53.1 Çıkarma: ayrı devre yok

Slaydın açılışı Bölüm 43.7 ve 44.2'de kurulan fikri donanıma
çeviriyor:

> **2'ye tümleyen alma:** Sayının 1'e tümleyenini al (tüm bitleri
> tersle), 1 ekle.

Devre karşılığı şaşırtıcı derecede ucuz. Ders notundaki dört bitlik
toplayıcı/çıkarıcı devresinde `M` adlı tek bir kontrol sinyali iki yere
bağlanır:

- `B` girişinin her bitine bir **XOR** kapısıyla giriyor. `M=0` iken
  XOR biti değiştirmez; `M=1` iken bütün bitleri tersler — yani 1'e
  tümleyeni alır.
- Aynı anda toplayıcının **`C₀` girişine** bağlanıyor. `M=1` iken
  taşıma girişine 1 verilmiş olur — yani "1 ekle" adımı bedavaya gelir.

N bitlik bir toplayıcıya eklenen toplam maliyet: N adet XOR kapısı.
Ayrı bir çıkarıcı devresi yok.

Verilog'daki karşılığı iki atamadan ibarettir (ilki her bit için yinelenir; devredeki `M` sinyali kodda `op_i` adını taşır):

```verilog
generate
    for (i=0; i<N; i=i+1) begin
        assign b_reg[i] = b_i[i] ^ op_i;   // M=1 ise b'yi tersle
    end
endgenerate
...
assign carry[0] = op_i;                    // M=1 ise cin=1
```

Bölüm 43.7'de "bitleri ters çevirmek bir dizi NOT kapısı, bir eklemek
zaten var olan `cin` girişine 1 vermek demektir" denmişti. Devre tam
olarak bunu yapar.

## 53.2 Carry-lookahead: taşımayı beklemeyi bırakmak

Ripple-carry'nin sorunu tek cümlede: her basamağın `S` ve `Cout`
çıkışı, bir önceki basamağın `Cout`'una bağlı. 32 bitlik bir toplayıcıda
son basamağın sonucu, taşıma 32 tam toplayıcı kademesinden geçmeden
kesinleşmez.

Slaydın sorduğu soru da bu: **her aşama bir öncekinden bağımsız
hâle getirilebilir mi?**

Cevap, taşımayı `Cin`'den bağımsız iki sinyale ayrıştırmakta:

**Propagate (P) — ilet.** `A` veya `B`'den biri 1 ise, gelecek olan
`Cin` değerini `Cout`'a *iletir*: `Cin` 1 ise `Cout` da 1 olur.

**Generate (G) — üret.** `A` ve `B` ikisi de 1 ise, `Cin` ne olursa
olsun `Cout` 1 olur; taşıma *üretilmiş* olur.

Slayttaki denklemler:

```
Gᵢ    = Aᵢ & Bᵢ
Pᵢ    = Aᵢ ^ Bᵢ    ( = Aᵢ | Bᵢ )
Sᵢ    = Pᵢ ^ Cᵢ    ( = Aᵢ ^ Bᵢ ^ Cᵢ )
Cᵢ₊₁  = Gᵢ + Pᵢ·Cᵢ
```

Son satırda `+` mantıksal VEYA, `·` mantıksal VE anlamındadır.

İkinci satırdaki parantez ilk bakışta yanlış görünür: XOR ile OR aynı
şey değildir, `A=B=1` durumunda ayrışırlar. Slayt bu itirazı önceden
cevaplıyor: *"Nasıl eşit olur? Çünkü `Cᵢ₊₁` hesabında `Gᵢ` parametresi
1 olur."*

Yani `A=B=1` iken `Pᵢ` XOR'a göre 0, OR'a göre 1 çıkar — ama o durumda
`Gᵢ=1` olduğu için `Cᵢ₊₁ = Gᵢ + Pᵢ·Cᵢ` zaten 1'dir ve `Pᵢ`'nin değeri
sonucu değiştirmez. **Taşıma hesabı açısından** ikisi denktir. Ama
`Sᵢ = Pᵢ ^ Cᵢ` hesabında değildir; toplam biti için XOR şart. Bu uyarı
ders malzemesinde yer almaz. Depodaki `cla1.v`, `p_o` için XOR kullanır; toplam bitini de `p_o`'dan değil doğrudan `a_i ^ b_i ^ cin_i` ile hesapladığı için bu sorundan etkilenmez:

```verilog
assign p_o = a_i ^ b_i;
assign g_o = a_i & b_i;
assign s_o = a_i ^ b_i ^ cin_i;
```

Taşıma denkleminde `Cᵢ` yerine kendi açılımı konursa:

```
C₁ = G₀ + P₀·C₀
C₂ = G₁ + P₁·G₀ + P₁·P₀·C₀
```

Bütün `Gᵢ` ve `Pᵢ` değerleri `A` ve `B`'den aynı anda hesaplandığı için
`C₂`, `C₁`'i beklemez; ancak terim sayısı her basamakta büyür.

### Grup sinyalleri: fikri ölçeklemek

Tek başına bu denklemler 32 bite ölçeklenmez — `C₃₂`'yi tek seferde
açmak devasa bir kapı gerektirir. Çözüm, aynı fikri **hiyerarşik**
uygulamak: iki bitlik bloklardan başlayıp grup propagate/generate
sinyalleriyle yukarı çıkmak.

Slayttaki grup denklemleri:

```
PG   = P1 & P0
GG   = G1 | G0 & P1
Cout = G0 | P0 & Cin
```

Buradaki `Cout`, birinci alt bloktan ikinci alt bloğa giren ara taşımadır; bloğun dışarı verdiği taşıma `GG | PG & Cin` ile bulunur.

Grup denklemlerinin Verilog karşılığı `verilog/week5/prop_gen.v`, ve kod
slayttaki denklemlerle birebir aynı:

```verilog
assign cout_o = g_i[0] | p_i[0] & cin_i;
assign p_o    = &p_i;                       // = p_i[1] & p_i[0]
assign g_o    = g_i[1] | g_i[0] & p_i[1];
```

`&p_i` yazımı Verilog'un indirgeme (reduction) operatörüdür: vektörün
bütün bitlerini AND'ler. İki bitlik `p_i` için `p_i[1] & p_i[0]`
demektir.

### Hiyerarşi

Depo, 32 bitlik CLA'yı ikişerli katlarla kuruyor:

```
cla1 ──2 adet──> cla2 ──2 adet──> cla4 ──2 adet──> cla8
cla8 ──2 adet──> cla16 ──2 adet──> cla32
```

Her katman, kendi altındaki iki bloğu örnekliyor ve aralarına bir
`prop_gen` koyuyor. `cla2.v` bu kalıbın en küçük hâli: iki `cla1`
örneği, bir `prop_gen`, ve `prop_gen`'in ürettiği `cout` doğrudan
ikinci `cla1`'in `cin_i`'sine bağlanıyor.

Toplamda 32 bitlik toplayıcı için **31 adet `prop_gen` ve 32 adet
`cla1`** örnekleniyor. Ağaç beş katman derinliğindedir. En kötü yolda grup sinyalleri ağaçta yukarı çıkar, taşıma sonra aşağı iner; yol yaklaşık dokuz `prop_gen` kademesinden (2·log₂N − 1) geçer. Gecikme artık N ile değil log₂N ile büyür.

Kitap için iki toplayıcı Yosys 0.33 ile iki girişli kapılara
indirgendiğinde en uzun yol RCA'da 65, CLA32'de 19 kapı çıktı.

**Doğrulama.** CLA32, ripple-carry ve Verilog'un kendi `+` işlemi
200.000 rastgele girişte karşılaştırıldı; fark çıkmadı. Rastgele tarama
denkliği kanıtlamaz, yalnızca karşı örnek arar. Bu yüzden ikinci bir yol
izlendi: Yosys'in SAT çözücüsüne "iki devrenin çıkışının farklı olduğu
bir giriş var mı?" sorusu soruldu. Yanıt iki toplayıcı için de "yok"
oldu; yani ikisi de 2⁶⁵ girişin hepsinde `+` ile aynı sonucu verir.
Bu yöntemin adı **biçimsel denklik denetimidir** (formal equivalence
checking).

Ders notundaki benzetim dalga formunda üç test vektörü yer alır
(sonuçlar 389, 200 ve 201). Deponun testbench'leri çalıştırıldığında bu
vektörlerin çıktısı:

```
  CLA  156 + 233 + 0 = {cout=0, s=389}    RCA = {0, 389}
  CLA  -33 + 233 + 0 = {cout=1, s=200}    RCA = {1, 200}
  CLA  -33 + 233 + 1 = {cout=1, s=201}    RCA = {1, 201}
```

Son iki satırda `-33`, 32 bitte `2³² − 33` olarak kodlanır; `(2³² − 33) + 233 = 2³² + 200` olduğu için `cout=1` çıkar. Bu elde, işaretli taşma anlamına gelmez (bkz. Bölüm 44.3).

## 53.3 Kazanç ne kadar? Sentez sonuçları

Hoca iki toplayıcıyı da Vivado'da sentezleyip yerleştirme ve yönlendirme (implementation) aşamasından geçirmiş ve **rapor değerlerini** yan yana koymuş. Hedef cihaz Xilinx Artix-7 (`xc7a100tcsg324-1`).
Zamanlama raporu implementation sonrasına aittir ve kısıtsız yolları (Unconstrained Paths) gösterir: tasarıma zamanlama kısıtı verilmediği için değerler, bu mimarilerin ulaşabileceği en iyi gecikme olarak okunmamalıdır.
Gecikmeler pinden pinedir: giriş/çıkış tamponlarını (IBUF/OBUF)
ve pin yönlendirmesini de içerir, toplayıcının kendi gecikmesi daha
düşüktür.

| Ölçüt | `ripple_carry_adder` | `cla32` | Oran |
|-------|---------------------|---------|------|
| Slice LUT | 32 | 61 | 1,91× |
| Slice | 16 | 20 | 1,25× |
| Net | 211 | 254 | 1,20× |
| Leaf Cell | 146 | 189 | 1,29× |
| Mantık katmanı (Levels) | 18 | **7** | 0,39× |
| Logic delay | 8,998 ns | 4,662 ns | 0,52× |
| Net delay | 19,047 ns | 10,232 ns | 0,54× |
| **Kritik yol** | **28,045 ns** | **14,894 ns** | **0,53×** |

Özet: **bu raporda CLA'nın pinden pine yolu 1,88 kat hızlı; karşılığında RCA'nın 1,91 katı LUT kullanıyor.**
Ders kitaplarındaki alan/hız takasının rapor değerleriyle görünmüş hâli.

Frekans karşılığı: RCA ile 35,7 MHz, CLA ile 67,1 MHz. Bunlar yalnızca kombinasyonel yol gecikmesinin 1/T karşılığı olan kaba göstergelerdir; yazmaçlar arası gerçek bir yolda clk-to-Q ve setup süreleri eklenir, pin tamponları ise yer almaz.

Bu tabloda dikkat çeken iki ayrıntı var.

**Birincisi, mantık katmanı sayısı 18'den 7'ye iniyor.** CLA'nın bütün
fikri buydu — taşımanın kat etmesi gereken kademe sayısını azaltmak —
ve rapor bu azalmayı gösteriyor.
Bu sayılar 53.2'deki 32 ve yaklaşık dokuz kademeyle birebir örtüşmez: Vivado'nun Levels değeri yol üzerindeki hücreleri (LUT'lar ve giriş/çıkış tamponları) sayar ve tek bir LUT birden çok kapı kademesinin mantığını içine alabilir.

**İkincisi, gecikmenin çoğu mantıktan değil, bağlantılardan geliyor.**
RCA'da toplam 28 ns'nin 19 ns'si (%68), CLA'da 14,9 ns'nin 10,2 ns'si
(%69) *net delay*, yani sinyalin FPGA içindeki bağlantılarda
geçirdiği süre. Bölüm 49.6'daki el hesabında "bağlantı gecikmesi
0,1 ns" diye küçük bir sabit konmuştu; bu tasarımın raporunda bu terim
mantık gecikmesinin iki katı çıkıyor. Bu payın bir kısmı pin
yönlendirmesinden gelir.

Bu, Bölüm 49.6'nın kaba hesabıyla karşılaştırıldığında öğretici bir
uyarı:

| | Değer |
|---|---|
| Bölüm 49.6 el hesabı, kaba üst sınır (0,3/0,5/0,1 ns varsayımı) | 32 × 1,5 = 48,0 ns |
| Vivado zamanlama raporu (Artix-7), RCA | 28,045 ns |

Kaba üst sınır rapor değerinin yaklaşık %70 üzerinde, 49.6'daki kritik
yol hesabı (26,3 ns) ise biraz altında. Sayılar aynı büyüklük mertebesindedir ama aynı şeyi ölçmez: el hesabında giriş/çıkış tamponları ve pin yönlendirmesi yoktur.
**Ders:** el hesabı büyüklük mertebesi verir, sayı vermez; sayı için
yerleştirme ve yönlendirme (implementation) sonrası zamanlama raporu gerekir.

### Üçüncü seçenek: işi sentez aracına bırakmak

Ders 10'da hoca bu karşılaştırmaya Verilog'un `+` ve `-` operatörleriyle yazılmış **üçüncü bir gerçeklenmeyi** de ekliyor: `add_sub` modülünün `ADD_SUB_OPERATOR` gövdesini (53.4) derste yazıp sentezliyor ve üçünü yan yana koyuyor:

| Gerçeklenme | Slice LUT | Kritik yol | 1/T |
|-------------|-----------|-----------|-------|
| Ripple-carry | **32** (en az) | 28,045 ns (en yavaş) | 35,7 MHz |
| Carry-lookahead | 61 | 14,894 ns | 67,1 MHz |
| `add_sub`, `+` ve `-` operatörleriyle (videoda) | 81 | yaklaşık 14,6 ns | 68,5 MHz |

Satırlar aynı devreye ait değildir: ilk ikisi yalnızca toplar, üçüncüsü `op_i`
girişine göre toplar ya da çıkarır.
Bu yüzden üçüncü satırın ne LUT sayısı ne de gecikmesi ilk iki satırla doğrudan karşılaştırılabilir; 14,6 ns ile 14,894 ns arasındaki yaklaşık %2'lik fark, tamponları ve pin yönlendirmesini de içeren bu yollarda tek başına bir üstünlük göstermez.

81 LUT'un olası bir dökümü de buradan çıkar: 32 bitlik toplama için 32, ayrı
kurulan çıkarma için 32, 33 bitlik sonucu ikisi arasından seçen 2'ye 1
çoklayıcılar için 17 LUT (bir LUT'a iki çoklayıcı sığar). Toplamı 81 eder; ama
bu bir çıkarımdır, Vivado raporuyla doğrulanmamıştır.

Hoca, sözlü yorumunda bu üç sonuç arasında CLA'yı gecikme/alan dengesi açısından en makul seçenek olarak değerlendiriyor.
FPGA'da yaygın uygulama ise `+` yazıp taşıma zincirinin çıkarımını araca
bırakmaktır.

**Peki tek satırlık `+`, elle kurulmuş CLA'ya yakın bir gecikmeyi nasıl verebilir?**
Hocanın açıklamasına göre yanıt donanım katmanındadır: araç, eldeyi hızlı taşıyan hazır bloklar kullanır.
Artix-7'nin de içinde olduğu Xilinx 7 serisi FPGA'larda, LUT'ların hemen bitişiğinde **CARRY4** adı verilen özel, donanımsal hızlı taşıma blokları bulunur (başka ailelerde benzer blokların adı farklıdır).
Bunlar genel amaçlı mantık
değil, tam da toplama işlemi için tasarlanmış sabit devrelerdir.
Verilog'da `+` yazıldığında sentez aracı bu hazır donanımı tanıyıp
kullanır; elle yazılmış CLA hiyerarşisinde ise aracın niyeti anlaması
ve aynı bloklara eşlemesi her zaman garanti değildir. 7 serisinde yalın
bir `+` işlemi tipik olarak bit başına yaklaşık bir LUT ve CARRY4
zinciriyle gerçeklenir.
Kitap için yapılan denemede Yosys 0.33, 7 serisi hedefiyle yalın 32 bitlik
`+` için 32 LUT ve 9 CARRY4, `add_sub`'ın `ADD_SUB_OPERATOR` gövdesi için
33 LUT ve 18 CARRY4 kullandı. Farklı bir araç olduğundan sayılar Vivado
raporuyla doğrudan karşılaştırılamaz.
Hoca CLA'nın da CARRY4 kullandığı için hızlı olabileceğini tahmin ediyor;
aşağıdaki ölçümde ise `cla32` hiç CARRY4 kullanmadı.

### Dört gerçeklenme, aynı koşullarda

Yalın bir `+`'nın yerini görmek için dört devre aynı araçla ve aynı koşulda
ölçüldü. Dersteki aygıt (`xc7a100tcsg324-1`) için Bölüm 17.5'teki açık
kaynak akış kullanıldı. Her toplayıcı iki yazmaç katı arasına kondu; ölçülen
süre pinden pine değil yazmaçtan yazmacadır, bu yüzden yukarıdaki Vivado
değerlerinden kısadır:

| Gerçeklenme | LUT | CARRY4 | En iyi | Ortanca | En kötü |
|---|---|---|---|---|---|
| Ripple-carry | 48 | 0 | 12,71 ns | 13,90 ns | 15,08 ns |
| Carry-lookahead (`cla32`) | 84 | 0 | 6,34 ns | 6,79 ns | 8,02 ns |
| `add_sub`, `ADD_SUB_OPERATOR` gövdesi | 34 | 18 | 5,19 ns | 5,61 ns | 5,94 ns |
| **Yalın `+`** | **32** | **9** | **3,63 ns** | **3,84 ns** | **4,39 ns** |

İlk iki satır dersin sonucunu yineler: CLA, RCA'dan 2,0 kat hızlıdır (Vivado
raporunda 1,88 kat) ve daha çok LUT ister. Son satır asıl soruyu cevaplar:
**yalın `+` dördünün hem en küçüğü hem en hızlısıdır.** Nedeni CARRY4'tür.
`+` satırında en uzun yolun %44'ü bağlantılarda geçerken CLA'da bu pay
%90'dır; taşıma, zincirin içindeki sabit hatlarda ilerlediği için genel
yönlendirme ağına çıkmaz. CLA'nın kazandırdığı kademe sayısı, FPGA'da
kabloların maliyetinin altında kalır.

Yani videodaki 81 LUT ve CLA'ya eşit süre, toplama ile çıkarmayı birlikte yapan
modüle aittir; yalın bir `+` için ikisi de beklenmemelidir.

Bu, hedef teknolojiyi bilmenin neden gerektiğine bir örnektir. Aynı
üç kod bir ASIC akışında sentezlenseydi sıralama farklı çıkabilirdi.
CARRY4 bir FPGA özelliğidir; ASIC'te böyle sabit bir blok yoktur, sentez aracı `+` için zamanlama kısıtına uygun bir toplayıcı mimarisini standart hücrelerle kurar.
Bölüm 53.4'teki `` `ifdef `` mekanizması bu tür bir seçime olanak verir: aynı modül, hedefe göre farklı gövdeye derlenebilir.

> Üçüncü satırdaki değerler ders notunda yer almaz; videoda Vivado ekranında gösterilmiştir.

Slayt ayrıca başka toplayıcı algoritmalarını da adıyla anıyor ama
işlemiyor: **Brent-Kung**, **Kogge-Stone**, **Ling** ve **carry-skip**
toplayıcıları.

## 53.4 `add_sub.v`: tek modül, üç gerçeklenme

Deponun `verilog/week5/add_sub.v` dosyası, aynı modülün önişlemci direktifleriyle üç ayrı donanıma derlenmesini gösterir.

Slayt önce mekanizmayı tanıtıyor. `defines.vh` bir başlık dosyası ve
klasik include guard kalıbını kullanıyor:

```verilog
`ifndef DEFINES_SV
`define DEFINES_SV

//`define USE_CARRY_LOOK_AHEAD
`define ADD_SUB_OPERATOR
`define USE_DSP

`endif
```

`add_sub.v` bu dosyayı `` `include `` ile alıyor ve hangi makronun
tanımlı olduğuna göre üç gövdeden birini derliyor:

| Konfigürasyon | Gerçeklenme |
|---------------|-------------|
| `USE_CARRY_LOOK_AHEAD` | `cla32` örnekleniyor |
| `ADD_SUB_OPERATOR` | `always@*` içinde `a + b` / `a - b` |
| (hiçbiri) | `generate for` ile ripple-carry zinciri |

Depodaki `defines.vh` şu an ikincisini seçiyor; birincisi yorum
satırında bekliyor. `USE_DSP` makrosu `add_sub.v`'deki gövde seçimini etkilemez; `multu.v`'de çarpıcının DSP bloğu yerine elle kurulup kurulmayacağını belirler (Bölüm 54).

Bu, gerçek donanım projelerinde çok yaygın bir kalıp: aynı RTL, farklı
hedeflere (hızlı ama büyük / küçük ama yavaş / sentez aracına bırak)
tek bir satır değiştirilerek yönlendirilebiliyor.

### Üçü gerçekten aynı mı?

**Toplam ve fark tarafında tam uyum var:** toplamada üçü de `A + B`
hesaplar; çıkarmada `A + ~B + 1` ile 33 bitlik `a_i - b_i` işleminin alt 32 biti aynıdır.

**Ama `cout_o` çıkarmada ayrışıyor: donanım sürümlerinde (yapısı elle kurulan `cla32` ve ripple-carry gövdeleri) `cout`, ödüncün tersidir; davranışsal sürümde (`ADD_SUB_OPERATOR` gövdesi) ödüncün kendisidir.** Bu fark ders
malzemesinde belirtilmez.

Sebep, iki sürümün farklı şeyi hesaplaması. Aşağıda `A` ve `B` işaretsiz sayı olarak yorumlanır.

**Donanım sürümleri** `A + ~B + 1` yapıyor, yani `A − B + 2³²`.
`A ≥ B` ise sonuç 2³²'ye eşit ya da ondan büyüktür ve taşıma çıkar; `A < B` ise çıkmaz.
Dolayısıyla `cout = 1` demek **"ödünç yok"** demektir.

**Davranışsal sürüm** `{cout, s} = a_i - b_i;` yazıyor.
Sol taraf 33 bit olduğu için Verilog işlenenleri 33 bite genişletir (işaretsiz işlenenlerde sıfırla) ve çıkarmayı bu genişlikte yapar; `A < B` ise en üst bit 1 çıkar.
Dolayısıyla `cout = 1` demek **"ödünç var"** demektir.

Tam ters. Simülasyonda 5 − 3 için `cout`, elle kurulan iki gövdede 1,
davranışsal gövdede 0 çıktı; 3 − 5 için tersi görüldü. 50.000 rastgele
girişte toplam ve fark bitleri üç gövdede de doğruydu.

> **Bu neden önemli.** Üç konfigürasyon "aynı modülün üç
> gerçeklenmesi" diye sunuluyor ve toplam ve fark bitleri gerçekten aynı. Ama
> `cout_o`'yu kullanan bir üst modül, `defines.vh`'deki tek satır
> değiştiğinde **sessizce yanlış çalışmaya başlar**. Derleyici uyarı
> vermez, simülasyon toplam ve fark sonuçlarını doğru gösterir, hata yalnızca taşıma
> bitine bakan kod yolunda ortaya çıkar.
>
> Bu, Bölüm 44.3'teki elde/taşma ayrımından farklı bir konudur: işaretsiz çıkarmada taşıma bitinin iki yaygın sözleşmesi vardır. Donanım sürümlerinde `cout` ödüncün tersidir (ARM'ın C bayrağı gibi), davranışsal sürümde ödüncün kendisidir (x86'nın CF bayrağı gibi). Modülün hangisini kullandığı belgelenmelidir.

Deponun mevcut hâlinde `add_sub` başka bir modül tarafından
çağrılmıyor, dolayısıyla fiilen bir soruna yol açmıyor. Ama bu modül Bölüm 63'te işlemcinin ALU'suna girseydi ve ALU işaretsiz karşılaştırmayı `cout` üzerinden yapsaydı, yukarıdaki fark `sltu`, `bltu` ve `bgeu` buyruklarının sonucunu tersine çevirirdi; `beq` yalnızca fark bitlerine baktığı için etkilenmezdi.

## 53.5 RV32I'da çarpma yok

Bu kısım slaytlarda yer almaz; hocanın derste sözlü olarak eklediği
konudur. Hoca aritmetik devreleri anlatırken derste tasarlayacakları işlemcinin
**RV32I** tabanlı olduğunu hatırlatıyor ve önemli bir sınırı koyuyor:
RV32I temel buyruk kümesinde çarpma ve bölme buyruğu **yoktur**; dört işlemden yalnızca toplama ve çıkarma buyrukla desteklenir (kaydırma, mantık ve karşılaştırma buyrukları ayrıca vardır).
Çarpma ve bölme buyrukları `M` uzantısıyla gelir. `M` olmadan da
derleyici, kaydırma ve toplama kullanarak çarpmayı uzun yoldan
yaptırabilir.

Bu, Yöntem ve Kaynaklar bölümünde fiilen görülen şeyin sözlü karşılığı: orada
`-march=rv32i` ile derlenen `c = a * b` satırı `__mulsi3` adlı bir
yazılım fonksiyonuna dönüşmüştü, `-march=rv32imc` ile tek `mul`
buyruğu olmuştu.

İkinci bir sözlü vurgu, donanım/yazılım işbirliği üzerine: işlemci 32
bitlik olduğu için sayılar 32 bitlik yazmaçlarda tutulur. 64 bitlik
sayılar toplanacaksa donanımı büyütmek gerekmez — derleyici sayıyı
parçalara ayırıp birden çok 32 bitlik yazmaçta sırayla işletir. Bu, 64 bitlik `long long` tipinin RV32I'da neden iki yazmaca yayıldığını açıklıyor (bkz. Bölüm 44.4).

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 9. dersine ve 10. dersin başına dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture05.pdf ders notundan, kodlar aynı deponun verilog/week5 klasöründendir.*
