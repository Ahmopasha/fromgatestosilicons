# Yöntem ve Kaynaklar

Bu bölüm, beş kısmın her birinin nasıl yazıldığını, hangi kaynaklara
dayandığını ve doğrulama işaretlerinin ne anlama geldiğini anlatır.
Doğrulama işareti yalnızca Kısım III, IV ve V'te kullanılır; işaretlerin anlamı bu kısımlar arasında değişir ve her kısmın tablosu yalnızca o kısım için geçerlidir.

## Kısım I — MANTIKSAL DEVRE TASARIMI

## 0.1 Bu Kısım Neden Koda Bu Kadar Ağırlık Veriyor

Kursun bu dönemki (2022 Güz) işleniş biçimi, önceki dönemlerden bilinçli
olarak farklı: hoca, geçmiş dönemlerin aşırı teorik ve kâğıt-kalem ağırlıklı
anlatımının aksine, bu sefer dersi ve laboratuvarları doğrudan **Verilog
HDL** üzerinden, pratik odaklı yürüteceğini dersin ilk videosunda açıkça
belirtiyor. Bu kısmın kod-anotasyonlu bir referans olarak kurgulanması bu
yüzden kursun kendi karakterine uygun bir seçim — video anlatımını taklit
etmiyor, onunla aynı yöne bakıyor.

