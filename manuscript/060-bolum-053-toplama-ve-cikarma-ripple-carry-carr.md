# Bölüm 53 — Toplama ve Çıkarma: Ripple-Carry, Carry-Lookahead, Add/Sub

Bölüm 49.7'de ripple-carry toplayıcıyı kurmuş, 49.6'da da onun neden
yavaş olduğunu hesaplamıştık: 32 bitlik bir zincirde taşıma 32 tam
toplayıcıdan sırayla geçiyor ve elle yaptığımız kaba hesap 48 ns
veriyordu. Bu bölüm o sorunu çözüyor.

## 53.1 Çıkarma: ayrı devre yok

Slaydın açılışı Bölüm 43.7 ve 44.2'de kurduğumuz fikri donanıma
çeviriyor:

> **2'ye tümleyen alma:** Sayının 1'e tümleyenini al (tüm bitleri
> tersle), 1 ekle.

Devre karşılığı şaşırtıcı derecede ucuz. Slayttaki dört bitlik
adder/subtractor şemasında, `M` adlı tek bir kontrol sinyali:

- `B` girişinin her bitine bir **XOR** kapısıyla giriyor. `M=0` iken
  XOR biti değiştirmez; `M=1` iken bütün bitleri tersler — yani 1'e
  tümleyeni alır.
- Aynı anda toplayıcının **`C₀` girişine** bağlanıyor. `M=1` iken
  taşıma girişine 1 verilmiş olur — yani "1 ekle" adımı bedavaya gelir.

N bitlik bir toplayıcıya eklenen toplam maliyet: N adet XOR kapısı.
Ayrı bir çıkarıcı devresi yok.

Verilog'daki karşılığı üç satır:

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
zaten var olan `cin` girişine 1 vermek demektir" demiştik. Slayttaki
şema bunun tam olarak kendisi.

## 53.2 Carry-lookahead: taşımayı beklemeyi bırakmak

Ripple-carry'nin sorunu tek cümlede: her basamağın `S` ve `Cout`
çıkışı, bir önceki basamağın `Cout`'una bağlı. 32 bitlik bir toplayıcı,
32 kapı gecikmesi boyunca cevabı bilmiyor.

Slaydın sorduğu soru da bu: **her aşamayı bir öncekinden bağımsız
hâle getirebilir miyiz?**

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

İkinci satırdaki parantez ilk bakışta yanlış görünür: XOR ile OR aynı
şey değildir, `A=B=1` durumunda ayrışırlar. Slayt bu itirazı önceden
cevaplıyor: *"Nasıl eşit olur? Çünkü `Cᵢ₊₁` hesabında `Gᵢ` parametresi
1 olur."*

Yani `A=B=1` iken `Pᵢ` XOR'a göre 0, OR'a göre 1 çıkar — ama o durumda
`Gᵢ=1` olduğu için `Cᵢ₊₁ = Gᵢ + Pᵢ·Cᵢ` zaten 1'dir ve `Pᵢ`'nin değeri
sonucu değiştirmez. **Taşıma hesabı açısından** ikisi denktir. Ama
`Sᵢ = Pᵢ ^ Cᵢ` hesabında değildir; toplam biti için XOR şart. Depodaki
`cla1.v` doğru olanı seçmiş:

```verilog
assign p_o = a_i ^ b_i;
assign g_o = a_i & b_i;
assign s_o = a_i ^ b_i ^ cin_i;
```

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

Bunun Verilog karşılığı `week5/prop_gen.v`, ve kod slayttaki
denklemlerle birebir aynı:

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
cla1  ──2 adet──> cla2  ──2 adet──> cla4  ──2 adet──> cla8
                                              │
                                        ──2 adet──> cla16 ──2 adet──> cla32
```

Her katman, kendi altındaki iki bloğu örnekliyor ve aralarına bir
`prop_gen` koyuyor. `cla2.v` bu kalıbın en küçük hâli: iki `cla1`
örneği, bir `prop_gen`, ve `prop_gen`'in ürettiği `cout` doğrudan
ikinci `cla1`'in `cin_i`'sine bağlanıyor.

Toplamda 32 bitlik toplayıcı için **31 adet `prop_gen` ve 32 adet
`cla1`** örnekleniyor; ağaç beş katman derinliğinde. Ripple-carry'de
taşımanın kat etmesi gereken 32 basamak, burada 5 katmana iniyor.

**Doğrulama.** CLA32, ripple-carry ve Verilog'un kendi `+` işlemi
karşılaştırıldı:

```
  adder equivalence: 0 errors over 20000 random vectors
