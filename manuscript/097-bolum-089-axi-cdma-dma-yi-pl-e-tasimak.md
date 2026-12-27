# Bölüm 89 — AXI CDMA: DMA'yı PL'ye Taşımak

Aynı ölçüm, farklı donanım. Bölüm 88'de DMA PS'nin içindeki sert bloktu;
burada PL'ye yerleştirilen bir IP. İlk sonuç şaşırtıcı: **CDMA kaybediyor.**

Ve dersin asıl değeri bu kayıpta — çünkü sebebi teşhis ediliyor ve
teşhisin dayandığı 32 bit ayarı depodaki tasarım dosyasında
görülebiliyor.

## 89.1 Donanım: iki ayrı yol

Block design'daki IP'ler (`ders15/zynq_axi_cdma.tcl`'den sayıldı):

```
processing_system7   x1
axi_cdma             x1
axi_interconnect     x2
axi_bram_ctrl        x2
blk_mem_gen          x1
proc_sys_reset       x1
```

Bağlantı yapısı Bölüm 88'dekinden belirgin biçimde farklı:

| Bağlantı | Ne için |
|---|---|
| PS `M_AXI_GP0` → CDMA `S_AXI_LITE` | İşlemci CDMA'yı **programlar** |
| CDMA `M_AXI` → PS `S_AXI_HP0` | CDMA DDR'ye ve alçak adresli OCM'ye **erişir** |
| CDMA `M_AXI` → AXI BRAM denetleyicisi | CDMA BRAM'a **erişir** |
| PS `M_AXI_GP0` → ikinci BRAM denetleyicisi | İşlemci BRAM'ı **doğrulamak için okur** |

Bu bağlantılar iki AXI Interconnect üzerinden kurulur:
`ps7_0_axi_periph`, `M_AXI_GP0`'ı CDMA'nın `S_AXI_LITE` portuna ve
ikinci BRAM denetleyicisine (`axi_bram_ctrl_1`); `axi_mem_intercon` ise
CDMA'nın `M_AXI` portunu HP0'a ve ilk BRAM denetleyicisine
(`axi_bram_ctrl_0`) dağıtır.

Dikkat çeken iki şey:

**HP portu ilk kez kullanılıyor.** `CONFIG.PCW_USE_S_AXI_HP0 {1}` —
Bölüm 76.4'te bu portun 64 bitlik, doğrudan bellek alt sistemine bağlı,
merkezi ara bağlantıyı atlayan yüksek başarım kapısı olduğu
belgelenmişti. Bölüm 76.3'te de HP0 segmentinin `HP0_DDR_LOWOCM` adıyla 512 MB
olarak atandığı Tcl'den okunmuştu. Şimdi fiilen kullanılıyor.

**İki BRAM denetleyicisi var.** Blok bellek çift portlu; bir portu
CDMA'ya, diğeri işlemciye bağlı. Bu, Bölüm 83.2'deki "dual-port RAM
hilesi"nin aynısı — orada AXI bir porttan yazarken UART diğerinden
okuyordu, burada CDMA bir porttan yazıyor, aktarım bittikten sonra
işlemci diğer porttan okuyarak sonucu doğruluyor. Bu yüzden aynı 32
KB'lık bellek iki ayrı adreste görünür: CDMA'nın adres uzayında
`0xC000_0000`, işlemcininkinde `0x4000_0000`. Adres, belleğe kimin
baktığına bağlıdır.

Kontrol yolu ile veri yolunun ayrılması da Bölüm 82.7'deki kalıbın
tekrarı: **kontrol Lite'tan, veri Full'den.** CDMA'nın `S_AXI_LITE`
portu işlemcinin komut verdiği yer; `M_AXI` portu verinin aktığı yer.

## 89.2 Yazılım: üç parametre

Kod Bölüm 88'dekiyle aynı iskelette ama her aktarım tek bir çağrı:

```c
Status = XAxiCdma_SimpleTransfer(&Dma, (u32)Src, (u32)Dst_DDR,
                                 DMA_TRANSFER_SIZE, Example_CallBack,
                                 (void *)&Dma);
XTime_GetTime(&tStart);
if (Status == XST_SUCCESS) {
    while (!Done && !Error);
}
XTime_GetTime(&tEnd);
```

Aktarımı tanımlayan üç değer kaynak adres, hedef adres ve uzunluktur.
Son iki argüman, aktarım bitince kesme üzerinden çağrılan geri çağırma
fonksiyonu ile ona geçirilen işaretçidir; `Done` ve `Error` bayraklarını
bu fonksiyon günceller.

`.mba_ocm_section` ve `.mba_bram_section` bölümlerindeki `Dst_OCM` ve
`Dst_BRAM` dizileri kodda yine tanımlıdır, ama aktarımlarda kullanılmaz.
OCM hedefi `0x0000_0000` (alçak adresli OCM), BRAM hedefi CDMA için
`0xC000_0000` sabit adresiyle verilir; işlemci sonucu `0x4000_0000`
adresinden `Xil_In8` ile okuyarak doğrular. Nedeni adres görünümüdür:
CDMA, HP0 üzerinden DDR'yi ve yalnızca alçak adresli OCM'yi görür
(`HP0_DDR_LOWOCM`); `.mba_ocm_section` bölümünün bulunduğu `0xFFFF_0000`
adresine bu adres atamasıyla erişemez. BRAM da CDMA'ya işlemcinin
gördüğü adreste değil, `0xC000_0000`'da görünür.

**Bölüm 88.4'teki üç ayrıntı burada da geçerli** (`-O2` derlemesinde
bekleme döngüsü burada da üç yerde sonsuz döngüye dönüşüyor). Zamanlayıcı yine
aktarım başlatıldıktan sonra okunuyor, `Done` yine `volatile` değil, ve
bölen yine `333333333.3` — dört yerde. Oysa bu tasarımın kendi Tcl'i de
`CONFIG.PCW_APU_PERIPHERAL_FREQMHZ {650}` diyor; `XTime_GetTime`'ın
okuduğu global sayaç işlemci saatinin yarısıyla saydığından doğru
bölen 325 MHz. Bölen hatası yüzünden gerçek süreler iki bölümde de
bildirilenden yaklaşık %2,6 uzun; bu hata aynı yönde ve aynı oranda
olduğundan **karşılaştırma geçerli kalıyor**, etkilenen şey mutlak
değerler. Zamanlayıcının geç okunmasının payı ise ölçülmedi.