Uygulamalı Verilog laboratuvarı 3. haftada başlıyor. İlk iki hafta (Kısım I'in ilk bölümlerinin konusu olan) sayı sistemleri,
taban aritmetiği ve işaretli sayı gösterimi gibi kodsuz, saf matematiksel
temelleri kapsıyor.

## 0.2 Sayısal Tasarımın Kısa Tarihçesi

Dersin arka planı olarak faydalı bir zaman çizelgesi:

| Yıl | Olay |
|---|---|
| 1947 | İlk transistör (nokta temaslı) — J. Bardeen ve W. Brattain; W. Shockley ile birlikte 1956 Nobel Fizik Ödülü |
| 1958 | İlk çalışan tümleşik devre (faz kaydırmalı osilatör) — Jack Kilby (2000 Nobel Fizik Ödülü) |
| 1960'lar | BJT'den MOSFET teknolojisine geçiş |
| 1965 | Moore Yasası — Gordon Moore, tümleşik devredeki bileşen sayısının yaklaşık her yıl ikiye katlandığını gözlemliyor (1975'te iki yıla revize etti) |
| 1980'ler | CMOS (Complementary MOS) yaygınlaşıyor |
| 1985 | İlk FPGA — Xilinx XC2064 (64 CLB) |
| 2011 | Zynq-7000 SoC (ARM Cortex-A9 tabanlı işlemci sistemi ve FPGA dokusu tek yongada) |
| 2018 | Versal ailesi duyuruldu (7 nm; ilk aygıtlar 2019'da sevk edildi) |

İki büyük FPGA üreticisi Xilinx (şimdi AMD bünyesinde) ve Altera (2015'te Intel'e katıldı; 2024'te yeniden ayrı bir şirket oldu, 2025'te çoğunluk hissesi Silver Lake'e geçti); Microsemi (Microchip) ve Lattice diğer oyuncular.

**Hocanın notu:** Bu alana ilgi duyanlar için, öğrencilik yıllarından
itibaren TEKNOFEST Çip Tasarım Yarışması gibi yarışmalarla kendi çip/işlemci
tasarımlarını geliştirme fırsatı olduğu vurgulanıyor — açık kaynak
SkyWater 130 nm akışı buna bir örnek.

## 0.3 Simülasyon Ortamı: Icarus Verilog + GTKWave

Bu kısımda simülatör olarak Icarus Verilog (iverilog), dalga formu görüntüleyici olarak GTKWave kullanılır; Kısım II'de (VHDL ile FPGA Programlama) VHDL için GHDL kullanılacaktır.

**Kurulum (Debian/Ubuntu):**
```bash
sudo apt install iverilog gtkwave
```

**Derleme tek komutla (`iverilog`), çalıştırma `vvp` ile; Kısım II'de görülecek GHDL'deki ayrı
analiz/elaborasyon adımları burada gerekmez:**
```bash
iverilog -o cikti.out tb_binary_adder_2bit.v binary_adder_2bit.v full_adder_hier.v half_adder.v
vvp cikti.out
```

Komutlar Mantıksal Devre Tasarımı dersinin kod deposunun (`github.com/mbaykenar/digital-logic-design`) `week3/` klasörünün içinden çalıştırılır. Bu, depodaki
gerçek bir örnek üzerinde doğrulandı: `week3/` klasöründeki
hiyerarşik 2-bit toplayıcı (`binary_adder_2bit.v` → `full_adder_hier.v` →
`half_adder.v`) ve testbench'i (`tb_binary_adder_2bit.v`) ilk denemede,
hiçbir özel flag olmadan derlenip çalıştı. Bu kısmın kaynakları
[Mantıksal Devre Tasarımı (Logic Design)](https://www.youtube.com/playlist?list=PLZyLAHn50933YtB32ECJujIskuFJiz8AJ)
oynatma listesi, videolarda gösterilen slaytlar ve bu depodur. Kısım I bölümlerinde doğrulama işareti kullanılmaz;
bir dosyanın derlenip çalıştırıldığı, buradaki gibi metin içinde belirtilir.

**Bilinmesi gereken bir nokta:** burada kullanılan `tb_binary_adder_2bit.v` `$dumpfile` / `$dumpvars` içermiyor — yani olduğu gibi çalıştırıldığında GTKWave için dalga formu dosyası üretmiyor. Başka bir testbench'te bu çağrılar yoksa aynı blok eklenir. Dalga formu görmek istediğimizde bu iki sistem görevini bir `initial` bloğu içinde testbench'e ekleyeceğiz; `test_modulu_adi` yerine testbench modülünün adı yazılır.
```verilog
initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, test_modulu_adi);
end
```

Dosya yeniden derlenip `vvp` ile çalıştırıldığında `dump.vcd` oluşur; `gtkwave dump.vcd` ile açılır.


## Kısım II — VHDL İLE FPGA PROGRAMLAMA

Kısım II için ayrı bir yöntem metni yoktur; kaynaklar, kurulum ve araç
zinciri Bölüm 24'te anlatılır. Kısaca:

- **Kaynak:** [VHDL ile FPGA Programlama Dersleri](https://www.youtube.com/playlist?list=PLZyLAHn509339oyv3vi-3Gdyb8bfPx7Ro)
  oynatma listesi.
- **Doğrulama:** Derslerin VHDL tasarımları GHDL 4.1.0 ile çalıştırıldı;
  depoda testbench'i olmayanlar için kitap testbench yazdı
  (`dogrulama/kisim-2`). Vivado gerektiren dersler (Ders 34, 35, 38 ve 39'daki zamanlama raporları,
  Ders 40–44'teki MicroBlaze) Bölüm 24'te belirtilir; birkaç tasarımın zamanlaması
  açık kaynak bir akışla ölçüldü (Bölüm 17.5, 37.4).
- Kısım II'de doğrulama işareti kullanılmaz.


## Kısım III — BİLGİSAYAR MİMARİSİ

## 0.1 Bu kısım ne, ne değil

Bu kısım bir **kod anotasyonlu referans**. Amaç, dersin teorik
içeriğini, hocanın slaytlarını, video anlatımını ve deposundaki gerçek
kodu tek bir okunabilir metinde birleştirmek. Sınav hazırlık kitabı ya
da alıştırma kitabı değil — sınav soruları da var, ama quiz olarak
değil, ilgili teori bölümünün içine gömülü çözülmüş örnek olarak.

Bölümler **haftaya veya video numarasına göre değil, konu başlığına
göre** düzenlenmiştir. Hoca aynı konuyu birkaç videoya yayabiliyor ya
da bir videoda iki konuya birden değinebiliyor; kitap bunları
toparlayıp konu bütünlüğü kuruyor.

Depodaki kodun doğrulama durumu 0.7'deki tabloda dosya dosya verilmiştir: ✔ işaretliler derlendi ya da assemble edildi ve Not sütununda belirtilen ölçüde 0.7'de belirtilen yöntemle çalıştırıldı, ◐ işaretliler yalnızca kısmen doğrulanabildi, ✖ işaretliler olduğu gibi derlenmedi ve düzeltmeleri verildi.
Doğrulanamayan, yalnızca videodaki sözlü anlatıma dayanan bilgiler
"videoya özgü, doğrulanamadı" notuyla açıkça işaretlenir. Slayt, kod ve
video birbiriyle çelişirse üçü de yazılır ve hangisinin daha güvenilir olduğu gerekçesiyle
belirtilir.

## 0.2 Bu ders nedir

**BZ403 – Bilgisayar Mimarisi**, Erciyes Üniversitesi'nde 2022-2023
Bahar döneminde 4. sınıf dersi olarak verilmiş. Hocanın kendi
syllabus'ına göre 14 haftalık program (C sürümü, `lecture14.pdf` s.1):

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

Dersin hedefi
**RV32I buyruk kümesini çalıştırabilen bir işlemciyi Verilog'da sıfırdan
tasarlamak**. 10. hafta slaytlarında (`lecture10.pdf`, s.2) bu hedefin gerçekçi sınırı da
konuluyor: slayttaki sayımla RV32I'daki 47 buyruğun hepsini bir dönemde yapmak mümkün
görünmediği için ilk etapta `lw`, `sw`, `add`, `sub`, `and`, `or`,
`beq` olmak üzere dersin alt kümesi olan yedi buyrukla başlanıyor (Patterson ve Hennessy'nin Computer Organization and Design kitabında izlenen yol). Güncel belirtimde altı CSR buyruğu ve FENCE.I, Zicsr ve Zifencei uzantılarına ayrıldığı için temel RV32I 40 buyruktur.

### Syllabus dönem içinde iki kez değişmiş

Syllabus ders notu PDF'lerinde tekrar basıldığı için,
programın dönem boyunca nasıl kaydığı izlenebiliyor. Üç ayrı sürüm var:

| Sürüm | Nerede | Fark |
|-------|--------|------|
| A | `lecture01` s.11 | 13 hafta. Verilog ve FSM 2-3. haftada, başarım/Amdahl ayrı bir hafta değil. |
| B | `lecture03` s.1 | 14 hafta. Başarım ve Amdahl 3. haftaya çekilmiş. **13. hafta: ileri mimari konuları — branch prediction, superscalar, out-of-order execution, multi-core.** |
| C | `lecture14` s.1 | 14 hafta. 9. hafta "Vize Çözümleri – CPU Tasarımına Giriş" olmuş, sonraki her şey bir hafta kaymış. **İleri mimari konuları haftası tamamen düşmüş**; yerini bellek hiyerarşisi (13) ve önbellek örnekleri + gömülü sistemler (14) almış. |

Bu, bu kısmı okuyan biri için pratik bir sonuç doğuruyor: **superscalar,
out-of-order execution ve multi-core konuları son syllabus sürümünde yer almıyor.**
Vize çözümlerine ayrılan hafta programa girince en sondaki ileri konular
haftası görünüşe göre programdan çıkarılmış. Branch prediction ise bu kitapta Bölüm 67'de boru hattı tehlikeleriyle birlikte ele alınır.
Dönemin son slaytı "Trends in Computer Architecture" başlığını taşıyor
ama mikromimari değil, uygulama alanları hakkında: IoT, AI acceleration,
edge computing, 5G/6G, cloud, computer vision.

Bu kısım C sürümünü esas alır, çünkü dönemin son slaytlarındaki program odur.

## 0.3 Mantıksal Devre Tasarımı kısmıyla ilişkisi

Bu kısım, aynı hocanın "Mantıksal Devre Tasarımı" serisinden hazırlanan
Kısım I'in **devamı niteliğinde**, ama ondan bağımsız okunabilir. İki ders
arasında bir örtüşme var: hoca bu dersin ilk dört haftasında
sayı sistemlerini, Bool cebrini, Verilog temellerini ve FSM'leri hızlıca
tekrar ediyor, muhtemelen öğrencilerin bir kısmı o dersi almamış olduğu için.

Bu kısımda o örtüşen konular **kısa tutulur**: temel tanım verilir,
ayrıntı için Kısım I'deki ilgili bölüme atıf
yapılır ve asıl yer bu derse özgü olana — RISC-V, işlemci mikromimarisi,
boru hattı, önbellek — ayrılır. İki istisna var:

- **Aritmetik devreler.** Kısım I'de toplayıcılar temel
  düzeydeydi. Burada carry-lookahead, işaretli/işaretsiz çarpıcılar,
  bölme ve CORDIC'e kadar gidiliyor. Baştan işlenir.
- **Sayı gösterimleri.** Sabit noktalı ve IEEE-754 kayan noktalı
  aritmetik bu derse özgüdür. Baştan işlenir.

## 0.4 Kaynaklar ve depo haritası

Üç birincil kaynak var:

**1. YouTube oynatma listesi** — [Bilgisayar Mimarisi Dersleri (Computer Architecture)](https://www.youtube.com/playlist?list=PLZyLAHn50931ZjG19NqUXalOuiY_KxhYZ), 26 video. Hocanın sözlü anlatımı,
slaytta yazmayan uyarılar, sektör örnekleri ve canlı kodlama burada.

**2. Ders notu PDF'leri** — `lecture_notes/lecture01.pdf` … `lecture14.pdf`,
toplam 364 slayt. Formel içerik, şekiller ve tablolar burada. Bu kısımda
bir formül ya da tanım verildiğinde referans önce bu PDF'lerdir.

**3. GitHub deposu** — `github.com/mbaykenar/computer-architecture`.
Dört klasör:

```
computer-architecture/
├── lecture_notes/      14 PDF, 364 slayt
├── verilog/
│   ├── week3/          9 dosya  — kombinasyonel devreler
│   ├── week4/          7 dosya  — ardışıl devreler, FSM
│   ├── week5/         16 dosya  — CLA toplayıcılar, çarpıcılar, testbench'ler
│   └── week6/          5 dosya  — FIR filtre (fixed & DA), FPU ve testbench'i
├── assembly/
│   ├── week8/          8 dosya  — RISC-V assembly örnekleri
│   └── midterm/        2 dosya  — vize çözümleri
└── exams/
    └── BZ403_midterm_soln.pdf   — çözümlü vize
```

Dikkat edilecek bir nokta: **depoda işlemci tasarımı kodu yok.** Verilog
klasörü week6'da bitiyor. Single-cycle CPU, multi-cycle CPU, boru hattı ve
cache bölümlerinin (dersin 9-14. haftaları, kabaca videoların yarısı)
arkasında çalıştırılabilir bir kod yok; bu bölümler slayt ve video temellidir. Bu ayrım 0.7'deki tabloda (— işaretiyle) gösterilir.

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

Bu bölümdeki komutlar deponun `verilog/` dizininden çalıştırılır.
Derleme ve çalıştırma iki adım:

```bash
iverilog -g2005 -o cikti.out tasarim.v testbench.v
./cikti.out
```

`-g2005` bayrağı Verilog-2005 standardını seçer. SystemVerilog gerektiren dosya yok; olduğu gibi derlenmeyen ve IP çekirdeği gerektiren dosyalar için bkz. 0.7.
Bayrak, standardı açıkça belirtmek için yazılmıştır. `./cikti.out` ile
çalıştırmak, Kısım I'deki `vvp cikti.out` ile aynı işi görür: Icarus'un
ürettiği dosya, başındaki `#!` satırı sayesinde `vvp` ile yürütülür.

Bir tuzak: modüller ayrı dosyalarda ve bu komutlarda bir modül arama dizini (`-y`) verilmediği için Icarus alt modüllerin dosyalarını kendiliğinden bulmaz. Hiyerarşik bir tasarımı derlerken **alt modüllerin dosyalarını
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

`-march=rv32i` buyruk kümesini, `-mabi=ilp32` ABI'yı açıkça belirler. Bu kısımdaki gcc komutlarında ikisi birlikte verilir; böylece hedef, araç zincirinin varsayılanlarına bağlı kalmaz. `as` ABI'yı `-march`'tan türetebilse de tutarlılık için orada da ikisini yazıyoruz. Araç zincirinin adı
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
**riscv-isa-sim / Spike** ve VS Code için **Venus** eklentisi. Ripes boru hattını da görselleştirdiği için Bölüm 66'da ayrıca işe yarayacak.

Bu kısım için ek olarak, depodaki assembly programlarının yazmaç
değerlerini adım adım izleyebilmek üzere küçük bir RV32I yorumlayıcısı
yazıldı. Bu kısımda gösterilen yazmaç dökümleri bu yorumlayıcıyla üretildi; kapsam, 0.7'deki Assembly tablosunda listelenen programlarla sınırlıdır.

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

Bu ödev kitap hazırlanırken (gcc 13.2.0, `-O0`, picolibc başlıkları) tekrarlandı ve dersin ilerideki iki konusunu (buyruk kümesi uzantıları, kod yoğunluğu) tek örnekte gösterdiği için burada çözülmüştür. Başka derleyici sürümlerinde ya da bayraklarda adresler, buyruk sayıları ve `main` boyutu farklı çıkabilir.

Önce bu kurulumda eksik olan `stdio.h` başlığını sağlayan C kütüphanesi kurulur:

```bash
sudo apt install picolibc-riscv64-unknown-elf
```

```bash
riscv64-unknown-elf-gcc -march=rv32i   -mabi=ilp32 -I/usr/lib/picolibc/riscv64-unknown-elf/include -c -O0 -o main_i.o   main.c
riscv64-unknown-elf-gcc -march=rv32imc -mabi=ilp32 -I/usr/lib/picolibc/riscv64-unknown-elf/include -c -O0 -o main_imc.o main.c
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

```bash
riscv64-unknown-elf-objdump -r main_i.o
```

**Çıktı (ilgili satır):**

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

Bu `-O0` örneğinde RV32I ile RV32IMC derlemeleri arasında `main` %45 küçülüyor; bu, M ve C uzantılarının birleşik etkisidir ve `__mulsi3`'ün gövdesi `main` boyutuna dahil değildir. Üstelik `rv32i` sürümü bir fonksiyon çağrısı yaptığı için
dönüş adresini (`ra`) yığıta kaydetmek zorunda kalıyor; `rv32imc`
sürümünde bu satırlar hiç yok. Bir buyruk kümesi uzantısının etkisinin
sadece "bir buyruk eklendi" olmadığı, çevresindeki kodu da değiştirdiği
buradan görülüyor.

> **Not.** Bu kurulumda (apt ile kurulan `gcc-riscv64-unknown-elf`) derleyicinin başlık arama yolunda `stdio.h` yoktur; bu yüzden yukarıda picolibc kuruldu ve yolu `-I` ile verildi.
> Hocanın önerdiği `stnolting/riscv-gcc-prebuilt` derlemesi bare-metal bir C kütüphanesini hazır getirir.

## 0.7 Depodaki kodun durumu

Depodaki bütün Verilog dosyaları özgün hâlleriyle derlenmeye, bütün assembly dosyaları assemble edilmeye çalışıldı; sonuçlar ve uygulanan düzeltmeler aşağıda.
Tablodaki işaretler bu kısımda şu anlamlarda kullanılır. ○ işareti
Kısım III'te kullanılmaz; yalnızca videoya dayanan bilgiler bunun yerine
metin içinde "videoya özgü, doğrulanamadı" notuyla belirtilir.

| Kategori | Anlamı |
|----------|--------|
| ✔ | Derleniyor ya da assemble oluyor; Not sütununda belirtilen ölçüde çalışıyor ve davranışı bu kitapta incelendi. Assembly dosyalarında davranış kitabın RV32I yorumlayıcısıyla izlendi. ✔, davranışın dosyadaki açıklamayla örtüştüğü anlamına gelmez; uyuşmazlıklar Not sütununda belirtilir (bkz. `procedure.asm`). |
| ◐ | Özgün hâliyle tek başına derlenmiyor (depoda olmayan Vivado IP çekirdeğini çağırıyor); kitapta verilen yerine-koyma modeliyle derlenip çalıştırıldı ve çevre mantığı doğrulandı (Bölüm 56), IP'nin iç davranışının tam doğrulaması için Vivado IP çekirdeği gerekir |
| ✖ | Olduğu gibi derlenmiyor/assemble olmuyor — düzeltmesi bu kitapta verildi |
| — | Bu konuda depoda kod yok, bölüm slayt ve video temelli |

**Verilog:**

| Dosya | Durum | Not |
|-------|-------|-----|
| `week3/*.v` (9 dosya) | ✔ | `full_adder_hier.v` için `half_adder.v` de derlenmeli |
| `week4/counter.v`, `dff.v`, `shreg.v`, `fsm_moore.v`, `fsm_mealy.v` | ✔ | |
| `week4/ripple_carry_adder.v` | ✔ | `week3/full_adder.v` ile birlikte derlenmeli |
| `week4/register.v` | ✖ | Port `rstn`, kod `rst` diyor — Bölüm 50.4 |
| `week5/*.v` (CLA, çarpıcılar) | ✔ | Üç ayrı konfigürasyon test edildi — Bölüm 53–54 |
| `week6/filter_fixed.v`, `filter_da.v`, `filter_tb.v` | ✔ | `filter_tb.v`, MATLAB'ın ürettiği beklenen çıkışları gömülü taşıyan, kendi kendini denetleyen bir testbench; Icarus Verilog ile `filter_fixed` üzerinde çalıştırıldığında TEST COMPLETED (PASSED) verdi. MATLAB kullanılmadı — Bölüm 55 |
| `week6/fpu.v`, `tb_fpu.v` | ◐ | Vivado `fp_addsub` IP çekirdeğini çağırıyor; deponun `tb_fpu.v` testbench'i ve Ek G.1'deki `fp_addsub_model.v` ile `iverilog -g2005` altında derlenip simüle edildi: toplama 8,0625, çıkarma 7,6875 doğru çıktı (7,875 ± 0,1875). Doğrulanan yalnızca çevre mantığı (yükleme, valid, ready); IP'nin iç davranışı doğrulanmadı — Bölüm 56 |

**Assembly:**

| Dosya | Durum | Not |
|-------|-------|-----|
| `week8/add.asm`, `branch.asm`, `compare.asm`, `shift.asm`, `logical.asm` | ✔ | Yazmaç dökümleri kitabın RV32I yorumlayıcısıyla üretildi — Bölüm 59 |
| `week8/test1.asm` | ✔ | Assemble oluyor |
| `week8/procedure.asm` | ✔ | Assemble oluyor ve kitabın RV32I yorumlayıcısında çalışıyor; yorumlayıcıyla izlenen davranış başlık yorumuyla uyuşmuyor — Bölüm 61.4 |
| `week8/lw_sw.asm` | ✖ | Satır 12'de fazladan virgül — Bölüm 59.4 |
| `midterm/midterm_q_2.asm`, `midterm_q_5.asm` | ✔ | Vize çözümleri. Assemble edildi; kitabın RV32I yorumlayıcısıyla çalıştırıldı, sonuçlar e = 6 ve mem[0x110] = 10 olarak doğrulandı — Bölüm 62 |

**Kod bulunmayan konular (—):** tek çevrimli CPU, çok çevrimli CPU,
boru hattı, forwarding/hazard birimleri, önbellek. Bu bölümler
`lecture09`–`lecture14` slaytları ve video anlatımı üzerine kuruludur.

## 0.8 Yazım kuralları

- **İngilizce terimler** orijinal hâliyle bırakılır: `datapath`,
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

## Kısım III kaynak notu

- **0.2** — Syllabus tablosu `lecture14.pdf` s.1'den (C sürümü, dönemin
  son slaytlarındaki program). Üç sürümün karşılaştırması `lecture01.pdf` s.11,
  `lecture03.pdf` s.1 ve `lecture14.pdf` s.1'in birebir okunmasıyla
  çıkarıldı. "Trends in Computer Architecture" içeriği `lecture14.pdf`
  s.22'den. Yedi buyrukla başlama kararı `lecture10.pdf` s.2.
- **0.4** — Depo yapısı `github.com/mbaykenar/computer-architecture`
  ana dalından, tam commit geçmişiyle birlikte incelendi (26 commit).
- **0.5** — Kitap hazırlanırken kullanılan sürümler: Icarus Verilog 12.0,
  binutils 2.42, gcc 13.2.0. Simülatör önerileri `lecture03.pdf`
  s.7-19'dan.
- **0.6** — C kodu `lecture03.pdf` s.27'deki slayt görselinden birebir
  alındı; derleme ve disassembly çıktıları kitap hazırlanırken üretildi.
- **0.7** — Depodaki bütün Verilog ve assembly dosyalarının derleme/assemble denemeleri kitap hazırlanırken yapıldı.
- Bu bölümün dayanağı slaytlar ve depodur.


## Kısım IV — ZYNQ SoC İLE DONANIM/YAZILIM TASARIMI

## 0.1 Kaynaklar

Bu kısım dört kaynaktan yazılıyor:

**1. Video serisi.** [ZYNQ SoC HW/SW Tasarımı](https://www.youtube.com/playlist?list=PLZyLAHn50930Hq2XaipM45g9_f9Un948b)
oynatma listesi: 17 video, Ekim 2021 – Ağustos 2023
arasında yayınlanmış. Videolardaki sözlü anlatım katmanı — hocanın
uyarıları, canlı çözdüğü tıkanmalar, sektörel yorumları — bu kısmın kullandığı öbür kaynaklarda yazılı olarak bulunmuyor; bu katman için videolar esas alındı.

**2. Kaynak kod deposu.** `github.com/mbaykenar/zynq-soc-hw-sw-design`.
Yedi ders klasörü içeriyor: `ders6`, `ders9`, `ders14`, `ders15`, `ders16`,
`ders17`, `ders18`. İçinde VHDL kaynak dosyaları, Vivado block design'ı
üreten Tcl betikleri, Vitis C kodları ve bir `.xsa` donanım tanımı var.

> **Not:** Hocanın diğer deposu `mbaykenar/apis_anatolia`'nın README'si hâlâ
> bir `ZYNQ_SOC_HW_SW_TASARIMI` klasöründen bahsediyor, ama o klasör artık
> orada değil — içerik yukarıdaki ayrı depoya taşınmış. Eski bağlantıyı
> takip edenler boş dönerler.

**3. Üretici ve standart belgeleri.** Bu serinin, Kısım III'teki (Bilgisayar Mimarisi) `lecture_notes/` PDF'lerine karşılık gelen bir slayt seti **yok**. Teorinin yazılı omurgası bu kez
üretici ve standart belgeleri: DS190 (Zynq-7000 SoC Data Sheet: Overview;
AMD/Xilinx), UG585 (Technical Reference Manual; AMD/Xilinx), ZedBoard
Hardware User's Guide (Avnet/Digilent), ANSI/VITA 57.1 (FMC standardı; VITA).

**4. Kaynakların bağımsız incelenmesi.** VHDL ve C kaynaklarının
okunması, Tcl betiklerinin ve `.xsa` arşivinin incelenmesi, üretici veri
sayfalarındaki sayıların kontrolü.

## 0.2 Doğrulama seviyeleri

Bu kısmın önceki kısımlardan en büyük farkı burada. Zynq tasarımının önemli
bir kısmı Vivado'nun grafik arayüzünde, IP Integrator tuvalinde yapılıyor.
Vivado bu kitabın yazıldığı ortamda kullanılmadı. Bu yüzden block design'lar Vivado'da açılmadı; sentez/yerleştirme raporları ve bitstream üretilmedi (bu adımlar kart gerektirmez). Kart gerektiren adımlar ise ayrı bir kısıttır ve 0.3'te listelenmiştir. Bu nedenle bu kısımda her
bölümün sonunda o bölümün hangi seviyede doğrulandığı açıkça yazıyor:

| İşaret | Anlamı |
|---|---|
| **✔ Kodla doğrulandı** | Kaynak dosya okundu ve davranış koda göre çıkarıldı. Kod ayrıca çalıştırıldıysa bölüm notunda "çalıştırılarak" diye yazar |
| **◐ Betikten doğrulandı** | Vivado açılmadı; block design `.tcl` dosyasından satır satır okundu. Betikte açıkça yazılı IP'ler, bağlantılar ve adres atamaları buradan alınmıştır; otomatik atanan ya da yürütmeye bağlı sonuçlar doğrulanmamıştır |
| **◐ Belgeden doğrulandı** | Üretici ya da standart belgesiyle (veri sayfası, kullanım kılavuzu, standart metni) karşılaştırıldı |
| **○ Videoya özgü** | Yalnızca video anlatımına dayanıyor, bağımsız kaynak yok |

Dördüncü seviyeyi görmek bir kusur işareti değil; hocanın kişisel
yorumları, sektör gözlemleri ve canlı deneyimleri zaten yalnızca orada
bulunur. Önemli olan, okuyucunun hangisini okuduğunu bilmesi.

## 0.3 Bu kısmın sınırı

Bu kısmın sınırı iki ayrı nedene dayanıyor: Vivado
kullanılmadı ve fiziksel ZedBoard yok. Dolayısıyla:

- **Vivado ve kart olmadan yapıldı:** VHDL kaynaklarını GHDL ile
  derleyip simüle etmek (testbench'ler Ek I'de ve `dogrulama/kisim-4`
  klasöründedir), hocanın UVVM testbench'lerini çalıştırmak, block design'ı Tcl'den belgelemek, betikte açıkça yazılı olduğu ölçüde adres haritalarını
  çıkarmak, C kodunu ARM derleyicisiyle derleyip QEMU'da çalıştırmak; PL'deki CDMA ve FIFO'nun yerini kitabın yazdığı yazılım modeli tutar (Ek H.5).
- **Yapılmadı (kart gerektirmez):** Block design'ı Vivado'da
  açmak, sentez/yerleştirme raporlarını görmek, bitstream üretmek. Neden:
  Vivado kullanılmadı.
- **Yapılamıyor (kart gerektirir):** Bitstream'i karta yüklemek, ILA ile
  gerçek dalga formu yakalamak, kart üzerinde ölçüm almak, QSPI flash'a
  imaj yazıp boot ettirmek.

Kart üzerinde ölçülen başarım rakamları videodan alınmıştır ve ○ ile işaretlenmiştir; Ders 1, 2, 8 ve 10 dışındaki derslerin sözlü anlatımı YouTube transkriptiyle karşılaştırılmıştır.

## 0.4 Bölüm haritası

| Aşama | Bölümler | İlgili dersler |
|---|---|---|
| Aşama 1 — Platform | Neden Zynq (74) / ZedBoard künyesi (75) / Zynq mimarisi (76) | 1, 2 |
| Aşama 2 — Üç Adımlı Üçleme | Saf PL (77) / AXI GPIO donanım (78) ve yazılım (79) / Custom IP donanım (80) ve yazılım (81) | 3–7 |
| Aşama 3 — AXI Veriyolu | Protokol (82) / AXI4-Full custom IP (83) | 8, 9 |
| Aşama 4 — Boot ve Kalıcı Dağıtım | Boot aşamaları (84) / QSPI imajı (85) | 10, 11 |
| Aşama 5 — Bellek ve Veri Transferi | Linker script (86) / DMA kavramı (87) / PS DMA ölçümü (88) / AXI CDMA (89) | 12–15 |
| Aşama 6 — AXI-Stream | AXI-Stream FIFO ve ILA (90) / Custom AXI-Stream IP (91) | 16, 17 |
| Kapanış | Kaynaklardaki hatalar ve yöntem (92) | — |

Depodaki yedi ders klasöründen `ders18/`, oynatma listesindeki hiçbir videoya karşılık gelmediği için açıklama gerektiriyor.

Oynatma listesi 17 video içeriyor ve seri Ders 17'de bitiyor (bkz. Bölüm 91.9). Depodaki `ders18/` klasörü,
çekilmemiş bir dersin tamamlanmamış testbench'idir; başlıca eksikleri ve kitap için tamamlanan hâlinin sonucu Bölüm 91.9'dadır.


## Kısım V — ÇİP TASARIMI

## 0.1 Kaynaklar ve yetki sırası

Bu kısım dört ayrı kaynak katmanından derleniyor. Aynı sürüm ve aynı yapılandırma için aynı iddiada çelişki çıktığında yukarıdaki katman aşağıdakini geçersiz kılar:

1. **OpenLane deposunun kendi kaynak kodu** — tek bir etiket değil, ilgili dersin videosunun çekildiği tarihe en
   yakın sürüm etiketine `git checkout` edilerek okunur. Her ders için kullanılan etiket ilgili bölümlerin metninde ve kaynak notlarında yazılıdır (ör. `2022.06.11_01.51.35`, `2022.07.14_01.36.48`). Bir yol, bir
   değişken adı veya bir varsayılan değer söz konusuysa incelenen etiket için belirleyici kaynak budur.
   İncelenen etiket videoda kullanılan sürümle aynı olmayabilir; bu yüzden sonuç o etiketin davranışı olarak verilir.
2. **Hocanın kendi depoları** — `mbaykenar/apis_anatolia` içindeki
   `OPEN_SOURCE_ASIC_DESIGN/rtl/` klasörü (10 dosya: `picorv32.v` ve alt
   modülleri, `config.tcl`, `picorv32.sdc`, `pin_order.cfg`, `counter.v`);
   `mbaykenar/openlane-designs` (aralarında derslerdeki I2C tasarımının da
   bulunduğu OpenLane tasarımları ve sık görülen hataların listesi);
   `mbaykenar/caravel-test` (I2C makrosunun Caravel yapılandırması).
3. **Birinci elden dokümantasyon** — SkyWater PDK, efabless Caravel,
   OpenROAD ve Yosys belgeleri.
4. **Video kaydı ve transkripti** — [Çip Tasarımı Dersleri](https://www.youtube.com/playlist?list=PLZyLAHn50933bLMsXUxmsQMSdaIjEMRcB)
   oynatma listesinden: hocanın sözlü anlatımı, ekranda gösterdiği
   sayılar, canlı çözdüğü hatalar. Bunlara Google Gemini'nin çıkardığı
   özetler üzerinden ulaşıldı (bkz. Önsöz, Yapay zekâ kullanımı). On altı dersin hepsinin sözlü anlatımı YouTube transkriptiyle de karşılaştırıldı.

Bu sıralama OpenLane'e ilişkin iddialar için geçerlidir; PDK ve Caravel'e ilişkin iddialarda ilgili projenin kendi kaynağı (madde 3) esas alınır. Bir OpenLane varsayılanı ile derste görülen değer arasındaki fark tek başına çelişki sayılmaz: varsayılanlar incelenen etikete, derste kullanılan değerler saptanabildiği ölçüde dersin yapılandırmasına (`config.tcl` ya da videoda görünen ayar) bağlanarak verilir.

**Bu kısmın en büyük yapısal zorluğu şu:** önceki dört kısımda (Mantıksal
Devre Tasarımı, VHDL ile FPGA Programlama, Bilgisayar Mimarisi, Zynq SoC)
derste yazılan kodun önemli bir bölümü depoda duruyordu ve derlenip çalıştırılarak doğrulanabiliyordu; bunun istisnaları vardı (ör. Kısım II'nin Vivado gerektiren dersleri, Kısım III'ün işlemci bölümleri, Kısım IV'ün block design'ları ile C kodu). Her kısmın tam doğrulama kapsamı kendi yerinde verilir (Kısım II için Bölüm 24; bu bölümde Kısım III 0.7 ve Kısım IV 0.2–0.3). Burada durum tersine dönüyor. Serinin Ders 5'ten
itibaren üzerinde çalıştığı tasarım OpenCores'un `i2c_master_top`
modülü, Ders 4'ünki yine OpenCores'un FPU'su — ikisi de ders deposunda
(`apis_anatolia`) yok. Oradaki `picorv32` projesi hocanın seriye paralel
yürüttüğü ayrı bir çalışma. I2C tasarımının kaynağı ve yapılandırması
hocanın sonradan açtığı `openlane-designs` ve `caravel-test` depolarında
bulunuyor; ama bu dosyalar derslerdeki her çalışmanın ayarını taşımaz ve
çalışma çıktılarını içermez. Bu yüzden **videodan aktarılan sayılar ○ ile işaretlenir**; yanlarına, hocanın dosyaları OpenLane ile kitap için yeniden çalıştırılarak alınan sayılar ✔ ile eklenir (Bölüm 97.6). İkisi her zaman aynı değildir, çünkü videodaki sürüm ve ayarlar tam olarak bilinmiyor. Bu kısımda doğrulama işareti bu yüzden diğer
kısımlardan daha kritik.

## 0.2 Doğrulama seviyeleri

Bu kısımda her başlık ve her önemli iddia şu üç işaretten birini taşır:

| İşaret | Anlamı |
|---|---|
| ✔ | Kaynak koddan doğrulandı. OpenLane deposundaki kod (Tcl betikleri dahil) incelenen etikette okundu, ya da kod kitap hazırlanırken çalıştırıldı. |
| ◐ | Belgeden ya da OpenLane deposu dışındaki yazılı kaynaktan (README, PDK belgeleri, Caravel belgeleri) doğrulandı. Birinci elden yazılı kaynak var, çalıştırılmadı. |
| ○ | Yalnızca videoya dayanıyor. Bağımsız doğrulanamadı; hocanın ekranda gösterdiği ya da söylediği şey esas alındı. |

Bir iddia yanlış çıkarsa silinmiyor, **düzeltilmiş hâliyle ve neyin yanlış
olduğu belirtilerek** yazılıyor. Kaynaklarda bulunan hatalar Ek C'de
toplu olarak listeleniyor.

## 0.3 Neden video sırası değil konu sırası

Serinin omurgası doğrusal bir RTL2GDS akışıdır (Ders 5–13); ilk dört video (1–4) kurulum ve ekosistemi, son üç video (14–16) üretim tarafını anlatır. Kitap bu öbeklenmeyi büyük ölçüde izler; iki ders konuya göre bölünür: Ders 1 hem Öbek 1'de hem Öbek 2'de, Ders 14 hem Öbek 1'de hem Öbek 4'te ele alınır. Her bölümün dayandığı dersler Ek A'da verilir; videoya oradan dönülebilir.

## 0.4 Kısmın yapısı

- **Öbek 1 — Ekosistem** (Bölüm 93–96; Ders 1, 2, 14): ASIC/FPGA farkı, açık kaynak
  yığının üç ayağı, SKY130 PDK, Open MPW ekonomisi
- **Öbek 2 — OpenLane'e giriş** (Bölüm 97–100; Ders 1, 3, 4): kurulum, çalışma dizini
  anatomisi, tasarım ekleme, `config.tcl`
- **Öbek 3 — RTL2GDS aşamaları** (Bölüm 101–109; Ders 5–13): linting, synthesis,
  STA/SDC, floorplan, placement, CTS, routing, sign-off, GDS
- **Öbek 4 — Üretim ve Caravel** (Bölüm 110–112; Ders 14–16): Caravel çerçevesi,
  kurulum, `i2c_master_top` entegrasyonu

Aşağıdaki ekler kitap geneline aittir; listede bu kısımla ilgili olanlar verilmiştir:

- **Ek C** — Kaynaklardaki hata ve tutarsızlıklar (bu kısma ait 13 kayıt)
- **Ek J** — `config` değişken referansı, aşama aşama
- **Ek K** — komut referansı ve dosya yolları
- **Ek L** — kitap hazırlanırken alınan ölçümler ve başvuru değerleri

> **Okuyucuya bir uyarı**
> Bu seri 2022–2024 arasında çekildi. Kitabın Bölüm 110.6'sında
> anlatıldığı gibi **efabless Mart 2025'te faaliyetlerini durdurdu**;
> Eylül 2025'te ChipFoundry (Umbralogic Technologies LLC) varlıklarını
> satın aldı. Ders 14–16'daki yerleştirme akışı kitap için Aralık 2026'da
> çalıştırıldı (Bölüm 112.8); komutlar ve depo adresleri yine de değişebilir. Videolarda gösterilen efabless üretim hizmeti, fiyatlar ve shuttle takvimi serinin çekildiği döneme aittir ve artık geçerli değildir.
