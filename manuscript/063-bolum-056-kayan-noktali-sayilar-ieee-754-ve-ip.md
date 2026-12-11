# Bölüm 56 — Kayan Noktalı Sayılar: IEEE-754 ve IP Çekirdekleri

Bölüm 55 sabit noktalı gösterimi kurdu: nokta sabit, aralık dar,
donanım ucuz. Bu bölüm alternatifi işliyor — noktanın kaydığı,
aralığın çok geniş olduğu ve donanımın **pahalı** olduğu gösterimi.

## 56.1 Standardın kendisi

Slayttaki künye: **IEEE-754 floating-point standard**, ilk sürümü
1985, güncel sürümü 2019. İki temel format: single precision (32-bit)
ve double precision (64-bit).

> **Bölüm 43.5'teki düzeltmenin karşılığı burada.** `lecture01.pdf`
> s.43 ve `lecture06.pdf` s.6'da "Double Precision : 32-bit" yazıyordu
> ve bunun dizgi hatası olduğunu not düşmüştük. `lecture06.pdf` s.15
> doğrusunu veriyor: **Double precision (64-bit).** Bu bölümde
> doğru değerler kullanılıyor.

Hocanın sözlü olarak eklediği bağlam, standardın *neden* var
olduğuyla ilgili ve teknik değil endüstriyel: 1980'lerde Apple,
Microsoft ve Intel gibi şirketlerin kişisel bilgisayar pazarında
kullandığı farklı formatların yarattığı kargaşayı bitirmek için
kurulmuş. Bugün Samsung ya da Toshiba bir RAM ürettiğinde bunun
Lenovo anakartına sorunsuz oturmasının arkasında bu tür "sıkıcı"
standart dokümanları var.

Yazılım tarafındaki karşılığı da doğrudan: C ve C++'taki `float`
32-bit single precision, `double` ise 64-bit double precision
demektir. Bölüm 44.4'teki C tip tablosunun kayan noktalı satırları tam
olarak bunlardır.

## 56.2 Format: sign, exponent, mantissa

Bir IEEE-754 sayısı üç alandan oluşur:

```
 [ S ][    Exponent    ][           Mantissa            ]
   1          8                        23                  (single)
   1         11                        52                  (double)
```

- **Sign:** işaret biti. `0` pozitif, `1` negatif.
- **Exponent:** üs, **kaydırmalı (biased)** olarak saklanır. Single
  için bias 127, yani gerçek üsse 127 eklenir.
- **Mantissa:** ondalıklı kısım. Bilimsel gösterimde sayı
  `1.xxxxx × 2ⁿ` biçimine getirildiği için baştaki `1` saklanmaz
  (gizli bit).

### Örnek: 85.125

Slayt adım adım kuruyor, her adım bu kitapta doğrulandı:

```
85     = 1010101          0.125 = .001
85.125 = 1010101.001
Bilimsel gösterim → 1.010101001 × 2⁶

Sign             : 0
Biased exponent  : 127 + 6 = 133 = 10000101
Mantissa         : 010101001 (23 bite tamamla) = 01010100100000000000000

[0][10000101][01010100100000000000000] → 0x42AA4000
```

Python'ın IEEE-754 kodlaması aynı sonucu veriyor: `0x42AA4000` ✔

### Örnek: −0.75

```
0.75  = 0.110
Bilimsel gösterim → 1.10 × 2⁻¹

Sign             : 1
Biased exponent  : 127 − 1 = 126 = 01111110
Mantissa         : 10000000000000000000000

[1][01111110][10000000000000000000000] → 0xBF400000
```

Doğrulandı ✔

### Özel değerler ve format tablosu

Exponent alanının iki uç değeri sayı için kullanılmaz, özel anlamlara
ayrılmıştır:

| Sayı | Sign | Exponent | Fraction |
|------|------|----------|----------|
| 0 | X | `00000000` | sıfır |
| +∞ | 0 | `11111111` | sıfır |
| −∞ | 1 | `11111111` | sıfır |
| NaN | X | `11111111` | **sıfırdan farklı** |

Ve üç formatın karşılaştırması:

| Format | Toplam | Sign | Exponent | Fraction | Bias |
|--------|--------|------|----------|----------|------|
| Single | 32 | 1 | 8 | 23 | 127 |
| Double | 64 | 1 | 11 | 52 | 1023 |
| Quad | 128 | 1 | 15 | 112 | **16363** |

