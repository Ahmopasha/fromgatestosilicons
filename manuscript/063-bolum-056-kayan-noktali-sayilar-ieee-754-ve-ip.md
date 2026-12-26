# Bölüm 56 — Kayan Noktalı Sayılar: IEEE-754 ve IP Çekirdekleri

Bölüm 55 sabit noktalı gösterimi kurdu: nokta sabit, aralık dar,
donanım ucuz. Bu bölüm alternatifi işliyor — noktanın kaydığı,
aralığın çok geniş olduğu ve donanımın **pahalı** olduğu gösterimi.

## 56.1 Standardın kendisi

Slayttaki künye: **IEEE-754 floating-point standard**, ilk sürümü
1985, güncel sürümü 2019. Bu bölümde standardın en yaygın iki ikili
biçimi ele alınıyor: single precision (32-bit; güncel standarttaki
adıyla binary32) ve double precision (64-bit; binary64).

> **Bölüm 43.5'teki düzeltmenin karşılığı burada.** Bölüm 43.5'te
> belirtildiği gibi, ders notlarının bazı sayfalarında double precision
> için 32-bit yazması dizgi hatasıdır; doğrusu 64-bit'tir. Bu bölümde
> doğru değerler kullanılıyor.

Hocanın sözlü olarak eklediği bağlam, standardın *neden* var
olduğuyla ilgili ve teknik değil endüstriyel: farklı üreticilerin
birbiriyle uyumsuz kayan nokta biçimlerinin yarattığı kargaşayı
bitirmek için hazırlanmış. Bugün bir üreticinin RAM modülünün başka bir
üreticinin anakartına sorunsuz oturmasının arkasında da bu tür "sıkıcı"
standart dokümanları var.

Yazılım tarafındaki karşılığı da doğrudan: yaygın platformların
neredeyse tümünde C ve C++'taki `float` 32-bit single precision,
`double` ise 64-bit double precision'dır; dil standardı bunu zorunlu
kılmaz. Bölüm 44.4'teki C tip tablosunun kayan noktalı satırları
bunlardır.

## 56.2 Format: sign, exponent, mantissa

İkili (binary) bir IEEE-754 sayısı üç alandan oluşur:

```
 [ S ][    Exponent    ][           Mantissa            ]
   1          8                        23                  (single)
   1         11                        52                  (double)
```

- **Sign:** işaret biti. `0` pozitif, `1` negatif.
- **Exponent:** üs, **kaydırmalı (biased)** olarak saklanır. Single
  için bias 127, yani gerçek üsse 127 eklenir.
- **Mantissa** (tablolarda *Fraction*): ikili noktanın sağındaki kesir
  bitleri. Normalize sayılarda sayı `1.xxxxx × 2ⁿ` biçimine getirildiği
  için baştaki `1` saklanmaz (gizli bit); hesap yapılırken yeniden başa
  eklenir.

### Örnek: 85,125

Slayt adım adım kuruyor:

```
85     = 1010101          0,125 = 0,001
85,125 = 1010101,001
Bilimsel gösterim → 1,010101001 × 2⁶

Sign             : 0
Biased exponent  : 127 + 6 = 133 = 10000101
Mantissa         : 010101001 (23 bite tamamla) = 01010100100000000000000

[0][10000101][01010100100000000000000] → 0x42AA4000
```

### Örnek: −0,75

```
0,75  = 0,110
Bilimsel gösterim → 1,10 × 2⁻¹

Sign             : 1
Biased exponent  : 127 − 1 = 126 = 01111110
Mantissa         : 10000000000000000000000

[1][01111110][10000000000000000000000] → 0xBF400000
```

### Özel değerler ve format tablosu

Exponent alanının iki uç değeri normalize sayılar için kullanılmaz;
sıfır, subnormal sayılar, sonsuz ve NaN gösterimlerine ayrılmıştır:

