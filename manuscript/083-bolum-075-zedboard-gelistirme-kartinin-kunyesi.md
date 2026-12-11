# Bölüm 75 — ZedBoard: Geliştirme Kartının Künyesi

## 75.1 Çip

ZedBoard'un üzerindeki yonga **Xilinx Zynq-7000 XC7Z020-CLG484**. Kartın
kullanım kılavuzuna göre erken üretim kartlarda mühendislik numunesi
("CES") silikonu bulunuyordu, sonraki sevkiyatlarda üretim silikonuna
geçildi.

Küçük bir isimlendirme tuzağı: eski ZedBoard belgelerinde aynı paket
**CSG484** olarak da geçiyor. Xilinx paket kodunu sonradan CLG484 olarak
değiştirdi; ikisi aynı fiziksel pakettir. 2012 tarihli bir kılavuzla 2021
tarihli bir Vivado kart tanımını yan yana koyduğunuzda bu fark
karşınıza çıkabilir.

## 75.2 PL tarafı: XC7Z020'nin kaynakları

Aşağıdaki tablo DS190'ın kendi özet tablosundan alındı ve doğrulandı:

| Kaynak | XC7Z020 |
|---|---|
| Eşdeğer programlanabilir mantık hücresi | 85K |
| Look-Up Table (LUT) | 53.200 |
| Flip-flop | 106.400 |
| Block RAM | 4,9 Mb (140 adet 36 Kb blok) |
| DSP dilimi (18×25 MACC) | 220 |
| Tepe DSP başarımı (simetrik FIR) | 276 GMAC/s |
| MMCM / PLL | 4 / 4 |
| PL eşdeğeri | Artix-7 FPGA dokusu |

Bu rakamlar boş bir merak değil. Kitabın ilerleyen bölümlerinde "bu IP
kaça sığar" sorusu tekrar tekrar gelecek ve payda hep bu tablo olacak.
Özellikle 220 DSP dilimi ve 140 BRAM bloğu, hızlandırıcı tasarımında
gerçek bir üst sınır.

Bir ölçek notu: XC7Z020'nin PL'si Artix-7 sınıfı. Ailenin üst ucundaki
XC7Z045 aynı PS'ye sahip ama 218.600 LUT ve 900 DSP taşıyor — yani PS
tarafı değişmezken PL dört katına çıkabiliyor. Zynq ailesinde ölçeklenen
şey işlemci değil, doku.

## 75.3 PS tarafı

PS, ailenin tamamında aynıdır — XC7Z010'dan XC7Z100'e kadar değişmez.
ZedBoard'daki XC7Z020 için:

| Özellik | Değer |
|---|---|
| İşlemci | Çift çekirdekli ARM Cortex-A9 MPCore, CoreSight'lı |
| Azami frekans | 667 MHz (-1 hız sınıfı); 766 MHz (-2); 866 MHz (-3) |
| Başarım | Çekirdek başına 2,5 DMIPS/MHz |
| L1 önbellek | Çekirdek başına 32 KB buyruk + 32 KB veri, 4-yollu |
| L2 önbellek | 512 KB, 8-yollu, iki çekirdek arasında paylaşımlı |
| Çip içi bellek (OCM) | 256 KB, çift portlu, PL'den de erişilebilir |
| DMA | 8 kanal (4'ü PL'ye ayrılmış) |
| Uzantılar | NEON SIMD, tek/çift duyarlıklı kayan nokta birimi |

ZedBoard'daki çip -1 hız sınıfında, yani ARM çekirdekleri 667 MHz üst
sınırında.

Bu tablodaki iki satır ileride özellikle önemli olacak. **256 KB OCM**,
Ders 14 ve 15'teki bellek başarımı karşılaştırmalarının üç yarışmacısından
biri (diğerleri DDR3 ve BRAM). **8 kanallı DMA denetleyicisi**, Ders 14'ün
konusu olan PS DMA'nın ta kendisi — ve dördünün PL'ye ayrılmış olması,
o dersteki tasarımın neden öyle kurulduğunu açıklıyor.

