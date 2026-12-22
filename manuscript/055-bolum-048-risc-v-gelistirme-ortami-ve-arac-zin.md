# Bölüm 48 — RISC-V Geliştirme Ortamı ve Araç Zinciri

Bilgisayar mimarisi dersinin önceki haftaları kuramsaldı. Bu bölümde
ders, RISC-V kodunun nasıl çalıştırılacağı sorusuna geçiyor ve bunun
yollarını sıralıyor.

> **Yöntem ve Kaynaklar bölümü ile ilişkisi.** Yöntem ve Kaynaklar bölümündeki 0.5–0.6, kitabın doğrulama
> ortamının kurulumunu ve 3. hafta ödevinin çözümünü anlatır. Bu bölüm ise **dersin
> anlattığını** aktarıyor: hocanın önerdiği yollar, adlandırdığı
> araçlar ve verdiği ödev. İki bölümün çakıştığı yerlerde ayrıntı
> tekrarlanmıyor; kısa bir özet verilip Yöntem ve Kaynaklar bölümüne
> atıf yapılıyor.

## 48.1 RISC-V kodu çalıştırmanın dört yolu

Slaytlar dört yöntemi sıralıyor.

### 1) Geliştirme kartı

RISC-V çekirdekli bir MCU ya da SoC içeren bir kart alınır. İlgili IDE
üzerinde C veya assembly kod yazılır, derlenir ve yürütülebilir bir
dosya (`.elf`) üretilir. Bu dosya **JTAG** arayüzü üzerinden karta
yüklenir; **GDB** gibi bir hata ayıklayıcıyla program çalıştırılır,
adım adım izlenir, yazmaçlar ve bellek gözlenir.

Slaytta dört kart adlandırılıyor:

| Kart | Üretici |
|------|---------|
| HiFive Unmatched | SiFive |
| PolarFire SoC (ör. Icicle Kit) | Microchip |
| LoFive R1 | GroupGets |
| RED-V RedBoard | SparkFun |

### 2) Donanım emülatörü

RISC-V işlemcili bir donanım sistemi yazılımda emüle edilir. Emülasyon
ortamında Linux ya da FreeRTOS gibi işletim sistemleri
çalıştırılabilir; işletim sistemi olmadan (bare-metal) çalışan
programlar da denenebilir. Slayttaki örnek **QEMU**.

### 3) Buyruk kümesi simülatörü

Her buyruk adım adım çalıştırılıp yazmaç dosyası (Register File),
denetim ve durum yazmaçları (CSR) ile bellek içeriği incelenebilir.
Slaytta dört simülatör tanıtılıyor:

| Simülatör | Kaynak |
|-----------|--------|
| riscv-isa-sim (Spike) | `github.com/riscv-software-src/riscv-isa-sim` |
| riscvOVPsim | Imperas (ücretsiz sürüm) |
| **Ripes** | `github.com/mortbopet/Ripes` |
| **Venus** | VS Code eklentisi (`hm.riscv-venus`) |

Ripes arayüzü, seçili işlemci modelini ve buyruk kümesini gösterir;
dersteki örnekte tek çevrimli işlemci ve RV32IMC seçilidir. Ripes,
aynı programın tek çevrimli ve boru hatlı işlemci modellerinde
çalıştırılıp CPI değerlerinin karşılaştırılmasına olanak verir; bu
özellik tek çevrimli (Bölüm 63–64) ve boru hatlı (Bölüm 66–67)
işlemciler işlenirken işe yarar.

Arayüzde ayrıca kaynak assembly, disassemble edilmiş makine kodu ve
32 yazmacın anlık değerleri yan yana gösterilir; Bölüm 58–59'da
buyruk kodlamaları işlenirken bu üçlü görünüm gerekir.

### 4) RISC-V ana makine

Slaytta soru işaretleriyle veriliyor: doğrudan RISC-V işlemcili bir
bilgisayar kullanmak. Bu sayede x86 gibi bir ana makinede çapraz
derleme (cross-compile: bir mimaride çalışan derleyiciyle başka bir
mimari için kod üretme) ile hedef için binary üretmek yerine,
geliştirme doğrudan hedef mimaride yapılır. Derste örnek olarak bir RISC-V
geliştirme dizüstü bilgisayarı gösterilir.

Soru işaretleri, dersin verildiği 2023'te bu seçeneğin henüz yaygın
olmamasına bağlanabilir.

## 48.2 Assembly kodu nereden gelecek?

Slayt üç yol sayıyor:

1. **Elle yazılır.** Bölüm 57–61'in konusu; dersin deposundaki
   (`github.com/mbaykenar/computer-architecture`) `assembly/week8`
   klasörü bunun örnekleridir.
