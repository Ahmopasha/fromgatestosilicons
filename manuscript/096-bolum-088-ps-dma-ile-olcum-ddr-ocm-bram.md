# Bölüm 88 — PS DMA ile Ölçüm: DDR, OCM, BRAM

Serinin ilk gerçek başarım ölçümü. 32 KB'lık bir veri bloğu dört farklı
yolla taşınıyor ve süreler seri terminale basılıyor.

Bu bölüm depodaki kodun tamamı üzerinden yazıldı:
`ders14/zynq_psdma_tutorial.c` (356 satır), `ders14/lscript.ld`,
`ders14/system.tcl` ve `ders14/system_wrapper.xsa`. Ölçümler karta
ait olduğu için tekrarlanamadı, ama **ölçüm yönteminin kendisi**
incelenebildi — ve orada üç şey çıktı.

## 88.1 Donanım: BRAM'ın eklenmesi

Block design'a iki yeni IP giriyor:

- **AXI BRAM Controller** — `M_AXI_GP0` üzerinden PS'ye bağlı
- **Block Memory Generator** — denetleyicinin `BRAM_PORTA` çıkışına bağlı,
  gerçek belleği sağlayan blok

Adres ve boyut Bölüm 76.3'te Tcl'den okuduğum değerlerle aynı:
`0x4000_0000`, 32 KB. Bölüm 86.2'de linker script de aynı şeyi
söylemişti. Üç bağımsız dosya, tek değer.

Böylece üç hedef bellek hazır:

| Hedef | Nerede | Yol |
|---|---|---|
| DDR | Çip dışı | PS iç ara bağlantısı |
| OCM | Çip içi, PS | PS iç ara bağlantısı |
| BRAM | Çip içi, **PL** | `M_AXI_GP0` → AXI Interconnect → BRAM denetleyicisi |

Üçüncü satır farkı yaratacak olan: BRAM'a giden yol PL'ye çıkıyor.

## 88.2 Yazılım: dört aktarım

Kodun yapısı dört tekrar eden blok:

```c
#define DMA_TRANSFER_SIZE 32768          /* 32 KB */

unsigned char Src     [DMA_TRANSFER_SIZE];
unsigned char Dst_DDR [DMA_TRANSFER_SIZE];
unsigned char Dst_OCM [DMA_TRANSFER_SIZE] __attribute__((section(".mba_ocm_section")));
unsigned char Dst_BRAM[DMA_TRANSFER_SIZE] __attribute__((section(".mba_bram_section")));
```

Bölüm 86.4'te linker script'ten öngördüğüm düzenek burada tam olarak
kullanılıyor. Üç tampon aynı boyutta, aynı biçimde tanımlı; tek fark
hangi fiziksel belleğe yerleştikleri — ve bunu belirleyen şey C kodu
değil, linker script.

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

Videoda terminalden okunan sonuçlar ve bunlardan hesapladığım hızlar:

| Aktarım | Süre | Hız |
|---|---|---|
| PS DMA, DDR → DDR | ~73 µs | **449 MB/s** |
| PS DMA, DDR → OCM | ~73 µs | **449 MB/s** |
| PS DMA, DDR → BRAM | ~125 µs | **262 MB/s** |
| CPU `for` döngüsü, DDR → DDR | ~19.000 µs | **1,7 MB/s** |

**BRAM neden yavaş?** Yol PL'ye çıkıyor ve `M_AXI_GP0` üzerinden
geçiyor. Bölüm 76.4'te bu portun **32 bit** olduğunu belgelemiştim.
100 MHz'de teorik tavanı:

```
4 bayt × 100 MHz = 400 MB/s
```

Ölçülen 262 MB/s, bu tavanın **%66'sı**. AXI Interconnect gecikmesi ve
burst aralarındaki boşluklar düşünüldüğünde son derece makul bir oran.
Yani BRAM'ın yavaşlığı BRAM'dan değil, ona giden 32 bitlik kapıdan
geliyor.

