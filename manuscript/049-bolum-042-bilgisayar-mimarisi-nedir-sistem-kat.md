# Bölüm 42 — Bilgisayar Mimarisi Nedir? Sistem, Katmanlar, Bileşenler

Dersin ilk videosu tamamen slayt üzerinden ilerleyen bir giriş ve
vizyon dersi. Kod yok, simülasyon yok. Ama burada kurulan çerçeve —
"bilgisayar mimarisi hangi katmanla ilgilenir" sorusunun cevabı —
kitabın geri kalanının haritası olduğu için baştan işlenmeye değer.

## 42.1 Dersin kaynakları ve değerlendirmesi

Bu bölümün dayandığı ders, 2022-2023 Bahar döneminde Erciyes
Üniversitesi'nde BZ403 (ve YZ210) koduyla verilen Bilgisayar Mimarisi
dersidir; "hoca" sözcüğü dersi veren öğretim elemanını gösterir.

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
ödev. Proje dörder kişilik gruplarla yapılıyor.

> Dersin proje tanımı ve kodu ders deposunda yer almadığı için proje bu
> kitapta işlenmemiştir.

## 42.2 Bilgisayar mimarisi hangi katmanla ilgilenir?

Dersin çerçevesini çizen slayt, bir bilgisayar sistemini
problemden elektronlara uzanan bir katman yığını olarak gösteriyor ve
"bilgisayar mimarisi" teriminin iki farklı okumasını üst üste koyuyor:

```
   Problem
   Algorithm                                      ┐
   Program/Language                               │
   System Software                                │  Computer Architecture
   SW/HW Interface     ┐  Computer Architecture   │  (expanded view)
   Micro-architecture  ┘  (narrow view)           │
   Logic                                          │
   Devices                                        ┘
   Electrons
```

**Dar bakış (narrow view)** yalnızca iki katmanı kapsar:

- **SW/HW Interface** — yazılımın donanımda gördüğü yüz. Buyruk kümesi
  mimarisi (ISA) budur: hangi buyruklar var, kaç yazmaç var, bellek
  nasıl adreslenir. Bölüm 57–62'nin konusu.
- **Micro-architecture** — o arayüzün donanımda *nasıl* gerçeklendiği.
  Aynı ISA, tek çevrimli de gerçeklenebilir, boru hatlı da. Bölüm 63–67'nin
  konusu.

Bu ayrım dersin belkemiği. Aynı ISA'nın farklı mikromimarilerle
gerçeklenebilmesi, Bölüm 63–67'deki tek çevrimli → çok çevrimli → boru
hatlı ilerleyişin mantığıdır.

**Geniş bakış (expanded view)** algoritmadan cihazlara (Devices:
transistör gibi yarı iletken aygıtlar) kadar uzanır ve bir performans probleminin çözümünün her katmanda aranabileceğini
söyler. Bölüm 47'de başarım denklemi kurulurken bunun somut karşılığı
görülecektir: derleyici buyruk sayısını ve CPI'yı (buyruk başına çevrim
sayısı) etkiler, mikromimari CPI'yı ve saat periyodunu etkiler.

### Bu katmanlara neden ihtiyaç var?

Hoca ikinci videoda aynı şemaya dönüp bu kez katmanların *varlık
sebebini* anlatıyor. Özü şu: donanım tasarımı, sonuçta elektronları
denetleme işidir; ama atomlara ya da elektronlara dönüp "akımı şuradan
ilet" denemez. İnsanın problemi çözme biçimi ile fiziksel elektron
hareketi arasında bir çeviri zinciri gerekir. Bu zincirin
sadeleştirilmiş hali şöyledir:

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

## 42.3 Bir bilgisayar sistemi neyden oluşur?

Hoca sistemi dört ana dala ayırıyor:

```
Computer system
├── Computer
│   ├── CPU (processor) ── ALUs, FPUs (kayan nokta birimleri)
│   │                   ── Register files, control unit
│   │                   ── Caches, TLBs (adres çevirilerini tutan önbellekler)
│   ├── Memory
│   └── I/O interfaces
├── Software
│   ├── System software (DOS, Linux, Windows…)
│   ├── Utilities (compiler, assembler, linker, debugger…)
│   └── Applications
├── I/O devices (klavye, fare, ekran, disk, ağ denetleyici, kamera…)
└── Power supply
```