> **Slaytta bir hata.** Quad precision'ın bias değeri **16383**
> olmalıdır. Kural, bias = 2^(exponent biti − 1) − 1'dir:
> single için 2⁷−1 = 127 ✔, double için 2¹⁰−1 = 1023 ✔, quad için
> 2¹⁴−1 = **16383**. Slayttaki 16363, rakamların yer değiştirmesinden
> kaynaklanan bir dizgi hatası. İlk iki satır doğru, üçüncüsü değil.

Slayt ayrıca temsil edilebilecek en büyük single precision sayıyı bir
çevirici üzerinden gösteriyor: `0x7f7fffff = 3.40282346639 × 10³⁸`.
Doğrulandı — bu, C'deki `FLT_MAX` değeridir.

### Yuvarlama

Ayrı bir slayt, kayan noktalı gösterimin de bilgi kaybından muaf
olmadığını gösteriyor. Bir çevirici ekran görüntüsünde
`1.434213423` girildiğinde saklanan değer `1.4342133998870849609375`
oluyor ve dönüşüm hatası `−2.31 × 10⁻⁸` olarak raporlanıyor.

İkinci örnek daha çarpıcı: `3123712467129421.123412412412` girildiğinde
saklanan değer `3123712534511616`, dönüşüm hatası ise
**67 182 194.88**. Yani sayı büyüdükçe *mutlak* hata da büyür — çünkü
mantissa bit sayısı sabittir, temsil edilen aralık genişledikçe iki
komşu temsil edilebilir sayı arasındaki mesafe açılır.

Bu, Bölüm 55'teki sabit nokta ile aradaki asıl farkı gösteriyor:

| | Sabit nokta (Q1.15) | Kayan nokta (single) |
|---|---|---|
| Hassasiyet | mutlak, sabit (2⁻¹⁵) | göreli, sayının büyüklüğüne bağlı |
| Aralık | dar (−1, 1) | çok geniş (±3.4×10³⁸) |
| Yaklaşık ondalık basamak | ~4.8 | ~7.2 |

Double precision'da mantissa 52 bit, yani yaklaşık **16 ondalık
basamak** hassasiyet.

Hocanın 64 bitin neden gerektiğine dair sözlü örneği tam bu noktaya
oturuyor: petrol sondajında bir damarı yakalamak ya da uzaydaki bir
uydunun yörünge hesabı gibi, çok sayıda iterasyon ve yüksek hassasiyet
gerektiren işlerde küçük bir yuvarlama hatası birikerek felakete
dönüşebilir. 32 bitin ~7 basamağı yetmez, mecburen çok daha pahalı
64-bit donanım kullanılır.

## 56.3 Kayan noktalı aritmetik

Slaytlar toplama ve çarpmayı birer örnekle gösteriyor.

**Toplama — `7.875 + 0.1875`:**

```
7.875  : 111.111 = 1.11111 × 2²
0.1875 : 0.0011  = 1.1     × 2⁻³
```

Toplama için önce üsleri eşitlemek gerekir — küçük üslü sayı, üssü
büyüğe eşitlenene kadar sağa kaydırılır. Sonuç: **49.0625**.

**Çarpma — `0.5 × (−0.4375)`:**

```
0.5    : 0.1    = 1.0  × 2⁻¹
0.4375 : 0.0111 = 1.11 × 2⁻²

Üsleri topla     : −1 + (−2) = −3
Mantisleri çarp  : 1.0 × 1.11 = 1.11
Sonuç            : −1.11 × 2⁻³ = −0.21875

[1][01111100][11000000000000000000000] → 0xBE600000
```

Doğrulandı ✔ — hem ondalık sonuç hem 32 bitlik kodlama tutuyor.

Aradaki asimetri dikkate değer: **çarpma toplamadan daha kolay.**
Çarpmada üsler toplanır, mantisler çarpılır, bitti. Toplamada önce
üsleri eşitlemek için kaydırma, sonra toplama, sonra sonucu tekrar
normalize etmek için ikinci bir kaydırma gerekir. Tam sayı
aritmetiğinde durum tam tersiydi (Bölüm 53 vs 13).

## 56.4 IP çekirdekleri: hazır donanım kullanmak

Kayan noktalı bir birimi sıfırdan yazmak zahmetli. Slaytlar iki açık
kaynak seçenek gösteriyor:

- `github.com/dawsonjon/fpu`
- `opencores.org/projects/fpu`

Ama dersin izlediği yol farklı: **Vivado IP Catalog**'daki hazır
`Floating-Point` bloğunu kullanmak.

