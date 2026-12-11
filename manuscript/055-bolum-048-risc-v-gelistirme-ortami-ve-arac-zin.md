# Bölüm 48 — RISC-V Geliştirme Ortamı ve Araç Zinciri

Bu noktaya kadar her şey kâğıt üzerindeydi. Bu bölümde ders ilk kez
"peki bunu nasıl çalıştıracağız" sorusunu soruyor ve RISC-V kodunu
gerçekten çalıştırmanın yollarını sıralıyor.

> **Yöntem ve Kaynaklar bölümü ile ilişkisi.** Yöntem ve Kaynaklar bölümündeki 0.5–0.6, bu kitabın kendi doğrulama
> ortamını kurup 3. hafta ödevini çözdü. Bu bölüm ise **dersin
> anlattığını** aktarıyor: hocanın önerdiği yollar, adlandırdığı
> araçlar ve verdiği ödev. İkisi çakışan yerde tekrar edilmiyor,
> Yöntem ve Kaynaklar bölümüne atıf yapılıyor.

## 48.1 RISC-V kodu çalıştırmanın dört yolu

Slaytlar dört yöntemi sıralıyor.

### 1) Geliştirme kartı

RISC-V çekirdekli bir MCU ya da SoC içeren bir kart alınır. İlgili IDE
üzerinde C veya assembly kod yazılır, derlenir ve yürütülebilir bir
dosya (`.elf`) üretilir. Bu dosya **JTAG** ile karta yüklenir, bir
debug protokolüyle (**GDB**) program çalıştırılır, adım adım izlenir,
yazmaçlar ve bellek gözlenir.

Slaytta dört kart adlandırılıyor:

| Kart | Üretici |
|------|---------|
| HiFive Unmatched | SiFive |
| PolarFire SoC | Microchip |
| LoFive R1 | GroupGets |
| RED-V RedBoard | SparkFun |

### 2) Donanım emülatörü

RISC-V işlemcili bir donanım sistemi yazılımda emüle edilir. Emülasyon
ortamında Linux, FreeRTOS veya bare-metal gibi işletim sistemleri ve
kütüphaneler üzerinde çalışılabilir. Slayttaki örnek **QEMU**.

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

Ripes ekran görüntüsünde dikkat çeken bir ayrıntı var: pencerenin sağ
alt köşesinde **"Processor: Single-cycle processor — ISA: RV32IMC"**
yazıyor. Yani Ripes yalnızca buyruk yürütmüyor, hangi mikromimariyi
simüle ettiğini de söylüyor. Bölüm 63-66'te tek çevrimli, çok
çevrimli ve boru hatlı işlemcileri işlerken Ripes'in bu özelliği
doğrudan işimize yarayacak: aynı programı farklı mikromimarilerde
çalıştırıp CPI farkını görebiliyoruz.

Ekran görüntüsünde ayrıca kaynak assembly, disassemble edilmiş makine
kodu ve 32 yazmacın anlık değerleri yan yana duruyor — Bölüm 57–62'de
buyruk kodlamalarını işlerken tam bu üçlü görünüme ihtiyacımız olacak.

### 4) RISC-V ana makine

Slaytta soru işaretleriyle veriliyor: doğrudan RISC-V işlemcili bir
bilgisayar kullanmak. Bu sayede x86 gibi bir ana makinede
cross-compile ile hedef için binary üretmek yerine, geliştirme
doğrudan hedef mimaride yapılır. Slayttaki örnek bir RISC-V geliştirme
dizüstü bilgisayarı ilanı.

Soru işaretleri yerinde: 2023 itibarıyla bu, diğer üçü gibi olgun bir
seçenek değil.

## 48.2 Assembly kodu nereden gelecek?

Slayt üç yol sayıyor:

1. **Kendimiz yazarız.** Bölüm 57–62'nin konusu; `assembly/week8` klasörü
   bunun örnekleri.
2. **Başkaları yazmıştır, onları kullanırız.**
3. **Derlenen bir dille (C/C++) yazarız**, RISC-V toolchain ile
   derleriz, oluşan binary'yi disassemble ederiz.