**DDR ile OCM neden aynı?** İkisi de PS'nin iç ara bağlantısı üzerinden
erişiliyor ve 32 KB'lık bir blokta darboğaz bellek değil, DMA
denetleyicisinin kendi aktarım hızı. OCM'nin çip içi olma avantajı bu
ölçekte görünmüyor.

Bölüm 87.4'teki merdivenle karşılaştırma:

| | MB/s | Kaynak |
|---|---|---|
| CPU `for` döngüsü (ölçülen) | 1,7 | bu bölüm |
| CPU programmed I/O (video tahmini) | ~25 | Bölüm 87.4 |
| AXI4-Lite teorik tavanı | 133 | Bölüm 82.3 simülasyonu |
| PS DMA → BRAM (ölçülen) | 262 | bu bölüm |
| `M_AXI_GP0` teorik tavanı | 400 | hesap |
| PS DMA → DDR/OCM (ölçülen) | 449 | bu bölüm |
| DDR toplam bant genişliği | ~4.200 | Bölüm 87.4 |

Ölçülen değerler hesaplanan tavanların altında ve doğru sırada. Tablo
tutarlı.

## 88.4 Ölçüm yönteminde üç ayrıntı

Kod okunduğunda ölçümlerin nasıl alındığına dair üç şey görünüyor.
Hiçbiri sonucu geçersiz kılmıyor, ama üçü de rakamların nasıl
okunacağını değiştiriyor.

**1. Zamanlayıcı böleni yanlış.** Kod geçen süreyi şöyle hesaplıyor:

```c
float et_us_dma_ddr = ((float)((float)et_dma_ddr) / 333333333.3) * 1000000;
```

333.333.333,3 Hz = 333,33 MHz. Cortex-A9'un global sayacı **APU
frekansının yarısında** çalışır, yani bu bölen APU'nun 666,67 MHz
olduğunu varsayıyor.

Bölüm 78.4'te depodaki Tcl'den doğruladığım değer başkaydı:

```
CONFIG.PCW_APU_PERIPHERAL_FREQMHZ {650}
```

650 MHz → global sayaç **325 MHz**. Doğru bölen bu.

Sonuç: bildirilen süreler gerçeğinden **%2,6 kısa**.

| Aktarım | Bildirilen | Düzeltilmiş |
|---|---|---|
| DDR → DDR | 73 µs | 74,9 µs |
| DDR → BRAM | 125 µs | 128,2 µs |
| CPU döngüsü | 19.000 µs | 19.487 µs |

%2,6, bu dersin çıkardığı sonuçları değiştirmiyor — 260 kat fark, 253
kat olsa da aynı şeyi söylerdi. Ama bu kitapta Bölüm 78.4'te düşülen
notun karşılığı: orada "başarım hesabı yapılacaksa doğru payda 650
MHz'dir, o bölümlerde tekrar gerekecek" demiştim. Aynı bölen `ders15`
kodunda da dört yerde tekrarlanıyor, yani sonraki bölümü de etkiliyor.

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
maliyeti dışarıda kalıyor. CPU döngüsü ölçümünde ise böyle bir dışarıda
kalan kısım yok — zamanlayıcı doğrudan döngünün iki yanında.

Yani karşılaştırma DMA'nın lehine hafifçe eğik. Küçük aktarımlarda bu
fark önem kazanır: 32 KB yerine 512 bayt taşınsaydı kurulum maliyeti
toplamın içinde ciddi bir pay tutardı. (Kodda `DMA_TRANSFER_SIZE`'ın
512'lik bir sürümü yorum satırı olarak duruyor — hoca bunu denemiş
olmalı.)

**3. `Done` bayrağı `volatile` değil.**

```c
int Done = 0;                      /* volatile yok */
...
while (Done == 0);                 /* main() burada bekliyor */
...
void DmaDoneHandler(...) { Done = 1; }   /* kesme isleyicisi set ediyor */
```

