# Bölüm 84 — Zynq Nasıl Ayağa Kalkar

İlk on derste donanım tasarlandı, yazılım yazıldı, ikisi birleştirildi.
Ama her seferinde kod karta **JTAG üzerinden** yüklendi — yani bir
bilgisayar bağlıyken. Fişi çekip taktığınızda kart boş.

Bu bölüm o boşluğu kapatıyor: Zynq'e güç verildiğinde kendi kendine
nasıl ayağa kalktığı.

Teorik bir ders; ekranda Xilinx'in TRM'si ve metodoloji kılavuzu var, kod
yok. Doğrulama bu bölümde üretici belgeleri ve kart kılavuzu üzerinden
yapıldı.

## 84.1 Geliştirme ile ürün arasındaki fark

Hocanın mühendislik kuralı olarak koyduğu ayrım:

| | Geliştirme evresi | Ürün evresi |
|---|---|---|
| Yükleme yolu | JTAG | Kalıcı bellek (QSPI, SD, NAND, NOR) |
| Bilgisayar gerekli mi | Evet | Hayır |
| Güç kesilince | Her şey uçar | Kalır |
| Hız | Anında, tekrar tekrar | İmaj hazırlamak gerek |

İlk on dersin tamamı sol sütunda geçti. Sahaya inen bir cihaz sağ
sütunda olmak zorunda: gücü kesilip geri geldiğinde kimse gelip JTAG
takmıyor.

Hocanın benzetmesi de yerinde: bir bilgisayarın açılışta sabit diskten
işletim sistemini alıp RAM'a yazmasıyla, Zynq'in Flash'tan bitstream ve C
kodunu çekip PL'yi yapılandırması aynı mantık. Fark, Zynq'in yüklediği
şeyin yalnızca yazılım değil, **donanımın kendisi** de olması.

> Hoca bu dersin başında iş değişikliğini de paylaşıyor: savunma sanayii
> firmasından ayrılıp Ankara Hacettepe Teknokent'te, ASIC/FPGA tasarımı
> yapan Yongatek'e geçmiş. Videoda kendi aktardığı bir bilgi; dersin
> teknik içeriğiyle ilgisi yok, ama serinin zaman çizgisinde bir kayıt.

## 84.2 Üç aşama

TRM'nin boot modeli üç aşamalı:

| Aşama | Ne çalışır | Nerede | Kim yazdı |
|---|---|---|---|
| **Stage 0** | BootROM | Çip içi ROM | Xilinx (fabrikada) |
| **Stage 1** | FSBL | OCM | Xilinx şablonu + sizin eklemeleriniz |
| **Stage 2** | Uygulama ya da SSBL | OCM / DDR | Siz |

Bu üç satır, kitabın ilk on bölümünde parça parça görülen her şeyi tek
bir zincire diziyor.

## 84.3 Stage 0 — BootROM

Reset kalktığında **CPU0** çip içindeki, fabrikada yazılmış ve
değiştirilemez ROM kodunu koşar. Yaptığı iş sınırlı ama kritik:

1. **Boot mod pinlerini okur** ve birincil boot aygıtını belirler
   (JTAG, NOR, NAND, Quad-SPI, SD).
2. Seçilen aygıtta boot başlığını (boot header) arar.
3. **FSBL'yi o aygıttan OCM'ye kopyalar.**
4. Denetimi FSBL'ye devreder.

BootROM'un bilmediği şey çok: DDR'yi başlatmaz, PL'ye dokunmaz, çevre
birimlerini kurmaz. Yalnızca bir sonraki halkayı belleğe alıp kenara
çekilir.

Neden OCM? Çünkü o anda çalışan **başka bellek yok**. DDR denetleyicisi
henüz yapılandırılmamıştır; onu yapılandıracak olan FSBL'dir ve FSBL'nin
çalışması için önce bir yere yüklenmesi gerekir. Bölüm 76.2'de sayılan
256 KB'lık çip içi bellek tam olarak bu yumurta–tavuk sorununu çözmek
için var.

