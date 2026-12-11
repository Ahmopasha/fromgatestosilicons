# Yöntem ve Kaynaklar

Bu bölüm, beş kısmın her birinin nasıl yazıldığını, hangi kaynaklara
dayandığını ve doğrulama işaretlerinin ne anlama geldiğini anlatır.

## Kısım I — MANTIKSAL DEVRE TASARIMI

## 0.1 Bu Kitap Neden Koda Bu Kadar Ağırlık Veriyor

Kursun bu dönemki (2022 Güz) işleniş biçimi, önceki dönemlerden bilinçli
olarak farklı: hoca, geçmiş dönemlerin aşırı teorik ve kağıt-kalem ağırlıklı
anlatımının aksine, bu sefer dersi ve laboratuvarları doğrudan **Verilog
HDL** üzerinden, pratik odaklı yürüteceğini dersin ilk videosunda açıkça
belirtiyor. Bu kitabın kod-anotasyonlu bir referans olarak kurgulanması bu
yüzden kursun kendi karakterine uygun bir seçim — video anlatımını taklit
etmiyor, onunla aynı yöne bakıyor.

Pratik: Live/hands-on Verilog laboratuvar kısmı 3. haftadan itibaren
devreye giriyor. İlk iki hafta (bu bölümün de konusu olan) sayı sistemleri,
taban aritmetiği ve işaretli sayı gösterimi gibi kodsuz, saf matematiksel
temelleri kapsıyor.

## 0.2 Sayısal Tasarımın Kısa Tarihçesi

Dersin arka planı olarak faydalı bir zaman çizelgesi:

| Yıl | Olay |
|---|---|
| 1947 | İlk transistör — J. Bardeen, W. Brattain, W. Shockley (1956 Nobel Fizik Ödülü) |
| 1958 | İlk çalışan tümleşik devre (faz kaydırmalı osilatör) — Jack Kilby (2000 Nobel Fizik Ödülü) |
| 1960'lar | BJT'den MOSFET teknolojisine geçiş |
| 1965 | Moore Yasası — Gordon Moore, transistör sayısının ~18 ayda bir ikiye katlandığını gözlemliyor |
| 1980'ler | CMOS (Complementary MOS) yaygınlaşıyor |
| 1985 | İlk FPGA — Xilinx XC2064 (64 CLB, 3-girişli çift LUT) |
| 2011 | Zynq SoC (FPGA + işlemci tek yongada) |
| 2022 | Versal ailesi (7nm) |

İki büyük FPGA üreticisi Xilinx (şimdi AMD bünyesinde) ve Altera (şimdi
Intel); Microsemi (Microchip) ve Lattice diğer oyuncular.

**Hocanın notu:** Bu alana ilgi duyanlar için, öğrencilik yıllarından
itibaren TEKNOFEST Çip Tasarım Yarışması gibi yarışmalarla kendi çip/işlemci
tasarımlarını geliştirme fırsatı olduğu vurgulanıyor — açık kaynak
Skywater 130nm akışı buna bir örnek.

## 0.3 Simülasyon Ortamı: Icarus Verilog + GTKWave

VHDL kitabının aksine bu kurs Verilog kullanıyor; GHDL'nin yerini **Icarus
Verilog (iverilog)** alıyor, GTKWave dalga formu görüntüleyici olarak aynı
kalıyor.

**Kurulum (Debian/Ubuntu):**
```bash
apt install iverilog gtkwave
```

**Derleme ve çalıştırma — GHDL'den farklı olarak tek adımda, özel flag
gerekmeden:**
```bash
iverilog -o çıktı tasarım.v testbench.v [gerekirse alt modüller...]
vvp çıktı
```

Bu, repodaki gerçek bir dosya üzerinde doğrulandı: `week3/` klasöründeki
hiyerarşik 2-bit toplayıcı (`binary_adder_2bit.v` → `full_adder_hier.v` →
`half_adder.v`) ve testbench'i (`tb_binary_adder_2bit.v`) ilk denemede,
hiçbir özel flag olmadan derlenip çalıştı.

**Bilinmesi gereken bir nokta:** kursun testbench dosyaları `$dumpfile` /
`$dumpvars` içermiyor — yani olduğu gibi çalıştırıldığında GTKWave için
dalga formu dosyası üretmiyor. Dalga formu görmek istediğimizde, bu iki
satırı testbench'e ekleyeceğiz:
```verilog
initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, test_modulu_adi);
end
```

---


## Kısım III — BİLGİSAYAR MİMARİSİ

## 0.1 Bu kitap ne, ne değil