| Sayı | Sign | Exponent | Fraction |
|------|------|----------|----------|
| 0 | X | `00000000` | sıfır |
| Subnormal | X | `00000000` | sıfırdan farklı |
| +∞ | 0 | `11111111` | sıfır |
| −∞ | 1 | `11111111` | sıfır |
| NaN | X | `11111111` | **sıfırdan farklı** |

Subnormal sayılarda gizli bit 1 değil 0'dır ve üs single için −126
alınır; Sign sütunundaki X, sıfırın da +0 ve −0 olarak iki biçimde
kodlanabildiği anlamına gelir.

Ve üç formatın karşılaştırması:

| Format | Toplam | Sign | Exponent | Fraction | Bias |
|--------|--------|------|----------|----------|------|
| Single | 32 | 1 | 8 | 23 | 127 |
| Double | 64 | 1 | 11 | 52 | 1.023 |
| Quad | 128 | 1 | 15 | 112 | 16.383 |

> **Slaytta bir hata.** Slayttaki tabloda quad precision bias değeri
> 16.363 olarak geçer; doğrusu 16.383'tür. Kural,
> bias = 2^(exponent biti − 1) − 1'dir: single için 2⁷−1 = 127, double
> için 2¹⁰−1 = 1.023, quad için 2¹⁴−1 = 16.383. Slayttaki değer büyük
> olasılıkla bir dizgi hatasıdır (8 yerine 6 yazılmış).

Slayt ayrıca temsil edilebilecek en büyük single precision sayıyı bir
çevirici üzerinden gösteriyor: `0x7f7fffff = 3,40282346639 × 10³⁸`.
Bu, C'deki `FLT_MAX` değeridir.

### Yuvarlama

Ayrı bir slayt, kayan noktalı gösterimin de bilgi kaybından muaf
olmadığını gösteriyor. Bir çevirici ekran görüntüsünde
`1.434213423` girildiğinde saklanan değer `1.4342133998870849609375`
oluyor ve dönüşüm hatası `−2,31 × 10⁻⁸` olarak raporlanıyor.

İkinci örnek daha çarpıcı: `3123712467129421.123412412412` girildiğinde
saklanan değer `3123712534511616`, dönüşüm hatası ise
**+67.382.194,88**. Yani sayı büyüdükçe olası *mutlak* hatanın üst
sınırı da büyür; çünkü mantissa bit sayısı sabittir ve sayının üssü
arttıkça iki komşu temsil edilebilir sayı arasındaki mesafe açılır.

Bu, Bölüm 55'teki sabit nokta ile aradaki asıl farkı gösteriyor:

| | Sabit nokta (Q1.15, 16 bit) | Kayan nokta (single, 32 bit) |
|---|---|---|
| Hassasiyet | mutlak, sabit (2⁻¹⁵) | göreli hassasiyet yaklaşık sabit (~2⁻²³); mutlak adım sayının büyüklüğüyle büyür |
| Aralık | dar: [−1, 1) | çok geniş (±3,4×10³⁸) |
| Yaklaşık ondalık basamak | ~4,5 | ~7,2 |

Basamak sayıları farklı bit genişliklerine aittir; aynı 32 bitle Q1.31
tam ölçekte yaklaşık 9,3 basamak verir. Kayan noktanın asıl kazancı
basamak sayısı değil, aralıktır.

Double precision'da saklanan 52 bit, gizli bitle birlikte 53 bit eder;
bu da yaklaşık 16 ondalık basamak hassasiyet demektir.

Hocanın 64 bitin neden gerektiğine dair sözlü örneği tam bu noktaya
oturuyor: petrol sondajında bir damarı yakalamak ya da uzaydaki bir
uydunun yörünge hesabı gibi, çok sayıda iterasyon ve yüksek hassasiyet
gerektiren işlerde küçük bir yuvarlama hatası birikerek felakete
dönüşebilir. Bu tür işlerde 32 bitin yaklaşık 7 basamağı yetersiz
kalabilir; o zaman daha fazla donanım kaynağı gerektiren 64-bit
aritmetik tercih edilir. 64 bit hata birikimini yok etmez, ama belirgin
biçimde küçültür.

