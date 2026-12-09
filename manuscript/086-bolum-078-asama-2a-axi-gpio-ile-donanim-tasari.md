# Bölüm 78 — Aşama 2a: AXI GPIO ile Donanım Tasarımı

Üç aşamalı planın ikinci basamağının donanım yarısı. Aynı 8 anahtar, aynı
8 LED — ama bu kez arada işlemci var. Bu derste tek satır kod yazılmıyor;
her şey Vivado IP Integrator'da sürükle-bırak ile kuruluyor ve sonunda
yazılımcıya teslim edilecek bir `.xsa` dosyası üretiliyor.

> **Doğrulama notu.** Depoda `ders4` klasörü yok. Ancak bu bölümdeki
> yapısal iddiaların çoğu, serinin ilerleyen derslerine ait Tcl
> betiklerinden doğrulanabildi: `ders14/system.tcl`,
> `ders15/system.tcl` ve `ders16/system.tcl`. Bu üç dosya da aynı kartı
> hedefliyor ve aynı block design iskeletini kuruyor, yalnızca
> ortadaki işlevsel IP farklı. Yani "Ders 4'ün dosyası budur"
> denmiyor; "bu adımların ürettiği şey şudur" deniyor.

## 78.1 Block design'ın dört parçası

Tasarıma elle eklenen iki IP, otomatik gelen iki IP var:

| IP | Nasıl geldi | Görevi |
|---|---|---|
| `ZYNQ7 Processing System` | Elle | ARM işlemci ve PS çevre birimleri |
| `AXI GPIO` | Elle | Anahtar ve LED'leri AXI'ye açan hazır IP |
| `AXI Interconnect` | Connection Automation | PS'in master portunu slave IP'lere dağıtır |
| `Processor System Reset` | Connection Automation | Saat alanına uygun reset üretir |

Bu dörtlü, serinin geri kalanında değişmeyen bir iskelet. Depodaki
`ders16/system.tcl`'in IP listesi bunu doğruluyor:

```
xilinx.com:ip:processing_system7
xilinx.com:ip:axi_interconnect
xilinx.com:ip:proc_sys_reset
xilinx.com:ip:axi_fifo_mm_s        <- işlevsel IP
xilinx.com:ip:ila                  <- hata ayıklama için ek
```

İlk üçü Ders 4'tekiyle aynı; yalnızca dördüncü sıradaki işlevsel IP
değişmiş (AXI GPIO yerine AXI-Stream FIFO). **Öğrenilecek şey tek bir
IP değil, bu kalıp.**

## 78.2 Board file gerçekten ne yapıyor?

Hocanın en çok vurguladığı nokta, proje kurulurken kart olarak
"ZedBoard" seçmenin sağladığı kolaylık: Zynq PS eklenip "Run Block
Automation" dendiğinde DDR, UART, Ethernet, USB gibi çevre birimlerine
giden 54 MIO pininin tamamı Xilinx tarafından doğru yapılandırılıyor.

Bu iddia doğrudan ölçülebilir. Depodaki Tcl dosyalarında proje şöyle
kuruluyor:

```tcl
create_project project_1 myproj -part xc7z020clg484-1
set_property BOARD_PART digilentinc.com:zedboard:part0:1.1 [current_project]
```

İlk satır Bölüm 75.1'de belgelenen çipi birebir doğruluyor:
`xc7z020clg484-**1**` — CLG484 paketi, -1 hız sınıfı. İkinci satır ise
hocanın bahsettiği board file.

Bunun sonucunda üretilen PS yapılandırmasını saydım:

| Ölçüm | Sayı |
|---|---|
| PS IP'sine yazılan toplam `CONFIG.PCW_*` satırı | **385** |
| Bunlardan MIO ile ilgili olanlar | **218** |
| Otomatik etkinleştirilen çevre birimi | ENET0, QSPI, SD0, TTC0, UART1, USB0 |

