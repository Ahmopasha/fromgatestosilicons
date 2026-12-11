# Bölüm 89 — AXI CDMA: DMA'yı PL'ye Taşımak

Aynı ölçüm, farklı donanım. Bölüm 88'de DMA PS'nin içindeki sert bloktu;
burada PL'ye yerleştirilen bir IP. Sonuç şaşırtıcı: **CDMA kaybediyor.**

Ve dersin asıl değeri bu kayıpta — çünkü sebebi teşhis ediliyor ve
teşhis depodaki tasarım dosyasından doğrulanabiliyor.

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

Bağlantı yapısı Bölüm 88'tekinden belirgin biçimde farklı:

| Bağlantı | Ne için |
|---|---|
| PS `M_AXI_GP0` → CDMA `S_AXI_LITE` | İşlemci CDMA'yı **programlar** |
| CDMA `M_AXI` → PS `S_AXI_HP0` | CDMA DDR ve OCM'ye **erişir** |
| CDMA `M_AXI` → AXI BRAM denetleyicisi | CDMA BRAM'a **erişir** |
| PS `M_AXI_GP0` → ikinci BRAM denetleyicisi | İşlemci BRAM'ı **doğrulamak için okur** |

Dikkat çeken iki şey:

**HP portu ilk kez kullanılıyor.** `CONFIG.PCW_USE_S_AXI_HP0 {1}` —
Bölüm 76.4'te bu portun 64 bitlik, doğrudan bellek alt sistemine bağlı,
merkezi ara bağlantıyı atlayan yüksek başarım kapısı olduğunu
belgelemiştim. Bölüm 76.3'te de HP0 segmentinin `DDR_LOWOCM` adıyla 512 MB
olarak atandığını Tcl'den okumuştum. Şimdi fiilen kullanılıyor.

**İki BRAM denetleyicisi var.** Blok bellek çift portlu; bir portu
CDMA'ya, diğeri işlemciye bağlı. Bu, Bölüm 83.2'deki "dual-port RAM
hilesi"nin aynısı — orada AXI bir porttan yazarken UART diğerinden
okuyordu, burada CDMA bir porttan yazarken işlemci diğerinden doğrulama
okuması yapıyor.

Kontrol yolu ile veri yolunun ayrılması da Bölüm 82.7'deki kalıbın
tekrarı: **kontrol Lite'tan, veri Full'den.** CDMA'nın `S_AXI_LITE`
portu işlemcinin komut verdiği yer; `M_AXI` portu verinin aktığı yer.

## 89.2 Yazılım: üç parametre

Kod Bölüm 88'tekiyle aynı iskelette ama aktarım tek satır:

```c
Status = XAxiCdma_SimpleTransfer(&Dma, (u32)Src, (u32)Dst_DDR,
                                 DMA_TRANSFER_SIZE, NULL, NULL);
XTime_GetTime(&tStart);
if (Status == XST_SUCCESS) {
    while (!Done && !Error);
}
XTime_GetTime(&tEnd);
```

Kaynak adres, hedef adres, uzunluk. Gerisini donanım hallediyor.

Tampon tanımları da aynı — `.mba_ocm_section` ve `.mba_bram_section`
yine kullanılıyor. Bölüm 86.4'te bulduğum ölçüm düzeneği ikinci kez iş
başında; iki dersin karşılaştırılabilir olmasının sebebi de bu.

**Bölüm 88.4'teki üç ayrıntı burada da geçerli.** Zamanlayıcı yine
aktarım başlatıldıktan sonra okunuyor, `Done` yine `volatile` değil, ve
bölen yine `333333333.3` — dört yerde. Oysa bu tasarımın kendi Tcl'i de
`CONFIG.PCW_APU_PERIPHERAL_FREQMHZ {650}` diyor, yani doğru bölen 325
MHz. İki dersin rakamları aynı yönde ve aynı oranda (%2,6) kısa
olduğundan **karşılaştırma geçerli kalıyor**; etkilenen şey mutlak
değerler.

Bir fark var: bu kodda kesmeler açıkça etkinleştiriliyor.

```c
XAxiCdma_IntrEnable(&Dma, XAXICDMA_XR_IRQ_ALL_MASK);
```

Yani hocanın "gerçek sistemde `XAxiCdma_IntrEnable` ile kesme kurmak
gerekir" uyarısı, kodda zaten yapılmış durumda. Eksik olan kesmenin
kendisi değil, **işlemcinin beklemeyi bırakması** — `while (!Done && !Error);`
satırı hâlâ orada.

## 89.3 Ölçüm: CDMA neden kaybediyor?

| Yöntem | 32 KB için süre | Hız |
|---|---|---|
| PS DMA, DDR → DDR (Bölüm 88) | 73 µs | 449 MB/s |
| **AXI CDMA, DDR → DDR** | **85 µs** | **386 MB/s** |
| CPU `for` döngüsü | 19.000 µs | 1,7 MB/s |