Üçüncü yol, Yöntem ve Kaynaklar bölümünde fiilen uyguladığımız yoldur ve Bölüm 61'in
konusu olacak. Slaytta resmî toolchain kaynağı da veriliyor:
`github.com/riscv-collab/riscv-gnu-toolchain`.

## 48.3 Toolchain nedir?

Slayt tanımı Wikipedia'dan alıyor: bir araç zinciri, karmaşık bir
yazılım geliştirme işini yapmak için kullanılan program takımıdır.
Zincirdeki araçlar genelde ardışık çalışır — her aracın çıktısı bir
sonrakinin girdisi olur.

Temel bileşenler:

| Bileşen | İşi |
|---------|-----|
| **Assembler** | Assembly dilini makine koduna çevirir |
| **Linker** | Birden çok program dosyasını tek programa bağlar |
| **Debugger** | Programı test etmek ve hata ayıklamak için |
| **Compiler** | Kaynak koddan yürütülebilir kod üretir |
| **Runtime libraries** | İşletim sistemiyle arayüz kurar |

Bunun somut karşılığı bir sonraki slaytta: kurulu bir RISC-V
toolchain'inin `bin` klasörünün ekran görüntüsü. Yaklaşık kırk
çalıştırılabilir dosya var ve hepsi `riscv64-unknown-elf-` önekiyle
başlıyor:

```
addr2line   ar        as         c++       c++filt    cpp
elfedit     g++       gcc        gcc-12.1.0 gcc-ar    gcc-nm
gcc-ranlib  gcov      gcov-dump  gcov-tool  gdb      gdb-add-index
gprof       ld        ld.bfd     lto-dump   nm       objcopy
objdump     ranlib    readelf    run        size     strings    strip
```

Bu kitapta bunlardan dördü fiilen kullanılıyor: `gcc` (derleme),
`as` (assemble), `objdump` (disassemble) ve `objcopy` (binary
çıkarma). Tablodaki soyut tanımların karşılığını görmek için
Yöntem ve Kaynaklar bölümü'daki komutlara bakmak yeterli.

`gcc-12.1.0` satırı, hocanın kullandığı sürümü de ele veriyor —
Yöntem ve Kaynaklar bölümünde bu kitabın kullandığı sürüm 13.2.0.

## 48.4 Linux ortamı

RISC-V donanım ve yazılım geliştirme için çoğu zaman Linux gerekiyor;
açık kaynak projelerin büyük kısmı Linux dağıtımları için
hazırlanıyor. Slayt dört yol veriyor:

1. Bilgisayara doğrudan bir Linux dağıtımı kurmak (Ubuntu, openSUSE,
   CentOS, Mint…). Windows'un yanında dual-boot çalışabilir.
2. Sanal makine üzerinde çalıştırmak (VirtualBox, VMware…).
3. **WSL** (Windows Subsystem for Linux) ile Windows üzerinde
   doğrudan bir dağıtım çalıştırmak.
4. Cygwin, MinGW gibi Linux komutlarını Windows'ta çalıştırabilen bir
   ortam kurmak.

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

Üçüncü satır, derlenmiş binary'yi okunabilir bir assembly metnine
çeviriyor ve `main.asm` dosyasına yazıyor. Bölüm 61'de bu çıktının
nasıl okunacağını ayrıntılı işleyeceğiz.

## 48.6 3. hafta ödevi

Slaydın verdiği ödev dört adımlı:

1. Bilgisayarda yüklü değilse bir Linux dağıtımı kurun (48.4'teki dört
   yöntemden biri).
2. `github.com/stnolting/riscv-gcc-prebuilt` adresindeki **rv64imc**
   önceden derlenmiş RISC-V toolchain binary'sini `/opt/riscv64i/`
   klasörüne kaydedin.
3. Verilen C kodunu önce `-march=rv32i`, sonra `-march=rv32imc`
   seçenekleriyle derleyip disassemble edin ve iki `<main>` kodu
   arasındaki farkı inceleyin.