385 satırlık bir yapılandırma, tek bir açılır menüden kart seçip bir
düğmeye basmakla geliyor. Hocanın "nimet" nitelemesi abartı değil.

Bu satırların ne kadar ince ayrıntı taşıdığını görmek için bir örnek —
MIO pinlerinin gerilim standartları tek tek belirleniyor:

```
CONFIG.PCW_MIO_0_IOTYPE  {LVCMOS 3.3V}     <- QSPI, USB, SD tarafı
...
CONFIG.PCW_MIO_16_IOTYPE {HSTL 1.8V}       <- Ethernet RGMII tarafı
```

Elle yapılsa, 54 pinin her biri için tipi, yön kontrolünü ve pull-up
ayarını doğru seçmek gerekirdi. Bir tanesinde hata, kartın Ethernet'inin
ya da SD kartının çalışmaması demek — ve bu hata sentezde değil, ancak
kart üzerinde ortaya çıkar.

Bir de somut ayrıntı: seri terminal olarak kullanılan UART, MIO 48–49'a
atanmış (`PCW_UART1_UART1_IO {MIO 48 .. 49}`). Ders 5'te Vitis'ten gelen
`printf` çıktılarının hangi yoldan bilgisayara ulaştığı bu satırda
yazıyor.

## 78.3 Saatler: FCLK_CLK0 = 100 MHz nereden geliyor?

PS'ten PL'e gidecek saat FCLK_CLK0 için 100 MHz ayarlanıyor. Bu sayı
doğrudan verilmiyor, bölmeyle üretiliyor. Depodaki Tcl'den ilgili
satırlar:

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

Yani zincir şöyle: kart üzerindeki 33,333 MHz kristal → PS içindeki IO
PLL 1000 MHz → iki kademeli bölme → PL'e 100 MHz.

**Burada bir ayrım var, dikkat gerektiriyor.** Ders 3'teki tasarım da
100 MHz'de çalışıyordu, ama saati kart üzerindeki **ayrı** PL osilatöründen
(Y9 pini) alıyordu. Bu tasarımdaki 100 MHz aynı frekans ama **farklı
kaynak** — PS'ten türetiliyor. Sonuç: bu tasarımda PL, PS
yapılandırılmadan çalışamaz. İşlemciyi uyandırmamak artık bir seçenek
değil.

## 78.4 Bir sapma: APU 666 MHz mi, 650 MHz mi?

Ders 3'te hoca işlemcinin 33,333 MHz'i PLL ile 666 MHz'e çıkardığını
söylemişti; Bölüm 77.5'te bunu 33,333 × 20 = 666,67 olarak doğrulamıştım.

Depodaki gerçek yapılandırma başka bir şey söylüyor:

```
CONFIG.PCW_APU_PERIPHERAL_FREQMHZ   {650}
CONFIG.PCW_CPU_PERIPHERAL_DIVISOR0  {2}
```

**650 MHz.** Yani ARM PLL 1300 MHz'de koşuyor (33,333333 × 39 = 1300) ve
ikiye bölünüyor.

İkisi de yanlış değil, ama farklı şeyler söylüyorlar:

- **666,67 MHz** — çipin -1 hız sınıfı için DS190'ın verdiği azami
  frekans. Teorik tavan.
- **650 MHz** — Vivado'nun ZedBoard board file'ının fiilen kurduğu
  yapılandırma. Pratikte çalışan değer.

Aradaki fark %2,5. Bir başarım hesabı yapılacaksa (Ders 14–15'te
yapılacak) doğru payda 650 MHz'dir. Bu ayrımı burada not ediyorum,
o bölümlerde tekrar gerekecek.

## 78.5 Master ve slave: okların yönü

Hocanın vurguladığı kavramsal nokta: block design'daki okların yönü
keyfî bir çizim tercihi değil, AXI'nin **master/slave** ilişkisini
gösteriyor.