## 56.3 Kayan noktalı aritmetik

Slaytlar toplama ve çarpmayı birer örnekle gösteriyor.

**Toplama — `7,875 + 0,1875`:**

```
7,875  : 111,111 = 1,11111 × 2²
0,1875 : 0,0011  = 1,1     × 2⁻³

Üsleri eşitle    : üs farkı 2 − (−3) = 5 → 5 bit sağa kaydır: 1,1 × 2⁻³ = 0,000011 × 2²
Topla            : 1,111110 + 0,000011 = 10,000001 (× 2²)
Normalize et     : 1,0000001 × 2³ = 1000,0001₂ = 8,0625
Yuvarla          : gerekmez (sonuç 23 bite sığıyor)

[0][10000010][00000010000000000000000] → 0x41010000
```

Toplama için önce üsleri eşitlemek gerekir — küçük üslü sayı, üssü
büyüğe eşitlenene kadar sağa kaydırılır. Sonuç: **8,0625**.

**Çarpma — `0,5 × (−0,4375)`:**

```
0,5    : 0,1    = 1,0  × 2⁻¹
0,4375 : 0,0111 = 1,11 × 2⁻²

Üsleri topla     : −1 + (−2) = −3
Mantisleri (gizli bit dahil) çarp : 1,0 × 1,11 = 1,11
Sonuç            : −1,11 × 2⁻³ = −0,21875

[1][01111100][11000000000000000000000] → 0xBE600000
```

Aradaki asimetri dikkate değer: çarpmanın adımları daha düzdür.
İşaretler XOR'lanır, üsler toplanır (kaydırmalı üslerde bias bir kez
çıkarılır), gizli bit dahil mantisler çarpılır, sonuç gerekirse bir bit
kaydırılarak normalize edilir ve yuvarlanır. Toplamada ise önce değişken
miktarda hizalama kaydırması, sonra toplama, sonra yeniden normalizasyon
ve yuvarlama gerekir. Buna karşılık 24×24 bitlik mantis çarpıcısı alan bakımından
pahalıdır. Tam sayı aritmetiğinde ise toplama (Bölüm 53) çarpmadan
(Bölüm 54) daha basittir.

## 56.4 IP çekirdekleri: hazır donanım kullanmak

Kayan noktalı bir birimi sıfırdan yazmak zahmetli. Slaytlar iki açık
kaynak seçenek gösteriyor:

- `github.com/dawsonjon/fpu`
- `opencores.org/projects/fpu`

Ama dersin izlediği yol farklı: **Vivado IP Catalog**'daki hazır
`Floating-Point` bloğunu kullanmak.

Hocanın buna verdiği ad **black box (kara kutu)**: içindeki kaynak
kodu (RTL) okunabilir biçimde verilmiyor, ama Xilinx bunu ücretsiz bir donanım bloğu olarak
sağlıyor ve dokümantasyonuna güvenilerek kullanılıyor. Bu, sektörde
IP (Intellectual Property) çekirdeklerinin yaygın kullanım
biçimlerinden biridir; kaynak kodu açık teslim edilen IP'ler de vardır.

Slayttaki yapılandırma ekranından okunanlar:

- **Operation Selection:** Add/Subtract, "Both" seçili
- **Flow Control:** Blocking — IP, bir işlemi başlatmak için gerekli tüm
  giriş kanallarından (a, b, işlem kodu) veri gelmesini bekler; 56.5'te
  girişlerin ayrı çevrimlerde yüklenebilmesi buna dayanır. Verilog'daki
  blocking atamayla ilgisi yoktur.
- **Optimize Goal:** Resources

