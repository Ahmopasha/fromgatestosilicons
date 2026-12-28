# Bölüm 86 — Linker Script ve Bellek Haritası

Bu derste yeni kod yazılmıyor; Xilinx'in hazır test şablonları
çalıştırılıp **kodun bellekte nereye yerleştiği** inceleniyor. Konu kuru
görünüyor ama Bölüm 88 ve 89'daki başarım karşılaştırmalarının dayandığı
bellek yerleşimi burada tanıtılıyor.

Bellek haritası, deponun `ders14` ve `ders15` klasörlerindeki linker
script'ler üzerinden inceleniyor (Bölüm 88 ve 89'un projeleri). Bu derste
çalıştırılan bellek testi şablonunun linker script'i depoda yoktur;
86.3'teki yerleşim videoya dayanır.

## 86.1 Linker script ne yapar?

Derleyici C kodunu makine koduna çevirir ama **nereye konacağını**
bilmez. Derlenmiş parçaları birleştirip adreslere yerleştiren araç
linker'dır (bağlayıcı); linker script ona verilen yerleşim tarifidir:
hangi bellek bölgeleri var, hangi kod parçası hangisine gidecek. Derleyici
çıktıyı bölümlere (section) ayırır: `.text` makine kodunu, `.data` ilk
değeri sıfırdan farklı olan global ve `static` değişkenleri, `.bss`
sıfırla başlayan global ve `static` değişkenleri taşır. `.heap` ve
`.stack` ise derleyici çıktısı değildir; çalışma sırasında kullanılmak
üzere linker script'te yer ayrılan alanlardır. Linker script her bölümü
bir bellek bölgesine eşler.

Bare-metal bir sistemde bu soru hayatidir, çünkü ortada bu işi üstlenecek
bir işletim sistemi yok. Masaüstünde öntanımlı linker script ve işletim
sisteminin yükleyicisi bu işi üstlendiği için bellek yerleşimi çoğu zaman
düşünülmez. Bare-metal'de araç öntanımlı bir linker script üretir, ama
yerleşimin donanıma ve amaca uygunluğu tasarımcının sorumluluğundadır.

## 86.2 Zynq'in bellek bölgeleri

Depodaki `ders14/lscript.ld` dosyasının `MEMORY` bloğu, kitabın önceki
bölümlerinde parça parça verilen bellek bölgelerini tek listede topluyor
(çevre birimi yazmaçları bu listede yer almaz):

```
MEMORY
{
   axi_bram_ctrl_0_Mem0 : ORIGIN = 0x40000000, LENGTH = 0x8000
   ps7_ddr_0            : ORIGIN = 0x00100000, LENGTH = 0x1FF00000
   ps7_qspi_linear_0    : ORIGIN = 0xFC000000, LENGTH = 0x1000000
   ps7_ram_0            : ORIGIN = 0x00000000, LENGTH = 0x30000
   ps7_ram_1            : ORIGIN = 0xFFFF0000, LENGTH = 0xFE00
}
```

`ders15/lscript.ld`'nin `MEMORY` bloğunda yalnızca BRAM bölgesinin adı
farklıdır (`axi_bram_ctrl_1_Mem0`); aynı dosyadaki `.mba_bram_section` ise
hâlâ `axi_bram_ctrl_0_Mem0` adını kullanır.

Açılımı:

| Bölge | Aralık | Boyut | Ne |
|---|---|---|---|
| `ps7_ram_0` | `0x0000_0000`–`0x0002_FFFF` | **192 KB** | OCM, alçak adres |
| `ps7_ddr_0` | `0x0010_0000`–`0x1FFF_FFFF` | **511 MB** | DDR3 |
| `axi_bram_ctrl_0_Mem0` | `0x4000_0000`–`0x4000_7FFF` | 32 KB | PL'deki BRAM |
| `ps7_qspi_linear_0` | `0xFC00_0000`–`0xFCFF_FFFF` | **16 MB** | QSPI doğrusal |
| `ps7_ram_1` | `0xFFFF_0000`–`0xFFFF_FDFF` | 63,5 KB | OCM, yüksek adres |

