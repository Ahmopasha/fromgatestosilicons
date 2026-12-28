# Bölüm 78 — Aşama 2a: AXI GPIO ile Donanım Tasarımı

Üç aşamalı planın ikinci basamağının donanım yarısı. Aynı 8 anahtar, aynı
8 LED — ama bu kez arada işlemci var. Bu derste tek satır kod yazılmıyor;
her şey Vivado IP Integrator'da sürükle-bırak ile kuruluyor ve sonunda
yazılımcıya teslim edilecek bir `.xsa` dosyası üretiliyor.

## 78.1 Block design'ın dört parçası

Tasarıma elle eklenen iki IP, otomatik gelen iki IP var:

| IP | Nasıl geldi | Görevi |
|---|---|---|
| `ZYNQ7 Processing System` | Elle | ARM işlemci ve PS çevre birimleri |
| `AXI GPIO` | Elle | Anahtar ve LED'leri AXI'ye açan hazır IP |
| `AXI Interconnect` | Connection Automation | PS'nin master portunu slave IP'lere dağıtır |
| `Processor System Reset` | Connection Automation | Saat alanına uygun reset üretir |

Bu kalıp (PS, bir AXI ara bağlantı IP'si, bir reset IP'si ve bir işlevsel
IP) depodaki sonraki tasarımlarda da görülür. IP adı değişebilir: Bölüm 89
ve 90'ın tasarımlarında AXI Interconnect, Bölüm 88'inkinde SmartConnect
(`axi_smc`) vardır. Örnek olarak `ders16/system.tcl` betiğinin IP listesi:

```
xilinx.com:ip:processing_system7
xilinx.com:ip:axi_interconnect
xilinx.com:ip:proc_sys_reset
xilinx.com:ip:axi_fifo_mm_s        <- işlevsel IP
xilinx.com:ip:ila                  <- hata ayıklama için ek
```

İlk üçü bu bölümdekiyle aynı; yalnızca dördüncü sıradaki işlevsel IP
değişmiş (AXI GPIO yerine AXI-Stream FIFO). **Öğrenilecek şey tek bir
IP değil, bu kalıp.**