4. Sonucu PDF raporu hâline getirip GitHub'da özel bir depo açın ve
   hocayı contributor olarak ekleyin.

Ödevin C kodu ve çözümü **Yöntem ve Kaynaklar bölümündedir**: `rv32i`'de `c = a * b`
satırı `__mulsi3` yazılım çağrısına dönüşüyor, `rv32imc`'de tek `mul`
buyruğu oluyor ve `main` 80 bayttan 44 bayta iniyor.

> **Bir düzeltme.** Ders 5 video özeti ödevi "`rv32i` ile `rv32im`"
> karşılaştırması olarak aktarıyor. Slaytta yazan `rv32imc`'dir —
> yani yalnızca `M` (çarpma) değil, `C` (sıkıştırılmış buyruk)
> uzantısı da devrededir. Fark önemli: Yöntem ve Kaynaklar bölümünde görüldüğü gibi
> boyut kazancının bir kısmı `M`'den değil, `C`'den geliyor.

Dördüncü madde slaytta yazılı olsa da, hocanın videodaki sözlü
vurgusu daha sert: bilgisayar mühendisliği dördüncü sınıf öğrencisi
olup hâlâ bir GitHub deposu olmayan öğrencilerin mezun olmaması
gerektiğini söylüyor. Ödevin raporunu GitHub üzerinden istemesinin
sebebi de bu — sürüm kontrolünü ders içine zorla sokmak.

## 48.7 Videoya özgü: geriye dönük uyumluluk çilesi

Hocanın bu derste açtığı ve slaytlarda karşılığı olmayan bir konu var:
**backward compatibility**.

Intel'in x86 işlemcileri 1978'deki buyruk kümesini hâlâ desteklemek
zorunda. Sebebi teknik değil ticari: müşteri 2005'te yazılmış bir
programı 2023 model bir i9'da çalıştıramazsa isyan eder. Sonuç olarak
mühendisler yepyeni ve daha verimli mimariler tasarlarken, artık
kimsenin kullanmadığı eski buyrukları da donanımda barındırmak zorunda
kalıyor. Bu da çip tasarımını ciddi biçimde zorlaştırıyor.

Bu, RISC-V'in neden var olduğu sorusunun cevabının yarısı: yeni bir
ISA, kırk yıllık bagajı taşımak zorunda değildir. Konu Bölüm 56'da
RISC ve CISC tartışmasıyla birlikte ayrıntılı işlenecek.

---

**Bölüm 48 kaynak notu**

- **48.1** — `lecture03.pdf` s.7-19. Dört yöntem, kart adları, QEMU,
  dört simülatör ve RISC-V ana makine seçeneği slayttadır. Ripes ekran
  görüntüsündeki "Single-cycle processor / RV32IMC" ayrıntısı s.13'ün
  görselinden okundu (metin katmanı yok); oradan çıkarılan yorum bu
  kitaba aittir.
- **48.2** — s.20.
- **48.3** — s.21 ve s.23, ikisi de görsel olarak okundu. Toolchain
  tanımı slaytta Wikipedia alıntısı olarak veriliyor. `bin` klasörü
  listesi s.23'ün ekran görüntüsünden çıkarıldı; `gcc-12.1.0`
  gözlemi bu kitabın eklemesidir.
- **48.4** — s.24. Dört yöntem ve hocanın tercihi slaytta yazılıdır.
- **48.5** — s.26.
- **48.6** — s.27. Ödev metni slayttadır. Video özetindeki `rv32im`
  ifadesi düzeltilmiştir; slaytta `rv32imc` yazıyor. GitHub deposu
  olmayan öğrencilere dair uyarı **hocanın sözlü anlatımından**.
- **48.7** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- Bu bölümde canlı kod yazımı yok; hoca slayt üzerindeki terminal
  ekran görüntülerinden anlatıyor. Komutların bu ortamda gerçekten
  çalıştırılmış hâli Yöntem ve Kaynaklar bölümündedir.