Bu beş satır, önceki bölümlerde (76.3, 84.3, 85.4) verilen adres ve
boyutlarla uyumlu. Linker script de aynı donanım tanımından (Vivado)
üretildiği için bu, bağımsız bir doğrulama değil, bir tutarlılık
denetimidir.

**DDR bölgesi 512 MB sınırında bitiyor.** Bölge `0x0010_0000`'dan başlayıp
`0x1FFF_FFFF`'te bitiyor; bir sonraki adres `0x2000_0000`, yani 512 MB
sınırı. Bölüm 76.3'te belirtildiği gibi 1 GB, DDR için ayrılan azami adres
alanıdır; ZedBoard'daki bellek ise 512 MB'tır. Linker script de bu 512 MB
sınırıyla uyumlu.

Dikkat çeken ayrıntı: DDR sıfırdan değil, **1 MB içeriden** başlıyor.
İlk 1 MB linker'a DDR olarak verilmiyor. Zynq'te bu adres aralığı OCM ile
paylaşılır: açılışta OCM `0x0000_0000`'a eşlenidir, kesme vektörleri de
alçak adrestedir. Xilinx'in linker üreteci bu yüzden DDR bölgesini 1 MB'tan
başlatır.

**OCM ikiye bölünmüş, toplamı 256 KB.** `ps7_ram_0` 192 KB, `ps7_ram_1`
63,5 KB; toplam 255,5 KB — fiziksel 256 KB'ın 512 bayt eksiği. UG585'e
göre CPU1, boot sonrasında `0xFFFF_FE00`–`0xFFFF_FFF0` arasındaki kodu
çalıştırarak WFE (Wait For Event, olay bekleme) durumunda bekler; linker
bölgesinin bu aralığın hemen öncesinde, `0xFFFF_FDFF`'te bitmesi bununla
uyumludur. İlk bölgenin **192 KB** olması tesadüf değil:
boot sırasında OCM'nin 192 KB'ı alçak, 64 KB'ı yüksek adrestedir (Bölüm
84.3); FSBL'nin üst sınırı da bu bölünmeden gelir. Boot sırasında FSBL bu
alanda çalışır; sonrasında bir uygulamanın buraya yerleşip
yerleşmeyeceğini uygulamanın linker script'i belirler (86.3'teki bellek
testinde OCM, 86.4'teki projede DDR).

`ps7_ram_1`'in adresi `0xFFFF_0000` — Bölüm 76.3'te DS190'dan aktarılan
"yüksek adrese eşlenmiş OCM" penceresi. `ders14`'ün C kodundaki
`Xil_SetTlbAttributes(0xFFFF0000, 0x14de2)` çağrısı, `0xFFF0_0000`'dan
başlayan 1 MB'lık adres aralığını normal, paylaşımlı ve önbelleklenmeyen
bellek olarak ayarlar (Bölüm 76.3); `ps7_ram_1` de bu aralığın içindedir.

**QSPI penceresi tam 16 MB = 2²⁴.** Bölüm 85.4'te kart kılavuzundan
"Zynq yalnızca 24 bit adresleme destekliyor" notu aktarılmıştı. Bu sınır
Zynq'in 32 bitlik genel adreslemesiyle değil, QSPI flash'a gönderilen
adresin genişliğiyle ilgilidir.
`LENGTH = 0x1000000` tam olarak 24 bitin kapsadığı alan. Flash 32 MB
olmasına rağmen doğrusal pencere yarısını görüyor; kalanına ancak
flash aygıtındaki adres bankı değiştirilerek erişiliyor.

**AXI BRAM `0x4000_0000`'da, 32 KB.** Linker script'teki adres, Bölüm
76.3'te Tcl betiğinden okunan adresle aynıdır.

## 86.3 Testin asıl fikri: kodu test edilen bellekten çıkarmak

Hocanın bu dersteki en önemli mimari vurgusu: DDR'yi test ederken test
kodu **DDR üzerinde çalışamaz.** Bellek bozuksa kod da çalışmaz ve
bozukluğu bildirecek kimse kalmaz.