Bu bir **kod anotasyonlu referans kitabı**. Amaç, dersin teorik
içeriğini, hocanın slaytlarını, video anlatımını ve deposundaki gerçek
kodu tek bir okunabilir metinde birleştirmek. Sınav hazırlık kitabı ya
da alıştırma kitabı değil — sınav soruları da var, ama quiz olarak
değil, ilgili teori bölümünün içine gömülü çözülmüş örnek olarak.

Bölümler **haftaya veya video numarasına göre değil, konu başlığına
göre** düzenlenmiştir. Hoca aynı konuyu birkaç videoya yayabiliyor ya
da bir videoda iki konuya birden değinebiliyor; kitap bunları
toparlayıp konu bütünlüğü kuruyor.

Kitapta geçen her kod iddiası **derlenip çalıştırılarak** doğrulandı.
Doğrulanamayan, yalnızca videodaki sözlü anlatıma dayanan bilgiler
"videoya özgü, doğrulanamadı" notuyla açıkça işaretlenir. Slayt, kod ve
video birbiriyle çelişirse — ki bu ders boyunca birkaç kez oluyor —
üçü de yazılır ve hangisinin daha güvenilir olduğu gerekçesiyle
belirtilir.

## 0.2 Bu ders nedir

**BZ403 – Bilgisayar Mimarisi**, Erciyes Üniversitesi'nde 2022-2023
Bahar döneminde 4. sınıf dersi olarak verilmiş. Hocanın kendi
syllabus'ına göre 14 haftalık program:

| Hafta | Konu |
|-------|------|
| 1 | Sayı sistemleri, mantıksal kapılar, bilgisayar sistemine bakış, başarım |
| 2 | İşaretli sayılar, mikroişlemci tarihi, benchmarking, başarım |
| 3 | Başarım, Amdahl yasası, RISC-V geliştirme ortamı, Verilog ile kombinasyonel devreler |
| 4 | Verilog ile ardışıl devreler ve FSM, timing analysis |
| 5 | Aritmetik devreler: toplama, çıkarma, çarpma, bölme, CORDIC |
| 6 | Fixed-point ve floating-point sayı gösterimleri |
| 7–8 | RISC-V buyruk kümesi mimarisi (ISA) ve buyruklar |
| 9 | Vize çözümleri, CPU tasarımına giriş |
| 10 | Tek çevrimli işlemci tasarımı (single-cycle CPU) |
| 11 | Çok çevrimli işlemci tasarımı (multi-cycle CPU) |
| 12 | Boru hatlı işlemci tasarımı (pipelined CPU) |
| 13 | Bellek sistemi ve hiyerarşisi |
| 14 | Önbellek örnekleri, gömülü sistemler, mikrodenetleyiciler, SoC |

Dersin nihai hedefi, hocanın 1. hafta slaytlarında koyduğu çerçeveyle,
**RV32I buyruk kümesini çalıştırabilen bir işlemciyi Verilog'da sıfırdan
tasarlamak**. 10. hafta slaytlarında bu hedefin gerçekçi sınırı da
konuluyor: RV32I'daki 47 buyruğun hepsini bir dönemde yapmak mümkün
görünmediği için ilk etapta `lw`, `sw`, `add`, `sub`, `and`, `or`,
`beq` olmak üzere yedi buyrukla başlanıyor (Hennessy-Patterson'ın
izlediği yol).

### Syllabus dönem içinde iki kez değişmiş

Her ders notu PDF'sinin ilk sayfasında syllabus tekrar basıldığı için,
programın dönem boyunca nasıl kaydığı izlenebiliyor. Üç ayrı sürüm var:

| Sürüm | Nerede | Fark |
|-------|--------|------|
| A | `lecture01` | 13 hafta. Verilog ve FSM 2-3. haftada, başarım/Amdahl ayrı bir hafta değil. |
| B | `lecture03`–`lecture09` | 14 hafta. Başarım ve Amdahl 3. haftaya çekilmiş. **13. hafta: ileri mimari konuları — branch prediction, superscalar, out-of-order execution, multi-core.** |
| C | `lecture10`–`lecture14` | 14 hafta. 9. hafta "Vize Çözümleri – CPU Tasarımına Giriş" olmuş, sonraki her şey bir hafta kaymış. **İleri mimari konuları haftası tamamen düşmüş**; yerini bellek hiyerarşisi (13) ve önbellek örnekleri + gömülü sistemler (14) almış. |