## 75.4 Kart üzerindeki kaynaklar

ZedBoard'un kullanım kılavuzundan:

**Bellek**
- 512 MB DDR3 (128M × 32 yapılandırma)
- 256 **Mb** QSPI Flash

> Bu ikinci satırda dikkat: birçok satıcı listesi bunu "256 MB" olarak
> yazıyor. Kartın kendi kullanım kılavuzu **256 Mb** (yani 32 MB) diyor.
> Boot imajının sığıp sığmayacağını hesaplarken doğru olan ikincisi.

**Arayüzler ve çevre birimleri**
- 10/100/1G Ethernet, USB OTG 2.0, USB-UART köprüsü, SD kart
- Beş Pmod başlığı: dördü PL tarafında, biri (JE1) PS tarafında MIO
  pinlerine bağlı
- Bir adet LPC FMC konektörü, bir AMS başlığı
- HDMI çıkışı, 12-bit renkli VGA, 128×32 OLED ekran
- Ses: line-in, line-out, kulaklık, mikrofon (ADAU1761 codec)

**Kullanıcı arayüzü**
- 8 dip/sürgü anahtar (PL)
- 7 buton (2 PS, 5 PL)
- 9 kullanıcı LED'i (1 PS, 8 PL) + DONE LED'i
- 2 reset butonu (1 PS, 1 PL)

**Saatler**
- 33,333 MHz (PS)
- 100 MHz (PL)

Bu listedeki **PS/PL etiketleri kitabın en çok başvurulacak
ayrıntılarından biri.** Ders 3'te PL tarafındaki 8 anahtar ve 8 LED saf
FPGA mantığıyla sürülecek; işlemci hiç devreye girmeyecek. Ders 4-5'te
aynı anahtarlar ve LED'ler bu kez AXI GPIO IP'si üzerinden işlemciye
bağlanacak. Aynı fiziksel pinler, iki bambaşka mimari — serinin öğretme
yöntemi tam olarak bu.

İki saat girişinin ayrı olması da tesadüf değil: PS ve PL ayrı güç ve saat
alanlarındadır. PS, PL kapalıyken çalışabilir; nitekim boot sırası da
budur — önce işlemci açılır, PL'yi sonra işlemci yapılandırır.

## 75.5 FMC: genişleme konektörü ve bir uyum tuzağı

Videonun en somut mühendislik uyarısı burada. **FMC (FPGA Mezzanine
Card)**, ANSI/VITA 57.1 standardıyla tanımlanan bir genişleme arayüzü:
taşıyıcı kartın (burada ZedBoard) FPGA pinlerini bir ara katman kartına
açar.

Standart iki konektör tanımlıyor:

| | LPC (Low Pin Count) | HPC (High Pin Count) |
|---|---|---|
| Toplam pin | 160 | 400 |
| Kullanıcı tanımlı tek uçlu sinyal | 68 | 160 |
| Diferansiyel çift | 34 | 80 |
| Seri alıcı-verici (MGT) çifti | 1 | 10 |
| Fiziksel dizilim | 40×4 sıra | 40×10 sıra |

**ZedBoard'da LPC konektörü var.** Hocanın uyarısı da bununla ilgili:
genişleme kartı alırken HPC isteyen kartlara dikkat edilmeli.

Uyarıyı standardın kendi diliyle netleştirmekte fayda var, çünkü uyumluluk
tek yönlü:

- **LPC ara katman kartı → HPC taşıyıcı: sorunsuz.** LPC pin dizilimi
  HPC'nin alt kümesidir; LPC kartı HPC yuvasına takılır ve çalışır.
- **HPC ara katman kartı → LPC taşıyıcı: eksik.** Konektörler fiziksel
  olarak birleşir, ama HPC kartının beklediği pinlerin çoğu karşılıksız
  kalır. Kart yerine oturur, tasarım çalışmaz.