Hocanın buna verdiği ad **black box (kara kutu)**: içindeki Verilog
kodu görünmüyor, ama Xilinx bunu ücretsiz bir donanım bloğu olarak
sağlıyor ve dokümantasyonuna güvenilerek kullanılıyor. Bu, sektörde
IP (Intellectual Property) çekirdeklerinin kullanım biçiminin
kendisi.

Slayttaki yapılandırma ekranından okunanlar:

- **Operation Selection:** Add/Subtract, "Both" seçili
- **Flow Control:** Blocking
- **Optimize Goal:** Resources

Blok, işlemi bir kontrol sinyaliyle seçiyor:

| İşlem | `s_axis_operation_tdata(5:0)` |
|-------|------------------------------|
| Add | `000000` |
| Subtract | `000001` |
| Less Than | `001100` |
| Equal | `010100` |
| Greater Than | `100100` |
| Not Equal | `101100` |

Arayüz **AXI-Stream**: her giriş için `tvalid`/`tready`/`tdata`
üçlüsü, çıkış için `m_axis_result_tvalid`/`tdata`. Bu, blok
boru hatlı olduğu ve sonucun birkaç çevrim sonra hazır olacağı
anlamına gelir — sonucun ne zaman geçerli olduğunu `tvalid` söyler.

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

Kayan noktalı toplama, en pahalı tam sayı toplayıcıdan **2.5 kat**,
en ucuzundan **6.4 kat** daha fazla LUT harcıyor — üstelik tam sayı
sürümlerinin hiçbirinde bulunmayan 455 flip-flop ve 2 DSP bloğu da
kullanıyor. Flip-flop sayısının bu kadar yüksek olması, bloğun boru
hatlı olduğunu gösteriyor: işlem tek çevrimde bitmiyor.

**Bu tablo dersin ilerisi için belirleyici.** Hoca dersi kapatırken
tam olarak bunu gerekçe gösteriyor: kayan noktalı donanım çok
maliyetli olduğu için tasarlayacakları işlemcide **RV32I** temel
buyruk kümesi kullanılacak — yani yalnızca tam sayı. `F` ve `D`
uzantıları (single ve double precision kayan nokta) kapsam dışı.

## 56.5 `fpu.v`: sarmalayıcı modül ve bu kitaptaki doğrulaması

Deponun `week6/fpu.v` dosyası, IP bloğunu kullanılabilir hâle getiren
bir sarmalayıcı. Üç veri yolunu (`a`, `b`, `op`) ayrı ayrı
yükleyebiliyor ve her yükleme için tek çevrimlik bir `valid` darbesi
üretiyor:

```verilog
always @(posedge clk) begin
    if (!rstn) begin
        a <= 0; b <= 0; op <= 0;
        a_valid <= 0; b_valid <= 0; op_valid <= 0;
    end
    else begin
        a_valid  <= 0;      // varsayılan: darbe bir çevrim sürer
        b_valid  <= 0;
        op_valid <= 0;
        if (load_a_i)  begin a  <= a_i;  a_valid  <= 1; end
        if (load_b_i)  begin b  <= b_i;  b_valid  <= 1; end
        if (load_op_i) begin op <= op_i; op_valid <= 1; end
    end
end
```

Kalıp öğretici: `valid` sinyalleri bloğun başında sıfırlanıyor, sonra
koşullu olarak 1 yapılıyor. Nonblocking atama sayesinde son atama
kazanıyor, dolayısıyla `valid` yalnızca yükleme çevriminde 1 oluyor.
Bölüm 50'daki nonblocking atama tartışmasının pratik bir kullanımı.

### Depoda olmayan parça

Bu modül tek başına **derlenmiyor**:

```
fpu.v:22: error: Unknown module type: fp_addsub
*** These modules were missing:
        fp_addsub referenced 1 times.
```

Sebebi Yöntem ve Kaynaklar bölümünde işaretlenmişti: `fp_addsub`, Vivado IP
Catalog'un ürettiği bir bloktur ve depoda yalnızca `.xci`
yapılandırma dosyası vardır, Verilog kaynağı yoktur. Kara kutu olması
tam da bu demek.

### Bu kitap için yazılan yerine-koyma modeli

Modülün çevresindeki mantığı — yükleme, `valid` üretimi, `ready`
bekleme — çalıştırılabilir kılmak için bu kitap için **davranışsal bir
yerine-koyma (stand-in) modeli** yazıldı: `fp_addsub_model.v`. Model,
AXI-Stream el sıkışmasını ve IEEE-754 single precision toplama/
çıkarmasını taklit ediyor; dört çevrimlik bir boru hattı içeriyor.
Modülün tam kaynak kodu **Ek G.1'dedir**; şöyle çalıştırılır:

```bash
iverilog -g2005 -o fpu.out week6/fpu.v week6/tb_fpu.v fp_addsub_model.v
./fpu.out
```

Deponun kendi testbench'i (`tb_fpu.v`) bu modelle çalıştırıldı.
Testbench'in kullandığı iki değer dikkat çekici: `32'h40fc0000` ve
`32'h3e400000` — yani **7.875 ve 0.1875**, slayt 21'deki çözümlü
toplama örneğinin tam olarak kendisi.

```
   op   out_o (hex)   ondalık   beklenen
    0    41010000     8.0625    8.0625  (7.875 + 0.1875)
    1    40f60000     7.6875    7.6875  (7.875 − 0.1875)
```

Her iki işlem de doğru sonuç veriyor ve toplama sonucu slayttaki
çözümle birebir örtüşüyor.

> **Bu doğrulamanın sınırı.** Yerine-koyma modeli gerçek Xilinx IP'si
> değildir. Boru hattı derinliği, yuvarlama modu ve özel değer
> (NaN/Inf/subnormal) davranışı birebir modellenmemiştir. Doğrulanan
> şey `fpu.v`'nin **çevre mantığıdır**: yükleme kalıbı, `valid`
> darbeleri ve `ready` ile senkronizasyon doğru çalışıyor. IP'nin
> kendi iç davranışı bu ortamda doğrulanamaz.

## 56.6 Videoya özgü: Vivado ödevi

Hoca bu derste Piazza üzerinden bir ödev duyuruyor. İçeriği:

1. Kendi bilgisayarlarına Vivado kurmak,
2. Floating-Point IP'sini kullanarak bir toplama devresi oluşturmak,
3. Hocanın vereceği testbench kodunu çalıştırmak,
4. OBS Studio gibi bir ekran yazmaçla simülasyonu çalıştırdıklarını
   gösteren bir video çekip göndermek.

Bu, dersin ikinci resmî ödevi (birincisi Bölüm 48.6'daki RISC-V
toolchain ödeviydi) ve ikisi de aynı mantığı taşıyor: aracı fiilen
kurup çalıştırmak, sonucu kanıtlamak.

---

**Bölüm 56 kaynak notu**

- **56.1** — `lecture06.pdf` s.15. IEEE'nin kuruluş bağlamı, RAM/anakart
  örneği ve C'deki `float`/`double` karşılığı **hocanın sözlü
  anlatımından**. Bölüm 43.5'teki dizgi hatası düzeltmesinin
  dayanağı da bu slayttır.
- **56.2** — s.16-19 (s.18 ve s.19 görsel olarak okundu). `85.125` ve
  `−0.75` örneklerinin bütün adımları, özel değerler tablosu, format
  tablosu ve `0x7f7fffff` değeri slayttadır; hepsi bu kitapta
  bağımsız olarak yeniden hesaplandı. **Quad precision bias hatası
  (16363 → 16383) bu kitapta saptanmıştır.** Yuvarlama örnekleri
  s.19'daki çevirici ekran görüntülerinden okundu; ondalık basamak
  karşılaştırması bu kitapta hesaplandı.
- **56.3** — s.20-22. Her iki örnek de slayttadır ve doğrulandı.
  "Çarpma toplamadan kolaydır" gözlemi bu kitabın eklemesidir.
- **56.4** — s.23-27 (s.25-27 görsel olarak okundu). Açık kaynak FPU
  bağlantıları, IP yapılandırma ekranı, işlem kodu tablosu ve kaynak
  raporu slayttadır; kaynak değerleri **bu ortamda
  doğrulanamamıştır** (Vivado yok). Bölüm 53.3 ile karşılaştırma
  tablosu ve kat hesapları bu kitapta yapılmıştır. "Black box"
  adlandırması ve IP'ye güven vurgusu **hocanın sözlü anlatımından**.
- **56.5** — s.27 ve `week6/fpu.v`, `tb_fpu.v`. Derleme hatası bu
  ortamda üretildi. **`fp_addsub_model.v` bu kitap için yazılmıştır**
  ve depoda ya da derste karşılığı yoktur; sınırları yukarıda
  belirtilmiştir. Kaynak kodu Ek G.1'dedir. Testbench'teki hex değerlerin slayt 21'deki örnekle
  aynı olduğu bu kitapta saptandı.
- **56.6** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** `week6/fpu.v` ◐ — depoda olduğu gibi derlenmez;
  yalnızca bu kitap için yazılan yerine-koyma modeliyle çalıştırılabildi.