Blok, işlemi bir kontrol sinyaliyle seçiyor; kod, 8 bitlik portun alt 6
bitindedir. Tablo, IP'nin işlem kodlarından bir bölümünü gösterir (tam
liste IP belgesindedir); bu bölümdeki Add/Subtract yapılandırmasında
yalnızca ilk iki satır geçerlidir, karşılaştırma kodları IP Compare
olarak yapılandırıldığında kullanılır.

| İşlem | `s_axis_operation_tdata[5:0]` |
|-------|------------------------------|
| Add | `000000` |
| Subtract | `000001` |
| Less Than | `001100` |
| Equal | `010100` |
| Greater Than | `100100` |
| Not Equal | `101100` |

Arayüz **AXI-Stream**'dir: bir kanalda veri, `tvalid` ve `tready` aynı
saat kenarında 1 olduğunda aktarılır. Bu yapılandırmada sonuç kanalında
`tready` yoktur; sonucun ne zaman geçerli olduğunu
`m_axis_result_tvalid` bildirir; bu yüzden bloğu kullanan devre
gecikmeyi önceden bilmek zorunda kalmaz. Bloğun kaç çevrim gecikeceği
arayüzden değil, IP yapılandırmasından gelir.

### Maliyet

Slayttaki kaynak raporu, tek bir 32-bitlik kayan noktalı
toplayıcı/çıkarıcı için:

| Kaynak | Kullanım |
|--------|----------|
| LUT | **204** |
| LUTRAM | 13 |
| FF | **455** |
| DSP | 2 |
| IO | 103 |
| BUFG | 1 |

Bunu Bölüm 53.3'teki **tam sayı** toplayıcılarla karşılaştırmak
gerekiyor:

| Gerçeklenme | LUT | FF | DSP |
|-------------|-----|-----|-----|
| 32-bit tam sayı, ripple-carry | 32 | 0 | 0 |
| 32-bit tam sayı, CLA | 61 | 0 | 0 |
| 32-bit tam sayı, `+` operatörü | 81 | 0 | 0 |
| **32-bit kayan nokta, Xilinx IP** | **204** | **455** | **2** |

Kayan nokta satırı slayttaki Vivado kestirim (estimation) raporundandır
ve `fpu` sarmalayıcısını (56.5) da içerir; tam sayı satırları Bölüm 53.3'teki,
aynı aygıt (Artix-7 xc7a100tcsg324-1) için alınmış Vivado implementation
sonuçlarıdır, `+` satırı ise yalnızca videoda gösterilmiş, doğrulanamamış
bir değerdir. Ayrıca IP akış denetimi ve boru hattı yazmaçları içerir,
tam sayı toplayıcılar ise yalın kombinasyonel devredir; bu yüzden oranlar
yalnızca kabaca fikir verir. Yine de kayan nokta bloğu, doğrulanmış
ripple-carry ve CLA satırlarına göre belirgin biçimde daha çok LUT
(yaklaşık 3 ila 6 kat), ek olarak yüzlerce FF ve 2 DSP bloğu kullanıyor.
Flip-flop sayısının bu kadar yüksek olması, blokta boru hattı yazmaçları bulunduğuna işaret ediyor;
ancak yazmaçların en çok 75'i sarmalayıcıya aittir (iki 32 bitlik giriş,
8 bitlik işlem kodu ve üç `valid` yazmacı: 32 + 32 + 8 + 3), bir bölümü de
akış denetimi mantığına ait olabilir. Kestirimdeki IO sayısı (103),
`fpu.v`'nin port bitlerinin toplamından (110) biraz azdır; rapor bu farkı
açıklamaz, kullanılmayan bitler budanmış olabilir.

**Bu tablo dersin ilerisi için belirleyici.** Hoca dersi kapatırken
tam olarak bunu gerekçe gösteriyor: kayan noktalı donanım çok
maliyetli olduğu için tasarlayacakları işlemcide **RV32I** temel
buyruk kümesi kullanılacak — yani yalnızca tam sayı. `F` ve `D`
uzantıları (single ve double precision kayan nokta) kapsam dışı.