Bu ağacın CPU dalındaki kutuların çoğu bu kitapta bir bölüme karşılık geliyor:
ALU ve FPU → Bölüm 53–56 (aritmetik devreler), Register File ve control
unit → Bölüm 63–67 (mikromimari), cache → Bölüm 68–71 (bellek sistemi).

Yazılım tarafındaki **utilities** satırı da boş bir liste değil: bu
kitapta compiler (Yöntem ve Kaynaklar bölümü ile Bölüm 48), assembler
(Bölüm 59–60) ve disassembler (Bölüm 60) fiilen kullanılıyor.

Ayrı bir slaytta aynı yapı üç katmanlı soyutlama olarak da veriliyor:

- **Application SW** — Office, Chrome, MATLAB, oyunlar, mobil bankacılık
- **System SW** — Windows, Linux, Android, macOS, GCC, Clang, linker,
  loader, device driver
- **HW** — CPU, bellek, I/O, disk

Bu daha kaba sınıflamada derleyici ve linker gibi yardımcı araçlar da
sistem yazılımı içinde sayılır.

## 42.4 Donanım nasıl gerçeklenir: FPGA, ASIC, gömülü sistem

Slaytlar tasarımın üç farklı hedefini ayırıyor.

**FPGA sayısal tasarım.** RTL tasarım bir donanım tanımlama diliyle
(Verilog, VHDL, SystemVerilog) yazılır ve yeniden yapılandırılabilir
bir yongaya sentezlenir. Bu kitaptaki sentezlenebilir Verilog
tasarımlarının hedefi de budur; testbench kodları yalnızca simülasyonda
çalışır.

**ASIC tasarım.** Büyük ölçüde aynı RTL, bu kez uygulamaya özgü, sabit
bir yongaya dönüştürülür. Tek seferlik tasarım ve maske maliyeti (NRE) yüksektir;
yüksek adetli üretimde birim maliyeti FPGA'ya göre düşüktür.

**Gömülü sistemler ve IoT.** Burada yeni bir yonga tasarlanmaz;
çoğunlukla hazır bir mikrodenetleyici (MCU) ya da SoC üzerinde yazılım
geliştirilir. Slaytta pazarın oyuncuları ve kullandıkları çekirdek
aileleri veriliyor; buyruk kümesi yaklaşımları (RISC ve CISC) Bölüm 57'de
ele alınır:

