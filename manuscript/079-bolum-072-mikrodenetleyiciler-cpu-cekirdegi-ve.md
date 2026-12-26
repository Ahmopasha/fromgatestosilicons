# Bölüm 72 — Mikrodenetleyiciler, CPU Çekirdeği ve SoC

Bölüm 63–67'de bir işlemci çekirdeği tasarlandı. Bu bölüm o
çekirdeğin gerçek bir üründe nereye oturduğunu gösteriyor.

## 72.1 Mikrodenetleyici nedir?

Slaydın MCU (microcontroller unit, mikrodenetleyici) tanımı:

> Çok temel bir MCU; bir **CPU core**, uygulamaları çalıştıracak bir
> **bellek**, uygulamaları saklayacak dahili veya harici **kalıcı
> bellek**, **I/O çevre birimleri** ve bunların hepsini birbirine
> bağlayacak bir **veri yolu mimarisinden** oluşur.

Bu tanımdaki ögelerin çoğu kitapta bir bölüme karşılık geliyor:

| MCU bileşeni | Kitapta nerede |
|--------------|----------------|
| CPU core | Bölüm 63–67 |
| Bellek (RAM) | Bölüm 68.3 (SRAM/DRAM) |
| Kalıcı bellek (ROM/Flash) | Bölüm 68.3 |
| I/O çevre birimleri | Kısım IV (Bölüm 77–83: GPIO ve UART) |
| Veri yolu mimarisi | Bölüm 72.3 (AMBA), Bölüm 82 (AXI) |

Slayt açık kaynak bir örnek de veriyor: OpenHW Group'un
`core-v-mcu` projesi (`github.com/openhwgroup/core-v-mcu`) —
RISC-V tabanlı, açık kaynak bir MCU tasarımı.

## 72.2 CPU çekirdeği: kitabın özeti

Slaydın CPU core tanımı, aslında Bölüm 63–67'nin tek paragraflık özeti:

> Bir çekirdek basitçe şunlardan oluşur: aritmetik ve mantıksal
> işlemleri yapacak bir **ALU**, buyrukları izleyecek bir **program
> counter (PC)**, **Register File** denen küçük bir bellek, bellekten
> sonraki buyruğu getirecek bir **fetch unit**, çoklayıcılar ve ALU
> işlem seçimleri için kontrol sinyalleri üreten bir **instruction
> decoding unit**, ve belleğe erişip Register File'a veri yükleyen
> veya belleğe veri yazan bir **load/store unit**.

Bu listedeki her parça Bölüm 63.3 ve 63.6'da tasarlandı.

### Çekirdek seçenekleri ve lisans

Slayt piyasadaki durumu özetliyor:

**ARM Cortex-M serisi** — 32 bit MCU'larda en yaygın çekirdek
ailelerinden biri. Çekirdeği kendi çipine yerleştirip ticari olarak
üretmek genellikle peşin lisans ücreti ve üretilen birim başına telif
(royalty) gerektirir; koşullar lisans programına göre değişir.

**RISC-V tabanlı çekirdekler** — komut kümesi mimarisi (ISA)
telifsizdir (royalty-free). Çok sayıda açık kaynak, doğrulanmış CPU
çekirdeği gerçeklenmesi mevcuttur; bunların yanında lisans ücretli
ticari RISC-V çekirdekleri de vardır.

Bu, Bölüm 59.6'daki ayrımın tekrarı ve tamamlayıcısı: RISC-V'in
ücretsiz olan kısmı ISA şartnamesiydi, işlemcinin kendisi değil. Ama
slaydın notu şunu ekliyor: **doğrulanmış açık kaynak gerçeklenmeler
de var.** Yani şartname de bazı gerçeklenmeler de ücretsiz; çekirdeği
bir ürüne dönüştürmenin (tümleştirme, doğrulama, üretim) maliyeti ise
sürer.

Bit genişliği seçenekleri:

- **8 ve 16 bit** — basit, maliyete ve güce duyarlı uygulamalar ile
  eski sistemler
- **32 bit** — gömülü uygulamalarda ana akım
- **64 bit** — üst seviye SoC'lar, MPU'lar (ikisi de aşağıda
  tanımlanıyor) ve masaüstü bilgisayarlar; Linux veya Windows gibi bir
  işletim sistemi çalıştırabilir (gömülü tarafta ARM Cortex-A53, A72
  vb.). Böyle genel amaçlı bir işletim sistemini çalıştırabilmek, bit
  genişliğinden çok MMU'ya (memory management unit, bellek yönetim
  birimi) ve yeterli belleğe bağlıdır; Zynq-7000'deki Cortex-A9 gibi
  32 bit uygulama işlemcileri de Linux çalıştırır.

