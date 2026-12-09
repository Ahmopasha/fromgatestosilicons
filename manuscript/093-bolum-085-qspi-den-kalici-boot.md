# Bölüm 85 — QSPI'den Kalıcı Boot

Bölüm 84'ün teorisi burada pratiğe dönüyor. Ders 4–5'te yapılan
anahtar–LED uygulaması bir `BOOT.BIN` dosyasına paketlenip QSPI flash'a
yazılıyor; kart fişe takıldığında bilgisayarsız açılıyor.

Yeni kod yazılmıyor. Yapılan iş **paketleme ve dağıtım** — ama tam da bu
yüzden, kitabın o ana kadar parça parça gördüğü her şeyin tek bir
dosyada birleştiği yer.

## 85.1 `BOOT.BIN`: üç dosya, tek imaj

Vitis'in "Create Boot Image" sihirbazına üç dosya belirli bir sırayla
ekleniyor:

| Sıra | Dosya | Bölüm tipi | Ne |
|---|---|---|---|
| 1 | `zynq_fsbl.elf` | **bootloader** | Stage 1 yükleyici |
| 2 | `system_wrapper.bit` | datafile | PL'in bitstream'i |
| 3 | `uygulama.elf` | datafile | Bare-metal C kodu |

Sıra keyfî değil. BootROM flash'ın başında **bootloader** tipli bölümü
arar; onu bulup OCM'e kopyalar. Geri kalan bölümleri okuyacak olan
FSBL'dir. Yani hiyerarşi Bölüm 84.2'deki üç aşamanın doğrudan
karşılığı.

Bu üç dosyanın kökeni de kitabın önceki bölümlerine dağılmış durumda:

```
Vivado block design (Bölüm 5)  →  .bit + .xsa
              ↓
        Vitis platform           →  zynq_fsbl.elf   (otomatik)
              ↓
        C kodu (Bölüm 6)         →  uygulama.elf
              ↓
        Create Boot Image        →  BOOT.BIN
```

## 85.2 `.xsa`'nın içinde gerçekte ne var?

Bölüm 78.8'de `.xsa`'nın "donanımın yazılımcıya teslimi" olduğunu
söylemiştim ama içine bakmamıştım. Depoda gerçek bir örnek var:
`ders14/system_wrapper.xsa`, 474 KB. Dosya aslında bir ZIP arşivi;
açıldığında 15 dosya çıkıyor:

| Dosya | Boyut | Ne işe yarıyor |
|---|---|---|
| `system_wrapper.bit` | 3,86 MB | PL bitstream'i |
| `ps7_init.c` / `.h` | 544 KB | **PS başlatma kodu** |
| `ps7_init_gpl.c` / `.h` | 545 KB | Aynısının GPL lisanslı sürümü |
| `ps7_init.tcl` | 36 KB | Aynı başlatmanın Tcl hali (XSDB için) |
| `system.hwh` | 169 KB | Donanım tanımı: IP'ler, adresler, bağlantılar |
| `system_axi_smc_0.hwh` | 483 KB | Interconnect'in ayrıntılı tanımı |
| `xsa.json` / `xsa.xml` | — | Üstveri |
| `system_wrapper.mmi` | 3,4 KB | BRAM içeriği eşlemesi |
| `zed_board.jpg` | 68 KB | Kartın fotoğrafı |

Üstverideki alanlar kitabın önceki bulgularını doğruluyor:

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

> **Bir sürüm notu.** Video özetleri seri boyunca Vivado/Vitis **2093.1**
> diyor. Bu `.xsa` ise **2094.1** ile üretilmiş ve 15 Ocak 2023 tarihli.
> Tutarsızlık değil — Ders 14 seride çok daha sonra geliyor. Araç sürümü
> serinin ortasında değişmiş. Depodaki dosyaları kendi Vivado'sunda
> açacaklar için pratik bir uyarı.

## 85.3 `ps7_init.c`: FSBL aslında ne yapıyor

Bölüm 84.4'te FSBL'in "PLL'leri kurar, MIO'yu yapılandırır, DDR
denetleyicisini ayağa kaldırır" dediğini yazmıştım. O cümlenin somut
karşılığı bu dosyada — 12.355 satır, içinde **594 yazmaç yazma işlemi**.

