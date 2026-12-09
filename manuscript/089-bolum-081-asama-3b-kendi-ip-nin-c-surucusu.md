# Bölüm 81 — Aşama 3b: Kendi IP'nin C Sürücüsü

Üçlemenin son karesi. Bölüm 80'de tasarlanan custom IP bu kez Vitis'ten
sürülüyor — ama Bölüm 79'dan farklı olarak, hazır bir sürücü yok.

## 81.1 Hazır fonksiyon yok

Hocanın bu dersteki temel vurgusu bir yokluk üzerine. Bölüm 79'da Xilinx'in
AXI GPIO IP'si kullanılırken `XGpio_DiscreteRead` gibi yüksek seviyeli
fonksiyonlar hazır geliyordu; çünkü o IP'yi Xilinx yazmıştı, sürücüsünü
de o yazmıştı.

Kendi IP'nizde böyle bir kütüphane yoktur. Donanımın bellek adresine
doğrudan, ham erişmek gerekir.

Fark somut olarak şu:

| | Hazır IP (Bölüm 79) | Custom IP (bu bölüm) |
|---|---|---|
| Sürücü | `xgpio.c`, Xilinx yazdı | Yok |
| Çağrı | `XGpio_DiscreteRead(&Gpio, 1)` | `Xil_In8(0x43C00000)` |
| Soyutlama | Kanal numarası | Ham adres |
| Yazmaç haritası bilgisi | Sürücünün içinde | Sizin kafanızda |

Son satır bir uyarı taşıyor: hangi ofsetin ne olduğunu artık kimse
hatırlatmıyor. Bölüm 80.8'deki uyuşmazlığın maliyeti tam olarak burada
ortaya çıkardı — yanlış ofsete yazarsanız derleyici de, veriyolu da
şikâyet etmez.

## 81.2 Kod

Videodaki `main.c`'nin çekirdeği iki satır:

```c
while (1) {
    unsigned char data_read = Xil_In8(0x43C00000);  /* anahtarlar  */
    Xil_Out8(0x43C00004, data_read);                /* LED'ler     */
}
```