Bölüm 88'deki kod gibi bu kod da kesme kurar; burada ayrıca CDMA'nın
kendi kesmeleri şu satırla açılır:

```c
XAxiCdma_IntrEnable(&Dma, XAXICDMA_XR_IRQ_ALL_MASK);
```

Buna karşın `main()` yine `while (!Done && !Error);` döngüsünde bekler.
Hoca bunun bilinçli bir seçim olduğunu söylüyor ○: örnekte işlemciyi bilerek
bekletiyor; gerçek bir uygulamada işlemci kendi işine devam eder, aktarımın
bittiğini kesmeyle öğrenir. Döngü `Error` bayrağını da denetler.

### Kart olmadan çalıştırmak: CDMA'nın yazılım modeli

QEMU'nun Zynq modelinde PL yoktur, bu yüzden Bölüm 88'deki programın tersine bu
program orada kendi başına çalışamaz. Kitap için CDMA'nın küçük bir yazılım
modeli yazıldı (`dogrulama/kisim-4/zynq/pl_modeli.c`). Xilinx sürücüsü IP'ye
yalnızca `Xil_In32` ve `Xil_Out32` ile eriştiğinden, CDMA'nın adres aralığına
giden erişimleri modele yönlendirmek yeter. Model, yazmaçları sürücünün başlık
dosyasındaki adres ve bitlerle taklit eder; 32 KB'lık BRAM'ı işlemciye
`0x4000_0000`'da, CDMA'ya `0xC000_0000`'da gösterir. Aktarım, 100 MHz'de çevrim
başına bir sözcük taşınacak kadar sürer ve bitince GIC'e gerçek bir kesme
gelir. Hocanın C kodu ve Xilinx sürücüsü değiştirilmeden derlendi:

| Derleme | Sonuç |
|---|---|
| `-O0` | Üç aktarım da (DDR, OCM, BRAM) doğru; `main` 0 döndürdü |
| `-O2` | İlk aktarım bitti, kesme geldi, `Done` 1 oldu; program yine de ilk beklemede **sonsuza kadar kaldı** |
| `-O2`, `Done` ve `Error` `volatile` | Üç aktarım da doğru; `main` 0 döndürdü |
| `-O0`, OCM hedefi `0xFFFF_0000` | Adres hatası; `main` 1 döndürdü |