Kalıbın bedeli dersin implementation raporunda görülüyor ○: tasarım 415 LUT
(60'ı LUTRAM), 625 flip-flop ve bir BUFG kullanıyor; BRAM kullanmıyor.

| Blok | LUT |
|---|---|
| AXI Interconnect | 349 |
| AXI GPIO | 49 |
| Processor System Reset | 17 |
| ZYNQ7 Processing System | 0 |
| **Toplam** | **415** |

LUT'ların %84'ü anahtarı ve LED'i süren IP'ye değil, onu işlemciye bağlayan
ara bağlantıya gidiyor. PS sıfır görünüyor, çünkü programlanabilir mantıktan
değil, çipteki sabit silikondan oluşuyor.

## 78.2 Board file gerçekten ne yapıyor?

Hocanın sık sık döndüğü nokta, proje kurulurken kart olarak
"ZedBoard" seçmenin sağladığı kolaylık: Zynq PS eklenip "Run Block
Automation" dendiğinde ZedBoard board dosyasındaki hazır
değerler uygulanıyor: UART, Ethernet, USB, SD ve QSPI gibi çevre
birimlerine giden 54 MIO pini yapılandırılıyor. Aynı adım, MIO'yu değil
kendi ayrılmış pinlerini kullanan DDR'nin ayarlarını da kuruyor.

Bu kolaylığın ölçeği depodaki betiklerden görülebilir. Depodaki Tcl
dosyalarında proje şöyle kuruluyor:

```tcl
create_project project_1 myproj -part xc7z020clg484-1
set_property BOARD_PART digilentinc.com:zedboard:part0:1.1 [current_project]
```

İlk satır Bölüm 75.1'de belgelenen çipi birebir doğruluyor:
`xc7z020clg484-1` — CLG484 paketi, -1 hız sınıfı. İkinci satır ise
hocanın bahsettiği board file.

Sonraki derslerin betiklerinde PS yapılandırmasının dökümü şöyledir
(sayılar `ders16/system.tcl` betiğinden; ders14'te 383, ders15'te 386
satır):

| Ölçüm | Sayı |
|---|---|
| PS IP'sine yazılan toplam `CONFIG.PCW_*` satırı | **yaklaşık 385** |
| Bunlardan MIO ile ilgili olanlar | **218** |
| Etkin çevre birimleri | ENET0, QSPI, SD0, TTC0, UART1, USB0, GPIO (MIO) |

Bu satırlar board dosyasından gelen değerlerin yanı sıra tasarımcının
seçimlerini ve IP'nin hesapladığı değerleri de içerir. Sayı, elle
girilecek ayar sayısı değildir; PS yapılandırmasının ne kadar ayrıntılı
olduğu hakkında fikir verir. Board dosyası bunun bir bölümünü hazır
getirir; hocanın "board olunca daha kolay oluyor" sözü bu açıdan anlaşılır.

Bu satırların ne kadar ince ayrıntı taşıdığını görmek için bir örnek —
MIO pinlerinin gerilim standartları tek tek belirleniyor:

```
CONFIG.PCW_MIO_0_IOTYPE  {LVCMOS 3.3V}  <- MIO 0–15 (Bank 500): QSPI, PS Pmod, LD9
...
CONFIG.PCW_MIO_16_IOTYPE {HSTL 1.8V}    <- MIO 16–27 (Bank 501): Ethernet RGMII
...
CONFIG.PCW_MIO_28_IOTYPE {LVCMOS 1.8V}  <- MIO 28–53 (Bank 501): USB, SD, UART1, butonlar
```

Elle yapılsa, hangi çevre biriminin hangi MIO pinlerine atanacağını, bank
gerilimlerini ve gereken pinlerde G/Ç tipi ile pull-up ayarını doğru
seçmek gerekirdi. Bu ayarlardaki bir hata, ilgili çevre
biriminin (ör. Ethernet ya da SD kart) çalışmamasına yol açabilir — ve
böyle bir hata sentezde değil, ancak kart üzerinde ortaya çıkar.

Bir de somut ayrıntı: seri terminal olarak kullanılan UART, MIO 48–49'a
atanmış (`PCW_UART1_UART1_IO {MIO 48 .. 49}`). Bölüm 79'da ARM üzerinde
çalışan programın `printf` çıktılarının hangi yoldan bilgisayara ulaştığı
bu satırda yazıyor.

## 78.3 Saatler: FCLK_CLK0 = 100 MHz nereden geliyor?

PS'den PL'ye gidecek saat FCLK_CLK0 için 100 MHz ayarlanıyor. Bu dersin
depoda klasörü yoktur; aşağıdaki satırlar aynı kart için kurulmuş sonraki
tasarımların betiklerindendir. Bu betiklerde istenen frekans doğrudan 100
olarak yazılıdır; donanımda bu saat IO PLL çıkışının bölünmesiyle
üretilir:

```
CONFIG.PCW_IO_IO_PLL_FREQMHZ          {1000.000}
CONFIG.PCW_FCLK0_PERIPHERAL_DIVISOR0  {5}
CONFIG.PCW_FCLK0_PERIPHERAL_DIVISOR1  {2}
CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ   {100}
```

Hesap tutuyor:

```
1000 MHz ÷ 5 ÷ 2 = 100 MHz
```

Aynı IO PLL'den UART de besleniyor: `1000 ÷ 10 = 100 MHz`
(`PCW_UART_PERIPHERAL_FREQMHZ {100}`).

Ve kaynağın kaynağı, Bölüm 77.5'te belgelenen kart osilatörü:

```
CONFIG.PCW_CRYSTAL_PERIPHERAL_FREQMHZ {33.333333}
```

Yani zincir şöyle: kart üzerindeki 33,333 MHz osilatör → PS içindeki IO
PLL (× 30 = 1.000 MHz) → iki kademeli bölme (÷ 5 ÷ 2) → PL'ye 100 MHz.

**Burada bir ayrım var, dikkat gerektiriyor.** Bölüm 77'deki tasarım da
100 MHz'de çalışıyordu, ama saati kart üzerindeki **ayrı** PL osilatöründen
(Y9 pini) alıyordu. Bu tasarımdaki 100 MHz aynı frekans ama **farklı
kaynak** — PS'den türetiliyor. Sonuç: bu tasarımda PL, PS
yapılandırılmadan çalışamaz. İşlemciyi uyandırmamak artık bir seçenek
değil.

## 78.4 İki tasarım, iki saat: APU 666 MHz ve 650 MHz

Ders 3'te (Bölüm 77) hoca işlemcinin 33,333 MHz'i PLL ile 666 MHz'e
çıkardığını söylemişti; Bölüm 77.5'te bu, 33,333 × 20 = 666,67 MHz olarak
hesaplanmıştı (20 burada PLL çarpanı değil, toplam orandır). Ders 4'te aynı
değeri PS'nin saat ayarları sayfasından okuyor ○: işlemci 666 MHz, DDR 533 MHz.
Yani bu dersin tasarımı gerçekten 666 MHz'e ayarlıdır.

Depodaki sonraki tasarımların yapılandırması ise başka bir değer gösteriyor:

```
CONFIG.PCW_APU_PERIPHERAL_FREQMHZ   {650}
CONFIG.PCW_CPU_PERIPHERAL_DIVISOR0  {2}
```

**650 MHz.** Yani ARM PLL 1.300 MHz'de çalışıyor (33,333333 × 39 = 1.300) ve
ikiye bölünüyor.

Farkın kaynağı büyük olasılıkla board dosyasıdır ◐. ZedBoard için iki dosya
dolaşımdadır. Digilent'inki 650 MHz işlemci ve 525 MHz DDR değerlerini
kendisi yazar; depodaki betikler bu dosyayı kullanır (78.2) ve aynı iki değeri
taşır. Avnet'inki frekans yazmaz, Vivado'nun kendi "ZedBoard" ön ayarını
çağırır. Hocanın ilk derslerde hangisini seçtiği videodan anlaşılmıyor. İki
değer de DS190'ın -1 hız sınıfı için verdiği 667 MHz üst sınırının altındadır.

Aradaki fark %2,5. Bir başarım hesabında (Bölüm 88–89'da yapılacak)
depodaki tasarımların işlemci çevrimi süreye çevrilirken 666,67 değil 650 MHz esas alınır; ölçüm
başka bir sayaçla yapılıyorsa o sayacın kendi saat frekansı kullanılır. Bu
ayrım o bölümlerde yeniden gerekecek.

## 78.5 Master ve slave: okların yönü

Hocanın vurguladığı kavramsal nokta: block design'daki okların yönü
keyfî bir çizim tercihi değil, AXI'nin **master/slave** ilişkisini
gösteriyor.

- **Master** işlemi başlatan taraftır. Adres verir, "oku" ya da "yaz"
  der.
- **Slave** yanıt veren taraftır; o AXI arayüzü üzerinden kendiliğinden
  okuma ya da yazma işlemi başlatamaz.

Bu tasarımda PS master, AXI GPIO slave. Ok, işlemi başlatan taraftan yanıt
veren tarafa, yani PS'den AXI GPIO'ya doğrudur; veri yönünü göstermez,
okumada veri AXI GPIO'dan PS'ye akar.
Bunun somut anlamı şudur: AXI GPIO, AXI üzerinden işlemciye kendiliğinden
veri gönderemez. IP'nin isteğe bağlı bir kesme çıkışı vardır, ancak **bu
tasarımda açılmadığı için anahtarın konumu değiştiğinde işlemciye haber
gitmez**; işlemci değeri yoklayarak (polling) okur. Bölüm 79'daki C
kodunun neden sonsuz bir döngü içinde sürekli okuma yaptığı buradan
anlaşılır.

(Kesme istenirse bu çıkış IP ayarında açılıp PS'nin `IRQ_F2P` girişine
bağlanır; kesme, AXI işlemlerinden ayrı bir hattır.)

Bölüm 76.4'teki port tablosuna göre kullanılan port **M_AXI_GP0**'dır: 32
bit genişliğinde, PS master. Aynı tabloda yer alan üç tasarımın (Bölüm 88,
89 ve 90) üçü de M_AXI_GP0 kullanır; GP1 hiçbirinde yoktur — kalıp burada
başlıyor.

## 78.6 Adres: `0x4120_0000` ve 64K

Address Editor'de AXI GPIO'ya `0x4120_0000` başlangıç adresi ve 64K
aralık atanıyor. Bölüm 76.3'teki bellek haritasıyla karşılaştırma:

```
GP0 penceresi : 0x4000_0000 – 0x7FFF_FFFF   (1 GB)
axi_gpio_0    : 0x4120_0000 – 0x4120_FFFF   (64 KB)
```

Pencerenin başlangıcından 18 MB içeride, tam olarak öngörülen bölgede.
Bu adres Bölüm 79'da `xparameters.h` dosyasında
`XPAR_AXI_GPIO_0_BASEADDR` olarak görülecek — yani C kodundaki
o sabit, buradaki sürükle-bırak işleminin ürünü.

64K aralık cömert görünüyor; AXI GPIO'nun tüm yazmaçları ilk 300 bayta
sığıyor. 64K, derste Address Editor'ün bu IP'ye atadığı aralıktır ve
oradan değiştirilebilir. İkinin kuvveti boyutunda, hizalı aralıklar adres
çözme mantığını basitleştirir.

## 78.7 AXI GPIO'nun çift kanal yapısı

IP çift kanallı (dual channel) yapılandırılıyor: Kanal 1 giriş (8 bit
anahtar), Kanal 2 çıkış (8 bit LED).

Bu yapılandırmanın yazmaç düzeyindeki karşılığı, Xilinx'in ürün
kılavuzunda (PG144) tanımlı:

| Ofset | Yazmaç | Bu tasarımdaki rolü |
|---|---|---|
| `0x00` | `GPIO_DATA` | Kanal 1 verisi — anahtarlar okunur |
| `0x04` | `GPIO_TRI` | Kanal 1 yön kontrolü |
| `0x08` | `GPIO2_DATA` | Kanal 2 verisi — LED'lere yazılır |
| `0x0C` | `GPIO2_TRI` | Kanal 2 yön kontrolü |

İki kural işin özü:

- İkinci kanalın yazmaçları (`GPIO2_*`) **yalnızca çift kanal
  etkinleştirilmişse** vardır. Tek kanallı yapılandırmada o adreslere
  yazmak hiçbir şey yapmaz.
- `TRI` yazmacındaki bir bit **0** ise o pin çıkıştır, **1** ise
  giriştir. İlk bakışta sezgiye aykırı görünür, ama mantığı vardır: TRI
  biti, tri-state tamponun çıkış sürücüsünü yüksek empedansa alan denetim
  bitidir; 1 yazıldığında sürücü devreden çıkar ve pin giriş olarak okunur.
  IP ayarında kanal "All Inputs" ya da "All Outputs" olarak sabitlenmişse
  yön bu yazmaçla değiştirilemez.

Bu dört ofsetin C kodunda nasıl kullanıldığı Bölüm 79'da ele alınır. Şu
an akılda tutulacak şey: `0x4120_0000` Kanal 1'in, `0x4120_0008` Kanal
2'nin veri yazmacının adresidir; yön yazmaçları bunların 4 bayt
sonrasındadır.

## 78.8 HDL wrapper ve `.xsa`: donanımın paketlenmesi

Block design bir şema; sentezlenebilmesi için etrafına bir HDL modülü
sarılması gerekir. "Create HDL Wrapper" bunu otomatik yapar — üretilen
HDL dosyası (projenin hedef dil ayarına göre VHDL ya da Verilog) block
design'ı örnekleyip onun dış portlarını üst düzey modülün portlarına
bağlar. Elle yazılmaz. "Let Vivado manage
wrapper" seçildiğinde dosya block design değiştikçe otomatik güncellenir
ve elle **düzenlenmemelidir**; elle düzenleme gerekiyorsa kullanıcıya
bırakılan kopya seçeneği kullanılır ve güncelleme de kullanıcıya kalır.

Sentez, implementation ve bitstream üretiminden sonra son adım "Export
Hardware": ortaya bir **`.xsa`** dosyası çıkar (açılımı AMD belgelerinde
Xilinx Shell Archive ya da Xilinx Support Archive olarak geçer). İçinde
adres haritası ve IP yapılandırmaları, yani yazılımcının donanımı tanıması
için gereken bilgiler bulunur; dışa aktarırken "Include bitstream"
seçilirse bitstream de eklenir.

Depoda sonraki bir tasarıma ait gerçek bir `.xsa` örneği vardır:
`ders14/system_wrapper.xsa` (Bölüm 88). Bu dosya bu bölümdeki AXI GPIO
tasarımına ait değildir; buradaki AXI GPIO adresi videodan aktarılmıştır.

## 78.9 Sektörel not: `.xsa` bir iş bölümü sınırıdır

Hocanın bu derste verdiği kariyer notu teknik değil ama serinin yapısını
açıklıyor. Hocanın aktardığına göre birçok şirkette sayısal
tasarım mühendisi işi Vivado'da buraya kadar getirir ve `.xsa` dosyasını
gömülü yazılım mühendisine iletir; yazılımcı o donanıma Vitis'te C kodu
yazar. Küçük firmalarda iki işi aynı kişi yapabilir.

Bu, hocanın kişisel gözlemidir; araç zinciri de bu iş bölümüne
elverişlidir: Vivado ve Vitis ayrı uygulamalardır ve gömülü yazılım
akışında Vitis donanım bilgisini `.xsa` dosyasından alır.

Kitap açısından pratik sonucu şu: Ders 4 ile Ders 5 (Bölüm 78 ve 79)
arasındaki sınır bu iş bölümüyle örtüşür. Bu yüzden bu kitapta da ayrı
bölümler.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 4. dersine dayanır; depoda bu
dersin klasörü yoktur, karşılaştırma
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders14, ders15 ve
ders16 klasörlerindeki betiklerle yapılmıştır. ◐ Betikten ve belgeden
doğrulandı: parça ve board dosyası, PS saat zinciri, 650 MHz APU ayarı,
GP0 adres penceresi, AXI GPIO yazmaç ofsetleri (PG144), iki board dosyasının
saat ayarları (Xilinx Board Store). ○ Videoya özgü:
tasarımın IP listesi ve kaynak kullanımı, 666 MHz değeri, AXI GPIO'nun adresi
ve aralığı, çift kanal ayarı, sektörel gözlem.*