Kod beş ayrı başlatma dizisine bölünmüş:

| Dizi | Yazmaç işlemi | İş |
|---|---|---|
| `ps7_pll_init` | 22 | PLL'leri kilitler (ARM, DDR, IO) |
| `ps7_clock_init` | 12 | Saat bölücülerini kurar |
| `ps7_ddr_init` | **80** | DDR3 denetleyicisi ve zamanlamaları |
| `ps7_mio_init` | **73** | 54 MIO pininin yön, tip ve pull ayarları |
| `ps7_peripherals_init` | 17 | UART, QSPI, Ethernet vb. |
| **Toplam** | **204** | |

Ve bu beşlinin **üç kopyası** var: `_1_0`, `_2_0`, `_3_0`. Üç farklı
silikon revizyonu için ayrı ayrı. FSBL açılışta çipin revizyonunu okuyup
doğru diziyi seçiyor. (DDR dizisi revizyona göre 79/81/80 işlem — yani
silikon farkları gerçekten zamanlama düzeyinde.)

Bu tablo iki şeyi birden açıklıyor:

**Bölüm 78.2'deki 385 satırlık Tcl yapılandırması nereye gitti?**
Buraya. Vivado'da tıklanan her PS ayarı `.xsa`'ya girdi, oradan bu C
dizilerine dönüştü, FSBL de açılışta bunları donanıma yazacak. `mio_init`
dizisindeki 73 işlem, Bölüm 78.2'de saydığım 218 MIO yapılandırma
satırının donanımdaki karşılığı.

**DDR neden en büyük dizi?** Çünkü DDR3 denetleyicisi ayağa kalkması en
zor birim: zamanlama parametreleri, kalibrasyon, eğitim (training)
adımları. Bölüm 84.3'te BootROM'un DDR'a dokunmadığını söylemiştik —
bu 80 işlem tam olarak dokunmadığı işin ta kendisi.

## 85.4 İmajın ağırlığı bitstream'de

Boot imajının boyut dağılımı sezgiye aykırı olabiliyor:

| Bileşen | Boyut | QSPI flash'ın yüzdesi |
|---|---|---|
| Bitstream | 3,86 MB | %12,1 |
| FSBL (azami) | 192 KB | %0,6 |
| Uygulama ELF | tipik olarak yüz KB'lar | %1'in altı |
| **QSPI flash (toplam)** | **32 MB** | %100 |

Yani boot imajının neredeyse tamamı **donanım**, yazılım değil. Bölüm 77'teki tasarım 8 flip-flop kullanıyordu, Bölüm 80'deki 146 — ama
bitstream boyutu tasarımın büyüklüğüne bağlı değil. XC7Z020'nin
bitstream'i, dokunun ne kadarı kullanılırsa kullanılsın hep aynı: her
yapılandırma hücresine bir bit yazılması gerekiyor.

ZedBoard'un 32 MB'lık flash'ı bu imaj için fazlasıyla yeterli; geriye
~28 MB kalıyor. Bu alan yedek imaj (multiboot), kalıcı ayarlar ya da
uygulama verisi için kullanılabilir.

> Bölüm 75.4'te not ettiğim Mb/MB karışıklığı burada karşılığını buluyor:
> flash 256 **Mb** yani 32 MB. "256 MB" sanan biri, bütçesini sekiz kat
> fazla hesaplar.

Kart kılavuzunda iki teknik ayrıntı daha var. Flash çipi
**S25FL256S**; Zynq'in QSPI denetleyicisi yalnızca **24 bit adresleme**
destekliyor, ama 256 Mb'ın tamamına dahilî bank değiştirmeyle
erişilebiliyor. Ve kılavuzun kendi tahminine göre 50 MB/s'lik bir QSPI
flash'tan yapılandırma süresi yaklaşık **250 ms**.

## 85.5 Jumper kombinasyonu

Bölüm 84.6'da QSPI kombinasyonunu bu bölüme bırakmıştım. Video, MIO5'in
'1', MIO4'ün '0' konumuna alındığını söylüyor.

Bölüm 84.6'daki tabloyla birleştirince tam kombinasyon çıkıyor:

| Jumper | Sinyal | SD (fabrika) | **QSPI** |
|---|---|---|---|
| JP10 | `Boot_Mode[2]` / MIO5 | 3V3 (`1`) | 3V3 (`1`) |
| JP9 | `Boot_Mode[1]` / MIO4 | 3V3 (`1`) | **GND (`0`)** |
| JP8 | `Boot_Mode[0]` / MIO3 | GND (`0`) | GND (`0`) |
| | MIO[5:3] | `110` | **`100`** |

**Tek bir jumper değişiyor: JP9.** `110` → `100`.

SD kombinasyonu (`110`) kart kılavuzunda fabrika ayarı olarak belgeli ve
bağımsız kaynaklarla da teyit edildi. QSPI için `100` değeri, videonun
söylediği MIO5=1 / MIO4=0 ile ve Zynq'in standart boot mod
kodlamasıyla tutarlı — ama bu kitapta birincil bir tablodan
doğrulanamadı, o yüzden "video + tutarlılık kontrolü" seviyesinde
işaretlendi.

## 85.6 Boot pinleri QSPI pinleriyle aynı hattı paylaşıyor

Kart kılavuzunda kolay gözden kaçan ama kritik bir not var: **QSPI'nin
veri ve saat pinleri, boot mod jumper'larıyla aynı hatlardır.**

Bu, Bölüm 84.3'te "mod pinleri reset anında örneklenir ve sonrasında
normal MIO işlevlerine döner" cümlesinin nedenini açıklıyor. Aynı fiziksel
pinler iki iş yapıyor:

```
reset anı      : MIO[5:3] okunur  → boot aygıtı belirlenir
reset sonrası  : aynı pinler      → QSPI veri hatları
```

Yani jumper'lar sadece bir "ayar anahtarı" değil, QSPI hattına takılı
**zayıf pull dirençleri**. Reset kalktıktan sonra QSPI denetleyicisi
aynı pinleri sürmeye başlıyor ve jumper'ın etkisi kalkıyor.

Bunun pratik sonucu: jumper'ları güç açıkken oynatmak anlamsızdır. Değer
yalnızca reset anında okunur. Kombinasyonu değiştirmek için gücü kesip
açmak gerekir — hocanın videoda yaptığı da bu.

Bir de kılavuzdan: `qspi_sclk_fb_out`/MIO[8], QSPI'nin geri besleme
kipi için 3,3 V'a 20K'lık bir dirençle çekilmiş. MIO[8] bu yüzden boot
jumper'ları arasında yok — sabit.

## 85.7 Flash'a yazma ve doğrulama

`BOOT.BIN` QSPI'ye Vitis'in "Program Flash" aracıyla, **JTAG üzerinden**
yazılıyor. Dört adımlı bir dizi izleniyor:

```
Erase  →  Blank Check  →  Program  →  Verify
```

Buradaki ince nokta: kalıcı boot'a geçmek için bile JTAG gerekiyor.
JTAG'den kurtulmak, JTAG'i hiç kullanmamak demek değil; **çalışma
anında** kullanmamak demek. Üretim hattında flash bir kez yazılır,
sahada bir daha dokunulmaz.

`Verify` adımı da atlanmamalı. QSPI yazma işlemi sessizce eksik
kalabilir ve sonuç, boot etmeyen ama neden etmediği anlaşılmayan bir
kart olur — hata mesajı verecek bir yazılım henüz çalışmıyordur.

## 85.8 Bir sürüm tuzağı: FSBL şablonu

Hocanın canlı yayında karşılaştığı ve paylaştığı sorun: eski SDK
sürümlerinde (2016–2018) FSBL projesi elle oluşturuluyordu —
`File → New Application → FSBL`. Vitis 2020'de bu yol hata veriyor.
Yeni mimaride `zynq_fsbl` klasörü **Platform projesinin içinde otomatik
olarak** üretiliyor.

Bölüm 79.1'deki SDK→Vitis geçiş notunun somut bir sonucu. İnternetteki
2018 tarihli bir öğreticiyi takip eden biri tam bu adımda takılır ve
hata mesajı nedeni açıklamaz.

## 85.9 Sonuç: kart artık kendi başına

Güç kesilip jumper değiştirildikten ve güç geri verildikten sonra:
bilgisayar bağlı değil, JTAG yok, Vitis açık değil. FPGA'in DONE LED'i
yanıyor ve anahtarlar oynatıldığında LED'ler tepki veriyor.