Bu, kitabı okuyan biri için pratik bir sonuç doğuruyor: **superscalar,
out-of-order execution ve multi-core konuları bu derste işlenmiyor.**
Vize çözümlerine ayrılan hafta programa girince en sondaki ileri konular
haftası sıkışıp düşmüş. Branch prediction ise kurtulmuş — çünkü boru
hattı haftasının (`lecture12`) doğal bir parçası olarak orada işleniyor.
Dönemin son slaytı "Trends in Computer Architecture" başlığını taşıyor
ama mikromimari değil, uygulama alanları hakkında: IoT, AI acceleration,
edge computing, 5G/6G, cloud, computer vision.

Kitap C sürümünü esas alır, çünkü fiilen anlatılan program odur.

## 0.3 Mantıksal Devre Tasarımı kitabıyla ilişkisi

Bu kitap, aynı hocanın "Mantıksal Devre Tasarımı" serisinden hazırlanan
kitabın **devamı niteliğinde**, ama ondan bağımsız okunabilir. İki ders
arasında bilinçli bir örtüşme var: hoca bu dersin ilk dört haftasında
sayı sistemlerini, Bool cebrini, Verilog temellerini ve FSM'leri hızlıca
tekrar ediyor, çünkü öğrencilerin bir kısmı o dersi almamış oluyor.

Bu kitapta o örtüşen konular **kısa tutulur**: temel tanım verilir,
ayrıntı için Mantıksal Devre Tasarımı kitabındaki ilgili bölüme atıf
yapılır ve asıl yer bu derse özgü olana — RISC-V, işlemci mikromimarisi,
boru hattı, önbellek — ayrılır. İki istisna var:

- **Aritmetik devreler.** Mantıksal Devre kitabında toplayıcılar temel
  düzeydeydi. Burada carry-lookahead, işaretli/işaretsiz çarpıcılar,
  bölme ve CORDIC'e kadar gidiliyor. Baştan işlenir.
- **Sayı gösterimleri.** Sabit noktalı ve IEEE-754 kayan noktalı
  aritmetik bu derse özgüdür. Baştan işlenir.

## 0.4 Kaynaklar ve depo haritası

Üç birincil kaynak var:

**1. YouTube oynatma listesi** — 26 video. Hocanın sözlü anlatımı,
slaytta yazmayan uyarılar, sektör örnekleri ve canlı kodlama burada.

**2. Ders notu PDF'leri** — `lecture_notes/lecture01.pdf` … `lecture14.pdf`,
toplam 364 slayt. Formel içerik, şekiller ve tablolar burada. Kitapta
bir formül ya da tanım verildiğinde referans önce bu PDF'lerdir.

**3. GitHub deposu** — `github.com/mbaykenar/computer-architecture`.
Dört klasör:

```
computer-architecture/
├── lecture_notes/      14 PDF, 364 slayt
├── verilog/
│   ├── week3/          9 dosya  — birleşik devreler
│   ├── week4/          7 dosya  — sıralı devreler, FSM
│   ├── week5/         16 dosya  — CLA toplayıcılar, çarpıcılar, testbench'ler
│   └── week6/          5 dosya  — FIR filtre (fixed & DA), FPU
├── assembly/
│   ├── week8/          8 dosya  — RISC-V assembly örnekleri
│   └── midterm/        2 dosya  — vize çözümleri
└── exams/
    └── BZ403_midterm_soln.pdf   — çözümlü vize
```

Dikkat edilecek bir nokta: **depoda işlemci tasarımı kodu yok.** Verilog
klasörü week6'da bitiyor. Single-cycle CPU, multi-cycle CPU, boru hattı ve
cache bölümlerinin (dersin 9-14. haftaları, kabaca videoların yarısı)
arkasında çalıştırılabilir bir kod yok; bu bölümler slayt ve video
temelli olacak. Kitabın yol haritasında bu ayrım açıkça işaretlenmiştir
(bkz. 0.7).

## 0.5 Araç zinciri

Ders iki farklı dünyada geziniyor: Verilog donanım tasarımı ve RISC-V
yazılımı. Her ikisi de tamamen açık kaynak araçlarla, fiziksel bir kart
olmadan takip edilebiliyor.

### 0.5.1 Verilog tarafı: Icarus Verilog

Hoca derste Vivado kullanıyor, ama depodaki kodların neredeyse tamamı
satıcı bağımsız Verilog-2005. Icarus Verilog yeterli:

```bash
sudo apt install iverilog gtkwave
```

Doğrulandı: **Icarus Verilog 12.0 (stable)**.

Derleme ve çalıştırma iki adım:

```bash
iverilog -g2005 -o cikti.out tasarim.v testbench.v
./cikti.out
```

`-g2005` bayrağı Verilog-2005 standardını seçer. Deponun tamamı bu
standartla derlenir; SystemVerilog'a ihtiyaç duyulmaz.

