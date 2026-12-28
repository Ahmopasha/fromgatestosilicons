# Bölüm 88 — PS DMA ile Ölçüm: DDR, OCM, BRAM

Serinin ilk gerçek başarım ölçümü. 32 KB'lık bir veri bloğu dört farklı
yolla taşınıyor ve her birinin süresi ölçülüyor.

Süreler videodan aktarılmıştır, kartta sınanmamıştır. Ölçüm yöntemi ise
depodaki koddan incelenebilir; 88.4 bu incelemede görülen üç ayrıntıyı
ele alır. Programın kendisi, hiç değiştirilmeden, QEMU'nun Zynq modelinde
çalıştırıldı (Ek H.5): dört aktarım da bayt bayt doğrulamayı geçti. Orada
PL bulunmadığından "BRAM" hedefi sıradan belleğe yönlendirildi; QEMU'nun
zamanlaması gerçek çipinkine benzemediği için de süreler buraya
alınmadı.

## 88.1 Donanım: BRAM'ın eklenmesi

Block design'a iki temel IP giriyor; aradaki bağlantıyı AXI SmartConnect
kuruyor:

- **AXI BRAM Controller** — `M_AXI_GP0` üzerinden, bir AXI SmartConnect
  (`axi_smc`; AXI master ve slave arayüzlerini birbirine bağlayan ara
  bağlantı IP'si) aracılığıyla PS'ye bağlı
- **Block Memory Generator** — denetleyicinin `BRAM_PORTA` çıkışına bağlı,
  gerçek belleği sağlayan blok

Adres ve boyut Bölüm 76.3'te Tcl'den okunan değerlerle aynı:
`0x4000_0000`, 32 KB. Bölüm 86.2'de linker script de aynı şeyi
söylemişti. Değerlerin uyuşması beklenir: hepsi aynı donanım tanımından
gelir.

Böylece üç hedef bellek hazır:

| Hedef | Nerede | Yol |
|---|---|---|
| DDR | Çip dışı | PS iç ara bağlantısı |
| OCM | Çip içi, PS | PS iç ara bağlantısı |
| BRAM | Çip içi, **PL** | `M_AXI_GP0` → AXI SmartConnect (`axi_smc`) → BRAM denetleyicisi |

Üçüncü satır farkı yaratacak olan: BRAM'a giden yol PL'ye çıkıyor.

## 88.2 Yazılım: dört aktarım

Kod dört aktarım bloğundan oluşuyor. Aktarımlarda kullanılan tamponlar
(bir kaynak, üç hedef) şöyle tanımlı:

```c
#define DMA_TRANSFER_SIZE 32768          /* 32 KB */

unsigned char Src     [DMA_TRANSFER_SIZE];
unsigned char Dst_DDR [DMA_TRANSFER_SIZE];
unsigned char Dst_OCM [DMA_TRANSFER_SIZE] __attribute__((section(".mba_ocm_section")));
unsigned char Dst_BRAM[DMA_TRANSFER_SIZE] __attribute__((section(".mba_bram_section")));
```

Bölüm 86.4'te linker script'ten öngörülen düzenek burada tam olarak
kullanılıyor. Üç hedef tampon aynı boyutta; fark `section`
özniteliğinde. C kodu tamponu adlandırılmış bir bölüme atar, linker
script o bölümü fiziksel belleğe yerleştirir; öznitelik verilmeyen
`Dst_DDR` varsayılan bölümle DDR'ye gider.

Her aktarım aynı kalıbı izliyor: kaynağı LFSR tabanlı sözde rastgele
verilerle doldur, hedefi sıfırla, aktar, süreyi ölç, sonra **bayt bayt
doğrula**:

```c
for (i = 0; i < DMA_TRANSFER_SIZE; i++)
    if (Src[i] != Dst_DDR[i])
        return XST_FAILURE;
```

Bu son adım ölçümün ciddiyetini gösteriyor: aktarımın hızlı olması
yetmez, doğru da olmalı.

Dördüncü aktarım DMA kullanmıyor — kıyas için düz bir C döngüsü.

## 88.3 Ölçülen değerler

Videoda okunan süreler ve bunlardan hesaplanan hızlar:

| Aktarım | Süre | Hız |
|---|---|---|
| PS DMA, DDR → DDR | ~73 µs | **449 MB/s** |
| PS DMA, DDR → OCM | ~70 µs | **468 MB/s** |
| PS DMA, DDR → BRAM | ~125 µs | **262 MB/s** |
| CPU `for` döngüsü, DDR → DDR | ~19.000 µs | **1,7 MB/s** |

Aynı DDR → DDR kopyasında CPU döngüsü, DMA aktarımından yaklaşık
**260 kat** uzun sürüyor (19.000 / 73).

Hızlar videoda bildirilen sürelerden hesaplanmıştır (1 MB = 10^6 bayt);
zamanlayıcı düzeltmesi ve düzeltilmiş hızlar 88.4'tedir. Depodaki sürüm
süreleri yazdırmaz; değerler hata ayıklayıcıda `et_us_*`
değişkenlerinden okunabilir.

**BRAM neden yavaş?** Yol PL'ye çıkıyor ve `M_AXI_GP0` üzerinden
geçiyor. Bölüm 76.4'te bu portun **32 bit** olduğu belirtilmişti.
Tasarımda bu portun saati 100 MHz'dir; bu saatte teorik tavanı:

```
4 bayt × 100 MHz = 400 MB/s
```

Ölçülen 262 MB/s, bu tavanın **%66'sı** (88.4'teki düzeltilmiş 256 MB/s
ile yaklaşık %64'ü). Olası açıklama, sınırın BRAM'ın kendisinden değil
ona giden yoldan gelmesidir: 32 bitlik kapı 100 MHz'de 400 MB/s'lik bir
tavan koyar; SmartConnect gecikmesi ve burst aralarındaki boşluklar da bu
tavana ulaşılmasını engelliyor olabilir. Bu etkenler ayrı ayrı ölçülmedi.

**DDR ile OCM neden bu kadar yakın?** Hoca OCM'nin çipin içinde olduğu
için biraz daha hızlı çıktığını söylüyor ○; fark yaklaşık %4'tür.
İkisine de PS'nin iç ara bağlantısı
üzerinden erişiliyor. Farkın küçük kalmasının olası açıklaması, 32 KB'lık bir blokta darboğazın
bellek değil, DMA'nın aktarım düzeni olmasıdır: kodda burst ayarı 4 × 4
bayttır (`SrcBurstSize` = 4, `SrcBurstLen` = 4), yani her burst yalnızca
16 bayt taşır; 32 KB bu ayarla 2.048 ayrı burst'e bölünür ve her
burst'ün ayrı bir adres aşaması olduğundan küçük burst'ler aktarımı
yavaşlatabilir. Bu, ölçümle ayrıca sınanmadı. İki aktarımda da veri
DDR'den okunur, yalnızca hedef değişir; OCM'nin çip içi olma avantajı bu
yüzden ancak yazma tarafında görülebilir.

Bölüm 87.4'teki merdivenle karşılaştırma:

| | MB/s | Kaynak |
|---|---|---|
| CPU `for` döngüsü (ölçülen) | 1,7 | bu bölüm |
| CPU programmed I/O (videonun aktardığı kaba tahmin) | ~25 | Bölüm 87.4 |
| AXI4-Lite çevre birimi (Bölüm 82'deki RTL simülasyonundan) | 133 | Bölüm 82.3 |
| PS DMA → BRAM (ölçülen) | 262 | bu bölüm |
| `M_AXI_GP0` teorik tavanı (32 bit, 100 MHz) | 400 | hesap |
| PS DMA → DDR (ölçülen) | 449 | bu bölüm |
| PS DMA → OCM (ölçülen) | 468 | bu bölüm |
| DDR kuramsal tepe değeri (ZedBoard betiğinden hesaplanan) | ~4.200 | Bölüm 87.4 |

Her ölçüm kendi yolunun tavanının altında: BRAM aktarımı `M_AXI_GP0`'ın
400 MB/s'lik sınırının, DDR ve OCM aktarımları DDR'nin yaklaşık 4.200
MB/s'lik kuramsal tepe değerinin altında kalıyor. DDR → DDR kopyasında
her bayt DDR'den okunup yine DDR'ye yazıldığı için bu yolda kopya hızının
kuramsal tavanı bu değerin en çok yarısıdır (yaklaşık 2.100 MB/s). DDR ve
OCM aktarımları `M_AXI_GP0`'dan geçmediği için 400 MB/s'yi aşabiliyor.

## 88.4 Ölçüm yönteminde üç ayrıntı

Kod okunduğunda ölçümlerin nasıl alındığına dair üç şey görünüyor.
Hiçbiri sonucu geçersiz kılmıyor. İlk ikisi rakamların nasıl okunacağını
etkiliyor; üçüncüsü kodun eniyilemeli derlemede çalışıp çalışmayacağıyla
ilgili.

**1. Zamanlayıcı böleni yanlış.** Kod geçen süreyi şöyle hesaplıyor:

```c
float et_us_dma_ddr = ((float)((float)et_dma_ddr) / 333333333.3) * 1000000;
```

333.333.333,3 Hz = 333,33 MHz. Zynq-7000'de Cortex-A9'un global sayacı
**APU frekansının yarısında** çalışır, yani bu bölen APU'nun 666,67 MHz
olduğunu varsayıyor. Serinin ilk tasarımında APU gerçekten 666 MHz'e
ayarlıydı (Bölüm 78.4); sayı oradan kalmış olabilir ◐.

Bu tasarımın Tcl'indeki değer ise başkadır (Bölüm 78.4):

```
CONFIG.PCW_APU_PERIPHERAL_FREQMHZ {650}
```

650 MHz → global sayaç **325 MHz**. Doğru bölen bu.

Sonuç: gerçek süreler bildirilenden **%2,6 uzun**.

| Aktarım | Bildirilen | Düzeltilmiş | Düzeltilmiş hız |
|---|---|---|---|
| DDR → DDR | 73 µs | 74,9 µs | 438 MB/s |
| DDR → OCM | 70 µs | 71,8 µs | 456 MB/s |
| DDR → BRAM | 125 µs | 128,2 µs | 256 MB/s |
| CPU döngüsü | 19.000 µs | 19.487 µs | 1,68 MB/s |

Bildirilen süreler yaklaşık olduğundan (88.3) düzeltilmiş süreler ve
hızlar da yaklaşıktır.

%2,6'lık kayma bu dersin sonucunu değiştirmez: bütün süreler aynı oranda
kaydığı için 260 katlık oran etkilenmez; yalnızca mutlak süreler ve MB/s
değerleri değişir. Bölüm 78.4'te düşülen not da bunun içindi: başarım
hesabında APU frekansı 650 MHz alınmalıdır. `XTime_GetTime`'ın okuduğu
global sayaç bunun yarısında saydığı için süre hesabındaki bölen 325
MHz'dir. Koddaki yanlış bölen (333.333.333,3) `ders15` kodunda da dört
yerde tekrarlanıyor, yani sonraki bölümü de etkiliyor.

**2. Zamanlayıcı DMA başladıktan sonra okunuyor.**

```c
Status = XDmaPs_Start(&Dma, Channel, &DmaCmd, 0);
XTime_GetTime(&tStart);            /* <- baslatmadan SONRA */
if (Status == XST_SUCCESS) {
    while (Done == 0);
}
XTime_GetTime(&tEnd);
```

Ölçülen aralık yalnızca bekleme döngüsü; DMA'yı kurma ve başlatma
maliyeti dışarıda kalıyor. DMA, `XDmaPs_Start` içinde çalışmaya
başladığı için aktarımın ilk bölümü de ölçülmemiş olabilir. CPU döngüsü
ölçümünde ise böyle bir dışarıda kalan kısım yok — zamanlayıcı doğrudan
döngünün iki yanında.

Yani karşılaştırma DMA'nın lehine eğik; bu payın büyüklüğü ölçülmedi.
Küçük aktarımlarda bu fark önem kazanır: 32 KB yerine 512 bayt taşınsaydı
kurulum maliyeti toplamın içinde daha büyük bir pay tutardı. (Kodda
`DMA_TRANSFER_SIZE`'ın 512'lik bir sürümü yorum satırı olarak duruyor.)

Aralığın sonunda ise ters yönde bir pay var: `Done` bayrağını kesme
işleyicisi 1 yaptığı için kesmeye yanıt verme ve işleyicinin çalışma
süresi ölçüme girer. Dolayısıyla 1. ayrıntıdaki düzeltilmiş değerler
yalnızca bölen hatasını giderir; 438 ve 256 MB/s saf aktarım hızı değil,
bu ölçüm aralığına ait etkin hızlardır.

**3. `Done` bayrağı `volatile` değil.**

```c
int Done = 0;                      /* volatile yok */
...
while (Done == 0);                 /* main() burada bekliyor */
...
void DmaDoneHandler(...) { Done = 1; }   /* kesme isleyicisi set ediyor */
```

Bayrağı bir kesme işleyicisi değiştiriyor ama derleyici bunu göremez.
Bölüm 81.2'de `Xil_In8`'in tanımındaki `volatile` açıklanırken aynı
tehlike anlatılmıştı: eniyileme açıkken derleyici `while (Done == 0);`
döngüsünü sonsuz döngüye çevirebilir, çünkü `Done`'un döngü içinde
değişmediğini "görür".

Vitis'in varsayılan hata ayıklama derlemesi `-O0` (eniyileme kapalı)
kullanır; bu ayarla kodun çalışması beklenir. Aynı kod `-O2` (eniyileme
açık) ile derlenirse kilitlenme riski var. Bu, derleyici çıktısında
görülebilir: ARM GCC 13.2, `-O2` ile döngüyü şuna çeviriyor (dosyada üç
yerde):

```
ldr   r3, [r6]          @ Done bir kez okunur
cmp   r3, #0
bne   ...               @ 1 ise devam
b     .                 @ 0 ise: kendine dallanan buyruk, çıkış yok
```

`-O0` çıktısında böyle bir buyruk yoktur. QEMU denemesinde `-O2` sürümü de
takılmadı, çünkü orada aktarım bitip kesme işlendikten sonra `Done`'a ilk
kez bakılıyor; gerçek donanımda ise 32 KB'lık aktarım o ana kadar bitmemiş
olur. Tek kelimelik bir düzeltme yeter:

```c
volatile int Done = 0;
```

Kolay karıştırılan nokta: tamamlanma bildirimi kesmeyle gelir
(`DmaDoneHandler`), ama `main()` bir bayrak üzerinde dönerek bekler;
işlemci aktarım boyunca meşguldür. Hoca da bunu söylüyor: aktarım sürerken
işlemciye başka iş yaptırılabilirdi, bu örnekte yaptırılmadı ○. Kesmenin
kazancı, `main()` bayrağı beklemek yerine başka iş yaptığında
ortaya çıkar.

## 88.5 CPU döngüsü neden 19 milisaniye?

En çarpıcı rakam bu ve bir ayrıntısı var. Karşılaştırma döngüsü şöyle:

```c
for (i = 0; i < DMA_TRANSFER_SIZE; i++)
    Dst_DDR[i] = Src[i];
```

Tamponlar `unsigned char` dizisi. Yani bu döngü **32.768 kez tek bayt**
kopyalıyor. Düzeltilmiş süreye (19.487 µs, 88.4) göre bayt başına 650
MHz'de yaklaşık **387 çevrim**.

387 çevrim tek bir bayt için çok yüksek. Bir nedeni Bölüm 76.5'te
belgelenen satırda:

```c
Xil_DCacheDisable();
```

Veri önbelleği kapalı; bayt okumaları ve yazmaları önbellekten
karşılanamıyor, DDR'ye gidiyor. Derleme eniyilemesizse (`-O0`) döngü
değişkeni `i` de bellekte tutulur ve ona da önbelleksiz erişilir. ARM GCC
13.2'nin `-O0` çıktısında döngünün her turu 17 buyruktur ve 7 bellek
erişimi yapar: ikisi veri için, beşi `i` için. 387 çevrim, erişim başına
yaklaşık 55 çevrim eder; önbelleksiz bir DDR erişimi için olağan bir
büyüklüktür. (`-O2` ile derleyici bu döngüyü bütünüyle bir `memcpy`
çağrısına çeviriyor.)

Bunun iki sonucu var:

- **260 kat**, videoda okunan sürelerin oranıdır (hoca "yüzlerce kat"
  diyor ○) ve CPU için elverişsiz bir koşula aittir. Önbellek açık olsaydı ve kopya `memcpy`
  ya da 32 bitlik sözcüklerle yapılsaydı CPU tarafı belirgin biçimde
  hızlanır, fark çok küçülür, hatta kapanabilirdi; bu durum burada
  ölçülmedi.
- DMA'nın aktarım hızı ise bu koşuldan doğrudan etkilenmiyor, çünkü
  DMA'nın veri yolu önbellekten geçmiyor. Yani önbelleği kapatmak esas
  olarak CPU tarafını cezalandırıyor — karşılaştırma bu yönden de
  DMA'nın lehine eğik.
  Önbellek açık olsaydı DMA tarafına da aktarım öncesi ve sonrası
  önbellek boşaltma/geçersiz kılma maliyeti eklenirdi.

Bunu söylemek dersin sonucunu çürütmüyor: ölçülen koşullarda DMA çok daha
hızlı. DMA'nın bir başka kazancı, tamamlanma kesmeyle bildirildiğinde
işlemcinin aktarım sırasında başka iş yapabilmesidir; bu örnekte ise
`main()` bayrağı beklediği için bu olanak kullanılmıyor. `for` döngüsünde
yaklaşık 19 milisaniye boyunca başka hiçbir iş yapılamıyor.

## 88.6 Adres çakışması uyarısı

DDR'de rastgele bir hedef adres seçmek, programın kendi kodunun ya da
verisinin üzerine yazma riski taşır. Koddaki bir yorum satırı bu tehlikeye
karşı yazılmıştır:

```c
#define SRC_DDR_MEMORY  XPAR_PS7_DDR_0_S_AXI_BASEADDR + 0x00200000
                        /* pass all code and data sections (2 MB) */
#define DST_DDR_MEMORY  SRC_DDR_MEMORY + 0x00200000
```

Niyet açık: kod ve veri bölümlerini atlamak
için DDR taban sabitinin (`XPAR_PS7_DDR_0_S_AXI_BASEADDR`) 2 MB
ilerisinden başla.

İlginç olan şu: bu makrolar dosyanın geri kalanında **hiç
kullanılmıyor.** Aktarımlar `(u32)Src`, `(u32)Dst_DDR` gibi dizi
adresleriyle yapılıyor. Makrolar yalnızca elle adres hesaplama yöntemini
örnekliyor.

Diziler yöntemi neden daha güvenli? Çünkü yerleşimi **linker
yapıyor** — Bölüm 86'nın konusu. Linker yerleştirdiği bölümlerin
adreslerini bilir ve çakışmayı yerleşim sırasında önler; elle seçilen
adres böyle bir denetimden geçmez, programcının linker script'e bakarak
denetlemesi gerekir. Bölüm 86.2'de DDR bölgesinin `0x0010_0000`'dan
başladığı, ilk 1 MB'ın linker'a hiç verilmediği görülmüştü — bunlar elle
adres seçerken göz önünde tutulması gereken bilgilerdir.

## 88.7 Sıradaki: AXI CDMA

Hoca bir sonraki derste DMA'yı PS'den alıp **PL içine** koyacaklarını
söylüyor: AXI CDMA (Central DMA) IP'si.

Depoda `ders15/` klasörü hazır: 345 satırlık C kodu, kendi linker
script'i ve block design Tcl'i. Bölüm 76.3'te o tasarımın CDMA'sı
`0x7E20_0000`'da, HP0 segmenti de `HP0_DDR_LOWOCM` adıyla 512 MB olarak
görülmüştü — yani bu kez HP portu devreye giriyor.

Karşılaştırma noktası da belli: bu bölümdeki yaklaşık 438 MB/s
(bildirilen sürelerle 449 MB/s).

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 14. dersine dayanır; kod:
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders14 klasörü.
✔ Kodla doğrulandı: tampon tanımları, burst ayarı, zamanlayıcı böleni,
ölçüm sırası, kullanılmayan adres makroları. ✔ Çalıştırılarak doğrulandı
(ARM GCC 13.2, QEMU 8.2): dört aktarımın işlevi, `Done` döngüsünün ve CPU
döngüsünün makine kodu. ◐ Betikten
doğrulandı: BRAM adresi ve boyutu, SmartConnect bağlantısı, `M_AXI_GP0`
saati (100 MHz), APU frekansı. ○ Videoya özgü: aktarım süreleri
(dersin transkriptiyle karşılaştırıldı, kartta sınanmadı); hızlar bu
sürelerden hesaplanmıştır.*