Xilinx'in çözümü linker script'te: hocanın çalıştırdığı "Zynq DRAM tests"
şablonunun bölümleri DDR'ye değil **OCM'ye**, 192 KB'lık `ps7_ram_0`'a
yönlendiriliyor. Böylece 512 MB'lık dış bellek serbest kalıyor ve test,
kendi kodunu bozmadan DDR'ye yazabiliyor. Program seri terminaldeki bir
menüden yönetiliyor: sınanacak alan 1 MB'tan başlayıp kartın bütün
belleğine kadar seçilebiliyor. Hoca 1, 32 ve 64 MB'lık alanları sınıyor;
üçünde de hata sayısı sıfır çıkıyor. 512 MB'ı, uzun süreceği için
denemiyor.

Xilinx'in "Memory Tests" adlı ayrı bir şablonu daha vardır. O da OCM'den
çalışacak biçimde bağlanabilir, ama öntanımlı ayarıyla her bölgenin yalnızca
ilk 4 KB'lık kısmını sınar; oradaki `PASSED` sonucu 512 MB'ın tamamının
doğrulandığı anlamına gelmez. Bu şablon, kart olmadan da çalıştırılabildi: Xilinx'in açık kaynak
`embeddedsw` deposundaki (2021.1) kaynak kod ARM GCC ile derlenip OCM'ye
yerleştirildi ve ZedBoard'daki gibi 512 MB bellek tanımlanan QEMU'nun Zynq
modelinde çalıştırıldı. DDR ve yüksek OCM için altı sınamanın altısı da
`PASSED` verdi (Ek H.5). Bu, gerçek bir DDR yongasının sınandığı anlamına
gelmez; yalnızca programın anlatıldığı gibi davrandığını gösterir.

Bu, Bölüm 84.3'teki yumurta–tavuk sorununun bir başka görünümü. Orada
BootROM'un FSBL'yi OCM'ye koyması, DDR'nin henüz kurulmamış
olmasındandı. Burada test kodunun OCM'de olması, DDR'nin **kasıtlı olarak
sınanacak** olmasından. İki farklı gerekçe, aynı çözüm: DDR'nin hazır
olmadığı ya da sınandığı bu iki durumda kod 256 KB'lık çip içi belleğe
yerleştiriliyor.

Sektörel bağlam da var. Hocaya göre yeni tasarlanmış bir kart üretimden
geldiğinde ilk sorulardan biri RAM'ın düzgün çalışıp çalışmadığıdır; DDR
hatları yüksek hızlı bağlantılardır ve sınanmaları gerekir. Xilinx'in hazır
uygulaması bunun için iyi bir ilk yoklamadır. Hoca DDR denetleyicisinin
değerine de dikkat çekiyor: ayrı bir IP olarak satın alınsa on binlerce,
belki yüz binlerce dolar tutabilecek bu birim Zynq'in PS'inde hazır gelir;
PL tarafı için de Vivado'nun ücretsiz bellek arayüzü üreteci vardır.

## 86.4 Depodaki linker script'in kendi yerleşimi

Depodaki `ders14/lscript.ld`, bellek testininki değil — Bölüm 88'deki
(Ders 14) DMA tasarımına ait. Yerleşimi de **tam tersi**:

| Bölüm | Gittiği bölge |
|---|---|
| `.text`, `.data`, `.bss`, `.heap`, `.stack` | `ps7_ddr_0` (DDR) |
| `.mba_ocm_section` | `ps7_ram_1` (yüksek OCM) |
| `.mba_bram_section` | `axi_bram_ctrl_0_Mem0` (PL BRAM) |

Kod DDR'de çalışıyor. Ama asıl ilginç olan son iki satır: **hoca linker
script'e kendi özel bölümlerini eklemiş.** İsimlendirme yine `mba` ön
ekiyle — Bölüm 83.4'teki `-- MBA START/END` alışkanlığının C tarafındaki
karşılığı.

Linker script tarafı:

```
.mba_ocm_section : {
    KEEP(*(.mba_ocm_section))
} > ps7_ram_1

.mba_bram_section : {
    KEEP(*(.mba_bram_section))
} > axi_bram_ctrl_0_Mem0
```

C tarafı:

```c
unsigned char Dst_OCM [DMA_TRANSFER_SIZE] __attribute__((section(".mba_ocm_section")));
unsigned char Dst_BRAM[DMA_TRANSFER_SIZE] __attribute__((section(".mba_bram_section")));
```

`DMA_TRANSFER_SIZE` 32.768 bayttır (32 KB). Kaynak tampon `Src` ile üçüncü
hedef tampon `Dst_DDR` özel bölüm belirtilmeden tanımlandığı için
öntanımlı bölümde, yani DDR'de kalır. 32 KB'lık tampon 63,5 KB'lık OCM
bölgesine sığar, 32 KB'lık BRAM'i ise tam doldurur.

**Bu, Bölüm 88 ve 89'daki ölçüm düzeneğinin bellek yerleşimi ayağı.** O
bölümlerde DDR, OCM ve BRAM arasındaki veri aktarım başarımı
karşılaştırılacak. Karşılaştırmayı mümkün kılan şey, aynı boyuttaki üç
hedef alanı üç ayrı fiziksel belleğe yerleştirebilmek. Bölüm 88'de bunu
linker script'teki özel bölümler sağlar. Bölüm 89'un kodunda da aynı
tamponlar tanımlıdır, ama OCM ve BRAM aktarımları bu tamponlara değil
sabit adreslere yapılır.