Bunun somut bir sınırı da var: **FSBL azami 192 KB olabilir.** OCM 256
KB olmasına rağmen üst sınır bu; kalan alan yığın ve BootROM'un kendi
kullanımı için ayrılmış. Boot tamamlandıktan sonra 256 KB'ın tamamı
uygulamaya açılır.

Küçük ama hoş bir ayrıntı: OCM'nin adres ve veri hatları çipin
pinlerine çıkmaz. Yani dışarıdan fiziksel olarak dinlenemez — güvenli
boot senaryolarında OCM bu yüzden tercih edilir.

## 84.4 Stage 1 — FSBL

FSBL (First Stage Boot Loader) OCM'de çalışır ve asıl kurulum işini
yapar:

- **PS'yi başlatır:** PLL'leri kurar, MIO pinlerini yapılandırır, DDR
  bellek denetleyicisini ayağa kaldırır.
- **PL'yi yapılandırır** — imajda bir bitstream varsa.
- **Uygulamayı yükler ve çalıştırır.**

İlk madde, Bölüm 78.2 ve 78.3'te Tcl dosyasında gördüğümüz 385 satırlık PS
yapılandırmasının nereye gittiğini açıklıyor. O ayarlar `.xsa` içine
paketlenir, Vitis FSBL'yi üretirken onları koda gömer, FSBL de açılışta
donanıma yazar. Yani Vivado'da tıklanan her PS ayarı, sonunda FSBL'nin
koştuğu bir yazmaç yazma işlemine dönüşüyor.

İkinci madde ise Bölüm 76.7'deki cümlenin gerekçesi: **PL'yi yapılandıran
şey yazılımdır.** Zynq bir FPGA gibi değil, bir işlemci gibi boot eder.
Bitstream, boot imajının içinde bir bölüm (partition) olarak taşınır.

## 84.5 Stage 2 — uygulama ya da ikinci yükleyici

FSBL bitince iki yol var:

- **Doğrudan uygulama.** Bare-metal C kodu çalışmaya başlar. Bu serinin
  izlediği yol.
- **İkinci aşama yükleyici (SSBL).** Tipik olarak U-Boot; o da Linux
  çekirdeğini yükler.

Kitabın ilgilendiği yol birincisi. Bölüm 79.1'de seçilen `standalone`
işletim sistemi ve `ps7_cortexa9_0` işlemcisi tam da bu aşamada koşacak
programı tanımlıyordu.

## 84.6 Boot mod pinleri ve ZedBoard'un jumper'ları

BootROM'un ilk işi mod pinlerini okumaktı. Zynq'te bu pinler **MIO[8:2]**
aralığında; reset anında örneklenir ve sonrasında normal MIO işlevlerine
döner.

ZedBoard'da bunların beşi jumper'a bağlı. Kartın kullanım kılavuzundan:

| Jumper | Sinyal | İşlevi | Varsayılan |
|---|---|---|---|
| JP7 | `Boot_Mode[3]` / MIO2 | **JTAG zinciri modu** | GND — PS ve PL zincirleri kaskad |
| JP8 | `Boot_Mode[0]` / MIO3 | Boot aygıtı seçimi | — |
| JP9 | `Boot_Mode[1]` / MIO4 | Boot aygıtı seçimi | — |
| JP10 | `Boot_Mode[2]` / MIO5 | Boot aygıtı seçimi | — |
| JP11 | `Boot_Mode[4]` / MIO6 | **PLL seçimi** | GND — PS PLL'leri kullanılır |

Burada kolay karışan bir nokta var: **beş jumper'ın hepsi boot aygıtı
seçmiyor.** Yalnızca ortadaki üçü (JP8–JP10, yani MIO[5:3]) aygıt seçer.
JP7 JTAG zincirinin kaskad mı bağımsız mı olacağını, JP11 ise PS
PLL'lerinin kullanılıp kullanılmayacağını belirler.