Bir tuzak: modüller ayrı dosyalarda ve Icarus otomatik dosya araması
yapmıyor. Hiyerarşik bir tasarımı derlerken **alt modüllerin dosyalarını
da komut satırına eklemek** gerekiyor. Örneğin `week3/full_adder_hier.v`
tek başına derlenmez:

```
error: Unknown module type: half_adder
```

Doğrusu:

```bash
iverilog -g2005 -o fah.out week3/full_adder_hier.v week3/half_adder.v
```

Aynı durum `week4/ripple_carry_adder.v` için de geçerli — ve burada
bağımlılık **bir başka haftanın klasöründe**: `week3/full_adder.v`.

### 0.5.2 RISC-V tarafı: GNU araç zinciri

Assembly örneklerini assemble etmek, kodlamalarını görmek ve C kodunu
RISC-V'e derlemek için:

```bash
sudo apt install binutils-riscv64-unknown-elf gcc-riscv64-unknown-elf
```

Doğrulandı: **binutils 2.42**, **gcc 13.2.0**.

Bir `.asm` dosyasını RV32I olarak assemble etmek:

```bash
riscv64-unknown-elf-as -march=rv32i -mabi=ilp32 -o program.o program.asm
```

`-march=rv32i` 32-bit temel tamsayı buyruk kümesini, `-mabi=ilp32`
32-bit çağırma kuralını seçer. İkisi de gereklidir; araç zincirinin adı
`riscv64` ile başlasa da bu bayraklarla 32-bit kod üretir.

Kodlamayı ve sözde-buyrukların gerçek karşılıklarını görmek:

```bash
riscv64-unknown-elf-objdump -d -M no-aliases program.o
```

`-M no-aliases` bayrağı önemli. Onsuz disassembler çıktıyı yeniden
sözde-buyruklara çevirip gösterir; bu bayrakla gerçek makine buyruğunu
görürsünüz. Bölüm 61'de bunun neden öğretici olduğu ayrıntılı işlenir.

### 0.5.3 Buyruk kümesi simülatörü

Hoca 3. hafta slaytlarında RISC-V kodu çalıştırmanın dört yolunu sıralıyor:
(1) RISC-V çekirdekli bir geliştirme kartı alıp JTAG/GDB ile debug etmek,
(2) QEMU gibi bir donanım emülatörü, (3) bir buyruk kümesi simülatörü,
(4) doğrudan RISC-V ana makine kullanmak.

Kart olmadan çalışan biri için pratik yol üçüncüsü. Slaytlarda üç
simülatör öneriliyor: **Ripes** (`github.com/mortbopet/Ripes`),
**riscv-isa-sim / Spike** ve VS Code için **Venus** eklentisi. Ripes
ayrıca boru hattını görselleştirdiği için Bölüm 66-26'da ayrıca işe
yarayacak.

Bu kitap için ek olarak, depodaki assembly programlarının yazmaç
değerlerini adım adım izleyebilmek üzere küçük bir RV32I yorumlayıcısı
yazıldı. Kitapta gösterilen bütün yazmaç dökümlerinin kaynağı budur ve
sonuçlar ayrıca elle de doğrulanmıştır.

## 0.6 Araç zincirinin ilk sınavı: 3. hafta ödevi

Hoca 3. hafta slaytlarında (`lecture03.pdf`, s.27) şu ödevi veriyor:
şu C kodunu önce `-march=rv32i`, sonra `-march=rv32imc` ile derleyip
disassemble edin ve iki `<main>` arasındaki farkı inceleyin.

```c
#include <stdio.h>

int main () {

int a = 3;
int b = 4;
int c;

c = a * b;

return 0;
}
```

Bu ödev bu ortamda birebir tekrarlanabilir ve dersin ilerideki iki
konusunu (buyruk kümesi uzantıları, kod yoğunluğu) tek örnekte
gösterdiği için burada çözülmüştür.

```bash
riscv64-unknown-elf-gcc -march=rv32i   -mabi=ilp32 -c -O0 -o main_i.o   main.c
riscv64-unknown-elf-gcc -march=rv32imc -mabi=ilp32 -c -O0 -o main_imc.o main.c
riscv64-unknown-elf-objdump -d main_i.o
riscv64-unknown-elf-objdump -d main_imc.o
```

**`-march=rv32i` çıktısı (ilgili kısım):**

```
  20:  fe842583    lw      a1,-24(s0)
  24:  fec42503    lw      a0,-20(s0)
  28:  00000097    auipc   ra,0x0
  2c:  000080e7    jalr    ra           <-- __mulsi3 çağrısı
  30:  00050793    mv      a5,a0
```

**`-march=rv32imc` çıktısı (aynı kısım):**