```

Üçü de birebir aynı sonucu veriyor.

Slayttaki Vivado dalga formunda üç test vektörü var; aynı üçü bu
ortamda da çalıştırıldı:

```
  CLA  156 + 233 + 0 = {cout=0, s=389}    RCA = {0, 389}
  CLA  -33 + 233 + 0 = {cout=1, s=200}    RCA = {1, 200}
  CLA  -33 + 233 + 1 = {cout=1, s=201}    RCA = {1, 201}
```

Slayttaki dalga formunun gösterdiği değerler (389, 200, 201) ile
birebir aynı.

## 53.3 Kazanç ne kadar? Sentez sonuçları

Slaytların en değerli kısmı burada: hoca iki toplayıcıyı da Vivado'da
sentezleyip **gerçek sayıları** yan yana koymuş. Hedef cihaz
Xilinx Artix-7 (`xc7a100tcsg324-1`).

| Ölçüt | `ripple_carry_adder` | `cla32` | Oran |
|-------|---------------------|---------|------|
| Slice LUT | 32 | 61 | 1.91× |
| Slice | 16 | 20 | 1.25× |
| Net | 211 | 254 | 1.20× |
| Leaf Cell | 146 | 189 | 1.29× |
| Mantık katmanı (Levels) | 18 | **7** | 0.39× |
| Logic delay | 8.998 ns | 4.662 ns | 0.52× |
| Net delay | 19.047 ns | 10.232 ns | 0.54× |
| **Kritik yol** | **28.045 ns** | **14.894 ns** | **0.53×** |

Özet: **CLA 1.88 kat hızlı, karşılığında 1.91 kat daha fazla LUT.**
Ders kitaplarındaki alan/hız takasının gerçek sayılarla görünmüş hâli.

Frekans karşılığı: RCA ile 35.7 MHz, CLA ile 67.1 MHz.

Bu tabloda dikkat çeken iki ayrıntı var.

**Birincisi, mantık katmanı sayısı 18'den 7'ye iniyor.** CLA'nın bütün
fikri buydu — taşımanın kat etmesi gereken kademe sayısını azaltmak —
ve sentez aracı bunu doğruluyor.

**İkincisi, gecikmenin çoğu mantıktan değil, yoldan geliyor.**
RCA'da toplam 28 ns'nin 19 ns'si (%68), CLA'da 14.9 ns'nin 10.2 ns'si
(%69) *net delay*, yani sinyalin FPGA içindeki bağlantılarda
geçirdiği süre. Bölüm 49.6'daki el hesabında "bağlantı gecikmesi
0.1 ns" diye küçük bir sabit koymuştuk; gerçek bir FPGA'da bu terim
mantık gecikmesinin iki katı çıkıyor.

Bu, Bölüm 49.6'nın kaba hesabıyla karşılaştırıldığında öğretici bir
uyarı:

| | Değer |
|---|---|
| Bölüm 49.6 el hesabı (0.3/0.5/0.1 ns varsayımı) | 32 × 1.5 = 48.0 ns |
| Vivado'nun gerçek RCA ölçümü (Artix-7) | 28.045 ns |

El hesabı gerçeğin %70 üzerinde çıkmış. Kapı gecikmesi varsayımları
kabaydı ve FPGA'nın LUT yapısı bir tam toplayıcıyı ayrık kapılardan
daha verimli gerçekliyor. **Ders:** el hesabı büyüklük mertebesi
verir, sayı vermez; gerçek sayı için sentez aracı gerekir.

### Üçüncü seçenek: işi sentez aracına bırakmak

Ders 10'da hoca aynı deneyi bir adım ileri götürüp **üçüncü
konfigürasyonu** — yani `add_sub`'ın `ADD_SUB_OPERATOR` gövdesini,
Verilog'un `+` ve `−` operatörlerini — de sentezliyor ve üçünü yan
yana koyuyor:

| Gerçeklenme | Slice LUT | Kritik yol | f_max |
|-------------|-----------|-----------|-------|
| Ripple-carry | **32** (en az) | 28.045 ns (en yavaş) | 35.7 MHz |
| Carry-lookahead | 61 | 14.894 ns | 67.1 MHz |
| `+` / `−` operatörü | **81** (en çok) | **14.6 ns** (en hızlı) | 68.5 MHz |

Sonuç ilk bakışta şaşırtıcı: en az emek isteyen yöntem — sadece `+`
yazmak — en hızlı devreyi veriyor, ama en çok alanı da harcıyor.
Hocanın değerlendirmesi, **CLA'nın gecikme ve alan dengesi açısından
genellikle en makul endüstri seçimi** olduğu yönünde: `+` operatörüne
göre yalnızca %2 daha yavaş, ama %25 daha az LUT kullanıyor.

**Peki `+` operatörü nasıl bu kadar hızlı olabiliyor?** Hocanın sözlü
açıklaması donanım katmanına iniyor: Xilinx FPGA'ların silikon
yapısında, LUT'ların hemen bitişiğinde **CARRY4** adı verilen özel,
donanımsal hızlı taşıma blokları bulunur. Bunlar genel amaçlı mantık
değil, tam da toplama işlemi için tasarlanmış sabit devrelerdir.
Verilog'da `+` yazdığınızda sentez aracı bu hazır donanımı tanıyıp
kullanır; elle yazılmış CLA hiyerarşisinde ise aracın niyeti anlaması
ve aynı bloklara eşlemesi her zaman garanti değildir.

Bu, kitaptaki ilk **"hedef teknolojiyi bilmek gerekir"** örneği. Aynı
üç kod bir ASIC akışında sentezlenseydi sıralama farklı çıkabilirdi;
CARRY4 bir FPGA özelliğidir, ASIC'te böyle hazır bir blok yoktur.
Bölüm 53.4'teki `` `ifdef `` mekanizmasının varlık sebebi tam olarak
budur: aynı modül, hedefe göre farklı gövdeye derlenebilsin.