## 56.5 `fpu.v`: sarmalayıcı modül ve bu kitaptaki doğrulaması

Deponun `verilog/week6/fpu.v` dosyası, IP bloğunu kullanılabilir hâle getiren
bir sarmalayıcı. Sarmalayıcı, IP'nin sonuç verisini `out_o`,
`m_axis_result_tvalid` sinyalini ise `ready_o` çıkışına aktarır;
`ready_o`, adına karşın AXI-Stream'deki `tready` değildir, sonucun geçerli
olduğunu bildirir. Üç veri yolunu (`a`, `b`, `op`) ayrı ayrı
yükleyebiliyor ve yükleme sinyalinin 1 olduğu her çevrim için, izleyen
çevrimde `valid` üretiyor:

```verilog
always @(posedge clk) begin
    if (!rstn) begin
        a <= 0; b <= 0; op <= 0;
        a_valid <= 0; b_valid <= 0; op_valid <= 0;
    end
    else begin
        a_valid  <= 0;      // varsayılan: 0
        b_valid  <= 0;
        op_valid <= 0;
        if (load_a_i)  begin a  <= a_i;  a_valid  <= 1; end
        if (load_b_i)  begin b  <= b_i;  b_valid  <= 1; end
        if (load_op_i) begin op <= op_i; op_valid <= 1; end
    end
end
```

Kalıp öğretici: `valid` sinyalleri bloğun başında sıfırlanıyor, sonra
koşullu olarak 1 yapılıyor. Aynı `always` bloğunda aynı yazmaca yapılan
atamalardan sonuncusu geçerlidir; bu yüzden baştaki varsayılan 0 ataması,
koşul sağlandığında 1 ile ezilir. Yükleme sinyali tek çevrim 1
tutulduğunda `valid` de yüklemeyi izleyen saat çevriminde, bir çevrim
boyunca 1 olur; yükleme sinyali daha uzun tutulursa `valid` de o kadar
çevrim 1 kalır; bu sırada giriş verisi değişmiyorsa aynı veri birden çok
kez aktarılır. Kalıp bir kenar algılayıcı değildir. Nonblocking atama ise sağ tarafların önce
okunmasını, yazmaçların bundan sonra birlikte güncellenmesini sağlar;
aynı saat kenarında çalışan öteki bloklar eski değeri görür. Bu, Bölüm
50'deki nonblocking atama tartışmasının pratik bir kullanımıdır.

Bu `valid` üretme kalıbı yalnızca `valid`'in 1 olduğu her çevrimde
`tready`'nin de 1 olduğu güvence altındaysa çalışır; genel bir AXI-Stream
kaynağında `tvalid` ve `tdata`, `tvalid && tready` görülene kadar
korunmalıdır, yoksa veri kaybolur. `fpu.v` girişlerin `tready` portlarını
bağlamaz, girişlerin her zaman hazır olduğunu varsayar; bu, modülün bir
sınırlamasıdır.

### Depoda olmayan parça

Bu modül tek başına **derlenmiyor**. Icarus Verilog 12.0'ın verdiği
hata:

```
fpu.v:22: error: Unknown module type: fp_addsub
*** These modules were missing:
        fp_addsub referenced 1 times.
```

Sebebi Yöntem ve Kaynaklar bölümünde işaretlenmişti: `fp_addsub`, Vivado IP
Catalog'un ürettiği bir bloktur ve depoda yalnızca `.xci`
yapılandırma dosyası vardır, Verilog kaynağı yoktur. Simülasyon ve sentez
dosyaları bu yapılandırmadan Vivado içinde üretilir; bu yüzden modül
Vivado olmadan doğrudan derlenemez.

### Bu kitap için yazılan yerine-koyma modeli