CDMA, PS DMA'nın %86'sı kadar hızlı. PL'ye özel donanım koymak işe
yaramamış gibi görünüyor.

Hocanın teşhisi: darboğaz CDMA değil, **veri yolu genişliği**. BRAM'a
erişebilmek için AXI Interconnect'te 32 bit seçmek zorunda kalmış.
Yalnızca DDR–DDR aktarımı yapılsaydı 64 bit seçilebilir ve süre ~40
mikrosaniyeye inerdi diyor.

**Bu teşhis depodaki tasarım dosyasından doğrulanabiliyor.** CDMA IP'sinin
yapılandırması `ders15/zynq_axi_cdma.tcl`'de:

```tcl
set axi_cdma_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:axi_cdma:4.1 axi_cdma_0 ]
  CONFIG.C_INCLUDE_SG {0}
  CONFIG.C_M_AXI_DATA_WIDTH {32}
  CONFIG.C_M_AXI_MAX_BURST_LEN {64}
```

`C_M_AXI_DATA_WIDTH {32}` — CDMA'nın master portu gerçekten 32 bit. Ve
saat `FCLK_CLK0`, yani Bölüm 78.3'te doğrulanan 100 MHz.

Buradan teorik tavan:

```
4 bayt × 100 MHz = 400 MB/s
```

Ölçülen 386 MB/s, bu tavanın **%96'sı.**

Bu oran teşhisi kanıtlıyor. CDMA neredeyse veri yolunun izin verdiği
azami hızda çalışıyor; geriye sıkılacak %4'lük bir pay kalmış. Yani
tasarım **CDMA sınırlı değil, genişlik sınırlı.**

Hocanın 64 bit tahmini de sayıyla tutuyor:

```
8 bayt × 100 MHz = 800 MB/s
32.768 bayt / 800 MB/s = 41,0 µs
```

Hoca "40 mikrosaniyelere iner" diyor; hesap 41,0 µs veriyor. Tahmin
bir sezgi değil, doğrudan genişlik oranından çıkan bir sonuç.

## 89.4 Darboğazın kökeni: PL'ye uzanan her yol dar

Bu bölümdeki 32 bit sınırı, kitapta üçüncü kez aynı yerden geliyor.

| Bölüm | Ölçüm | Tavan | Neden |
|---|---|---|---|
| 82.3 | AXI4-Lite: 3 çevrim/işlem | 133 MB/s | 32 bit, el sıkışma maliyeti |
| 88.3 | PS DMA → BRAM: 262 MB/s | 400 MB/s | `M_AXI_GP0` 32 bit |
| 89.3 | AXI CDMA → DDR: 386 MB/s | 400 MB/s | CDMA master portu 32 bit |

Üçünde de aynı sayı: **32 bit × 100 MHz = 400 MB/s.** PL'ye çıkan ya da
PL'den gelen her genel amaçlı yol bu tavanın altında.

Bölüm 76.4'teki port tablosuna dönmek gerekiyor:

- `M_AXI_GP0/1`, `S_AXI_GP0/1` → **32 bit**
- `S_AXI_HP0–3` → **64 bit**
- `S_AXI_ACP` → **64 bit**

Zynq'in mimarisi bu ayrımı baştan yapmış. Bu tasarımda HP portu
kullanılıyor ama **darboğaz orada değil**: HP 64 bit olsa da CDMA'nın
kendi master portu 32 bitte kaldığı için zincirin en dar halkası o.

Ders sonuçta bir tasarım kuralı öğretiyor: **hızlı bir IP, dar bir yola
bağlanırsa yolun hızında çalışır.** CDMA suçlu değil; onu 32 bitte
kurmak zorunda bırakan tasarım kararı — BRAM'ı aynı veri yoluna
bağlamak — suçlu.

Neden zorunda kaldı? AXI BRAM denetleyicisi ve blok bellek 32 bitlik
yapılandırmada; aynı Interconnect'e hem BRAM'ı hem HP0'ı bağlayınca
ortak genişlik en dar bileşene iniyor. Çözüm iki ayrı yol kurmak
olurdu: BRAM için 32 bitlik bir dal, DDR için 64 bitlik ayrı bir dal.
Bu tasarımda tek dal var.

## 89.5 Scatter-gather açık değil

Videoda scatter-gather'a değiniliyor (Bölüm 87.6'da kavramı
açıklamıştım), ama depodaki tasarımda kapalı:

```tcl
CONFIG.C_INCLUDE_SG {0}
```

Yani kullanılan kip **simple transfer** — tek kaynak, tek hedef, tek
uzunluk. Kodun tek satırlık `XAxiCdma_SimpleTransfer` çağrısı da bunu
gösteriyor; fonksiyonun adında zaten "simple" geçiyor.