Kitapta tasarlanan RV32I çekirdeği tam olarak ortadaki kategoriye
ait: 32 bit, gömülü uygulamaların ana akımı.

### MPU ile MCU farkı

SoC (System on Chip), işlemci çekirdeğini, bellek arayüzlerini ve
çevre birimlerini tek çipte toplayan tümdevredir; geniş anlamda MCU da
küçük bir SoC'tur. MPU burada microprocessor unit (mikroişlemci)
anlamındadır: ana belleği ve kalıcı depolaması çip dışında olan
işlemci; aynı kısaltmayla anılan bellek koruma birimiyle (memory
protection unit) karıştırılmamalıdır.

Slayt ikisini yan yana koyuyor. Tablo tipik durumu gösterir;
istisnaları vardır.

| | **MPU / Application Processor (tipik olarak 64 bit)** | **MCU (tipik olarak 32 bit)** |
|---|---|---|
| İşletim sistemi | Linux, Android | Bare-metal (işletim sistemsiz) ya da FreeRTOS, Zephyr gibi bir RTOS (gerçek zamanlı işletim sistemi) |
| Önbellek | L1, L2 | Yok ya da küçük L1 |
| MMU | Var | Yok |
| Bellek | Harici yüksek hızlı arayüz (DDR) | Dahili küçük RAM ve ROM |
| I/O | Yüksek hız: UHD HDMI, 10/25G ETH, PCIe | Çoğunlukla düşük hız: UART, SPI, I2C, 10/100 ETH |
| Grafik | ARM Mali gibi hızlandırıcılar | Genellikle yok |
| Çekirdek sayısı | Genellikle çok çekirdekli | Çoğunlukla tek çekirdek |
| Yürütme | Paralel uygulamalar, multi-threading | Ana döngü ve kesmeler ya da RTOS görevleri |

Hocanın sözlü olarak eklediği özet şu ayrıma dayanıyor: tipik bir MPU
ana belleği ve kalıcı depolamayı çip dışında bekler; bunlar bir devre
kartında bir araya getirilir. Tipik bir MCU ise işlemciyi, RAM'ı,
kalıcı belleği ve çevre birimlerini tek çipte toplar ve kendi başına
yetebilen küçük bir bilgisayar gibi çalışır.

Tablonun ikinci satırı Bölüm 68–71'e bağlanıyor: MCU'larda önbellek ya
yok ya çok küçük. Bölüm 68.1'de önbelleği zorunlu kılan, işlemci ile
DRAM arasındaki hız farkıydı. Tipik bir MCU'da ana bellek çip
üzerindeki SRAM'dır ve saat frekansı görece düşüktür; çekirdek belleğe
bir ya da birkaç çevrimde erişir, gizlenecek büyük bir gecikme farkı
kalmaz. Program ise çoğunlukla çip üzerindeki Flash'tan çalıştırılır;
Flash yüksek saat frekanslarında bekleme çevrimi gerektirebildiği için
bazı MCU'larda küçük bir buyruk önbelleği ya da ön getirme tamponu
bulunur. Önbelleğin getireceği ek alan, güç tüketimi ve erişim
süresindeki belirsizlik de gömülü, gerçek zamanlı uygulamalarda çoğu
zaman istenmez.

Aynı şekilde MMU'nun bulunmaması, Bölüm 68.2'deki hiyerarşi
şemasının en altındaki sanal bellek katmanının tipik bir MCU'da yer
almadığı anlamına geliyor.

## 72.3 AMBA: bileşenleri bağlayan omurga

72.1'deki tanımın son ögesi veri yolu mimarisiydi. Bir SoC'ta
çekirdek, bellek ve çevre birimleri genellikle standart arayüzler
üzerinden konuşuyor; en yaygınlarından biri ARM'ın **AMBA** ailesi.

Slayttaki sürüm ağacı:

```
AMBA (Advanced Microcontroller Bus Architecture)
├── AMBA Rev.2 [1999]
│   ├── APB  (Advanced Peripheral Bus)
│   └── AHB  (Advanced High-Performance Bus)
├── AMBA Rev.3 [2003]
│   └── AXI3 (Advanced eXtensible Interface – 3)
└── AMBA Rev.4 [2010]
    └── AXI4
        ├── AXI4-Full
        ├── AXI4-Lite
        └── AXI4-Stream
```