İkinci satır, 88.4'te derleme çıktısına bakılarak söylenen kusurun
çalışırken görülmüş hâlidir: donanım işini bitirir, işlemci bunu göremez.
Son satır, yukarıdaki adres görünümü açıklamasının denemesidir.

Model CDMA'nın kendisi değildir ve QEMU'da 0 adresinde OCM değil DDR vardır.
Bu deneme programın ve sürücünün mantığını sınar; 89.3'teki süreler, veri yolu ve
önbellek tutarlılığı hakkında bir şey söylemez.

## 89.3 Ölçüm: CDMA neden kaybediyor?

| Yöntem | 32 KB için süre | Hız |
|---|---|---|
| PS DMA, DDR → DDR (Bölüm 88) | 73 µs | 449 MB/s |
| **AXI CDMA, DDR → DDR** | **85 µs** | **386 MB/s** |
| CPU `for` döngüsü, DDR → DDR (Bölüm 88) | 19.000 µs | 1,7 MB/s |

Tablo yalnızca DDR → DDR aktarımını karşılaştırıyor. CDMA, PS DMA'nın
%86'sı kadar hızlı. PL'ye özel donanım koymak işe yaramamış gibi
görünüyor.

Hocanın teşhisi: darboğaz CDMA değil, **veri yolu genişliği**. Hoca 64
biti de denediğini anlatıyor ○: DDR–DDR aktarımı sorunsuz çalışmış ve süre
yaklaşık 40 mikrosaniyeye inmiş, ama OCM ve BRAM erişiminde hata almış. Bu
hedefleri de göstermek istediği için derste 32 biti kullanmış.

**Teşhisin dayandığı 32 bit ayarı depodaki tasarım dosyasında
görülebiliyor.** CDMA IP'sinin yapılandırması `ders15/zynq_axi_cdma.tcl`'de:

```tcl
set axi_cdma_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_cdma:4.1 axi_cdma_0 ]
set_property -dict [ list \
  CONFIG.C_INCLUDE_SG {0} \
  CONFIG.C_M_AXI_DATA_WIDTH {32} \
  CONFIG.C_M_AXI_MAX_BURST_LEN {64} \
] $axi_cdma_0
```

`C_M_AXI_DATA_WIDTH {32}` — CDMA'nın master portu gerçekten 32 bit. Ve
saat `FCLK_CLK0`; bu tasarımın Tcl'inde de 100 MHz
(`CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100}`; kavram için bkz. Bölüm 78.3).

Buradan teorik tavan:

```
4 bayt × 100 MHz = 400 MB/s
```

Bu tavan yön başınadır. AXI'de okuma ve yazma kanalları ayrı olduğundan
CDMA ikisini eşzamanlı kullanabilir; bu yüzden kopyalama hızı 400
MB/s'ye yaklaşabilir.

Videodaki 85 µs ile hız 386 MB/s, yani tavanın %96'sı çıkar. 89.2'deki
bölen hatası düzeltildiğinde süre 87,2 µs, hız 376 MB/s, oran yaklaşık
**%94** olur. Zamanlayıcı aktarım başlatıldıktan sonra okunduğundan
baştaki kısa bir süre ölçüme girmez; bitişte ise kesmenin işlenme
gecikmesi ölçüme eklenir. İki etkinin büyüklüğü ölçülmediğinden bu
oranlar yaklaşık değerlerdir.

Bu oran teşhisi destekliyor; hocanın 64 bitle aldığı yaklaşık yarı süre de
aynı yönü gösteriyor. CDMA neredeyse
veri yolunun izin verdiği azami hızda çalışıyor; geriye yaklaşık %6'lık bir
pay kalıyor. Eldeki sayılar, sınırın CDMA'nın iç işleyişinden çok veri
yolu genişliğinden geldiğine işaret ediyor.

64 bit için aynı hesap:

```
8 bayt × 100 MHz = 800 MB/s
32.768 bayt / 800 MB/s = 41,0 µs
```