- **Master** işlemi başlatan taraftır. Adres verir, "oku" ya da "yaz"
  der.
- **Slave** yanıt veren taraftır. Kendiliğinden hiçbir şey yapmaz.

Bu tasarımda PS master, AXI GPIO slave. Ok PS'ten PL'e doğru çizilir.
Bunun somut anlamı şudur: **anahtarın konumu değiştiğinde AXI GPIO
işlemciye haber veremez.** İşlemci gidip sormak zorundadır. Ders 5'teki
C kodunun neden sonsuz bir döngü içinde sürekli okuma yaptığı buradan
anlaşılır.

(Haber verme yolu yok değil — kesme hattı var, `IRQ_F2P`. Depodaki
tasarımlarda bu port sekiz yerde kullanılıyor. Ama bu, AXI'nin veri
kanalından ayrı bir mekanizmadır.)

Bölüm 76.4'teki port tablosuna dönersek: kullanılan port **M_AXI_GP0**,
32 bit genişliğinde, PS master. Depodaki taramada bu portun 21 kez
kullanıldığını, GP1'in ise hiç kullanılmadığını görmüştük — kalıp burada
başlıyor.

## 78.6 Adres: `0x4120_0000` ve 64K

Address Editor'de AXI GPIO'ya `0x4120_0000` başlangıç adresi ve 64K
aralık atanıyor. Bölüm 76.3'teki bellek haritasıyla karşılaştırma:

```
GP0 penceresi : 0x4000_0000 – 0x7FFF_FFFF   (1 GB)
axi_gpio_0    : 0x4120_0000 – 0x4120_FFFF   (64 KB)
```

Pencerenin başlangıcından 18 MB içeride, tam olarak öngörülen bölgede.
Bu adres Ders 5'te `xparameters.h` dosyasında
`XPAR_AXI_GPIO_0_BASEADDR` olarak karşımıza çıkacak — yani C kodundaki
o sabit, buradaki sürükle-bırak işleminin ürünü.

64K aralık cömert görünüyor; AXI GPIO'nun tüm yazmaçları ilk 300 bayta
sığıyor. Sebep hizalama: Vivado adresleri büyük ve düzgün sınırlara
oturtur, böylece adres çözme mantığı ucuzlar.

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
  giriştir. Ters sezgisel gelir ama mantığı vardır: TRI = tri-state
  tamponun etkinleştirme sinyalidir, 1 yazmak sürücüyü kapatır ve pin
  giriş haline gelir.

Ders 5'in C kodunda bu dört ofsetin nasıl kullanıldığını göreceğiz. Şu
an akılda tutulacak şey: `0x4120_0000` adresi Kanal 1'i,
`0x4120_0008` adresi Kanal 2'yi işaret ediyor.

## 78.8 HDL wrapper ve `.xsa`: donanımın paketlenmesi

Block design bir şema; sentezlenebilmesi için etrafına bir HDL modülü
sarılması gerekir. "Create HDL Wrapper" bunu otomatik yapar — üretilen
VHDL dosyası block design'ı örnekleyip dış pinlere bağlar. Elle
yazılmaz, hatta elle **düzenlenmemelidir**: block design her
değiştiğinde yeniden üretilir.

Sentez, implementation ve bitstream üretiminden sonra son adım "Export
Hardware": ortaya bir **`.xsa`** dosyası çıkar (Xilinx Shell Archive).
İçinde bitstream, adres haritası ve IP yapılandırmaları bulunur — yani
yazılımcının donanımı tanıması için gereken her şey.

Depoda bu dosyanın gerçek bir örneği var:
`ders14/system_wrapper.xsa`. Bu bölümdeki adres ve yapılandırma
iddialarının bir kısmı zaten aynı klasördeki Tcl'den doğrulandı; `.xsa`
o bilginin paketlenmiş halidir.