> Üçüncü satırdaki `81 LUT / 14.6 ns` değerleri **videoda Vivado
> ekranında canlı gösterilmiştir**; `lecture05.pdf` slaytlarında
> yalnızca ilk iki satır (RCA ve CLA) yer alıyor. Bu ortamda
> doğrulanamamıştır.

Slayt ayrıca başka toplayıcı algoritmalarını da adıyla anıyor ama
işlemiyor: **Brent-Kung**, **Kogge-Stone**, **Ling** ve **carry-skip**
toplayıcıları.

## 53.4 `add_sub.v`: tek modül, üç gerçeklenme

Deponun `week5/add_sub.v` dosyası, kitaptaki en öğretici tek dosya.
Aynı modül, önişlemci direktifleriyle **üç ayrı donanıma** derleniyor.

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
| `ADD_SUB_OPERATOR` | `always@*` içinde `a + b` / `a − b` |
| (hiçbiri) | `generate for` ile ripple-carry zinciri |

Depodaki `defines.vh` şu an ikincisini seçiyor; birincisi yorum
satırında bekliyor.

Bu, gerçek donanım projelerinde çok yaygın bir kalıp: aynı RTL, farklı
hedeflere (hızlı ama büyük / küçük ama yavaş / sentez aracına bırak)
tek bir satır değiştirilerek yönlendirilebiliyor.

### Üçü gerçekten aynı mı?

Üç konfigürasyon da 20.000 rastgele vektörle sınandı.

**Toplam ve fark tarafında tam uyum:**

```
   USE_CARRY_LOOK_AHEAD     toplam/fark yanlış olan vektör sayısı: 0 / 20000
   RIPPLE                   toplam/fark yanlış olan vektör sayısı: 0 / 20000
   ADD_SUB_OPERATOR         toplam/fark yanlış olan vektör sayısı: 0 / 20000
```

**Ama `cout_o` çıkarmada ayrışıyor:**

```
  === USE_CARRY_LOOK_AHEAD
    cout == NOT(borrow) in 20000 cases;  cout == borrow in 0 cases
  === RIPPLE
    cout == NOT(borrow) in 20000 cases;  cout == borrow in 0 cases
  === ADD_SUB_OPERATOR
    cout == NOT(borrow) in 0 cases;      cout == borrow in 20000 cases
```

Yirmi bin vektörde tek istisna yok: **donanım sürümlerinde `cout`,
ödüncün tersidir; davranışsal sürümde ödüncün kendisidir.**

Sebep, iki sürümün farklı şeyi hesaplaması:

**Donanım sürümleri** `A + ~B + 1` yapıyor, yani `A − B + 2³²`.
`A ≥ B` ise sonuç 2³²'yi aşar ve taşıma çıkar; `A < B` ise çıkmaz.
Dolayısıyla `cout = 1` demek **"ödünç yok"** demektir.

**Davranışsal sürüm** `{cout, s} = a_i - b_i;` yazıyor. Verilog bu
ifadeyi 33 bit genişliğinde hesaplar; `A < B` ise sonuç negatif olur
ve 33 bitlik ikiye tümleyen gösteriminde en üst bit 1 çıkar.
Dolayısıyla `cout = 1` demek **"ödünç var"** demektir.

Tam ters.

> **Bu neden önemli.** Üç konfigürasyon "aynı modülün üç
> gerçeklenmesi" diye sunuluyor ve toplam bitleri gerçekten aynı. Ama
> `cout_o`'yu kullanan bir üst modül, `defines.vh`'deki tek satır
> değiştiğinde **sessizce yanlış çalışmaya başlar**. Derleyici uyarı
> vermez, simülasyon toplamları doğru gösterir, hata yalnızca taşıma
> bitine bakan kod yolunda ortaya çıkar.
>
> Bu, Bölüm 44.3'teki elde/taşma ayrımının pratikteki yansımasıdır:
> işaretsiz aritmetikte `cout` bir anlam, işaretli çıkarmada başka bir
> anlam taşır ve hangi sözleşmenin geçerli olduğunun belgelenmesi
> gerekir.

