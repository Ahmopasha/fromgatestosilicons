# Bölüm 85 — QSPI'dan Kalıcı Boot

Bölüm 84'ün teorisi burada pratiğe dönüyor. Bölüm 78–79'da yapılan
anahtar–LED uygulaması bir `BOOT.BIN` dosyasına paketlenip QSPI flash'a
yazılıyor; kart fişe takıldığında bilgisayarsız açılıyor.

Yeni kod yazılmıyor. Yapılan iş **paketleme ve dağıtım** — ama tam da bu
yüzden, Zynq tarafında parça parça görülen donanım ve yazılım
çıktılarının tek bir dosyada birleştiği yer.

## 85.1 `BOOT.BIN`: üç dosya, tek imaj

Vitis'in "Create Boot Image" sihirbazına üç dosya belirli bir sırayla
ekleniyor:

| Sıra | Dosya | İmaj bölümü (partition) tipi | Ne |
|---|---|---|---|
| 1 | `fsbl.elf` | **bootloader** | Stage 1 yükleyici (Platform projesinin `zynq_fsbl` klasöründe üretilir) |
| 2 | `system_wrapper.bit` | datafile | PL'nin bitstream'i |
| 3 | `uygulama.elf` | datafile | Bare-metal C kodu |

İlk sıra keyfî değil. BootROM flash'taki imajın başındaki boot başlığını
okur; **bootloader** olarak işaretlenen dosyanın (FSBL) yeri ve boyutu bu
başlıkta yazılıdır. BootROM onu OCM'ye kopyalar. Geri kalan imaj bölümlerini
sırayla işleyecek olan FSBL'dir: bitstream PL'ye yüklenir, uygulama
belleğe alınıp çalıştırılır. Yani hiyerarşi Bölüm 84.2'deki üç aşamanın
doğrudan karşılığı.

Bu üç dosyanın kökeni de kitabın önceki bölümlerine dağılmış durumda:

```
Vivado block design (Bölüm 78) →  .bit + .xsa
              ↓
        Vitis platform           →  fsbl.elf        (otomatik)
              ↓
        C kodu (Bölüm 79)        →  uygulama.elf
              ↓
        Create Boot Image        →  BOOT.BIN
```

## 85.2 `.xsa`'nın içinde gerçekte ne var?

Bölüm 78.8'de `.xsa`, "donanımın yazılımcıya teslimi" olarak
tanıtılmıştı; burada içine bakılıyor. Depoda gerçek bir örnek var; bu
dosya Bölüm 88'deki tasarıma aittir ve burada `.xsa`'nın yapısını
göstermek için kullanılıyor: `ders14/system_wrapper.xsa`, 474 KB. Dosya
aslında bir ZIP arşivi; açıldığında 15 dosya çıkıyor; başlıcaları
(boyutlar arşiv açıldıktan sonraki hâle aittir):

| Dosya | Boyut | Ne işe yarıyor |
|---|---|---|
| `system_wrapper.bit` | 3,86 MB | PL bitstream'i |
| `ps7_init.c` / `.h` | 544 KB / 4 KB | **PS başlatma kodu** |
| `ps7_init_gpl.c` / `.h` | 545 KB / 4 KB | Aynısının GPL lisanslı sürümü |
| `ps7_init.tcl` | 36 KB | Aynı başlatmanın Tcl hali (XSDB için) |
| `system.hwh` | 169 KB | Donanım tanımı: IP'ler, adresler, bağlantılar |
| `system_axi_smc_0.hwh` | 483 KB | AXI SmartConnect'in ayrıntılı tanımı |
| `xsa.json` / `xsa.xml` | — | Üstveri |
| `system_wrapper.mmi` | 3,4 KB | BRAM içeriği eşlemesi |
| `zed_board.jpg` | 68 KB | Kartın fotoğrafı |

Tabloda gösterilmeyenler: `ps7_init.html` (yaklaşık 2,9 MB),
`sysdef.xml`, `system.bda`.

Üstverideki alanlar, dosyanın ZedBoard kartı ve XC7Z020 çipi için
üretildiğini gösteriyor:

```
boardId     : zedboard
fpgaDevice  : xc7z020
description : Vivado generated Hardware Platform
```

Bitstream başlığından da:

```
system_wrapper;UserID=0XFFFFFFFF;Version=2021.1
7z020clg484
2023/01/15
```

> **Bir sürüm notu.** İlk derslerde Vivado/Vitis **2020.1**, Ders 12'de
> ise SDK 2019.1 kullanılıyor.
> Depodaki bu `.xsa` ise **2021.1** ile üretilmiş ve 15 Ocak 2023
> tarihli; hoca da Ders 14'te 2021.1 kurduğunu söylüyor. Aynı derste, başka bir
> sürümde açılan betiklerdeki IP sürümlerinin elle değiştirilmesi
> gerekebileceği konusunda uyarıyor ○.

## 85.3 `ps7_init.c`: FSBL aslında ne yapıyor

Bölüm 84.4'te FSBL'nin görevleri "PLL'leri kurar, MIO'yu yapılandırır,
DDR denetleyicisini ayağa kaldırır" diye sayılmıştı. O cümlenin somut
karşılığı bu dosyada — 12.355 satır; üç silikon revizyonunun beş
başlatma dizisinde toplam **612 yazmaç yazma işlemi** (`post_config` ve
`debug` dizileriyle birlikte 633).

Başlatmanın ana kısmı beş diziye bölünmüş; aşağıdaki sayılar 3.0
revizyonuna aittir:

| Dizi | Yazma işlemi | İş |
|---|---|---|
| `ps7_mio_init` | **73** | MIO pinlerinin işlev seçimi, G/Ç tipi ve pull ayarları; DDR G/Ç tamponları |
| `ps7_pll_init` | 22 | PLL'leri kilitler (ARM, DDR, IO) |
| `ps7_clock_init` | 12 | Saat bölücülerini kurar |
| `ps7_ddr_init` | **80** | DDR3 denetleyicisi ve zamanlamaları |
| `ps7_peripherals_init` | 17 | UART1, QSPI, GPIO başlangıç ayarları |
| **Toplam** | **204** | |

Diziler bu sırayla çalışır; PS–PL arasındaki seviye kaydırıcıların
etkinleştirilmesi ve PL resetlerinin bırakılması gibi son adımlar
`ps7_post_config`'tedir.

Ve bu beşlinin **üç kopyası** var: `_1_0`, `_2_0`, `_3_0`. Üç farklı
silikon revizyonu için ayrı ayrı. FSBL açılışta çipin revizyonunu okuyup
doğru diziyi seçiyor. (DDR dizisi revizyona göre 79/81/80 işlem
içeriyor; yani diziler revizyonlar arasında birebir aynı değil.)

Bu tablo iki şeyi birden açıklıyor:

**Bölüm 78.2'deki 385 satırlık Tcl yapılandırması nereye gitti?**
Buraya. Vivado, PS yapılandırmasının açılışta yazmaçlara işlenmesi
gereken bölümünü (saat, DDR, MIO, çevre birimi) bu C dizilerine
dönüştürüp `.xsa`'nın içine koyar; Vitis FSBL'yi bu dosyalarla birlikte
derler, FSBL de açılışta bu ayarları donanıma yazar. `mio_init` dizisindeki 73 işlem, Bölüm 78.2'deki 218 MIO
yapılandırma satırıyla birebir eşleşmez; aynı ayarların yazmaç
düzeyindeki karşılığıdır. 73 işlemin 54'ü, her biri bir pine ait 54 MIO
yazmacına gider; kalanların çoğu DDR G/Ç tamponu ayarlarıdır.

**DDR neden en büyük dizi?** Çünkü DDR3 denetleyicisi en çok yazmaç
isteyen birim: zamanlama parametreleri ile kalibrasyon ve eğitim
(training) ayarları yazmaçlarla denetleyiciye bildirilir; eğitimin
kendisini denetleyici donanımı yürütür. Bölüm 84.3'te BootROM'un DDR'ye
dokunmadığı belirtilmişti; bu 80 işlem, BootROM'un yapmadığı DDR
denetleyicisi ayarlarıdır (DDR'nin PLL ve saat ayarları diğer
dizilerdedir).