## 78.9 Sektörel not: `.xsa` bir iş bölümü sınırıdır

Hocanın bu derste verdiği kariyer notu teknik değil ama serinin yapısını
açıklıyor. Büyük donanım şirketlerinde sayısal tasarım mühendisi işi
Vivado'da buraya kadar getirir, `.xsa` dosyasını gömülü yazılım
mühendisine iletir; yazılımcı Vivado'yu hiç açmadan yalnızca Vitis
kullanarak o donanıma C kodu yazar.

Bu, kişisel bir gözlem — ama araç zincirinin kendisi tam olarak bu
ayrımı varsayacak biçimde tasarlanmış. Vivado ve Vitis ayrı
uygulamalardır ve aralarındaki tek zorunlu bağ `.xsa` dosyasıdır. Yani
iddia, aracın mimarisiyle tutarlı.

Kitap açısından pratik sonucu şu: Ders 4 ile Ders 5 arasındaki sınır
keyfî bir video kesiği değil, mesleki bir sınır. Bu yüzden bu kitapta da
ayrı bölümler.

---

## Bölüm 78 kaynak notu

- **78.1** — ○ Videoya özgü (IP listesi) + ◐ Betikten doğrulandı. İskelet
  `ders16/system.tcl`'deki `create_bd_cell` satırlarından çıkarıldı;
  aynı kalıp ders14 ve ders15'te de var.
- **78.2** — ○ Videoya özgü (hocanın vurgusu) + ◐ Betikten doğrulandı.
  Parça adı, board file satırı ve 385/218 sayımı
  `ders14`, `ders15`, `ders16` Tcl dosyalarından. Bunlar Ders 4'ün kendi
  dosyaları değil, aynı kartın aynı akışla üretilmiş sonraki
  tasarımlarıdır.
- **78.3** — ◐ Betikten doğrulandı. Bölme zinciri Tcl'deki
  `PCW_IO_IO_PLL_FREQMHZ`, `PCW_FCLK0_PERIPHERAL_DIVISOR0/1` ve
  `PCW_CRYSTAL_PERIPHERAL_FREQMHZ` satırlarından; 1000 ÷ 5 ÷ 2 = 100
  hesabı bağımsız olarak yapıldı. Ders 3 ile bu ders arasındaki saat
  kaynağı farkı bana ait bir tespit.
- **78.4** — ◐ Betikten doğrulandı. **Video ile depo arasında bir
  uyuşmazlık:** hoca Ders 3'te 666 MHz diyor, depodaki yapılandırma
  650 MHz. İkisi de kaydedildi; hangisinin ne anlama geldiği metinde
  ayrıldı. ARM PLL hesabı (33,333333 × 39 = 1300) bağımsız yapıldı.
- **78.5** — ○ Videoya özgü (master/slave vurgusu) + ◐ Betikten
  doğrulandı (port kullanım sayıları). Yoklama (polling) çıkarımı bana
  ait; Ders 5'in kodu geldiğinde teyit edilecek.
- **78.6** — ○ Videoya özgü (adres ve aralık) + ◐ Belgeden doğrulandı
  (GP0 penceresine düştüğü DS190 Tablo 6 ile karşılaştırılarak
  hesaplandı).
- **78.7** — ◐ Belgeden doğrulandı. Yazmaç ofsetleri ve TRI mantığı
  PG144'ten (AXI GPIO v2.0 Product Guide). Videoda yalnızca "çift kanal"
  ayarı geçiyor; yazmaç düzeyi ayrıntısı kılavuzdan eklendi.
- **78.8** — ○ Videoya özgü + ◐ Betikten doğrulandı. `.xsa` dosyasının
  gerçek bir örneği `ders14/system_wrapper.xsa` olarak depoda mevcut.
- **78.9** — ○ Videoya özgü. Hocanın sektörel gözlemi; araç zincirinin
  yapısıyla tutarlılığı benim değerlendirmem.

---