Hocanın 64 bitlik denemesinden aktardığı süre de yaklaşık 40 µs'dir ○.
Hesap %100 verim varsayar ve bir alt sınırdır; "40 mikrosaniyelerde falan"
diye yuvarlanan bir ölçümün bu sınırın hemen yanına düşmesi, CDMA'nın 64
bitte de tavana çok yakın çalıştığını gösterir. 64 bitlik tasarımın dosyası
depoda yoktur, bu yüzden ayarları denetlenemedi.

## 89.4 Darboğazın kökeni: 32 bitlik yol

Aşağıdaki tablonun ilk iki satırındaki önceki sonuçlarda (Bölüm 82.3 ve
88.3) da yol 32 bit genişliğindeydi; genişlik tavanı belirler, ölçülen
hız başka etkenlerle bunun altında kalabilir.

| Bölüm | Ölçüm | Tavan | Neden |
|---|---|---|---|
| 82.3 | AXI4-Lite: 3 çevrim/işlem | 133 MB/s | 32 bit, el sıkışma maliyeti |
| 88.3 | PS DMA → BRAM: 262 MB/s | 400 MB/s | `M_AXI_GP0` 32 bit |
| 89.3 | AXI CDMA → DDR: 386 MB/s | 400 MB/s | CDMA master portu 32 bit |

Son iki satırda tavan aynıdır: **32 bit × 100 MHz = 400 MB/s.** İlk
satırdaki 133 MB/s ise aynı 32 bitlik genişlikte, işlem başına 3 çevrim
harcanmasından gelir (400 / 3). 100 MHz'de 32 bit genişliğindeki bir yol
yön başına en çok 400 MB/s taşır; genişlik ya da saat artırılırsa tavan
da artar.

Bölüm 76.4'teki port tablosuna dönmek gerekiyor:

- `M_AXI_GP0/1`, `S_AXI_GP0/1` → **32 bit**
- `S_AXI_HP0–3` → **64 bit** (32 bit olarak da kurulabilir)
- `S_AXI_ACP` → **64 bit**

Zynq'in mimarisi bu ayrımı baştan yapmış. Bu tasarımda HP portu
kullanılıyor ama **darboğaz orada değil**: HP 64 bit olsa da CDMA'nın
kendi master portu 32 bitte kaldığı için zincirin en dar halkası o.

Ders sonuçta bir tasarım kuralı öğretiyor: **bir aktarımın hızını
zincirin en dar halkası belirler; bu halka IP'nin kendi portunun ayarı
da olabilir.** CDMA suçlu değil; hızı
sınırlayan, master portunun 32 bit kurulmuş olması.

Hoca 64 bitte BRAM erişiminin neden hata verdiğini kesinleştirmiyor;
BRAM denetleyicisi de 64 bit yapılırsa çalışabileceğini söyleyip denemeyi
izleyiciye bırakıyor ○. Bu öneri yerindedir: AXI BRAM denetleyicisi 64 bit
kurulabilir, AXI Interconnect de dallar arasında genişlik dönüştürebilir.
Yani 32 bit teknik bir zorunluluk değildir; bu seçenekler kitap için
denenmedi.

## 89.5 Scatter-gather açık değil

