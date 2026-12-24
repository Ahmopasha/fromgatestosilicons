# Bölüm 84 — Zynq Nasıl Ayağa Kalkar

Önceki bölümlerde (74–83) donanım tasarlandı, yazılım yazıldı, ikisi
birleştirildi. Ama karta yükleme yapılan her uygulamada kod **JTAG
üzerinden** yüklendi — yani bir bilgisayar bağlıyken. Fiş çekilip
takıldığında kart boştur.

Bu bölüm o boşluğu kapatıyor: Zynq'e güç verildiğinde kendi kendine
nasıl ayağa kalktığı.

Teorik bir ders; ekranda Xilinx'in teknik başvuru kılavuzu (TRM, UG585)
var, kod yok.

## 84.1 Geliştirme ile ürün arasındaki fark

Hocanın mühendislik kuralı olarak koyduğu ayrım:

| | Geliştirme evresi | Ürün evresi |
|---|---|---|
| Yükleme yolu | JTAG | Kalıcı bellek (Quad-SPI/QSPI, SD, NAND, NOR) |
| Bilgisayar gerekli mi | Evet | Hayır |
| Güç kesilince | Yüklenen her şey silinir | İmaj kalıcı bellekte kalır; açılışta yeniden yüklenir |
| Değişikliği deneme | Boot imajı gerekmez; doğrudan yeniden yüklenir | Önce boot imajı hazırlanıp kalıcı belleğe yazılır |

Bölüm 74–83'teki uygulamaların tamamı sol sütunda geçti. Sahaya inen bir
cihaz sağ sütunda olmak zorunda: gücü kesilip geri geldiğinde kimse gelip
JTAG takmıyor.

Hocanın benzetmesi de yerinde: bir bilgisayarın açılışta sabit diskten
işletim sistemini alıp RAM'a yazmasıyla, Zynq'in Flash'tan bitstream'i ve
derlenmiş programı çekip PL'yi yapılandırması ve programı çalıştırması
aynı mantık. Fark, Zynq'in yüklediği şeyin yalnızca yazılım değil,
**PL'de kurulacak donanımın yapılandırması** (bitstream) da olması.

## 84.2 Üç aşama

TRM'nin boot modeli üç aşamalı:

| Aşama | Ne çalışır | Nerede | Kim yazdı |
|---|---|---|---|
| **Stage 0** | BootROM | Çip içi ROM | Xilinx (fabrikada) |
| **Stage 1** | FSBL (First Stage Boot Loader) | OCM | Xilinx şablonu + geliştiricinin eklemeleri |
| **Stage 2** | Uygulama ya da SSBL (Second Stage Boot Loader) | OCM / DDR | Uygulama: geliştirici; SSBL: çoğunlukla hazır yazılım (ör. U-Boot) |

Bu üç satır, Bölüm 74–83'te ayrı ayrı görülen PS yapılandırması,
bitstream ve uygulama adımlarını tek bir zincire diziyor.

## 84.3 Stage 0 — BootROM

Reset kalktığında **CPU0** çip içindeki, fabrikada yazılmış ve
değiştirilemez ROM kodunu çalıştırır. Yaptığı iş sınırlı ama kritik:

1. **Boot mod pinlerini okur** ve birincil boot aygıtını belirler
   (JTAG, NOR, NAND, Quad-SPI, SD).
2. Seçilen aygıtta boot başlığını (boot header) bulur ve doğrular;
   FSBL'nin imajdaki yeri ve boyutu bu başlıkta yazılıdır.
3. **FSBL'yi o aygıttan OCM'ye kopyalar.**
4. Denetimi FSBL'ye devreder.

2–4. adımlar flash ve SD aygıtları içindir; JTAG kipinde BootROM bir şey
yüklemez (84.7). Güvensiz (non-secure; boot imajının şifrelenmediği)
boot'ta NOR ve Quad-SPI için kod, OCM'ye kopyalanmadan flash'tan yerinde
de çalıştırılabilir (XIP).

BootROM'un yaptığı iş dardır: DDR'yi başlatmaz, güvensiz
akışta PL'yi yapılandırmaz; çevre birimlerinden yalnızca seçilen boot
aygıtını okumak için gerekenleri (ilgili denetleyici ve MIO pinleri)
kurar. Bir sonraki halkayı belleğe alıp kenara çekilir.