Bayrağı bir kesme işleyicisi değiştiriyor ama derleyici bunu göremez.
Bölüm 81.2'de `Xil_In8`'in tanımındaki `volatile`i anlatırken aynı
tehlikeyi yazmıştım: eniyileme açıkken derleyici `while (Done == 0);`
döngüsünü sonsuz döngüye çevirebilir, çünkü `Done`'un döngü içinde
değişmediğini "görür".

Vitis'in varsayılan hata ayıklama derlemesi `-O0` kullandığı için kod
çalışıyor. Aynı kod `-O2` ile derlenirse kilitlenme riski var. Tek
kelimelik bir düzeltme:

```c
volatile int Done = 0;
```

> **Bir terminoloji düzeltmesi.** Video özeti bu bekleme için
> `while(XDmaPs_IsDone(...) == 0)` yazdığını söylüyor; depodaki kodda
> öyle bir çağrı yok. Gerçek mekanizma karma: tamamlanma bildirimi
> **kesmeyle** geliyor (`DmaDoneHandler`), ama `main()` bir bayrak
> üzerinde dönüyor. Hocanın "burada polling kullandım, gerçek
> sistemlerde kesme olmalı" uyarısı sonuç olarak doğru — işlemci
> gerçekten bloke oluyor — ama bildirim yolu zaten kesme.

## 88.5 CPU döngüsü neden 19 milisaniye?

En çarpıcı rakam bu ve bir ayrıntısı var. Karşılaştırma döngüsü şöyle:

```c
for (i = 0; i < DMA_TRANSFER_SIZE; i++)
    Dst_DDR[i] = Src[i];
```

Tamponlar `unsigned char` dizisi. Yani bu döngü **32.768 kez tek bayt**
kopyalıyor. Ölçülen süreye göre bayt başına 650 MHz'de yaklaşık **377
çevrim**.

377 çevrim tek bir bayt için çok yüksek. Sebebi Bölüm 76.5'te
belgelediğim satırda:

```c
Xil_DCacheDisable();
```

Veri önbelleği kapalı. Yani her bayt okuması ve her bayt yazması
doğrudan DDR'ye gidiyor; hiçbir satır önbellekte tutulmuyor, hiçbir
erişim birleştirilmiyor. DDR gecikmesi bayt başına tam olarak ödeniyor.

Bu iki şey demek:

- Hocanın **260 kat** sonucu gerçek ve ölçülmüş, ama en kötü durumu
  temsil ediyor. Önbellek açık ve kopya `memcpy` ya da 32 bitlik
  sözcüklerle yapılsaydı CPU tarafı kat kat hızlanırdı; fark yine
  büyük kalırdı ama 260 kat olmazdı.
- DMA rakamları da aynı koşuldan etkilenmiyor, çünkü DMA zaten
  önbellekten geçmiyor. Yani önbelleği kapatmak yalnızca CPU tarafını
  cezalandırıyor — karşılaştırma bu yönden de DMA'nın lehine eğik.

Bunu söylemek dersin sonucunu çürütmüyor. DMA gerçekten çok daha
hızlı ve asıl kazanç zaten hızda değil: DMA çalışırken **işlemci
serbest**. `for` döngüsünde 19 milisaniye boyunca başka hiçbir şey
yapılamıyor.

## 88.6 Adres çakışması uyarısı

Hocanın vurguladığı tehlike: DDR'de rastgele bir hedef adres seçmek,
kendi kodunuzun veya verinizin üzerine yazmak demektir.

Kodda bunun izi var:

```c
#define SRC_DDR_MEMORY  XPAR_PS7_DDR_0_S_AXI_BASEADDR + 0x00200000
                        /* pass all code and data sections (2 MB) */
#define DST_DDR_MEMORY  SRC_DDR_MEMORY + 0x00200000
```

Yorum satırı niyeti açıkça söylüyor: kod ve veri bölümlerini atlamak
için DDR'nin başından 2 MB içeriden başla.