## 85.4 İmajın ağırlığı bitstream'de

Boot imajının boyut dağılımı sezgiye aykırı olabiliyor:

| Bileşen | Boyut | QSPI flash'ın yüzdesi |
|---|---|---|
| Bitstream | 3,86 MB | %12,1 |
| FSBL (azami) | 192 KB | %0,6 |
| Uygulama ELF | ölçülmedi | yaklaşık 328 KB'ın altında kaldıkça %1'in altı |
| **QSPI flash (toplam)** | **32 MB** | %100 |

Tablodaki 192 KB ölçülmüş bir boyut değil, BootROM'un OCM'ye
kopyalayabileceği FSBL için üst sınırdır (Bölüm 84.3).

Yani bu örnekte boot imajının en büyük parçası **donanım** (bitstream),
yazılım değil. Bölüm 77'deki tasarım 8 flip-flop kullanıyordu, Bölüm
81.4'teki 146 — ama bu bitstream'in boyutu tasarımın büyüklüğüne bağlı
değil. XC7Z020'nin **sıkıştırılmamış tam** bitstream'i, dokunun ne
kadarı kullanılırsa kullanılsın aynı boyuttadır: her yapılandırma
hücresine bir bit yazılması gerekiyor. (Sıkıştırma —
`BITSTREAM.GENERAL.COMPRESS` — açıldığında ya da kısmi bitstream
üretildiğinde boyut değişir.)

ZedBoard'un 32 MB'lık flash'ı bu imaj için fazlasıyla yeterli; geriye
~28 MB kalıyor. Bu alan yedek imaj (multiboot), kalıcı ayarlar ya da
uygulama verisi için kullanılabilir.

> Bölüm 75.4'te not edilen Mb/MB karışıklığı burada karşılığını buluyor:
> flash 256 **Mb** yani 32 MB. "256 MB" sanan biri, bütçesini sekiz kat
> fazla hesaplar.

Kart kılavuzunda iki teknik ayrıntı daha var. Flash çipi
**S25FL256S**; Zynq'in QSPI denetleyicisi yalnızca **24 bit adresleme**
destekliyor, ama 256 Mb'ın tamamına dahilî bank değiştirmeyle
erişilebiliyor. Ve kılavuzun kendi tahminine göre 50 MB/s'lik bir QSPI
flash'tan yapılandırma süresi yaklaşık **250 ms**. 250 ms kılavuzun
verdiği değerdir; yalnızca bitstream'in 50 MB/s ile aktarımı yaklaşık
80 ms tutar (3,86 MB / 50 MB/s). İki sayı aynı şeyi ölçmez.

## 85.5 Jumper kombinasyonu

Bölüm 84.6'da QSPI kombinasyonu bu bölüme bırakılmıştı. Video, MIO5'in
'1', MIO4'ün '0' konumuna alındığını söylüyor.

Bölüm 84.6'daki tabloyla birleştirince boot aygıtını seçen üç jumper'ın
kombinasyonu çıkıyor:

| Jumper | Sinyal | SD (fabrika) | **QSPI** |
|---|---|---|---|
| JP10 | `Boot_Mode[0]` / MIO5 | 3V3 (`1`) | 3V3 (`1`) |
| JP9 | `Boot_Mode[2]` / MIO4 | 3V3 (`1`) | **GND (`0`)** |
| JP8 | `Boot_Mode[1]` / MIO3 | GND (`0`) | GND (`0`) |
| | MIO[5:3] | `110` | **`100`** |

`Boot_Mode` bit numaraları MIO sırasını izlemez; buradaki eşleme kart
kılavuzunun boot mod tablosundaki (Tablo 18) gibidir.

**SD (fabrika) ayarından QSPI'ya geçerken tek bir jumper değişiyor: JP9.** `110` → `100`.

