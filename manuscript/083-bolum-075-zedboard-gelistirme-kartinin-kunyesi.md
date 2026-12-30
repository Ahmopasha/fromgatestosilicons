# Bölüm 75 — ZedBoard: Geliştirme Kartının Künyesi

## 75.1 Çip

ZedBoard'un üzerindeki yonga **Xilinx Zynq-7000 XC7Z020-1CLG484C**. Kartın
kullanım kılavuzuna göre erken üretim kartlarda mühendislik numunesi
("CES") silikonu bulunuyordu, sonraki sevkiyatlarda üretim silikonuna
geçildi.

Küçük bir isimlendirme tuzağı: eski belgelerde **CSG484** yazımına da
rastlanır; kılavuzun güncel sürümü ve Xilinx veri sayfası **CLG484**
kullanır.

## 75.2 PL tarafı: XC7Z020'nin kaynakları

Aşağıdaki değerler, Xilinx'in Zynq-7000 genel bakış veri sayfasındaki (DS190) tablolardan derlendi:

| Kaynak | XC7Z020 |
|---|---|
| Eşdeğer programlanabilir mantık hücresi | 85K |
| Look-Up Table (LUT) | 53.200 |
| Flip-flop | 106.400 |
| Block RAM | 4,9 Mb (140 adet 36 Kb blok) |
| DSP dilimi (18×25 MACC) | 220 |
| Tepe DSP başarımı (simetrik FIR) | 276 GMAC/s |
| MMCM (saat yönetim bloğu) / PLL | 4 / 4 |
| PL eşdeğeri | Artix-7 FPGA dokusu |

Tepe DSP başarımı simetrik FIR süzgeci ve en hızlı hız sınıfı için verilen
üst değerdir; ZedBoard'daki -1 sınıfı yongada daha düşüktür.

Bu rakamlar boş bir merak değil. Kitabın ilerleyen bölümlerinde bir IP'nin bu yongaya sığıp sığmadığı sorulduğunda karşılaştırma bu tabloya göre yapılacak.
Özellikle 220 DSP dilimi ve 140 BRAM bloğu, hızlandırıcı tasarımında
gerçek bir üst sınır.

Bir ölçek notu: XC7Z020'nin PL'si Artix-7 sınıfı. Ailenin büyük üyelerinden XC7Z045 aynı PS mimarisini taşır (azami frekansı -1 hız sınıfında aynı, -2 ve -3 hız sınıflarında daha yüksektir), ama PL'si Kintex-7 sınıfıdır ve 218.600 LUT ile 900 DSP dilimi içerir; LUT sayısı XC7Z020'nin yaklaşık 4,1 katıdır. Zynq ailesinde asıl ölçeklenen,
işlemciden çok dokudur.

## 75.3 PS tarafı

PS'nin mimarisi, önbellek boyutları, OCM'si ve çevre birimleri aile
genelinde ortaktır; çekirdek sayısı (Z-7007S, Z-7012S ve Z-7014S tek
çekirdeklidir) ve azami frekans ise yongaya ve hız sınıfına göre değişir.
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

ZedBoard'daki çip -1 hız sınıfında (parça numarasındaki -1), yani ARM
çekirdekleri 667 MHz üst sınırında.

Bu tablodaki iki satır ileride özellikle önemli olacak. **256 KB OCM**,
Bölüm 88 ve 89'daki bellek başarımı karşılaştırmalarının üç yarışmacısından
biri (diğerleri DDR3 ve BRAM). **8 kanallı DMA denetleyicisi**, Bölüm 88'in
konusu olan PS DMA'dır; kanallarının dördü PL'ye ayrılmıştır.

## 75.4 Kart üzerindeki kaynaklar

ZedBoard'un kullanım kılavuzundan:

**Bellek**

- 512 MB DDR3 (PS; 128M × 32 yapılandırma)
- 256 **Mb** QSPI Flash (PS)