Videoda basit aktarım (simple transfer) gösteriliyor; scatter-gather'dan
yalnızca kullanılabilecek başka bir yapı olarak söz ediliyor ○ (kavram
Bölüm 87.6'da açıklandı). Depodaki tasarımda da kapalıdır:

```tcl
CONFIG.C_INCLUDE_SG {0}
```

Yani kullanılan kip **simple transfer** — tek kaynak, tek hedef, tek
uzunluk. Koddaki aktarımların `XAxiCdma_SimpleTransfer` ile başlatılması
da bunu gösteriyor; fonksiyonun adında zaten "simple" geçiyor.

Bu aktarım için eksiklik sayılmaz: 32 KB'lık bitişik bir bloğun
taşınmasında tanımlayıcı listesine gerek yok. Ama karşılaştırma
yapılırken akılda tutulmalı: SG kipi kullanılsaydı tanımlayıcı hazırlığı
ek kurulum maliyeti getirirdi; buna karşılık CDMA, işlemci araya
girmeden birden çok bloğu taşıyabilirdi.

Ayrıca `CONFIG.C_M_AXI_MAX_BURST_LEN {64}` — CDMA tek bir burst'te 64
aktarıma kadar çıkabiliyor. Bölüm 82.5'te AXI4-Full'ün burst için
eklediği `awlen`/`arlen` sinyalleri sayılmıştı. Bu ayar bir burst'teki
azami aktarım sayısını belirler; `awlen`/`arlen` aktarım sayısının bir
eksiğini taşıdığından 64 aktarımlık burst'te sinyaldeki değer 63 olur.
Bu sınır CDMA'nın kendi AXI4 portu içindir; PS'nin HP portları AXI3
olduğundan (burst başına en çok 16 aktarım) AXI Interconnect, DDR
yolundaki uzun burst'leri HP0'a giderken böler.

## 89.6 İki DMA'nın karşılaştırması

| | PS DMA (Bölüm 88) | AXI CDMA (bu bölüm) |
|---|---|---|
| Nerede | PS içinde, sert blok | PL içinde, IP |
| PL kaynağı | Sıfır | LUT, FF, BRAM (derste okunan, tasarımın bütünü: yaklaşık 3.200 LUT, yani %6, ve 8 BRAM ○) |
| Veri yolu genişliği | 64 bit (PS içi AXI) | 32 bit (bu tasarımda) |
| DDR → DDR | 73 µs | 85 µs (64 bit kurulunca yaklaşık 40 µs ○) |
| Yapılandırılabilirlik | Donanımı sabit; burst ayarları yazılımla seçilir | Veri genişliği, azami burst uzunluğu ve SG desteği tasarım sırasında seçilir |
| PL'deki IP'lere erişim | `M_AXI_GP0` üzerinden (32 bit) | PL içinden, kendi master portuyla |

Son iki satır CDMA'nın varlık sebebi. Bu testte geride kalması, bu
tasarımda dar (32 bit) yapılandırılmış olmasıyla açıklanıyor. 64 bit
kurulduğunda hesap 41,0 µs'lik bir alt sınır verir; hoca da bu kurulumda
yaklaşık 40 µs gördüğünü söylüyor ○. Bu, PS DMA'nın 73 µs'sinin (bölen
düzeltmesiyle yaklaşık 74,9 µs) belirgin biçimde altındadır: 64 bitlik CDMA
öne geçer.

Daha genel olarak: PS DMA'nın donanımı sabit ve hazır; CDMA'nın donanımı
tasarıma göre kurulabilir, ama hızı nasıl kurulduğuna bağlı. Bölüm 81.8'deki üçlemenin sonucuyla aynı ders —
"en iyi" yok, işe uygun olan var.

## 89.7 Sıradaki: adresin bittiği yer

Hoca hem PS DMA'nın hem CDMA'nın **adres tabanlı** (memory-mapped)
çalıştığını, oysa kamera ya da ADC gibi kaynaklarda adres kavramının
olmadığını, verinin sürekli aktığını belirtiyor. Bölüm 90 AXI-Stream'e
geçiyor.

Bölüm 82.6'da `ders17` tasarımının port listesindeki altı AXI-Stream
sinyali sayılmış, eksik olanın adres olduğu belirtilmişti. Bölüm 75.6'da
tanıtılan AD7960 ADC kartı da (18 bit, 5 MSPS, saniyede ~90 Mbit ham
akış) tam olarak bu tür bir kaynak. Bu tür adressiz akışların nasıl
taşındığı Bölüm 90 ve 91'de ele alınıyor.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 15. dersine dayanır; kod:
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders15 klasörü. ✔
Kodla doğrulandı: aktarım çağrısı, hedef adresler, kesme kurulumu ve
bekleme döngüsü. ✔ Çalıştırılarak doğrulandı (QEMU ve kitabın CDMA modeli):
89.2'deki tablo. ◐ Betikten ve belgeden doğrulandı: IP listesi,
bağlantılar, adres ataması, saat frekansları, CDMA veri genişliği, burst
uzunluğu ve scatter-gather ayarı; port genişlikleri (DS190), PS DMA veri yolu
genişliği ve HP portlarının AXI3 oluşu (UG585). ○ Videoya özgü: ölçülen
süreler (32 bitte 85 µs, 64 bitte yaklaşık 40 µs) ve kaynak kullanımı;
bunlar dersin transkriptiyle karşılaştırıldı.*