Her iki kombinasyon da ZedBoard Hardware User's Guide'ın boot mod
tablosunda (Tablo 18) belgelidir: JTAG `000`, Quad-SPI `100`, SD Card
`110`. Videodaki MIO5 = 1 / MIO4 = 0 ayarı bu tabloyla uyuşur.

## 85.6 Boot pinleri QSPI pinleriyle aynı hattı paylaşıyor

Kart kılavuzunda kolay gözden kaçan ama kritik bir not var: **QSPI'nın
veri ve saat pinleri, boot mod jumper'larıyla aynı hatlardır.**

Bu, Bölüm 84.3'teki "mod pinleri reset anında örneklenir ve sonrasında
normal MIO işlevlerine döner" cümlesinin nedenini açıklıyor (buradaki
reset, güç açma resetidir). Aynı fiziksel pinler iki iş yapıyor:

```
güç açma reseti (POR)  : MIO[5:3] okunur  → boot aygıtı belirlenir
sonrasında             : aynı pinler      → QSPI veri hatları
```

QSPI'da MIO[2:5] veri hatları, MIO[6] saattir; boot aygıtını seçen
MIO[5:3] veri hatlarına denk gelir.

Yani jumper'lar yalnızca bir "ayar anahtarı" değil: hattı 20 kΩ'luk
**zayıf bir pull direnci** üzerinden 3V3'e ya da GND'ye bağlarlar.
POR'dan sonra QSPI denetleyicisi aynı pinleri sürmeye başlar; direnç
zayıf olduğu için bu sürüşü engellemez.

Bunun pratik sonucu: jumper'ları güç açıkken oynatmak, bir sonraki güç
açma resetine (POR) kadar etkisizdir. Değer yalnızca POR sırasında
örneklenir; sistem reseti mod pinlerini yeniden okumaz. Yeni
kombinasyonun geçerli olması için gücü kesip açmak ya da PS_RST (BTN7)
ile POR uygulamak gerekir. Videoda hocanın uyguladığı yöntem, gücü kesip
açmaktır.

Bir de kılavuzdan: MIO[8] (`qspi_sclk_fb_out`) QSPI'nın geri besleme
saatidir ve 3,3 V'a 20 kΩ'luk bir dirençle çekilidir. Aynı pin Vmode
pini (501 numaralı MIO bankasının, yani MIO[16:53]'ün, G/Ç gerilim
düzeyini açılışta bildiren mod pini) de olduğundan ve bu ayar kartta sabitlendiğinden jumper'la değiştirilemez;
boot jumper'ları arasında bu yüzden yoktur.

## 85.7 Flash'a yazma ve doğrulama

`BOOT.BIN` QSPI'ya Vitis'in "Program Flash" aracıyla, **JTAG üzerinden**
yazılıyor. Araç, kart JTAG boot modunda (`000`) değilken flash yazmanın
başarısız olabileceği uyarısını verebilir; yazma JTAG modunda yapılırsa
QSPI'ya geçişte JP9 değil JP10 değiştirilir (`000` → `100`). Dört adımlı
bir dizi izleniyor:

```
Erase  →  Blank Check  →  Program  →  Verify
```

Araçta imaj dosyasıyla birlikte FSBL (`fsbl.elf`) de seçilir; Blank Check
ve Verify ayrıca işaretlenen seçeneklerdir. Buradaki FSBL flash'a ayrıca
yazılmaz; araç onu, yazma işleminden önce PS'yi JTAG üzerinden başlatmak
için kullanır.

Buradaki ince nokta: bu akışta kalıcı boot'a geçerken de JTAG
kullanılıyor. JTAG'dan kurtulmak, JTAG'ı hiç kullanmamak demek değil;
**çalışma anında** kullanmamak demek. Flash bir kez yazıldıktan sonra
kartın açılması için JTAG bağlantısı gerekmez.

`Verify` adımı da atlanmamalı. QSPI'ya yazma sessizce eksik kalabilir;
böyle bir durumda kart boot etmeyebilir ve nedeni ilk bakışta
anlaşılmayabilir — özellikle imajın FSBL bölümü bozuksa hata mesajı verecek bir
yazılım da çalışmaz.