İlginç olan şu: bu makrolar dosyanın geri kalanında **hiç
kullanılmıyor.** Aktarımlar `(u32)Src`, `(u32)Dst_DDR` gibi dizi
adresleriyle yapılıyor. Yani hoca önce elle adres hesaplama yolunu
kurmuş, sonra daha güvenli olan diziler yöntemine geçmiş ve makroları
silmemiş.

Diziler yöntemi neden daha güvenli? Çünkü yerleşimi **linker
yapıyor** — Bölüm 86'nın konusu. Linker hangi adreslerin dolu olduğunu
bilir; elle adres seçen programcı bilmez. Bölüm 86.2'de DDR bölgesinin
`0x0010_0000`'dan başladığını, ilk 1 MB'ın linker'a hiç verilmediğini
görmüştük — bunlar tam da elle adres seçenin bilmesi gereken, ama
genellikle bilmediği şeyler.

## 88.7 Sıradaki: AXI CDMA

Hoca bir sonraki derste DMA'yı PS'den alıp **PL içine** koyacaklarını
söylüyor: AXI CDMA (Central DMA) IP'si.

Depoda `ders15/` klasörü hazır: 345 satırlık C kodu, kendi linker
script'i ve block design Tcl'i. Bölüm 76.3'te o tasarımın CDMA'sını
`0x7E20_0000`'de, HP0 segmentini de `DDR_LOWOCM` adıyla 512 MB olarak
zaten görmüştük — yani bu kez HP portu devreye giriyor.

Karşılaştırma noktası da belli: bu bölümdeki 449 MB/s.

---

## Bölüm 88 kaynak notu

- **88.1** — ○ Videoya özgü (IP'ler) + ✔ Dosyadan doğrulandı (adres ve
  boyut `ders14/system.tcl`, `ders14/lscript.ld` ve Bölüm 76.3'teki
  taramadan; üçü de `0x4000_0000` / 32 KB diyor).
- **88.2** — **✔ Kodla doğrulandı.** Tampon tanımları ve doğrulama
  döngüsü `ders14/zynq_psdma_tutorial.c`'den birebir.
  `DMA_TRANSFER_SIZE 32768` kodda.
- **88.3** — ○ **Süreler videoya özgü, doğrulanamadı** (kart yok).
  MB/s değerleri bu sürelerden hesaplandı. `M_AXI_GP0`'ın 32 bit
  olduğu Bölüm 76.4'ten (DS190); 400 MB/s tavanı ve %66 oranı bağımsız
  hesap.
- **88.4** — **✔ Kodla doğrulandı; üç bulgu da depodaki kaynaktan.**
  (1) Zamanlayıcı böleni `333333333.3` kodda dört yerde; doğru değerin
  325 MHz olduğu Bölüm 78.4'teki Tcl bulgusuna dayanıyor; düzeltme
  bağımsız hesaplandı. (2) `XTime_GetTime(&tStart)` çağrısının
  `XDmaPs_Start`'tan sonra geldiği kodda görülebiliyor. (3) `Done`
  bayrağının `volatile` olmadığı 101. satırda. Bu üç tespit de videoda
  yok. **Video özetindeki `XDmaPs_IsDone` çağrısı depodaki kodda
  bulunmuyor.**
- **88.5** — ○ Süre videodan + ✔ Kodla doğrulandı (döngünün bayt bayt
  olduğu ve `Xil_DCacheDisable()` çağrısı kaynaktan). Çevrim başına
  hesap ve önbelleğin karşılaştırmayı eğdiği değerlendirmesi bana ait.
- **88.6** — ○ Videoya özgü (uyarı) + ✔ Kodla doğrulandı (makrolar ve
  kullanılmadıkları). Linker'ın neden daha güvenli olduğu açıklaması
  benim eklemem.
- **88.7** — ○ Videoya özgü + ✔ Bölüm 76.3'teki Tcl taramasından.