ZedBoard bir **LPC taşıyıcı** olduğu için pratik kural şudur: bu karta
alınacak FMC genişleme kartı LPC olmalı. HPC bir kart alındığında sorun
satın alma anında değil, tasarım sentezlenip pin ataması yapılırken
ortaya çıkar — yani en geç fark edilecek yerde.

## 75.6 AD7960 ADC FMC kartı

Videoda tanıtılan ikinci donanım, Analog Devices'ın AD7960 değerlendirme
kartı. Çipin künyesi:

- 18 bit çözünürlük
- 5 MSPS örnekleme hızı
- Yük yeniden dağıtımlı ardışık yaklaşım (SAR) mimarisi
- Diferansiyel giriş: IN+ ve IN− pinleri 0 V ile 4,096 V/5 V arasında
  zıt fazda salınır
- Dönüşüm sonuçları tek bir LVDS seri arayüzden okunur
- Referans gerilimi çipe dışarıdan uygulanır

Değerlendirme kartı **EVAL-AD7960FMCZ**, taşıyıcıya 160 pinli FMC
konektörüyle bağlanıyor — yani LPC, yani ZedBoard'la uyumlu. Analog
Devices'ın kendi sürücü belgeleri de bu kartın ZedBoard ile birlikte
çalıştığını doğruluyor.

Bu kart serinin ilerleyen derslerinde kullanılmıyor; videoda gösterilme
sebebi, FMC'nin ne işe yaradığını somutlaştırmak. Yine de niçin böyle bir
kartın Zynq'e takıldığı öğretici: 5 MSPS'de 18 bitlik veri, saniyede 90
Mbit ham akış demektir. Bunu bir işlemcinin `for` döngüsüyle karşılamak
mümkün değil; veriyi PL yakalar, tamponlar, belki ön işler, sonra PS'ye
teslim eder. Serinin geri kalanı — AXI, DMA, AXI-Stream — tam olarak bu
teslimatın nasıl yapılacağını anlatıyor.

---

## Bölüm 75 kaynak notu

- **75.1** — ◐ Belgeden doğrulandı. Çip modeli ve CES/üretim silikonu ayrımı
  ZedBoard Hardware User's Guide'dan; CSG484/CLG484 isim değişikliği kılavuzun
  farklı sürümlerinin karşılaştırılmasından çıkarıldı.
- **75.2** — ◐ Belgeden doğrulandı. Tablonun tamamı DS190 (v1.11.1),
  Tablo 1 ve Tablo 5'ten birebir alındı. XC7Z045 karşılaştırması aynı
  tablodan.
- **75.3** — ◐ Belgeden doğrulandı. DS190, APU bölümü. Hız sınıfının -1
  olduğu ZedBoard kılavuzundaki parça numarasından (XC7Z020-**1**CLG484).
- **75.4** — ◐ Belgeden doğrulandı. ZedBoard Hardware User's Guide özellik
  listesi. QSPI kapasitesindeki Mb/MB uyuşmazlığı kılavuz ile satıcı
  listelerinin karşılaştırılmasından; kılavuz esas alındı.
- **75.5** — ○ Videoya özgü (hocanın uyarısı) + ◐ Belgeden doğrulandı
  (pin sayıları ve uyumluluk yönü ANSI/VITA 57.1 belgelerinden). Videonun
  aktarımında uyumluluğun **tek yönlü** olduğu belirtilmemiş; bu ayrıntı
  standarttan eklendi.
- **75.6** — ◐ Belgeden doğrulandı. AD7960 veri sayfası ve
  EVAL-AD7960FMCZ kullanıcı kılavuzu (160 pinli FMC konektörü). ZedBoard
  uyumluluğu Analog Devices'ın no-OS sürücü belgelerinden. Son paragraftaki
  veri hızı hesabı bana ait, videoda yok.