```
  12:  fec42703    lw      a4,-20(s0)
  16:  fe842783    lw      a5,-24(s0)
  1a:  02f707b3    mul     a5,a4,a5     <-- tek buyruk
```

İki fark var, ikisi de derse dair:

**1. M uzantısı.** RV32I'da çarpma buyruğu yoktur. `c = a * b` satırı,
derleyici tarafından `__mulsi3` adlı bir **yazılım fonksiyonu çağrısına**
dönüştürülür — `auipc` + `jalr` çifti budur. Nesne dosyasının yer
değiştirme kayıtları bunu doğruluyor:

```
00000028 R_RISCV_CALL_PLT  __mulsi3
```

`rv32imc`'deki `m` harfi çarpma/bölme uzantısını ekler ve aynı satır
tek bir `mul` buyruğuna iner. Aradaki maliyet farkı, Bölüm 54'te
donanım çarpıcılarını işlerken tekrar karşımıza çıkacak.

**2. C uzantısı (compressed).** `rv32imc`'deki `c` harfi 16-bitlik
sıkıştırılmış buyrukları etkinleştirir. Disassembly'de kodlamanın
uzunluğuna bakıldığında `main` içinde 10 buyruk 2 baytlık, 6 buyruk
4 baytlık:

```
  0:   1101         addi   sp,sp,-32     <-- 2 bayt
  8:   fef42623     sw     a5,-20(s0)    <-- 4 bayt
```

Sonuç, `main` fonksiyonunun boyutunda ölçülebiliyor:

| Derleme | `main` boyutu | Çarpma nasıl yapılıyor |
|---------|---------------|------------------------|
| `-march=rv32i` | 0x50 = **80 bayt** | `__mulsi3` yazılım çağrısı |
| `-march=rv32imc` | 0x2c = **44 bayt** | tek `mul` buyruğu |

%45 küçülme. Üstelik `rv32i` sürümü bir fonksiyon çağrısı yaptığı için
dönüş adresini (`ra`) yığıta kaydetmek zorunda kalıyor; `rv32imc`
sürümünde bu satırlar hiç yok. Bir buyruk kümesi uzantısının etkisinin
sadece "bir buyruk eklendi" olmadığı, çevresindeki kodu da değiştirdiği
buradan görülüyor.

> **Not.** `stdio.h` bare-metal derlemede varsayılan olarak bulunmaz;
> bu ortamda `picolibc-riscv64-unknown-elf` paketi kurularak
> `-I/usr/lib/picolibc/riscv64-unknown-elf/include` ile derlendi.
> Hocanın önerdiği `stnolting/riscv-gcc-prebuilt` derlemesi bu
> kütüphaneyi hazır getirir.

## 0.7 Depodaki kodun durumu

Bütün Verilog dosyaları Icarus ile derlendi, bütün assembly dosyaları
assemble edildi. Sonuçlar:

| Kategori | Anlamı |
|----------|--------|
| ✔ | Derleniyor/koşuyor, davranışı bu kitapta doğrulandı |
| ◐ | Derleniyor, ama tam doğrulama için Vivado ya da IP çekirdeği gerekiyor |
| ✖ | Olduğu gibi derlenmiyor/assemble olmuyor — düzeltmesi bu kitapta verildi |
| — | Bu konuda depoda kod yok, bölüm slayt ve video temelli |

**Verilog:**

| Dosya | Durum | Not |
|-------|-------|-----|
| `week3/*.v` (9 dosya) | ✔ | `full_adder_hier.v` için `half_adder.v` de derlenmeli |
| `week4/counter.v`, `dff.v`, `shreg.v`, `fsm_moore.v`, `fsm_mealy.v` | ✔ | |
| `week4/ripple_carry_adder.v` | ✔ | `week3/full_adder.v` ile birlikte derlenmeli |
| `week4/register.v` | ✖ | Port `rstn`, kod `rst` diyor — Bölüm 50.4 |
| `week5/*.v` (CLA, çarpıcılar) | ✔ | Üç ayrı konfigürasyon test edildi — Bölüm 53-13 |
| `week6/filter_fixed.v`, `filter_da.v`, `filter_tb.v` | ✔ | MATLAB testbench'i PASSED — Bölüm 55 |
| `week6/fpu.v` | ◐ | Vivado `fp_addsub` IP çekirdeğini çağırıyor; Ek A.1'deki `fp_addsub_model.v` ile çalıştırılabilir — Bölüm 56 |

**Assembly:**