2. **Başkalarının yazdığı kodlar kullanılır.**
3. **Derlenen bir dille (C/C++) yazılır**, RISC-V toolchain ile
   derlenir, oluşan binary disassemble edilir.

Üçüncü yol, Yöntem ve Kaynaklar bölümünde izlenen yoldur; disassembly
çıktısının okunması Bölüm 60'ta (60.4) ele alınır. Slaytta resmî toolchain kaynağı da veriliyor:
`github.com/riscv-collab/riscv-gnu-toolchain`.

## 48.3 Toolchain nedir?

Slayt tanımı Wikipedia'dan alıyor: bir araç zinciri, karmaşık bir
yazılım geliştirme işini yapmak için kullanılan program takımıdır.
Zincirdeki araçlar genelde ardışık çalışır — her aracın çıktısı bir
sonrakinin girdisi olur: derleyicinin çıktısı assembler'a, onun
ürettiği nesne dosyası linker'a girer; `gcc` komutu bu adımları art
arda çağırır.

Temel bileşenler:

| Bileşen | İşi |
|---------|-----|
| **Assembler** | Assembly dilini makine koduna çevirir |
| **Linker** | Nesne dosyalarını ve kütüphaneleri tek yürütülebilir dosyada birleştirir |
| **Debugger** | Programı test etmek ve hata ayıklamak için |
| **Compiler** | Üst düzey dildeki kaynak kodu assembly ya da nesne koduna çevirir |
| **Runtime libraries** | Programın çalışırken gereksindiği destek işlevlerini, varsa işletim sistemi arayüzünü sağlar |

Bunun somut karşılığı, kurulu bir RISC-V toolchain'inin `bin`
klasörüdür; derste gösterilen kurulumda 31 çalıştırılabilir dosya var
ve hepsi `riscv64-unknown-elf-` önekiyle başlıyor:

```
addr2line   ar        as         c++       c++filt    cpp
elfedit     g++       gcc        gcc-12.1.0 gcc-ar    gcc-nm
gcc-ranlib  gcov      gcov-dump  gcov-tool  gdb      gdb-add-index
gprof       ld        ld.bfd     lto-dump   nm       objcopy
objdump     ranlib    readelf    run        size     strings    strip
```

Bu kitapta bunlardan dördü fiilen kullanılıyor: `gcc` (derleme),
`as` (assemble), `objdump` (disassemble) ve `objcopy` (binary
çıkarma). İlk üçünün kullanımı Yöntem ve Kaynaklar bölümündeki
komutlarda, `objcopy` ise Ek G'deki yardımcı kodlarda görülür.

Listedeki `gcc-12.1.0` adı, ödevde önerilen önceden derlenmiş paketin
(rv64imc-3.0.0) GCC sürümünü gösteriyor; Yöntem ve Kaynaklar
bölümünde bu kitabın kullandığı sürüm 13.2.0.

## 48.4 Linux ortamı

Slayda göre RISC-V donanım ve yazılım geliştirme için Linux
gerekebiliyor; pek çok açık kaynak yazılım ve donanım projesi de Linux
tabanlı dağıtımlar için hazırlanıyor. Slayt dört yol veriyor:

1. Bilgisayara doğrudan bir Linux dağıtımı kurmak (Ubuntu, openSUSE,
   CentOS, Mint…). Windows'un yanında dual-boot çalışabilir.
2. Sanal makine üzerinde çalıştırmak (VirtualBox, VMware…).
3. **WSL** (Windows Subsystem for Linux) ile Windows üzerinde
   doğrudan bir dağıtım çalıştırmak.
4. Cygwin ya da MSYS2/MinGW gibi, Windows üzerinde Unix benzeri bir
   komut satırı ve derleme ortamı kurmak. Bu ortamlar Linux çekirdeği
   sağlamaz ve Linux için derlenmiş ikili dosyaları çalıştırmaz.

Hocanın kendi tercihi slaytta yazılı: birinci yöntemi kullanıyor,
çünkü işletim sistemi bütün aygıtlar üzerinde paylaşımsız tam
performansla çalışıyor. Ama bu ders kapsamında RISC-V binary üretmek
gibi basit işler için **WSL'yi yeterli buluyor.**

## 48.5 Derleme ve disassemble

Slayttaki üç komut:

```bash
export PATH=/opt/riscv64i/bin:$PATH
riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -o main main.c
riscv64-unknown-elf-objdump --disassemble-all main > main.asm
```

`export PATH`, araç zincirinin `bin` klasörünü kabuğun arama yoluna
ekler. `-march` hedef buyruk kümesini, `-mabi` çağrı kuralını ve veri
tipi boyutlarını seçer (`ilp32`: `int`, `long` ve işaretçiler 32
bittir). Önekteki 64 yalnızca varsayılan hedefi gösterir; aynı
derleyici `rv32` için de kod üretebilir. Yürütülebilir dosyanın
bağlanabilmesi için ise kurulumun 32 bit kütüphaneleri de içermesi
(multilib) gerekir.