Bu bir eksiklik değil, bilinçli sadeleştirme: 32 KB'lık bitişik bir
bloğun taşınmasında tanımlayıcı listesine gerek yok. Ama karşılaştırmayı
etkiliyor — scatter-gather açık olsaydı CDMA'nın kurulum maliyeti
artardı, buna karşılık işlemcinin araya girmeden birden çok blok
taşıyabilirdi.

Ayrıca `CONFIG.C_M_AXI_MAX_BURST_LEN {64}` — CDMA tek bir burst'te 64
aktarıma kadar çıkabiliyor. Bölüm 82.5'te AXI4-Full'ün burst için
eklediği `awlen`/`arlen` sinyallerini saymıştım; bu ayar tam olarak o
sinyallerin taşıyacağı azami değeri belirliyor.

## 89.6 İki DMA'nın karşılaştırması

| | PS DMA (Bölüm 88) | AXI CDMA (bu bölüm) |
|---|---|---|
| Nerede | PS içinde, sert blok | PL içinde, IP |
| PL kaynağı | Sıfır | LUT, FF, BRAM |
| Veri yolu genişliği | PS iç yolu | 32 bit (bu tasarımda) |
| DDR → DDR | 73 µs | 85 µs |
| Yapılandırılabilirlik | Sabit | Genişlik, burst, SG seçilebilir |
| PL'deki IP'lere erişim | Dolaylı | Doğrudan |

Son iki satır CDMA'nın varlık sebebi. Bu testte kaybetmesi, yanlış
yapılandırılmış olmasından. Doğru kurulduğunda (64 bit, uygun
Interconnect) PS DMA'yı geçmesi bekleniyor — hocanın 41 µs tahmini
tam olarak bunu söylüyor.

Daha genel olarak: PS DMA sabit ve hazır, CDMA esnek ama doğru
kurulması gerekiyor. Bölüm 81.8'deki üçlemenin sonucuyla aynı ders —
"en iyi" yok, işe uygun olan var.

## 89.7 Sıradaki: adresin bittiği yer

Hoca hem PS DMA'nın hem CDMA'nın **adres tabanlı** (memory-mapped)
çalıştığını, oysa kamera ya da ADC gibi kaynaklarda adres kavramının
olmadığını, verinin sürekli aktığını belirtiyor. Bir sonraki ders
AXI-Stream'e geçiyor.

Bölüm 82.6'da AXI-Stream'in altı sinyalini `ders17`'nin port listesinden
saymıştım ve "eksik olan şey adres" demiştim. Bölüm 74'te tanıtılan
AD7960 ADC kartı da (18 bit, 5 MSPS, saniyede ~90 Mbit ham akış) tam
olarak bu tür bir kaynak. Serinin son üç dersi bu boşluğu dolduruyor.

---

## Bölüm 89 kaynak notu

- **89.1** — **✔ Betikten doğrulandı.** IP listesi ve `PCW_USE_S_AXI_HP0
  {1}` `ders15/zynq_axi_cdma.tcl` ve `ders15/system.tcl`'den. Bağlantı
  yapısı video özetinden; iki BRAM denetleyicisinin varlığı Tcl'deki IP
  sayımıyla teyit edildi.
- **89.2** — **✔ Kodla doğrulandı.** `XAxiCdma_SimpleTransfer`,
  `XAxiCdma_IntrEnable` ve bekleme döngüsü
  `ders15/znyq_axi_cdma_tutorial.c`'den. Zamanlayıcı böleni
  (`333333333.3`, dört yerde) ve `volatile` eksikliği Bölüm 88.4'teki
  tespitlerin bu dosyada da geçerli olduğu doğrulandı; APU 650 MHz
  değeri bu dersin kendi Tcl'inde de var.
- **89.3** — ○ **Süreler videoya özgü, doğrulanamadı** (kart yok).
  **Ama teşhis doğrulandı:** `CONFIG.C_M_AXI_DATA_WIDTH {32}` Tcl'de
  duruyor. 400 MB/s tavanı, %96 verimlilik oranı ve 64 bit için 41,0 µs
  hesabı bağımsız olarak yapıldı; sonuncusu hocanın "~40 µs" tahminiyle
  örtüşüyor.
- **89.4** — ✔/◐ Karma. Üç satırlık tablo kitabın kendi önceki
  bulgularından; port genişlikleri DS190'dan (Bölüm 76.4). Darboğazın
  neden ortaya çıktığına dair açıklama ve iki ayrı dal önerisi bana ait,
  denenmedi.
- **89.5** — **✔ Betikten doğrulandı.** `C_INCLUDE_SG {0}` ve
  `C_M_AXI_MAX_BURST_LEN {64}` Tcl'den. Videoda scatter-gather'dan söz
  edilmesine rağmen tasarımda kapalı olması bu kitabın tespiti.
- **89.6** — Karşılaştırma tablosu bana ait; satırlar önceki
  bölümlerin doğrulanmış bulgularından.
- **89.7** — ○ Videoya özgü + ✔ Bölüm 82.6'daki port sayımından.
