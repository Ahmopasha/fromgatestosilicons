# Bölüm 42 — Bilgisayar Mimarisi Nedir? Sistem, Katmanlar, Bileşenler

Dersin ilk videosu tamamen slayt üzerinden ilerleyen bir giriş ve
vizyon dersi. Kod yok, simülasyon yok. Ama burada kurulan çerçeve —
"bilgisayar mimarisi hangi katmanla ilgilenir" sorusunun cevabı —
kitabın geri kalanının haritası olduğu için baştan işlenmeye değer.

## 42.1 Dersin kaynakları ve değerlendirmesi

Hoca beş kaynak öneriyor; üçü kitap, ikisi ders videosu serisi.

**Kitaplar:**

| Kitap | Yazarlar | Yayınevi |
|-------|----------|----------|
| *Computer Organization and Design — RISC-V Edition: The Hardware Software Interface* (2. baskı) | David A. Patterson, John L. Hennessy | Morgan Kaufmann |
| *Digital Design and Computer Architecture — RISC-V Edition* | Sarah L. Harris, David Money Harris | Morgan Kaufmann |
| *Computer Principles and Design in Verilog HDL* | Yamin Li | Wiley / Tsinghua University Press |

Birincisi dersin ana referansı. Bölüm 63'te işlenecek yedi buyrukluk
işlemci tasarımı doğrudan bu kitabın izlediği yoldur. İkincisi
mantıksal devre temellerinden CPU tasarımına köprü kuran, daha giriş
seviyesi bir metin. Üçüncüsü Verilog'la işlemci gerçeklemeye odaklı.

**Video serileri:**

- **Oğuz Ergin — "Bilgisayar Mimarisi"** (48 video, Türkçe). Bu dersin
  konularını Türkçe olarak paralel bir anlatımla veriyor.
- **Onur Mutlu — "Digital Design and Computer Architecture"**
  (ETH Zürich, Spring 2022, 36 video, İngilizce). Daha derin ve daha
  geniş kapsamlı.

**Değerlendirme:** %30 proje + %25 vize + %45 final, ayrıca %10 bonus
ödev. Proje dörder kişilik gruplarla yapılıyor. Ders BZ403 ve YZ210
kodlarıyla açılmış; ders saati Salı 08:30–10:30. Soru-cevap ve ders
notu paylaşımı için Piazza kullanılıyor.

> Dersin bu kitaptaki karşılığı açısından önemli bir not: proje
> %30'luk ağırlıkla en büyük tek kalem, ama depoda proje tanımı ya da
> proje kodu yok. Slaytta da "İleride açıklayacağım" deniyor. Projenin
> ne olduğu, videolarda geçmediği sürece bu kitapta yer alamayacak.

## 42.2 Bilgisayar mimarisi hangi katmanla ilgilenir?

Dersin çerçevesini çizen slayt, bir bilgisayar sistemini
problemden elektronlara uzanan bir katman yığını olarak gösteriyor ve
"bilgisayar mimarisi" teriminin iki farklı okumasını üst üste koyuyor:

```
   Problem
   Algorithm
   Program/Language          ┐
   System Software           │  Computer Architecture
   SW/HW Interface     ┐     │  (expanded view)
   Micro-architecture  │     │
   Logic               │     │
   Devices             ┘     ┘
   Electrons
        ▲
        └── Computer Architecture (narrow view):
            yalnızca SW/HW Interface + Micro-architecture
```

**Dar bakış (narrow view)** yalnızca iki katmanı kapsar:

- **SW/HW Interface** — yazılımın donanımda gördüğü yüz. Buyruk kümesi
  mimarisi (ISA) budur: hangi buyruklar var, kaç yazmaç var, bellek
  nasıl adreslenir. Bölüm 57–62'nin konusu.
- **Micro-architecture** — o arayüzün donanımda *nasıl* gerçeklendiği.
  Aynı ISA, tek çevrimli de gerçeklenebilir, boru hatlı da. Bölüm 63–67'nin
  konusu.

Bu ayrım dersin belkemiği. Aynı ISA'nın farklı mikromimarilerle
gerçeklenebilmesi, hem RISC-V'in var oluş nedeni hem de Bölüm 63-67'da
tek çevrimli → çok çevrimli → boru hatlı ilerleyişin mantığı.

**Geniş bakış (expanded view)** algoritmadan cihazlara kadar uzanır ve
bir performans probleminin çözümünün her katmanda aranabileceğini
söyler. Bölüm 46'da başarım denklemini kurarken bunun somut karşılığını
göreceğiz: derleyici buyruk sayısını ve CPI'ı etkiler, mikromimari
CPI'ı ve saat periyodunu etkiler.

### Bu katmanlara neden ihtiyacımız var?

Hoca ikinci videoda aynı şemaya dönüp bu kez katmanların *varlık
sebebini* anlatıyor. Özü şu: donanım tasarımı, sonuçta elektronları
denetleme işidir; ama atomlara ya da elektronlara dönüp "akımı şuradan
ilet" diyemeyiz. İnsanın problemi çözme biçimi ile fiziksel elektron
hareketi arasında bir çeviri zinciri gerekir. Bu zincir tam olarak
şudur:

```
C / C++ (yüksek seviye)
   ↓
Instruction Set Architecture (ISA)
   ↓
Micro-architecture
   ↓
Logic gates
```

Yığındaki her katman, üstündekine bir *soyutlama* sunar ve altındaki
karmaşayı gizler. C yazan kişinin transistörü bilmesi gerekmez, ama
arada birinin o çeviriyi yapması gerekir. Bu dersin konusu, o zincirin
ortadaki iki halkasıdır.

Bu anlatım slaytlarda yazmıyor; şema var, gerekçe sözlü.

## 42.3 Bir bilgisayar sistemi neyden oluşur?

Hoca sistemi dört ana dala ayırıyor:

```
Computer system
├── Computer
│   ├── CPU (processor) ── ALUs, FPUs
│   │                   ── Register files, control unit
│   │                   ── Caches, TLBs
│   ├── Memory
│   └── I/O interfaces
├── Software
│   ├── System software (DOS, Linux, Windows, CentOS…)
│   ├── Utilities (compiler, assembler, linker, debugger…)
│   └── Applications
├── I/O devices (klavye, fare, ekran, disk, ağ denetleyici, kamera…)
└── Power supply
```

Bu ağacın CPU dalındaki her kutu bu kitapta bir bölüme karşılık geliyor:
ALU ve FPU → Bölüm 53–56 (aritmetik devreler), Register File ve control
unit → Bölüm 63–67 (mikromimari), cache → Bölüm 68–71 (bellek sistemi).

Yazılım tarafındaki **utilities** satırı da boş bir liste değil: bu
kitapta compiler (Yöntem ve Kaynaklar bölümü, 20), assembler (Bölüm 59) ve disassembler
(Bölüm 61) fiilen kullanılıyor.

Ayrı bir slaytta aynı yapı üç katmanlı soyutlama olarak da veriliyor:

- **Application SW** — Office, Chrome, MATLAB, oyunlar, mobil bankacılık
- **System SW** — Windows, Linux, Android, macOS, GCC, Clang, linker,
  loader, device driver
- **HW** — CPU, bellek, I/O, disk

## 42.4 Donanım nasıl gerçeklenir: FPGA, ASIC, gömülü sistem

Slaytlar tasarımın üç farklı hedefini ayırıyor.

**FPGA sayısal tasarım.** RTL tasarım bir donanım tanımlama diliyle
(Verilog, VHDL, SystemVerilog) yazılır ve yeniden yapılandırılabilir
bir yongaya sentezlenir. Bu kitaptaki bütün Verilog kodunun hedefi
budur.

**ASIC tasarım.** Aynı RTL, bu kez tek amaçlı bir yongaya dönüştürülür.
Üretim maliyeti yüksek, birim maliyeti düşük.

**Gömülü sistemler ve IoT.** Hazır mikrodenetleyici kullanımı.
Slaytta pazarın oyuncuları ve komut kümeleri veriliyor — bu tablo
Bölüm 57'daki RISC vs CISC tartışmasının somut zeminidir:

| Üretici | MCU çekirdeği |
|---------|---------------|
| NXP | ARM ve PowerPC tabanlı |
| Microchip | PIC ve AVR tabanlı (32-bit'te ARM ve MIPS de) |
| Renesas | Renesas, ARM ve RISC-V tabanlı |
| ST | ARM tabanlı (8-bit'te ST tabanlı) |
| Infineon | ARM ve Tricore tabanlı |

Listede ARM'ın baskınlığı ve RISC-V'in Renesas üzerinden ticari MCU
dünyasına girmiş olması, dersin neden RISC-V üzerine kurulduğunu
kendiliğinden açıklıyor.

Ayrıca örnek CPU ve SoC mimarileri gösteriliyor: **Pulpino SoC**
(ETH Pulp ekibi), **CVA6 RISC-V CPU** (OpenHW Group), **Xilinx Zynq
SoC** ve **Microchip PolarFire SoC**. İlk ikisi açık kaynak RISC-V
tasarımları; son ikisi ticari, sabit çekirdek + FPGA dokusu barındıran
melez yongalar.

## 42.5 Sektörün yönü: yapay zekâ ve kendi çipini tasarlamak

Dersin motivasyon kısmı, bilgisayar mimarisinin neden hâlâ canlı bir
alan olduğunu üç örnekle kuruyor.

**Google TPU.** Slaytta TPU'nun blok şeması var ve merkezinde
"Matrix Multiply Unit (64K per cycle)" yazan bir sistolik dizi
(systolic array) duruyor. Genel amaçlı bir işlemci ya da GPU yerine,
yalnızca matris çarpımını — yani sinir ağlarının temel işlemi olan
doğrusal cebiri — hızlandırmak için tasarlanmış özel bir yonga. Şemada
ayrıca DDR3 arayüzleri, weight FIFO, unified tampon, accumulator ve
activation blokları görülüyor: veri yolu tasarımının, uygulamanın
şekline göre nasıl özelleştiğinin ders kitabı örneği.

**NVIDIA Volta GV100.** GPU tarafı. Hocanın sözlü vurgusu şu: GPU'lar
artık yalnızca oyun ve 3B grafik için değil, Amazon ve Microsoft gibi
şirketlerin sunucularında yapay zekâ modeli eğitimi (training) için
kullanılıyor. GPU'yu bu iş için uygun kılan şey, yüzlerce-binlerce
çekirdekli yapısı sayesinde kayan noktalı (floating-point) çarpımları
paralel olarak yapabilmesi. Bu, Bölüm 56'da IEEE-754 aritmetiğini
işlerken tekrar karşımıza çıkacak.

**Dikey entegrasyon: Tesla ve Apple.** İki ayrı slayt, "kendi çipini
tasarlayan şirket" olgusuna ayrılmış. Hocanın Apple örneğindeki
vurgusu, sürecin kademeli olduğu: Apple uzun süre Intel gibi
şirketlere çip ürettirdi, bu süreçte ciddi bir *know-how* biriktirdi,
sonra kendi donanım ekibini kurup M1/M2 serisini tamamen kendisi
tasarladı. Yani dikey entegrasyon bir günde alınan bir karar değil,
birikmiş bilginin sonucu.

## 42.6 Türkiye bağlamı: TEKNOFEST Çip Tasarım Yarışması

Slaytlardan biri "KASIRGA'YA TEBRİKLER !!!" başlığını taşıyor ve
TEKNOFEST birincilik kupasıyla poz veren ekibin fotoğrafı ile
**TEKNOFEST Çip Tasarım Yarışması** görselini yan yana koyuyor.
Görselde yarışmanın destekçileri de görünüyor: T.C. Sanayi ve Teknoloji
Bakanlığı, TÜBİTAK BİLGEM ve YongaTek.

Hocanın buradaki tavsiyesi doğrudan: donanım sektörüne girmek isteyen
öğrenciler bu yarışmalara **öğrencilik yıllarında** katılmalı. Yarışma
işlemci tasarımı, sayısal görüntü işleme ve analog gibi ayrı
kategorilerde yapılıyor.

Bu ders için önemli bir bağlam: hoca 2022'den beri YongaTek
Microelectronics'te çalışıyor (slayt 2), yani yarışmanın destekçi
kurumlarından birinde. Anlattığı işlemci tasarımı akışı akademik bir
tatbikat değil, aynı ekibin ticari olarak yaptığı işin öğretim
sürümü.

## 42.7 Videoya özgü: 6 Şubat depremi ve mühendislik sorumluluğu

Hoca derse 6 Şubat 2023 depremini anarak başlıyor. Öğrencilere
söylediği şey, teknik bir konu değil ama dersin tonunu belirliyor:
mühendis adayları sorumlulukları yokmuş gibi davranamaz; elektronik,
savunma, altyapı ve ekonomi alanlarında ülkenin geleceğini bizzat
onlar inşa edecek.

Bu kısım slaytlarda yok. Dersin 2023 Bahar döneminde, depremden
haftalar sonra başladığı düşünülürse bağlam anlaşılır oluyor.

---

**Bölüm 42 kaynak notu**

- **42.1** — Kitap kapakları `lecture01.pdf` s.3-5'ten (slaytlarda metin
  katmanı yok, sayfalar görüntü olarak okundu). Video serileri s.6-7.
  Değerlendirme ve ders bilgileri s.8-10, Piazza s.12.
- **42.2** — Katman şeması ve dar/geniş bakış ayrımı s.32
  ("DERSİN GENEL ÇERÇEVESİ"). Üç katmanlı soyutlama s.22. Şemanın
  kaynağı, hocanın kendi belirttiği üzere Onur Mutlu'nun ders
  slaytlarıdır. "Bu katmanlara neden ihtiyacımız var?" alt başlığı
  **Ders 2'nin açılışından**, hocanın sözlü anlatımından; slaytta
  şema var, gerekçe yok. Konu bütünlüğü için video sırası yerine
  buraya yerleştirildi.
- **42.3** — Sistem ağacı s.21 ("COMPUTER SYSTEM").
- **42.4** — FPGA/ASIC s.23-24, gömülü sistemler ve MCU üretici listesi
  s.25-26, CPU/SoC örnekleri s.17-18.
- **42.5** — Google TPU blok şeması s.27, NVIDIA Volta GV100 s.28,
  Tesla s.29, Apple s.30. GPU'nun sunucularda AI eğitimi için
  kullanımı, Apple'ın know-how biriktirme süreci ve GPU'nun paralel
  floating-point avantajı **hocanın sözlü anlatımından**; slaytlarda
  yalnızca görseller var.
- **42.6** — s.31. Bir düzeltme: video özeti TEKNOFEST konusunu
  "slaytta yazmayan sözlü vurgu" olarak sınıflandırıyor, ama yarışma
  görseli ve destekçi kurum logoları slaytta mevcut. Sözlü olan kısım,
  yarışma kategorilerinin sayılması ve öğrencilere katılım tavsiyesi.
- **42.7** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- Bu bölümde kod yok; dersin ilk videosunda Verilog, assembly,
  simülatör ya da dalga formu gösterimi bulunmuyor.



---