| Dosya | Durum | Not |
|-------|-------|-----|
| `week8/add.asm`, `branch.asm`, `compare.asm`, `shift.asm`, `logical.asm` | ✔ | Sonuçlar elle de doğrulandı — Bölüm 59 |
| `week8/test1.asm` | ✔ | |
| `week8/procedure.asm` | ✔ | Assemble oluyor, ama başlık yorumuyla davranışı uyuşmuyor — Bölüm 60.3 |
| `week8/lw_sw.asm` | ✖ | Satır 12'de fazladan virgül — Bölüm 59.4 |
| `midterm/midterm_q_2.asm`, `midterm_q_5.asm` | ✔ | Vize çözümleri — Bölüm 62 |

**Kod bulunmayan konular (—):** tek çevrimli CPU, çok çevrimli CPU,
boru hattı, forwarding/hazard birimleri, önbellek. Bu bölümler
`lecture09`–`lecture14` slaytları ve video anlatımı üzerine kuruludur.

## 0.8 Yazım kuralları

- **İngilizce terimler** orijinal haliyle bırakılır: `datapath`,
  `hazard`, `forwarding`, `cache`, `pipeline`, `immediate`. Türkçe
  karşılığı ilk geçtiğinde parantez içinde verilir. Hoca da slaytlarda
  bu karma kullanımı benimsiyor.
- **Yazmaç adları** hem ABI adıyla hem numarasıyla yazılır: `a0` (x10).
  Depodaki kod ikisini de karışık kullanıyor.
- **Kod blokları** depodan alındıysa dosya adı belirtilir. Kitap için
  yazılmış test kodları ayrıca işaretlenir.
- **Onaltılık sayılar** `0x` önekiyle, ikilik sayılar Verilog
  gösterimiyle (`4'b1010`) yazılır.
- Her bölümün sonunda bir **kaynak notu** vardır: o bölümdeki bilginin
  hangi slayttan, hangi dosyadan veya hangi videodan geldiğini ve neyin
  doğrulanamadığını kaydeder.

---

## Yöntem ve Kaynaklar bölümü kaynak notu

- **0.2** — Syllabus tablosu `lecture14.pdf` s.1'den (C sürümü, fiilen
  uygulanan program). Üç sürümün karşılaştırması `lecture01.pdf` s.11,
  `lecture03.pdf` s.1 ve `lecture14.pdf` s.1'in birebir okunmasıyla
  çıkarıldı. "Trends in Computer Architecture" içeriği `lecture14.pdf`
  s.22'den. Yedi buyrukla başlama kararı `lecture10.pdf` s.2.
- **0.4** — Depo yapısı `github.com/mbaykenar/computer-architecture`
  ana dalından, tam commit geçmişiyle birlikte incelendi (26 commit).
- **0.5** — Sürümler bu ortamda doğrulandı: Icarus Verilog 12.0,
  binutils 2.42, gcc 13.2.0. Simülatör önerileri `lecture03.pdf`
  s.7-19'dan.
- **0.6** — C kodu `lecture03.pdf` s.27'deki slayt görselinden birebir
  alındı; derleme ve disassembly çıktıları bu ortamda üretildi.
- **0.7** — Derleme/assemble sonuçlarının tamamı bu ortamda çalıştırıldı.
- Bu bölüm için henüz video özeti kullanılmadı; hocanın sözlü
  anlatımından gelen katman, ilgili videoların özetleri geldikçe
  eklenecek.

---


## Kısım IV — ZYNQ SoC İLE DONANIM/YAZILIM TASARIMI

## 0.1 Kaynaklar

Kitap dört kaynaktan yazılıyor:

**1. Video serisi.** 17 videoluk oynatma listesi, Ekim 2021 – Ağustos 2023
arasında yayınlanmış. Videolardaki sözlü anlatım katmanı — hocanın
uyarıları, canlı çözdüğü tıkanmalar, sektörel yorumları — başka hiçbir
yerde yazılı değil, tek kaynağı video.

**2. Kaynak kod deposu.** `github.com/mbaykenar/zynq-soc-hw-sw-design`.
Yedi ders klasörü içeriyor: `ders6`, `ders9`, `ders14`, `ders15`, `ders16`,
`ders17`, `ders18`. İçinde VHDL kaynak dosyaları, Vivado block design'ı
üreten Tcl betikleri, Vitis C kodları ve bir `.xsa` donanım tanımı var.

> **Not:** Hocanın diğer deposu `mbaykenar/apis_anatolia`'nın README'si hâlâ
> bir `ZYNQ_SOC_HW_SW_TASARIMI` klasöründen bahsediyor, ama o klasör artık
> orada değil — içerik yukarıdaki ayrı depoya taşınmış. Eski bağlantıyı
> takip edenler boş dönerler.