İki klasörün linker script'i arasında bir fark daha var. `ders15/lscript.ld`
`.mba_bram_section`'ı yine `axi_bram_ctrl_0_Mem0` bölgesine yolluyor, ama
`MEMORY` bloğunda bu adda bir bölge yok. Derlemede GNU linker'ı hata
vermiyor, yalnızca `memory region ... not declared` uyarısıyla `Dst_BRAM`'i
`0x0000_0000` adresine koyuyor (`ders14`'te tampon beklendiği gibi
`0x4000_0000`'dadır). `ders15` kodu bu tamponu kullanmadığı için sonuç
görünmez kalıyor; yine de linker uyarıları okunmadan geçilmemelidir.

`KEEP(...)` yönergesi de önemli: linker'da kullanılmayan bölümleri atma
seçeneği (`--gc-sections`) açıksa başvurulmayan bölümler atılır. `KEEP`
bunu engelliyor; tamponun bellekteki yeri korunuyor.

## 86.5 `stdin` / `stdout`: `printf` nereye gidiyor?

Masaüstünde `printf` ekrana yazar, `scanf` klavyeden okur. Bare-metal bir
sistemde ise bu çağrıları kendiliğinden bir ekrana ya da klavyeye bağlayan
bir işletim sistemi yoktur; girdi ve çıktının hangi donanım birimine
gideceği ayrıca belirtilmelidir. Vitis (ve hocanın bu derste kullandığı SDK
2019.1) bunu BSP ayarlarında çözüyor:
işletim sistemi seçenekleri arasında listelenen, gerçekte bare-metal
çalışma için ince bir destek katmanı olan `standalone`'un ayarlarında
`stdin` ve `stdout` bir donanım birimine yönlendiriliyor. Bu seride
seçilen değer **`ps7_uart_1`**.

Zincir kitabın önceki bulgularıyla tamamlanıyor:

```
printf / xil_printf                          (Bölüm 79.5)
   ↓ BSP: stdout = ps7_uart_1
UART1 denetleyicisi
   ↓ PCW_UART1_UART1_IO {MIO 48 .. 49}       (Bölüm 78.2, Tcl'den)
MIO 48–49 pinleri
   ↓ ZedBoard USB-UART köprüsü               (Bölüm 75.4)
bilgisayardaki seri terminal, 115200 baud
```

Bölüm 83.5'teki kısıtın öbür yüzü burada görülüyor. ZedBoard'un USB-UART
köprüsü MIO 48–49'a bağlıdır; bu pinleri PS'teki UART1 sürebilir, PL
süremez. `printf` bu yüzden sorunsuz çalışıyor; Bölüm 83'teki PL UART
denemesi de aynı nedenle bu köprüye ulaşamamıştı. PL'de gerçeklenen bir
UART ancak başka bir PL pini (ör. Pmod) ve ayrı bir USB-UART çevirici
üzerinden kullanılabilir.

`ps7_uart_0` değil de `ps7_uart_1` seçilmesi de tercih değil, kart
tasarımının sonucu: köprü MIO 48–49'a bağlı ve bu pinlere eşlenen PS
UART'ı UART1'dir (Bölüm 78.2).

## 86.6 Hazır testler

- **Zynq DRAM tests**: videoda çalıştırılan bellek testi. DDR'ye desenler
  yazıp geri okuyor ve hata sayısını basıyor; ayrıca okuma ve yazma göz
  (eye) ölçümü yapıyor. Hoca göz ölçümlerini de çalıştırıyor, ama çıkan
  sayıların iyi mi kötü mü olduğunun ayrıca araştırılması gerektiğini
  söylüyor. Program açılışta çip içi sıcaklığı da yazıyor (videoda 39 °C).
- **Peripheral Tests**: zamanlayıcı, kesme denetleyicisi, DMA ve Ethernet
  gibi PS birimlerini otomatik sınıyor. Hoca bunu öntanımlı linker
  script'le, yani DDR'den çalıştırıyor ve sınamaların hepsi geçiyor.
- **Memory Tests**: videoda kullanılmıyor. Donanım tanımındaki bellek
  bölgelerine desenler yazıp geri okuyor; 32, 16 ve 8 bitlik erişimleri
  ayrı ayrı sınıyor ve başarılı olan her sınama için terminale `PASSED`
  basıyor.

Memory Tests'in üç farklı genişlikte sınaması gelişigüzel değil: Bölüm 80.3'te
görülen `WSTRB` mekanizmasının bellek tarafındaki karşılığı burada
sınanıyor. Veri hatlarındaki bir kopukluk ya da kısa devre 32 bitlik
testte de görünür; bayt seçme hatlarındaki bir arıza ise bütün baytların
birlikte yazıldığı 32 bitlik erişimde gizli kalabilir. 16 ve 8 bitlik
erişimler bu hatları da sınar.

Peripheral Tests'in DMA'yı sınaması da ileriye dönük bir işaret: Bölüm 76.2'de sayılan 8 kanallı PS DMA denetleyicisi Bölüm 88'in konusu;
Bölüm 89'da ise AXI CDMA kullanılıyor.

## 86.7 Sıradaki

`ders14` ve `ders15`'in linker script'lerindeki `.mba_ocm_section` ve
`.mba_bram_section` bölümleri ilerideki konuyu şimdiden gösteriyor: **DDR,
OCM ve BRAM arasında veri aktarım başarımı karşılaştırması**. Bu
karşılaştırma Bölüm 88 ve 89'da ele alınıyor. Hoca bu derste benzer bir
denemeden söz ediyor: aynı uygulamayı bir OCM'den, bir DDR'den çalıştırıp
süreleri karşılaştırmak.

Bölüm 76.5'teki notu burada tekrarlamak gerekiyor: o ölçümler
`Xil_DCacheDisable()` çağrısıyla, yani veri önbelleği kapalıyken
alınacak. Sonuçlar önbellek kapalı koşul için geçerlidir; önbellek
açıkken hem mutlak değerler hem de mekanizmalar arasındaki oranlar
değişebilir.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 12. dersine dayanır; kod:
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders14 ve ders15
klasörleri. ✔ Kodla doğrulandı: `MEMORY` bloğu, bölüm–bölge eşlemesi ve
tampon bildirimleri. ✔ Çalıştırılarak doğrulandı: tamponların linker
çıktısındaki adresleri (ARM GCC 13.2) ve Memory Tests şablonu (QEMU). ◐ Betikten ya da belgeden doğrulandı: UART1'in MIO
48–49 eşlemesi, CPU1 bekleme kodunun adres aralığı (UG585) ve bellek
testinin kapsamı (Xilinx embeddedsw kaynağı). ○ Videoya özgü: Zynq DRAM tests ve Peripheral Tests'in davranışı, bellek testinin OCM'den çalışması,
`ps7_uart_1` ayarı ve hocanın sektör değerlendirmesi.*