Neden OCM? Çünkü o anda çalışan **başka bellek yok**. DDR denetleyicisi
henüz yapılandırılmamıştır; onu yapılandıracak olan FSBL'dir ve FSBL'nin
çalışması için önce bir yere yüklenmesi gerekir. Bölüm 76.2'de sayılan
256 KB'lık çip içi bellek, boot sırasında bu yumurta–tavuk sorununu
çözer.

Bunun somut bir sınırı da var: **OCM'ye kopyalanan FSBL azami 192 KB
olabilir.** OCM 256 KB olmasına rağmen üst sınır bu. Boot sırasında OCM'nin 192 KB'ı alçak
adreste (`0x0000_0000`), 64 KB'ı yüksek adreste (`0xFFFF_0000`)
eşlenidir; yüksek bölümü BootROM kullanır, FSBL'ye alçaktaki 192 KB
kalır. Aynı bölünme Bölüm 86.2'deki linker script'te de görülür. Boot
tamamlandıktan sonra uygulama iki bölgeyi de kullanabilir; ancak
varsayılan eşlemede bunlar bitişik değildir.

Küçük ama hoş bir ayrıntı: OCM'nin adres ve veri hatları çipin
pinlerine çıkmaz. Bu nedenle içeriği, dış DDR'deki gibi kart üzerindeki
hatlardan izlenemez; bu özellik güvenli boot senaryolarında bir
üstünlüktür.

## 84.4 Stage 1 — FSBL

FSBL olağan akışta OCM'de çalışır ve asıl kurulum işini yapar:

- **PS'yi başlatır:** PLL'leri kurar, MIO pinlerini yapılandırır, DDR
  bellek denetleyicisini ayağa kaldırır.
- **PL'yi yapılandırır** — imajda bir bitstream varsa.
- **Uygulamayı yükler ve çalıştırır.**

İlk madde, Bölüm 78.2 ve 78.3'te Tcl dosyasında görülen yaklaşık 385
satırlık PS yapılandırmasının nereye gittiğini açıklıyor. Bu ayarlar
`.xsa` içindeki `ps7_init.c` dosyasına dönüşür (Bölüm 85.3); FSBL bu
dosyayla birlikte derlenir ve açılışta ilgili yazmaçları yazar. Yani
Vivado'da seçilen PLL, saat, MIO ve DDR ayarları, sonunda FSBL'nin
yaptığı yazmaç yazma işlemlerine dönüşüyor.

İkinci madde ise Bölüm 76.7'deki cümlenin gerekçesi: **bağımsız boot'ta
PL'yi yapılandıran şey yazılımdır.** Bu durumda Zynq bir FPGA gibi değil,
bir işlemci gibi boot eder. JTAG üzerinden ise PL, PS yazılımı olmadan da
yapılandırılabilir (Bölüm 76.7). Bitstream, boot imajının içinde bir
bölüm (partition) olarak taşınır.

## 84.5 Stage 2 — uygulama ya da ikinci yükleyici

FSBL bitince iki yol var:

- **Doğrudan uygulama.** Bare-metal C kodu çalışmaya başlar. Bu serinin
  izlediği yol.
- **İkinci aşama yükleyici (SSBL).** Tipik olarak U-Boot; o da Linux
  çekirdeğini yükler.

Kitabın ilgilendiği yol birincisi. Bölüm 79.1'de seçilen `standalone`
ortamı ve `ps7_cortexa9_0` işlemcisi, bu aşamada çalışacak uygulamanın
hangi yazılım ortamında ve hangi çekirdekte çalışacağını belirliyordu.

## 84.6 Boot mod pinleri ve ZedBoard'un jumper'ları

BootROM'un ilk işi mod pinlerini okumaktı. Zynq'te bu pinler **MIO[8:2]**
aralığında; güç açılışı reset'inde (power-on reset, POR) örneklenir ve
sonrasında normal MIO işlevlerine döner.

ZedBoard'da bunların beşi jumper'a bağlı. Kalan ikisi, MIO[8:7]
(`Vmode[1:0]`), PS'nin iki MIO bankasının G/Ç gerilimini belirler ve
ZedBoard'da sabittir. Kartın kullanım kılavuzundan:

| Jumper | Sinyal | İşlevi | Varsayılan |
|---|---|---|---|
| JP7 | `Boot_Mode[3]` / MIO2 | **JTAG zinciri modu** | GND — PS ve PL zincirleri kaskad |
| JP8 | `Boot_Mode[1]` / MIO3 | Boot aygıtı seçimi | GND |
| JP9 | `Boot_Mode[2]` / MIO4 | Boot aygıtı seçimi | 3V3 |
| JP10 | `Boot_Mode[0]` / MIO5 | Boot aygıtı seçimi | 3V3 |
| JP11 | `Boot_Mode[4]` / MIO6 | **PLL seçimi** | GND — PS PLL'leri kullanılır |

`Boot_Mode` bit numaraları MIO sırasını izlemez; buradaki eşleme kart
kılavuzunun boot mod tablosundaki (Tablo 18) gibidir. Kılavuzun jumper
tablosu aynı bitleri MIO sırasıyla numaralar.

Burada kolay karışan bir nokta var: **beş jumper'ın hepsi boot aygıtı
seçmiyor.** Yalnızca ortadaki üçü (JP8–JP10, yani MIO[5:3]) aygıt seçer.
JP7 JTAG zincirinin kaskad mı bağımsız mı olacağını, JP11 ise PS
PLL'lerinin kullanılıp kullanılmayacağını belirler. Kaskad modda PS ve PL
aynı JTAG zincirinde yer alır ve tek bağlantıdan erişilir; bağımsız modda
ikisi ayrı zincirlerdir.

JP11'in varsayılanı (GND, "PLL Used") Bölüm 78.3'teki saat zincirini
mümkün kılan ayar: 33,333 MHz osilatör → IO PLL (PS PLL'lerinden biri,
1.000 MHz) → 100 MHz FCLK. Jumper 3V3'e alınırsa PLL'ler baypas edilir;
saatler doğrudan 33,333 MHz girişinden türer ve bu frekanslar elde
edilmez.

Kartın fabrika ayarı **SD karttan boot** (`110`). SD boot için belgelenen
jumper konumları:

```
JP11: GND   JP10: 3V3   JP9: 3V3   JP8: GND   JP7: GND
       0           1          1          0          0
```

Yani MIO[5:3] = `110` → SD kart.

Kılavuzun verdiği üç kombinasyon:

| Boot aygıtı | MIO5 (JP10) | MIO4 (JP9) | MIO3 (JP8) |
|---|---|---|---|
| JTAG | 0 | 0 | 0 |
| Quad-SPI | 1 | 0 | 0 |
| SD kart | 1 | 1 | 0 |

QSPI'dan boot Bölüm 85'te uygulanır.

## 84.7 JTAG neden ayrı bir dünya

Boot aygıtı olarak JTAG seçildiğinde BootROM hiçbir şey yüklemez —
bekler. Kod dışarıdan, JTAG kablosu üzerinden doğrudan belleğe yazılır ve
işlemci oradan başlatılır.

Bölüm 74–83'teki uygulamalarda da kod JTAG kablosu üzerinden yüklendi ve
bu, bazı şeyleri **gizledi**:

- FSBL'yi ayrıca hazırlamak gerekmedi; Vitis'in "Run on Hardware" akışı
  PS'yi `ps7_init` betiğiyle ya da FSBL ile kendisi başlatır.
- Bitstream, bir boot imajının parçası olarak değil, JTAG üzerinden
  doğrudan yüklendi; bağımsız boot'ta bu işi FSBL'nin yaptığı görünmedi.
- Boot imajı hazırlamak ve onu kalıcı belleğe yazmak gerekmedi.

Kalıcı boot'a geçildiğinde bu adımlar görünür hale gelir: FSBL, (varsa)
bitstream ve uygulama tek bir boot imajında (`BOOT.BIN`) toplanır. Bölüm
85'te yapılacak iş budur.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 10. dersine dayanır. ◐
Belgeden doğrulandı: boot aşamaları, BootROM ve FSBL'nin görevleri, 192 KB
sınırı ve OCM eşlemesi (UG585); boot mod pinleri, jumper konumları ve boot
aygıtı kombinasyonları (ZedBoard Hardware User's Guide). ○ Videoya özgü:
geliştirme–ürün evresi ayrımı ve bilgisayar açılışı benzetmesi.*