> Bu ikinci satırda dikkat: bazı satıcı listelerinde bu değer "256 MB"
> olarak geçebiliyor. Kartın kendi kullanım kılavuzu **256 Mb** (yani 32 MB)
> diyor. Boot imajının sığıp sığmayacağı 32 MB'a göre hesaplanmalıdır.

**Arayüzler ve çevre birimleri**

- 10/100/1G Ethernet, USB OTG 2.0, USB-UART köprüsü, SD kart (PS)
- Beş Pmod başlığı: dördü PL tarafında, biri (JE1) PS tarafında MIO'ya
  (PS'ye ait çok işlevli giriş/çıkış pinleri) bağlı
- Bir adet LPC FMC konektörü, bir AMS (analog/karma sinyal) başlığı (PL)
- HDMI çıkışı, 12-bit renkli VGA, 128×32 OLED ekran (PL)
- Ses: line-in, line-out, kulaklık, mikrofon (PL; ADAU1761 codec)

**Kullanıcı arayüzü**

- 8 dip/sürgü anahtar (PL)
- 7 buton (2 PS, 5 PL)
- 9 kullanıcı LED'i (1 PS, 8 PL) + DONE LED'i
- 2 reset butonu (1 PS, 1 PL)

**Saatler**

- 33,333 MHz (PS)
- 100 MHz (PL)

Bu listedeki **PS/PL etiketleri kitabın en çok başvurulacak
ayrıntılarından biri.** Bölüm 77'de PL tarafındaki 8 anahtar saf FPGA
mantığıyla okunacak ve 8 LED sürülecek; işlemci hiç devreye girmeyecek.
Bölüm 78 ve 79'da aynı anahtarlar ve LED'ler bu kez AXI GPIO IP'si üzerinden işlemciye
bağlanacak. Aynı fiziksel pinler, iki bambaşka mimari: bu karşılaştırma, PS ile PL arasındaki iş bölümünü somut olarak gösterir.

İki saat girişinin ayrı olması da tesadüf değil: PL'nin kendi 100 MHz osilatörü, işlemciye hiç dokunmayan tasarımları mümkün kılar; istenirse PL, saatini PS'den de alabilir. PS ve PL ayrıca ayrı güç alanlarındadır: PS, PL kapalıyken çalışabilir; tersi olmaz. Kart SD karttan
ya da QSPI'den açılırken de sıra budur: önce işlemci açılır, PL'yi sonra
işlemci yapılandırır. Geliştirme sırasında PL, JTAG üzerinden doğrudan da
yapılandırılabilir.

## 75.5 FMC: genişleme konektörü ve bir uyum tuzağı

Videonun en somut mühendislik uyarısı burada. **FMC (FPGA Mezzanine
Card)**, ANSI/VITA 57.1 standardıyla tanımlanan bir genişleme arayüzü:
taşıyıcı kartın (burada ZedBoard) FPGA pinlerini bir ara katman kartına
açar.

Standart iki konektör tanımlıyor:

| | LPC (Low Pin Count) | HPC (High Pin Count) |
|---|---|---|
| Toplam pin | 160 | 400 |
| Kullanıcı tanımlı sinyal | 68 tek uçlu ya da 34 diferansiyel çift | 160 tek uçlu ya da 80 diferansiyel çift |
| Seri alıcı-verici (MGT) çifti | 1 | 10 |
| Fiziksel dizilim | 4 sıra × 40 pin | 10 sıra × 40 pin |

MGT satırı standardı anlatır; XC7Z020'de seri alıcı-verici bulunmadığından
ZedBoard'da bu çift kullanılamaz, MGT gerektiren bir kart LPC olsa da bu
işleviyle çalışmaz.

**ZedBoard'da LPC konektörü var.** Hocanın uyarısı da bununla ilgili:
genişleme kartı alırken HPC isteyen kartlara dikkat edilmeli.

Uyarıyı standardın pin tanımlarına dayanarak netleştirmekte fayda var, çünkü uyumluluk iki yönde aynı değil:

- **LPC ara katman kartı → HPC taşıyıcı: pin dizilimi bakımından uyumlu.**
  LPC pin dizilimi HPC'nin alt kümesidir; LPC kartı HPC yuvasına takılabilir.
- **HPC ara katman kartı → LPC taşıyıcı: koşullu.** Konektörler fiziksel
  olarak birleşir, ama HPC'ye özgü pinler karşılıksız kalır. Kart yalnızca
  LPC alt kümesindeki sinyalleri kullanıyorsa çalışabilir; HPC'ye özgü
  pinlere dayanan işlevler çalışmaz.

ZedBoard bir **LPC taşıyıcı** olduğu için en güvenli seçim LPC karttır; HPC konektörlü bir kart alınacaksa kullandığı FMC pinleri satın almadan önce şemasından denetlenmelidir. Aksi hâlde sorun ancak pin ataması sırasında, hatta kart üzerinde deneme yapılırken ortaya çıkabilir. Konektör uyumu tek başına yetmez; kartın
istediği G/Ç gerilimi de desteklenmelidir. ZedBoard'da FMC bankalarının ayarlanabilir G/Ç gerilimi (Vadj), kart üzerindeki J18 atlama teliyle seçilir (varsayılan 1,8 V; 2,5 V seçilebilir); 3,3 V ayrıca lehimleme ister.

## 75.6 AD7960 ADC FMC kartı

Videoda tanıtılan ikinci donanım, Analog Devices'ın AD7960 değerlendirme
kartı. Çipin künyesi:

- 18 bit çözünürlük
- 5 MSPS örnekleme hızı
- Yük yeniden dağıtımlı ardışık yaklaşım (SAR) mimarisi
- Diferansiyel giriş: IN+ ve IN− pinleri 0 V ile referans gerilimi (4,096 V ya da 5 V) arasında zıt fazda salınır
- Dönüşüm sonuçları tek bir LVDS (düşük gerilimli diferansiyel
  sinyalleşme) seri arayüzden okunur
- Referans gerilimi çipe dışarıdan uygulanır

Değerlendirme kartı **EVAL-AD7960FMCZ**, taşıyıcıya 160 pinli FMC
LPC konektörüyle bağlanıyor; konektör bakımından ZedBoard'la uyumlu. Analog
Devices'ın no-OS belgeleri de kartın ZedBoard gibi bir Xilinx taşıyıcısına
bu konektörle bağlandığını yazıyor. Gerilim bakımından ise J18'in 2,5 V konumuna alınması gerekir.

Bu kart serinin ilerleyen derslerinde kullanılmıyor; videoda gösterilme
sebebi, FMC'nin ne işe yaradığını somutlaştırmak. Yine de niçin böyle bir
kartın Zynq'e takıldığı öğretici: 5 MSPS'de 18 bitlik veri, saniyede 90
Mbit ham akış demektir. Dönüştürücünün LVDS arayüzü zaten PL
gerektirir; ayrıca işlemci örnekleri bir `for` döngüsüyle tek tek okumaya
kalksa 667 MHz'de örnek başına yaklaşık 133 çevrimi olur ve zamanının büyük
bölümü bu işe gider. Bu yüzden veriyi PL yakalar, tamponlar, gerekirse ön
işler, sonra PS'ye teslim eder. Serinin ilerleyen derslerinde ele alınan
AXI, DMA ve AXI-Stream, bu tür bir teslimatın yapı taşlarıdır.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 1. dersine dayanır. ◐ Belgeden
doğrulandı: yonga kaynakları ve PS özellikleri (DS190), kart özellikleri
(ZedBoard Hardware User's Guide), FMC pin sayıları ve uyumluluk (ANSI/VITA
57.1), AD7960 özellikleri (Analog Devices belgeleri). ○ Videoya özgü:
genişleme kartı alırken HPC uyarısı.*