Deponun mevcut hâlinde `add_sub` başka bir modül tarafından
çağrılmıyor, dolayısıyla fiilen bir soruna yol açmıyor. Ama bu modül
Bölüm 63'te işlemcinin ALU'suna girseydi, yukarıdaki fark doğrudan
`beq` ve karşılaştırma buyruklarını etkilerdi.

## 53.5 Videoya özgü: RV32I'da çarpma yok

Hoca aritmetik devreleri anlatırken derste tasarlayacakları işlemcinin
**RV32I** temel buyruk kümesini kullandığını hatırlatıyor ve önemli
bir sınırı koyuyor: `I` uzantısında donanımsal çarpma ve bölme
**yoktur**; yalnızca toplama ve çıkarma desteklenir. Çarpmanın tek
buyrukla yapılabilmesi için `M` uzantısı gerekir. `M` olmadan da
derleyici, kaydırma ve toplama kullanarak çarpmayı uzun yoldan
yaptırabilir.

Bu, Yöntem ve Kaynaklar bölümünde fiilen gördüğümüz şeyin sözlü karşılığı: orada
`-march=rv32i` ile derlenen `c = a * b` satırı `__mulsi3` adlı bir
yazılım fonksiyonuna dönüşmüştü, `-march=rv32imc` ile tek `mul`
buyruğu olmuştu.

İkinci bir sözlü vurgu, donanım/yazılım işbirliği üzerine: işlemci 32
bitlik olduğu için sayılar 32 bitlik yazmaçlarda tutulur. 64 bitlik
sayılar toplanacaksa donanımı büyütmek gerekmez — derleyici sayıyı
parçalara ayırıp birden çok 32 bitlik yazmaçta sırayla işletir. Bu,
Bölüm 44.4'teki `long` tipinin RV32I'da neden iki yazmaca yayıldığını
açıklıyor.

---

**Bölüm 53 kaynak notu**

- **53.1** — `lecture05.pdf` s.4 (görsel olarak okundu). 2'ye tümleyen
  kuralı, dört bitlik adder/subtractor şeması ve Verilog kodu
  slayttadır. Slayttaki `add_sub` kodu deponun sürümünden farklıdır:
  slayt yalnızca ripple-carry gövdesini gösteriyor, depodaki dosya üç
  konfigürasyonlu (bkz. 12.4).
- **53.2** — s.5-10. Propagate/generate tanımları, dört denklem,
  grup denklemleri ve hiyerarşi şemaları slayttadır. `P = A^B = A|B`
  eşitliğinin gerekçesi de slayttan alınmıştır; `Sᵢ` hesabında bu
  eşitliğin geçerli olmadığı uyarısı bu kitabın eklemesidir.
  Kod, deponun `cla1.v`, `cla2.v` … `cla32.v` ve `prop_gen.v`
  dosyalarıyla karşılaştırıldı. 20.000 vektörlük denklik taraması ve
  slayttaki üç test vektörünün yeniden üretilmesi bu ortamda yapıldı.
- **53.3** — s.14-15 (Vivado ekran görüntüleri, görsel olarak okundu).
  RCA ve CLA satırlarındaki bütün ham değerler — LUT, slice, net,
  leaf cell, levels, logic/net/total delay — slayttaki sentez ve
  zamanlama raporlarından okunmuştur ve **bu ortamda
  doğrulanamamıştır** (Vivado yok). Üçüncü satır (`+` operatörü,
  81 LUT / 14.6 ns) **Ders 10'da videoda canlı gösterilmiştir**,
  slaytta yoktur. CARRY4 açıklaması ve "CLA en makul endüstri seçimi"
  değerlendirmesi **hocanın sözlü anlatımından**. Oranlar, frekans
  karşılıkları ve Bölüm 49.6 el hesabıyla karşılaştırma bu kitapta
  hesaplanmıştır. Diğer toplayıcı algoritmalarının listesi s.16'da.
- **53.4** — s.12-13 ve `week5/add_sub.v`, `defines.vh`. Header ve
  `ifdef` mekanizması slayttadır. Üç konfigürasyonun ayrı ayrı
  derlenip 20.000 vektörle sınanması ve `cout` sözleşmesi farkının
  saptanması bu kitaba özgüdür; slayt ve video bu farka değinmiyor.
- **53.5** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** `week5` klasöründeki CLA hiyerarşisi (`cla1`–`cla32`,
  `prop_gen`), `ripple_carry_adder.v` ve `add_sub.v`'nin üç
  konfigürasyonu derlendi ve çalıştırıldı ✔.