Üçüncü satır, derlenmiş binary'yi okunabilir bir assembly metnine
çeviriyor ve `main.asm` dosyasına yazıyor. Bu çıktının nasıl
okunacağı Bölüm 60'ta (60.4) ayrıntılı ele alınır.

## 48.6 3. hafta ödevi

Slaydın verdiği ödev dört adımlı:

1. Bilgisayarda yüklü değilse bir Linux dağıtımı kurun (48.4'teki dört
   yöntemden biri).
2. `github.com/stnolting/riscv-gcc-prebuilt` adresindeki **rv64imc**
   önceden derlenmiş RISC-V toolchain arşivini indirip
   `/opt/riscv64i/` klasörüne açın; `bin` klasörü `/opt/riscv64i/bin`
   yolunda olmalıdır.
3. Verilen C kodunu, 48.5'teki derleme seçeneklerinden yalnızca
   `-march` değerini değiştirerek (`-mabi=ilp32` aynı kalır; çıktılar
   üst üste yazılmasın diye farklı dosya adları vererek) önce
   `-march=rv32i`, sonra `-march=rv32imc` seçeneğiyle derleyip
   disassemble edin ve iki `<main>` kodu arasındaki farkı inceleyin.
4. Sonucu PDF raporu hâline getirip GitHub'da özel bir depo açın ve
   hocayı collaborator (ortak çalışan; slaytta "contributor") olarak
   ekleyin.

Ödevin C kodu ve çözümü **Yöntem ve Kaynaklar bölümündedir**. Koda göre
beklenen, `rv32i`'de `c = a * b` satırının `__mulsi3` çağrısına,
`rv32imc`'de tek bir `mul` buyruğuna dönüşmesi ve `main`'in belirgin
biçimde kısalmasıdır. `rv32i` temel buyruk kümesinde çarpma buyruğu
yoktur; derleyici bu yüzden çarpmayı, kendi destek kitaplığındaki
(libgcc) `__mulsi3` işlevini çağırarak yapar. gcc 13.2.0, binutils
2.42 ve picolibc başlıklarıyla, `-O0` düzeyinde derlenen nesne
dosyasında (`-c`) beklenen `main` boyutu `rv32i` için 80, `rv32imc`
için 44 bayttır; kesin boyut derleyici sürümüne, optimizasyon düzeyine
ve dosyanın bağlanmış olup olmadığına bağlıdır. 48.5'teki komut
bağlanmış dosya ürettiğinden, bağlayıcının `__mulsi3` çağrısını
kısaltabilmesi nedeniyle `rv32i` için görülen boyut birkaç bayt farklı
çıkabilir.

> **Dikkat.** Ödevdeki seçenek `rv32im` değil `rv32imc`'dir; yani `M`
> (tamsayı çarpma ve bölme) uzantısının yanında `C` (sıkıştırılmış
> buyruk) uzantısı da devrededir. Koda göre beklenen boyut kazancı,
> `M` ve `C` uzantılarının birleşik etkisidir.

Dördüncü madde slaytta yazılı olsa da, hocanın videodaki sözlü
vurgusu daha sert: bilgisayar mühendisliği dördüncü sınıf öğrencisi
olup hâlâ bir GitHub deposu olmayan öğrencilerin mezun olmaması
gerektiğini söylüyor. Ödevin raporunu GitHub üzerinden istemesi,
öğrencileri sürüm kontrolüyle tanıştırmaya da yarar.

## 48.7 Videoya özgü: geriye dönük uyumluluk çilesi

Hocanın bu derste açtığı ve slaytlarda karşılığı olmayan bir konu var:
**backward compatibility**.

Hocanın aktardığına göre Intel, x86'da geriye dönük uyumluluğu büyük
ölçüde ticari nedenlerle korur; bu yüzden seyrek kullanılan eski
buyrukların da desteklenmesi gerekir ve bu, tasarıma ek karmaşıklık
getirir. Hocanın örneği, 2005'te yazılmış bir programın 2023 model bir
i9'da da çalışmasının beklenmesidir.

Yeni bir ISA olan RISC-V, onlarca yıllık bir uyumluluk yükü taşımadan
tasarlanabilmiştir; bu, sayılan üstünlüklerinden biridir. Konu Bölüm
57'de (57.5) RISC ve CISC tartışmasıyla birlikte ayrıntılı işlenir.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 5. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture03.pdf ders notundandır. Bu derste kod yazılmaz; komutlar slayttaki terminal görüntülerinden aktarılmıştır.*