## 85.8 Bir sürüm tuzağı: FSBL şablonu

Hocanın kayıt sırasında karşılaştığı sorun: SDK 2016.1'de FSBL projesi
elle oluşturuluyordu (`File → New → Application Project`, şablon olarak
"Zynq FSBL"). Hoca Vitis 2020'de bu yolu denediğinde, seçili platformda
`xilffs` kitaplığı bulunmadığı için hata aldı; sonra FSBL'nin platform
projesinde hazır durduğunu gördü. Vitis'te FSBL uygulama şablonu da bulunur; ancak Platform
projesi oluşturulurken "Generate boot components" seçeneği işaretliyse
`zynq_fsbl` klasörü **Platform projesinin içinde otomatik olarak** üretildiği için ayrıca oluşturmaya gerek kalmaz.

Bu durum, Bölüm 79.1'deki SDK→Vitis geçiş notunun somut bir sonucu. Eski SDK'ya
göre yazılmış bir öğreticiyi izleyen biri bu adımda takılabilir.

## 85.9 Sonuç: kart artık kendi başına

Güç kesilip jumper değiştirildikten ve güç geri verildikten sonra:
bilgisayar bağlı değil, JTAG yok, Vitis açık değil. FPGA'nın DONE LED'i
yanıyor ve anahtarlar oynatıldığında LED'ler tepki veriyor.

Zincirin tamamı, kitabın bölümlerine dağılmış haliyle:

```
güç
 ↓ BootROM (Bölüm 84.3) mod pinlerini okur → QSPI
 ↓ FSBL'yi flash'tan OCM'ye kopyalar
 ↓ FSBL (Bölüm 85.3) ps7_init ile yazmaçları ayarlar: MIO, PLL, saat,
   DDR, çevre birimi (85.3'teki örnekte 204 yazma işlemi)
 ↓ FSBL bitstream'i PL'ye yükler (Bölüm 84.4)
 ↓ FSBL uygulamayı DDR'ye yükler
 ↓ FSBL ps7_post_config ile PS–PL seviye kaydırıcılarını açar, PL
   resetlerini bırakır (Bölüm 85.3) ve uygulamayı çalıştırır
 ↓ C kodu (Bölüm 79.3) AXI GPIO'yu yoklamaya başlar
anahtar → LED
```

Bölüm 79.6'daki karşılaştırma tablosuna bir satır daha eklenebilir hale
geldi: **bağımsızlık.** O tablodaki Aşama 1 (Bölüm 77) ve Aşama 2
(Bölüm 78–79) tasarımlarının ikisi de ilke olarak flash'a yazılabilir; bu
bölümde fiilen yazılan, Aşama 2'nin tasarımıdır.

## 85.10 Sıradaki: bellek

Boot konusu burada kapanıyor. Sıradaki ders (Bölüm 86) DDR3 bellek testini
ve **linker script**'i ele alıyor.

Bu, Bölüm 85.3'teki `ps7_ddr_init` dizisinin (80 yazmaç işlemi) ne işe
yaradığının görüleceği yer. Ayrıca Bölüm 76.3'teki bellek haritası ve
Bölüm 75.4'teki 512 MB kapasite orada tekrar gündeme gelecek.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 11. dersine dayanır;
incelenen örnek `.xsa`, github.com/mbaykenar/zynq-soc-hw-sw-design
deposunun ders14 klasöründedir. ✔ Dosyadan doğrulandı: `.xsa` içeriği,
bitstream boyutu ve başlığı, `ps7_init.c` yazma işlemi sayıları. ◐
Belgeden doğrulandı: flash özellikleri, boot mod jumper kombinasyonları,
QSPI ile mod pinlerinin paylaşımı (ZedBoard Hardware User's Guide). ○
Videoya özgü: boot imajının oluşturulması, flash'a yazmanın dört adımı, FSBL
şablonu sorunu, kartın bağımsız açılışı. Program Flash aracının JTAG modu
uyarısı ve FSBL'yi kullanma biçimi genel araç davranışı olarak
verilmiştir.*