Ağaç sadeleştirilmiştir; AMBA'nın 1996'daki ilk sürümü ile (APB ilk
kez onda tanımlanmıştı) AMBA 5 gibi daha yeni sürümler listede yoktur.
"AXI4-Full", belirtimde yalnızca AXI4 diye geçen arayüzün yaygın
adıdır. AXI Bölüm 82'de ayrıntısıyla ele alınır.

APB düşük hızlı çevre birimleri, AHB ve AXI daha yüksek başarımlı
adresli erişimler, AXI4-Lite basit yazmaç erişimi içindir; AXI4-Stream
ise adres taşımaz, yalnızca noktadan noktaya veri akıtır.

Bu isimler kitapta daha önce geçmişti. Bölüm 56.4'te incelenen Xilinx
kayan noktalı IP çekirdeği **AXI4-Stream** (kısaca AXI-Stream) arayüzü
kullanıyordu: `s_axis_a_tvalid`, `s_axis_a_tready`,
`m_axis_result_tdata`. O sinyal adlarındaki `axis` parçası
"AXI-Stream" demek.

Bölüm 56.5'te `fpu.v`'nin çevresinde kullanılan `valid` sinyalleri bu
standardın `tvalid`/`tready` el sıkışmasına aittir: veri, `tvalid` ile
`tready`'nin aynı yükselen saat kenarında birlikte 1 olduğu anda
aktarılır; gönderici `tvalid`'i 1 yaptıktan sonra aktarım gerçekleşene
kadar 1'de tutar. `fpu.v` bu kuralı tam uygulamaz; yalnızca
`tready`'nin sürekli 1 olduğu güvence altındaysa çalışır (Bölüm 56.5).
Kitabın en somut IP entegrasyonu örneği, bu ailenin yalnızca akış
arayüzünü kullanıyordu.

## 72.4 Bilgisayar mimarisinde eğilimler

Dersin son slaydı, alanın gittiği yönü listeliyor:

- **IoT** (Internet of Things)
- **AI Acceleration**
- **Edge Computing**
- **5G/6G**
- **Cloud Computing**
- **Computer Vision**

Liste, Bölüm 42.5'teki açılışa geri dönüyor: orada Google TPU'nun
sistolik dizisi, NVIDIA GPU'sunun paralel kayan noktalı birimleri ve
Apple'ın kendi çipini tasarlaması anlatılmıştı. Dönemin başında
"neden bu dersi alıyoruz" sorusuna verilen cevap, dönemin sonunda
"bundan sonra nereye" sorusunun cevabı oluyor.

Hocanın **edge computing** üzerine sözlü olarak eklediği gerekçe
listeye anlam katıyor: her sensör verisini buluta gönderip cevap
beklemek, otonom araçların fren kararı ya da güvenlik kameralarının
anlık analizi gibi kritik sistemlerde kabul edilemez gecikmelere yol
açabilir. Çözüm, veriyi üretildiği yere yakın bir noktada, çoğu zaman
cihazın kendisinde işlemek.

Bu argüman, kitabın başından beri süren bir temanın son hâli:
**gecikme, mimariyi belirleyen başlıca etmenlerden biridir.** Bölüm
64.5'te kritik yol saat frekansını belirliyordu, Bölüm 68.1'de DRAM gecikmesi önbelleği
zorunlu kılıyordu, burada ağ gecikmesi hesaplamanın nerede
yapılacağını etkiliyor. Ölçek değişiyor, mantık aynı kalıyor.

## 72.5 Derste sözlü olarak eklenenler: nasıl çalıştığını sormak

Hocanın seriyi kapatırken yaptığı konuşma slaytlarda yok ama dersin
tonunu özetliyor.

Bulut gibi teknolojileri, nasıl çalıştığını sormadan kabul eden
yaklaşımı eleştiriyor ve mühendisin işinin tam tersi olduğunu söylüyor:
her şeyin nasıl çalıştığını sonuna kadar sorgulamak ve o teknolojiyi
üretmek. Aksi hâlde ülkenin teknolojiyi üreten değil, yalnızca ara
eleman yetiştiren bir ülke olarak kalacağını belirtiyor.

Bu, Bölüm 42.7'deki açılışla simetrik bir kapanış. Hoca, dönemin
ilk dersinde 6 Şubat 2023 Kahramanmaraş depremlerinden söz ederek
mühendislik sorumluluğunu anlatmıştı; son derste aynı sorumluluğu
teknoloji üretimi üzerinden tekrarlıyor.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture)
serisinin 26. dersine dayanır; slaytlar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture14.pdf ders notundandır. Depoda bu bölümün kodu
yoktur.*