JP11'in varsayılanı (GND, "PLL Used") Bölüm 78.3'teki saat zincirini
mümkün kılan ayar: 33,333 MHz kristal → PS PLL'leri → 1000 MHz IO PLL →
100 MHz FCLK. Jumper VCC'ye alınırsa PLL'ler baypas edilir ve o zincir
çöker.

Kartın fabrika ayarı **SD karttan boot** (`110`). SD boot için belgelenen
jumper konumları:

```
JP11: GND   JP10: 3V3   JP9: 3V3   JP8: GND   JP7: GND
       0           1          1          0          0
```

Yani MIO[5:3] = `110` → SD kart.

QSPI'dan boot etmek için bu üçlünün farklı bir değere alınması gerekiyor;
Ders 11'in konusu tam olarak bu ve doğru kombinasyon bir sonraki bölümde
doğrulanacak.

## 84.7 JTAG neden ayrı bir dünya

Boot aygıtı olarak JTAG seçildiğinde BootROM hiçbir şey yüklemez —
bekler. Kod dışarıdan, JTAG kablosu üzerinden doğrudan belleğe yazılır ve
işlemci oradan başlatılır.

İlk on dersin tamamı böyle çalıştı ve bu, bazı şeyleri **gizledi**:

- FSBL hiç yazılmadı, çünkü Vitis'in "Run on Hardware" akışı PS'yi kendisi
  başlatıyor.
- Bitstream ayrı bir adımda, ayrı bir araçla yüklendi.
- Boot imajı diye bir dosya hiç üretilmedi.

Kalıcı boot'a geçildiğinde bu üç şey de görünür hale gelir ve tek bir
dosyada (`BOOT.BIN`) toplanır. Ders 11'de yapılacak iş budur.

---

## Bölüm 84 kaynak notu

- **84.1** — ○ Videoya özgü (kural ve benzetme). Tablo bana ait; sol
  sütun kitabın ilk on bölümünün fiilî durumu. İş değişikliği bilgisi
  hocanın videoda kendi aktardığı, teknik içerik dışı bir not.
- **84.2** — ○ Videoya özgü (TRM'den okunan aşama tablosu) + ◐ Belgeden
  doğrulandı.
- **84.3** — ◐ Belgeden doğrulandı. BootROM'un adımları DS190'ın "PS Boot
  and Device Configuration" bölümünden ve Xilinx'in güvenli boot
  uygulama notundan (XAPP1175). **FSBL için 192 KB üst sınırı** ve OCM'nin
  adres/veri hatlarının pinlere çıkmaması aynı uygulama notundan; videoda
  geçmiyor, kitaba eklendi.
- **84.4** — ◐ Belgeden doğrulandı. FSBL'nin görevleri (PLL, MIO, bellek
  denetleyicisi, PL yapılandırma, uygulama yükleme) üretici belgelerinden.
  PS ayarlarının `.xsa` → FSBL zinciri Bölüm 78.2–78.3'teki Tcl bulgusuyla
  birleştirilerek kuruldu; bu bağlantı benim çıkarımım.
- **84.5** — ○ Videoya özgü + ◐ Belgeden doğrulandı.
- **84.6** — **◐ Belgeden doğrulandı.** Jumper tablosu ZedBoard Hardware
  User's Guide'daki jumper listesinden birebir. SD boot kombinasyonu
  bağımsız bir kaynakla teyit edildi ve kılavuzun "110 – SD Card"
  varsayılanıyla tutarlı. **Videodaki "MIO 2–8" ifadesi TRM'nin genel
  aralığıdır; ZedBoard'da yalnızca MIO[6:2] jumper'lıdır ve bunlardan
  yalnızca MIO[5:3] boot aygıtı seçer** — bu ayrım videoda belirtilmemiş,
  kart kılavuzundan eklendi. QSPI kombinasyonu bu bölümde doğrulanmadı;
  Bölüm 85'e bırakıldı.
- **84.7** — Videoda kısmen var (JTAG'ın geliştirme aracı olduğu), üç
  maddelik "neyi gizledi" listesi bana ait.