**3. Xilinx/AMD resmî dokümanları.** Bu serinin, önceki iki kitaptaki
(Mantıksal Devre Tasarımı, Bilgisayar Mimarisi) `lecture_notes/` PDF'lerine
karşılık gelen bir slayt seti **yok**. Teorinin yazılı omurgası bu kez
üreticinin kendi belgeleri: DS190 (Zynq-7000 SoC Data Sheet: Overview),
UG585 (Technical Reference Manual), ZedBoard Hardware User's Guide,
ANSI/VITA 57.1 (FMC standardı).

**4. Bağımsız doğrulama.** GHDL 4.1.0 ile VHDL derleme ve simülasyon,
Tcl betiklerinin ayrıştırılması, üretici veri sayfalarındaki sayıların
kontrolü.

## 0.2 Doğrulama seviyeleri

Bu kitabın önceki üçünden en büyük farkı burada. Zynq tasarımının önemli
bir kısmı Vivado'nun grafik arayüzünde, IP Integrator tuvalinde yapılıyor —
kart olmadan çalıştırılamaz, hatta çoğu zaman açılamaz. Bu yüzden her
bölümün sonunda o bölümün hangi seviyede doğrulandığı açıkça yazıyor:

| İşaret | Anlamı |
|---|---|
| **✔ Kodla doğrulandı** | Kaynak dosya derlendi/çalıştırıldı, çıktı kontrol edildi |
| **◐ Betikten doğrulandı** | Vivado açılmadı, ama block design `.tcl` dosyasından satır satır okundu: IP listesi, bağlantılar, adresler kesin |
| **◐ Belgeden doğrulandı** | Üreticinin veri sayfası/kullanım kılavuzuyla karşılaştırıldı |
| **○ Videoya özgü** | Yalnızca video anlatımına dayanıyor, bağımsız kaynak yok |

Dördüncü seviyeyi görmek bir kusur işareti değil; hocanın kişisel
yorumları, sektör gözlemleri ve canlı deneyimleri zaten yalnızca orada
bulunur. Önemli olan, okuyucunun hangisini okuduğunu bilmesi.

## 0.3 Bu kitabın sınırı

Fiziksel ZedBoard yok. Dolayısıyla:

- **Yapılabiliyor:** VHDL kaynaklarını derlemek ve simüle etmek, testbench
  çalıştırmak, block design'ı Tcl'den belgelemek, adres haritalarını
  çıkarmak, C kodunu mantıksal olarak incelemek.
- **Yapılamıyor:** Bitstream üretmek, sentez/yerleştirme raporları görmek,
  ILA ile gerçek dalga formu yakalamak, kart üzerinde ölçüm almak,
  QSPI flash'a imaj yazıp boot ettirmek.

Kart üzerinde ölçülen performans rakamları videodan alınacak ve öyle
işaretlenecek — kendim üretmeyeceğim.

## 0.4 Bölüm haritası (geçici)

Şu anda elimde yalnızca Ders 1 var; aşağıdaki iskelet, ders başlıklarına
bakılarak kurulmuş bir öngörü ve içerik geldikçe değişecek.

| Kısım | Bölümler | İlgili dersler | Durum |
|---|---|---|---|
| I. Platform | Neden Zynq (1) / ZedBoard künyesi (2) / Zynq mimarisi (3) | 1, 2 | yazıldı |
| II. Üç Aşamalı Üçleme | Saf PL (4) / AXI GPIO donanım (5) ve yazılım (6) / Custom IP donanım (7) ve yazılım (8) | 3–7 | yazıldı |
| III. AXI Veriyolu | Protokol (9) / AXI4-Full custom IP (10) | 8, 9 | yazıldı |
| IV. Boot ve Kalıcı Dağıtım | Boot aşamaları (11) / QSPI imajı (12) | 10, 11 | yazıldı |
| V. Bellek ve Veri Transferi | Linker script (13) / DMA kavramı (14) / PS DMA ölçümü (15) / AXI CDMA (16) | 12–15 | yazıldı |
| VI. AXI-Stream | AXI-Stream FIFO ve ILA (17) / Custom AXI-Stream IP (18) | 16, 17 | yazıldı |
| Kapanış | Kaynaklardaki hatalar ve yöntem (19) | — | yazıldı |

**Bulmaca çözüldü (bkz. Bölüm 91.9):** oynatma listesi 17 video
içeriyor ve seri Ders 17'de bitiyor. Depodaki `ders18/` klasörü,
çekilmemiş bir dersin tamamlanmamış testbench'idir.

---


## Kısım V — ÇİP TASARIMI

## 0.1 Kaynaklar ve yetki sırası

Bu kitap dört ayrı kaynak katmanından derleniyor. Aralarında çelişki
çıktığında yukarıdaki katman aşağıdakini geçersiz kılar:

1. **OpenLane deposunun kendi kaynak kodu** — videonun çekildiği tarihe en
   yakın sürüm etiketine `git checkout` edilerek okunur. Bir yol, bir
   değişken adı veya bir varsayılan değer söz konusuysa nihai hüküm budur.
2. **Hocanın kendi deposu** — `mbaykenar/apis_anatolia` içindeki
   `OPEN_SOURCE_ASIC_DESIGN/rtl/` klasörü (10 dosya: `picorv32.v` ve alt
   modülleri, `config.tcl`, `picorv32.sdc`, `pin_order.cfg`, `counter.v`).
3. **Birinci elden dokümantasyon** — SkyWater PDK, efabless Caravel,
   OpenROAD ve Yosys belgeleri.
4. **Video transkripti** — hocanın sözlü anlatımı, ekranda gösterdiği
   sayılar, canlı çözdüğü hatalar.

**Bu kitabın en büyük yapısal zorluğu şu:** önceki dört kitapta (VHDL/FPGA,
Mantıksal Devre, Bilgisayar Mimarisi, ZYNQ SoC) derste yazılan kodun
neredeyse tamamı depoda duruyordu ve derlenip çalıştırılarak
doğrulanabiliyordu. Burada durum tersine dönüyor. Serinin Ders 5'ten
itibaren üzerinde çalıştığı tasarım OpenCores'un `i2c_master_top`
modülü, Ders 4'ünki yine OpenCores'un FPU'su — ikisi de depoda yok.
Depodaki `picorv32` projesi ise hocanın seriye paralel yürüttüğü ayrı bir
çalışma. Dolayısıyla **derslerdeki sayısal sonuçların büyük kısmı yalnızca
videonun ekranında var.** Bu kitapta doğrulama işareti bu yüzden diğer
kitaplardan daha kritik.

## 0.2 Doğrulama seviyeleri

Her başlık ve her önemli iddia şu üç işaretten birini taşır:

| İşaret | Anlamı |
|---|---|
| ✔ | Kaynak koddan doğrulandı. OpenLane deposunda ilgili satır okundu, ya da kod bu ortamda çalıştırıldı. |
| ◐ | Doküman veya script'ten doğrulandı. Birinci elden yazılı kaynak var, çalıştırılmadı. |
| ○ | Yalnızca videoya dayanıyor. Bağımsız doğrulanamadı; hocanın ekranda gösterdiği ya da söylediği şey esas alındı. |

Bir iddia yanlış çıkarsa silinmiyor, **düzeltilmiş haliyle ve neyin yanlış
olduğu belirtilerek** yazılıyor. Kaynaklarda bulunan hatalar Ek C'de
toplu olarak listeleniyor.

## 0.3 Neden video sırası değil konu sırası

Seri baştan sona doğrusal bir RTL2GDS akışı anlatıyor (Ders 5–13), ama
etrafındaki dört video (1–4) kurulum ve ekosistem, son üç video (14–16)
ise üretim tarafı. Kitap bu doğal öbeklenmeyi takip ediyor; ders numarası
her başlığın yanında parantez içinde veriliyor ki videoya geri dönmek
kolay olsun.

## 0.4 Kitabın yapısı

- **Kısım I — Ekosistem** (Ders 1, 2, 14): ASIC/FPGA farkı, açık kaynak
  yığının üç ayağı, SKY130 PDK, Open MPW ekonomisi
- **Kısım II — OpenLane'e giriş** (Ders 1, 3, 4): kurulum, çalışma dizini
  anatomisi, tasarım ekleme, `config.tcl`
- **Kısım III — RTL2GDS aşamaları** (Ders 5–13): linting, synthesis,
  STA/SDC, floorplan, placement, CTS, routing, sign-off, GDS
- **Kısım IV — Üretim ve Caravel** (Ders 14–16): Caravel çerçevesi,
  kurulum, `i2c_master_top` entegrasyonu
- **Ek A** — kaynaklardaki hata ve tutarsızlık kataloğu (38 madde)
- **Ek B** — `config` değişken referansı, aşama aşama
- **Ek C** — komut referansı ve dosya yolları
- **Ek D** — kitap yazılırken bu ortamda üretilen ölçümler

> **Okuyucuya bir uyarı** ✔
> Bu seri 2022–2024 arasında çekildi. Kitabın Bölüm 110.6'sında
> anlatıldığı gibi **efabless Mart 2025'te kapandı** ve varlıkları
> ChipFoundry'ye geçti. Ders 14–16'daki teknik içerik geçerliliğini
> koruyor; ama üretim hizmeti, fiyatlar ve shuttle takvimi artık
> geçerli değil.