Bölüm 80.9'daki adres tablosuyla birebir örtüşüyor: `0x43C0_0000`
`slv_reg0` (anahtarlar, salt okunur), `0x43C0_0004` `slv_reg1` (LED'ler).

Hocanın "aslında bu bir işaretçi işlemi" çerçevesi mecazi değil,
harfiyen doğru. Xilinx'in `xil_io.h` dosyasındaki tanım şu:

```c
static INLINE u8 Xil_In8(UINTPTR Addr)
{
    return *(volatile u8 *) Addr;
}
```

Yani `Xil_In8` bir işaretçi çözümlemesinden (dereference) ibaret.
Fonksiyon çağrısı bile değil — `INLINE`, derleyici yerine gömüyor.
Üretilen makine kodu tek bir ARM `LDRB` komutu; o buyruk da AXI
veriyolunda bir okuma işlemine dönüşüyor.

**`volatile` anahtar sözcüğü buradaki en kritik ayrıntı** ve videoda
geçmiyor. Onsuz derleyici, `while(1)` içinde aynı adresten defalarca
okunduğunu görür, "değer değişmiyor" diye düşünür ve okumayı döngü
dışına taşır. Sonuç: LED'ler ilk okunan değerde donar. `volatile`,
derleyiciye "bu adres senin arkandan değişebilir, her seferinde
gerçekten oku" der. Donanım yazmaçlarına erişen her C kodunun
vazgeçilmezidir.

**Bir tutarsızlık notu.** Bölüm 79.2'de hoca `xparameters.h` makrolarını
kullanmanın önemini vurgulamıştı — adresi C koduna elle yazmak kötü
alışkanlıktır. Bu derste ise kodda ham `0x43C00000` sayısı geçiyor. Özet
hem makronun varlığından hem de ham sayıdan söz ediyor; muhtemelen hoca
makroyu gösterip pratikte sayıyı yazmış. Öğretim amacıyla anlaşılır
(adresin nereye gittiği görünür oluyor), ama Bölüm 79.2'deki kendi
tavsiyesine aykırı. Gerçek projede doğrusu:

```c
#include "xparameters.h"
#define LEDSW_BASE  XPAR_MBA_LEDSW_0_S00_AXI_BASEADDR
Xil_In8(LEDSW_BASE + 0);
Xil_Out8(LEDSW_BASE + 4, data_read);
```

## 81.3 Neden `Xil_In8` / `Xil_Out8`? Bayt erişimi ve WSTRB

Kodda 32 bitlik `Xil_In32` yerine 8 bitlik `Xil_In8` kullanılıyor. Veri
zaten 8 bit (sekiz anahtar, sekiz LED) olduğu için doğal bir seçim. Ama
altında Bölüm 80.3'te sözü edilen bir mekanizma çalışıyor: **write
strobe**.

`Xil_Out8(0x43C00004, 0x5A)` yazıldığında AXI veriyolunda `WSTRB` maskesi
`0001` olur — yani "yalnızca en alttaki baytı yaz, diğer üçüne dokunma".
IP'nin bunu doğru uygulaması gerekir.

Bölüm 80.7'deki testbench'e bu durumu sınayan bir test ekledim. Depodaki
IP değiştirilmedi:

```
=== TEST 5: Xil_Out8 (bayt yazma, WSTRB=0001) ===
  Xil_Out32(BASE+0x04, 0xFFFFFFFF)   BRESP=00
  hazırlık: slv_reg1 = 0xFFFFFFFF, led_o = 0xFF
  Xil_Out32(BASE+0x04, 0xDEADBE5A)   WSTRB=0001
  led_o = 0x5A   beklenen 0x5A   [OK]
  Xil_In32 (BASE+0x04)  -> 0xFFFFFF5A
  üst baytlar korundu mu? [OK]
```

Sonuç net: veri yolunda `0xDEADBE5A` sunulmasına rağmen yalnızca alt bayt
(`0x5A`) yazmaca girdi, üst üç bayt `0xFFFFFF` olarak korundu. Bölüm 80.3'te alıntıladığım bayt bayt döngü fiilen çalışıyor.

Okuma tarafında böyle bir maske **yoktur** — AXI'de okuma strobe'u
diye bir şey yok. `Xil_In8` aslında tam genişlikte bir okuma yaptırır ve
istenen baytı işlemci tarafında ayıklar. Bu yüzden salt okunur bir
yazmacın kullanılmayan üst bitlerini sıfırlamak (Bölüm 80.6) önemliydi:
`Xil_In32` ile okuyan biri çöp görmesin diye.

## 81.4 Kaynak kullanımı: 146 flip-flop tam olarak nereden geliyor?

Hoca sentez raporunda IP'nin **49 LUT, 146 flip-flop** harcadığını
gösteriyor. Flip-flop sayısı RTL'den doğrudan hesaplanabilir. Depodaki
kaynakta saatli process'lerde sürülen her sinyali saydım:

| Sinyal | Bit |
|---|---|
| `slv_reg1`, `slv_reg2`, `slv_reg3` | 32 × 3 = 96 |
| `axi_rdata` | 32 |
| `axi_awaddr`, `axi_araddr` | 4 + 4 = 8 |
| `axi_bresp`, `axi_rresp` | 2 + 2 = 4 |
| `axi_awready`, `axi_wready`, `axi_arready` | 3 |
| `axi_bvalid`, `axi_rvalid` | 2 |
| `aw_en` | 1 |
| **Toplam** | **146** |

**Birebir eşleşiyor.** Videoda gösterilen sayı ile RTL'den yapılan sayım
aynı — 146.

Tablodaki en anlamlı satır ise **görünmeyen** olan: `slv_reg0` listede
yok. Çünkü Bölüm 80.6'da anlatıldığı gibi, o yazmacın saatli
atamalarının hepsi yorum satırına alınmış ve yerine sürekli bir atama
konmuştu:

```vhdl
slv_reg0(7 downto 0)  <= reg0;
slv_reg0(31 downto 8) <= (others => '0');
```

Sürekli atama flip-flop üretmez, tel üretir. `slv_reg0` yoruma
alınmasaydı 32 flip-flop daha eklenirdi ve rapor **178** gösterirdi.
Yani Bölüm 80.6'daki o küçük müdahale, kaynak raporunda ölçülebilir bir
iz bırakmış: yazmaçların **%22'si** o üç yorum satırı sayesinde
harcanmamış.

49 LUT rakamı bu ortamda doğrulanamadı — GHDL'in sentez kipi LUT
eşlemesi yapmaz (Ek H). Ama büyüklük mertebesi makul: dört 32 bitlik
yazmaç arasından seçim yapan okuma çoklayıcısı tek başına bit başına
bir LUT ister, artı adres çözme ve el sıkışma mantığı.

## 81.5 Özet kendi kendisiyle çelişiyor — ve bu kez depoyla uyuşuyor

Bölüm 80.8'de, Ders 6 özetinin `slv_reg0` ile `slv_reg1`'i ters
aktardığını tespit etmiş ve simülasyonla yanlışlamıştım.

Ders 7 özeti aynı konuda **tam tersini** söylüyor:

> "Yazmaç 0 (Base Address) doğrudan switch'lerden gelen değeri tutacak
> şekilde okumaya (Read-Only), Yazmaç 1 (Base Address + 4) ise ledlere
> veri yazacak şekilde ayarlanmıştı."

Bu ifade depodaki kodla ve Bölüm 80.7'deki simülasyon sonucuyla birebir
uyuşuyor. C kodundaki adresler de aynı şeyi söylüyor:
`Xil_In8(0x43C00000)` anahtarları okuyor, `Xil_Out8(0x43C00004, …)`
LED'lere yazıyor.

Yani iki özet birbiriyle çelişiyor ve **ikincisi doğru.** Bu, Bölüm 80.8'deki kararın bağımsız bir teyidi: orada depoyu esas alıp simülasyonla
doğrulamıştım, şimdi bir sonraki videonun kendi anlatımı da aynı yeri
gösteriyor.

Metodolojik sonuç şu: video özetleri tek başına yeterli kaynak değil.
Aynı aracın aynı konuda iki farklı video için ürettiği iki özet
birbiriyle çelişebiliyor. Çelişkiyi çözen şey koddu.

## 81.6 Debug: kesme noktası ile canlı doğrulama

Hoca kodu "Run" yerine "Debug as" ile yüklüyor, `data_read` satırına bir
kesme noktası (breakpoint) koyup anahtarları elle oynatarak değişkenin
doğru okunup okunmadığını izliyor.

Bu, gömülü tarafta Bölüm 79.5'teki `xil_printf` yönteminden bir adım
ileri: program durdurulup işlemcinin durumu (yazmaçlar, değişkenler,
bellek) incelenebiliyor. Zynq'te bu, Bölüm 76.7'de sözü edilen JTAG
zinciri ve ARM CoreSight altyapısı üzerinden çalışıyor — donanımsal
kesme noktaları ve tetikleyiciler DS190'ın saydığı PS yeteneklerinden.

Bir sınırı var: işlemci durdurulduğunda **PL durmaz**. Anahtar–LED
uygulamasında bu zararsız, çünkü PL tarafı yalnızca yazmaç tutuyor. Ama
sürekli veri akışı olan bir tasarımda (Ders 16'daki AXI-Stream FIFO gibi)
işlemciyi durdurmak veri kaybına yol açar. O tür tasarımlar için doğru
araç kesme noktası değil, PL tarafında koşan **ILA**'dır.

Hocanın canlı test öncesi "çalışmayabilir de" demesi de kayda değer bir
dürüstlük: donanım üzerinde ilk koşum, simülasyonda geçmiş bir tasarım
için bile risk taşır. Simülasyon zamanlamayı, gerçek pin gerilimlerini,
board'daki jumper konumunu kapsamaz.

## 81.7 Eksik kısıt tamamlandı

Bölüm 80.10'da not ettiğim eksik — Ders 6'da unutulan XDC dosyası — bu
ders öncesinde arka planda eklenmiş. Hoca bunu açıkça söylüyor.

Yani Bölüm 77.4'teki pin tablosu (`sw_i` → SW0–SW7, `led_o` → LD0–LD7)
burada devreye giriyor. Kısıt eklenmeden tasarım sentezlenebilir
ama kartta hiçbir şey çalışmaz — Bölüm 80.10'da öngörülen durum.

## 81.8 Üçleme tamamlandı

Ders 3'ten Ders 7'ye kadar aynı iş üç kez yapıldı. Toplu karşılaştırma:

| | Aşama 1 (Böl. 4) | Aşama 2 (Böl. 5–6) | Aşama 3 (Böl. 7–8) |
|---|---|---|---|
| Ders | 3 | 4–5 | 6–7 |
| İşlemci | Kapalı | Çalışıyor | Çalışıyor |
| PL'deki mantık | 8 FF, 17 I/O | AXI GPIO (Xilinx) | 146 FF, 49 LUT (kendi) |
| Yazılım | Yok | `XGpio_*` çağrıları | `Xil_In8`/`Xil_Out8` |
| Sürücüyü kim yazdı | — | Xilinx | Siz |
| AXI görünür mü | Hayır (AXI yok) | Hayır (sürücünün içinde) | **Evet** |
| VHDL satırı | ~20 | 0 | 516 (123 + 393) |
| C satırı | 0 | ~10 | ~5 |

Son üç satır üçlemenin asıl dersini taşıyor. Aşama 2'de hiç VHDL
yazılmadı ama AXI de hiç görülmedi. Aşama 3'te 516 satır VHDL'in **393'ü
Vivado'nun ürettiği protokol iskeleti**, hocanın yazdığı yalnızca üç
satır. Yani "kendi IP'ni yaz" demek sıfırdan protokol yazmak değil;
iskeleti anlayıp doğru yerine üç satır koymak, ve —Bölüm 80.6'daki gibi—
doğru yerlerden üç satır **çıkarmak**.

Üç aşama arasında bir "en iyi" yok. Seçim işin niteliğine bağlı:

- Veri hızlı ve mantık basitse → Aşama 1. İşlemci gereksiz.
- İhtiyacınıza uyan hazır IP varsa → Aşama 2. En hızlı yol.
- Özel donanım gerekiyorsa → Aşama 3. Bedeli iskeleti anlamak.

## 81.9 Sıradaki: AXI'nin kendisi

Hoca bu videoyla üç aşamalı tanıtım serisinin bittiğini ilan ediyor ve
sıradaki konunun **AXI veriyolu protokolünün** teorik incelemesi
olduğunu söylüyor.

Sıralamanın mantığı artık görünür: AXI, teorik bir giriş dersi olarak
değil, üç aşamada üç kez karşılaşılmış bir gerçeklik olarak geliyor.
Bölüm 80.3'te beş kanalı ve `valid`/`ready` el sıkışmasını zaten pratikte
görmüştük; Ders 8 bunu sistematikleştirecek.

---

## Bölüm 81 kaynak notu

- **81.1** — ○ Videoya özgü. Karşılaştırma tablosu bana ait; satırlar
  Bölüm 79 ve 7'nin doğrulanmış bulgularından.
- **81.2** — ○ Videoya özgü (kod) + **✔ Kodla doğrulandı.** `Xil_In8`'in
  tanımı Xilinx'in `xil_io.h` dosyasından alındı
  (`lib/bsp/standalone/src/common/xil_io.h`). `volatile` açıklaması ve
  `xparameters.h` tutarsızlığı notu bana ait; makro adı depodaki IP
  adına göre yazıldı (`MBA_LEDSW`), özetteki `LED_SWITCH` değil.
- **81.3** — **✔ Kodla doğrulandı.** WSTRB davranışı Bölüm 80.7'nin
  testbench'ine eklenen beşinci testle sınandı; depodaki IP
  değiştirilmedi. Okuma tarafında strobe olmadığı AXI protokolünün
  yapısından.
- **81.4** — ○ Videoya özgü (49 LUT / 146 FF raporu) + **✔ Kodla
  doğrulandı** (flip-flop sayımı `ders6/mba_ledsw_v1_0_S00_AXI.vhd`'deki
  saatli sinyallerden yapıldı ve 146'da birebir tuttu). 49 LUT
  doğrulanamadı; GHDL LUT eşlemesi yapmaz. `slv_reg0`'ın 32 FF
  tasarrufu benim çıkarımım.
- **81.5** — **Özetler arası çelişki tespiti.** Ders 6 ve Ders 7
  özetleri aynı konuda birbirinin tersini söylüyor; Ders 7 özeti depo
  ve simülasyonla uyuşuyor, Bölüm 80.8'deki kararı bağımsız olarak
  teyit ediyor.
- **81.6** — ○ Videoya özgü. JTAG/CoreSight altyapısı DS190'dan (◐);
  işlemci durunca PL'in durmaması ve ILA karşılaştırması benim
  eklediğim not.
- **81.7** — ○ Videoya özgü. Pin tablosu Bölüm 77.4'ten (Digilent master
  XDC).
- **81.8** — Karşılaştırma tablosu bana ait; VHDL satır sayıları depodan,
  FF/LUT sayıları videodan ve RTL sayımından.
- **81.9** — ○ Videoya özgü.

---