Modülün çevresindeki mantığı — yükleme, `valid` üretimi ve testbench'in
sonucu `ready_o` ile beklemesi — çalıştırılabilir kılmak için bu kitap için **davranışsal bir
yerine-koyma (stand-in) modeli** yazıldı: `fp_addsub_model.v`. Model,
AXI-Stream arayüzünü ve IEEE-754 single precision toplama/
çıkarmasını basitleştirilmiş biçimde taklit ediyor; dört çevrimlik bir boru hattı içeriyor.
Modelin tam kaynak kodu **Ek G.1'dedir**; `fpu.v` ve testbench ile
birlikte şöyle derlenip çalıştırılır:

```bash
iverilog -g2005 -o fpu.out verilog/week6/fpu.v verilog/week6/tb_fpu.v fp_addsub_model.v
./fpu.out
```

Deponun kendi testbench'i (`verilog/week6/tb_fpu.v`) bu modelle
çalıştırılabilir. Testbench'in kullandığı iki değer dikkat çekici:
`32'h40fc0000` ve `32'h3e400000` — yani **7,875 ve 0,1875**, 56.3'teki
çözümlü toplama örneğinin kendisi. `tb_fpu.v` yalnızca `ready_o`'nun
yükselen kenarını bekler ve `$finish` ile biter. Bu iki komut ekrana
sonuç yazmaz. Değerleri görmek için testbench'in bir kopyasına
`initial begin $dumpfile("fpu.vcd"); $dumpvars(0, tb_fpu); end`
satırı eklenebilir; oluşan `fpu.vcd` dosyası bir dalga formu
görüntüleyicisiyle (ör. GTKWave) açılır. `out_o`, eklenecek bir
`$display` ile de gözlenebilir. Bu yolla yapılan simülasyonda iki
işlemin sonucu (özet tablo; testbench'in kendi ekran çıktısı değildir):

| `op` | işlem | `out_o` (hex) | ondalık karşılığı |
|------|-------|------------------------|-------------------|
| 0 | 7,875 + 0,1875 | `41010000` | 8,0625 |
| 1 | 7,875 − 0,1875 | `40f60000` | 7,6875 |

Toplama sonucu, 56.3'teki çözümlü örnekle birebir örtüşüyor. Aynı iki
değer, `lecture06.pdf`'in 28. sayfasında gerçek Xilinx IP'siyle alınmış
Vivado dalga formunda da `out_o` üzerinde görülür.

> **Bu doğrulamanın sınırı.** Yerine-koyma modeli gerçek Xilinx IP'si
> değildir. Boru hattı derinliği, yuvarlama modu ve özel değer
> (NaN/Inf/subnormal) davranışı birebir modellenmemiştir. Model,
> `fpu.v`'nin **çevre mantığını** (yükleme kalıbı, `valid` darbeleri,
> sonucun `ready_o` ile beklenmesi) testbench'in koşullarında, `tready`
> 1 varsayılarak denemeye yarar; IP'nin iç davranışını doğrulamaz.

## 56.6 Vivado ödevi

Bu kısım slaytlarda yer almaz; hocanın derste sözlü olarak duyurduğu
konudur. Hoca bu derste Piazza üzerinden bir ödev duyuruyor. İçeriği:

1. Kendi bilgisayarlarına Vivado kurmak,
2. Floating-Point IP'sini kullanarak bir toplama devresi oluşturmak,
3. Hocanın vereceği testbench kodunu çalıştırmak,
4. OBS Studio gibi bir ekran kayıt yazılımıyla simülasyonu
   çalıştırdıklarını gösteren bir video çekip göndermek.

Bu, dersin ikinci resmî ödevi (birincisi Bölüm 48.6'daki RISC-V
toolchain ödeviydi) ve ikisi de aynı mantığı taşıyor: aracı fiilen
kurup çalıştırmak, sonucu kanıtlamak.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture)
serisinin 12. dersine dayanır; slaytlar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture06.pdf ders notundan, kodlar aynı deponun
verilog/week6 klasöründendir.*