| Üretici | MCU çekirdeği |
|---------|---------------|
| NXP | ARM ve PowerPC tabanlı |
| Microchip | PIC ve AVR tabanlı (32-bit'te ARM ve MIPS de) |
| Renesas | Renesas, ARM ve RISC-V tabanlı |
| ST | ARM tabanlı (8-bit'te ST tabanlı) |
| Infineon | ARM ve TriCore tabanlı |

Listede ARM ağırlıktadır; RISC-V de Renesas gibi köklü bir üreticinin
ürün yelpazesinde yer almaktadır.

Ayrıca örnek CPU ve SoC mimarileri gösteriliyor: **Pulpino SoC**
(ETH Pulp ekibi), **CVA6 RISC-V CPU** (OpenHW Group), **Xilinx Zynq
SoC** ve **Microchip PolarFire SoC**. İlk ikisi açık kaynak RISC-V
tasarımları; son ikisi ticari, sabit çekirdek + FPGA dokusu barındıran
melez yongalar.

## 42.5 Sektörün yönü: yapay zekâ ve kendi çipini tasarlamak

Dersin motivasyon kısmı, bilgisayar mimarisinin neden hâlâ canlı bir
alan olduğunu üç örnekle kuruyor.

**Google TPU.** Slaytta TPU'nun (Tensor Processing Unit) blok şeması var
ve merkezinde "Matrix Multiply Unit (64K per cycle)" (matris çarpma
birimi) yazan bir sistolik dizi (systolic array) duruyor. 64K, çevrim
başına yaklaşık 65 bin (256×256) çarp-topla işlemi demektir; sistolik
dizide veri, komşu işlem birimleri arasında adım adım aktarılarak
işlenir. TPU, genel amaçlı bir işlemci ya
da GPU değil, özel bir yongadır. Birinci nesil TPU, ağırlıklı olarak
matris çarpımını hızlandırmak için tasarlanmıştır; aktivasyon gibi sinir
ağı adımları için de ayrı bloklar içerir. Birinci nesil TPU'da bu birimin
yanında DDR3 arayüzleri, weight FIFO (ağırlık kuyruğu), unified buffer
(birleşik tampon), accumulator (biriktirici) ve activation (aktivasyon)
blokları yer alır: veri yolu tasarımının, uygulamanın şekline göre nasıl özelleştiğinin
ders kitabı örneği.

**NVIDIA Volta GV100.** GPU tarafı. Hocanın sözlü vurgusu şu: GPU'lar
artık yalnızca oyun ve 3B grafik için değil, Amazon ve Microsoft gibi
şirketlerin sunucularında yapay zekâ modeli eğitimi (training) için
kullanılıyor. GPU'yu bu iş için uygun kılan başlıca özellik, CPU
çekirdeklerinden çok daha basit binlerce işlem birimiyle kayan noktalı
(floating-point) çarpma ve toplamaları paralel yapabilmesidir. Bu, Bölüm 56'da IEEE-754 aritmetiği
işlenirken yeniden ele alınacaktır.

**Dikey entegrasyon: Tesla ve Apple.** İki ayrı slayt, "kendi çipini
tasarlayan şirket" olgusuna ayrılmış. Tesla slaytı iki yonga gösteriyor:
araçlarda Full Self-Driving yazılımını çalıştıran çıkarım (inference)
yongası FSD Chip ve Dojo sisteminin yapay zekâ eğitimi yongası Dojo
Chip. Hoca, Apple örneğinde bilgi birikimini öne çıkarıyor: işlemci
tasarlamak ciddi bir *know-how* istediği için Apple bu işi önceleri Intel'e
bırakmıştı, artık kendi donanım ekibiyle yapıyor. Geçiş kademeli
oldu: Apple Mac'lerde Intel işlemcileri kullandığı yıllarda iPhone ve iPad
için kendi yongalarını tasarlayarak birikim edindi, sonra M1 ile Mac'te de
kendi tasarımına geçti; yongaların üretimini TSMC yapar. Yani dikey entegrasyon bir günde alınan bir karar
değil, birikmiş bilginin sonucu.

## 42.6 Türkiye bağlamı: TEKNOFEST Çip Tasarım Yarışması

Derste **TEKNOFEST Çip Tasarım Yarışması** ve yarışmanın 2022 birincisi
KASIRGA (TOBB ETÜ öğrenci takımı) anılıyor. Yarışmanın destekçileri
Türkiye Teknoloji Takımı, T.C. Sanayi ve Teknoloji Bakanlığı, TÜBİTAK
BİLGEM ve YongaTek.

Hoca, o yılın yarışması için geç kalındığını ama öğrencilerin bir sonraki
yıl **katılabileceklerini** söylüyor. Yarışma işlemci tasarımı, sayısal
görüntü işleme ve analog gibi ayrı kategorilerde yapılıyor; işlemci
tasarımı kategorisi, bu derste yapılmaya çalışılan işin ta kendisidir.

Dersin verildiği dönemde hoca, 2022'den beri yarışmanın destekçileri
arasında yer alan YongaTek Microelectronics'te çalışmaktaydı.

## 42.7 Videoya özgü: 6 Şubat depremi ve mühendislik sorumluluğu

Hoca derse 6 Şubat 2023 depremini anarak başlıyor. Öğrencilere
söylediği şey, teknik bir konu değil ama dersin tonunu belirliyor:
mühendis adayları sorumlulukları yokmuş gibi davranamaz; geleceği
başkalarından beklemeden kendileri kuracaklar. Doğal afetler, ekonomi ve
savunma sanayisi, bu sorumluluğun alanları olarak anılıyor.

Dersin 2022-2023 Bahar döneminde, depremden haftalar sonra başladığı
düşünülürse bağlam anlaşılır oluyor.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin
1. dersine ve 2. dersin açılışına dayanır; şekil ve tablolar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture01.pdf ders notundandır. Katman şemasının kaynağı, hocanın belirttiği üzere Onur
Mutlu'nun ders slaytlarıdır. Bu derste kod yoktur.*