Zincirin tamamı, kitabın bölümlerine dağılmış haliyle:

```
güç
 ↓ BootROM (Bölüm 11.3) mod pinlerini okur → QSPI
 ↓ FSBL'i flash'tan OCM'e kopyalar
 ↓ FSBL (Bölüm 12.3) 204 yazmaç yazar: PLL, saat, DDR, MIO, çevre birimi
 ↓ FSBL bitstream'i PL'e yükler (Bölüm 12.4)
 ↓ FSBL uygulamayı DDR'a yükleyip çalıştırır
 ↓ C kodu (Bölüm 6.3) AXI GPIO'yu yoklamaya başlar
anahtar → LED
```

Bölüm 79.6'daki karşılaştırma tablosuna bir satır daha eklenebilir hale
geldi: **bağımsızlık.** Aşama 1 ve 2'deki tasarımlar da flash'a
yazılabilirdi; fark, bunun artık fiilen yapılmış olması.

## 85.10 Sıradaki: bellek

Hoca boot konusunun kapandığını, sıradaki derste **linker script** ve
DDR3 bellek testine geçileceğini söylüyor.

Bu, Bölüm 85.3'teki `ps7_ddr_init` dizisinin (80 yazmaç işlemi) ne işe
yaradığının görüleceği yer. Ayrıca Bölüm 76.3'teki bellek haritası ve
Bölüm 75.4'teki 512 MB kapasite orada tekrar gündeme gelecek.

---

## Bölüm 85 kaynak notu

- **85.1** — ○ Videoya özgü (üç dosya ve bölüm tipleri). Sıralamanın
  gerekçesi Bölüm 84.3'teki BootROM davranışına bağlanarak açıklandı;
  bu bağlantı benim çıkarımım.
- **85.2** — **✔ Dosyadan doğrulandı.** `ders14/system_wrapper.xsa`
  açıldı; dosya listesi, boyutlar, `xsa.json` üstverisi ve bitstream
  başlığı doğrudan arşivden okundu. **Vivado 2021.1 / 2023-01-15
  bulgusu** buradan çıktı ve video özetlerindeki 2020.1 ifadesiyle
  farkı not edildi.
- **85.3** — **✔ Dosyadan doğrulandı.** `ps7_init.c` ayrıştırıldı; beş
  başlatma dizisinin yazmaç işlem sayıları ve üç silikon revizyonu
  kopyası programatik olarak sayıldı. Bölüm 78.2'deki Tcl bulgusuyla
  kurulan bağ benim çıkarımım.
- **85.4** — ✔ Dosyadan doğrulandı (bitstream boyutu) + ◐ Belgeden
  doğrulandı (32 MB flash, S25FL256S, 24 bit adresleme, ~250 ms
  yapılandırma süresi — ZedBoard Hardware User's Guide). Bitstream
  boyutunun tasarım büyüklüğünden bağımsız olduğu genel FPGA bilgisi.
- **85.5** — ○ **Videoya özgü + tutarlılık kontrolü.** SD kombinasyonu
  (`110`) kart kılavuzundan ve bağımsız kaynaktan doğrulandı. QSPI
  (`100`) videonun verdiği MIO5=1 / MIO4=0 ifadesinden çıkarıldı ve
  standart Zynq kodlamasıyla tutarlı; birincil bir tablodan
  doğrulanmadı.
- **85.6** — **◐ Belgeden doğrulandı.** "QSPI veri ve saat pinleri boot
  mod jumper'larıyla paylaşılır" notu ve MIO[8]'in 20K pull-up'ı ZedBoard
  Hardware User's Guide'dan. Videoda geçmiyor; jumper'ların güç açıkken
  oynatılmasının anlamsız olduğu sonucu bana ait.
- **85.7** — ○ Videoya özgü. `Verify` adımının önemi hakkındaki uyarı
  benim eklemem.
- **85.8** — ○ Videoya özgü (canlı yayında karşılaşılan sorun).
- **85.9** — ○ Videoya özgü (sonuç) + kitabın önceki doğrulanmış
  bulgularının birleştirilmesi.
- **85.10** — ○ Videoya özgü.

---
