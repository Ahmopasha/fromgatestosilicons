# Bölüm 92 — Kapanış: Kaynaklardaki Hatalar ve Bu Kitabın Yöntemi

Bu kitap on yedi videodan yazıldı ama yalnızca videolara dayanmadı.
Her bölümün sonundaki kaynak notu, o bölümdeki her iddianın nereden
geldiğini ve nasıl doğrulandığını söylüyor. Bu son bölüm, o notlarda
dağınık duran bulguları tek yerde topluyor.

Amacı ders çıkarmak değil, **kaydı kapatmak**: hangi iddia
doğrulandı, hangisi doğrulanamadı, hangi kaynak yanıldı.

## 92.1 Video özetleri ile depo arasındaki uyuşmazlıklar

Kitabın en somut bulguları bunlar. Sekiz ayrı yerde video özeti ile
depodaki kod birbirini tutmadı; her seferinde depo esas alındı ve
mümkün olan yerlerde çelişki simülasyonla çözüldü.

| # | Bölüm | Özet ne diyor | Depo/doğrulama ne diyor | Nasıl çözüldü |
|---|---|---|---|---|
| 1 | 80.8 | `slv_reg0` = LED, `slv_reg1` = anahtar | **Tam tersi**: `slv_reg0` = anahtar, `slv_reg1` = LED | AXI4-Lite testbench yazıldı, özetin iddiası sınandı ve yanlışlandı |
| 2 | 76.3 | DDR "1 GB" | **512 MB** | DS190, Tcl (`0x1FFFFFFF`), linker script ve `PCW_DDR_RAM_HIGHADDR` — dört bağımsız kaynak |
| 3 | 90.3 | "256 bayt" gönderiliyor | **256 sözcük = 1.024 bayt** | `iTxSetLen(256 × 4)` çağrısı kaynakta |
| 4 | 80.1 | IP adı `led_switch`, port `switch_i` | `mba_ledsw`, port `sw_i` | Depodaki dosya adları |
| 5 | 83.1 | IP adı `uart_axi_full` | `uart_axifull` | Depodaki dosya adları |
| 6 | 88.4 | Bekleme `XDmaPs_IsDone(...)` ile | Öyle bir çağrı **yok**; kesme işleyicisi bir bayrak set ediyor, `main()` bayrak üzerinde dönüyor | Kaynak okundu |
| 7 | 90.3 | `XLlFifo_TxSetLen`, `XLlFifo_Write` | `XLlFifo_iTxSetLen`, `XLlFifo_TxPutWord`, `XLlFifo_iTxVacancy` | Kaynak okundu |
| 8 | 84.6 | Boot pinleri "MIO 2–8" | ZedBoard'da yalnızca MIO[6:2] jumper'lı; **boot aygıtını sadece MIO[5:3] seçer** | ZedBoard Hardware User's Guide |

Birinci satır en önemlisi. Özete güvenen biri C kodunu yanlış adrese
yazar, devre çalışmaz ve hatayı yazılımda arar — oysa hata başlangıç
varsayımındadır.

Ve o satırın ayrıca **üç bağımsız teyidi** oldu: depodaki kullanıcı
mantığı (Bölüm 80.5), bu ortamda yazılan testbench (Bölüm 80.7) ve hocanın
kendi UVVM testbench'i (Bölüm 82.9). Üstüne, Ders 7 özeti aynı konuda
Ders 6 özetinin tersini söyleyerek kendi kendini yanlışladı (Bölüm 81.5).

**Metodolojik sonuç:** aynı aracın aynı seri için ürettiği iki özet
birbiriyle çelişebiliyor. Çelişkiyi çözen şey ne birinci özet ne
ikincisiydi — koştu ve sonucu görüldü.

## 92.2 Video ile araç yapılandırması arasındaki farklar

Bunlar "hata" değil; farklı şeylerin farklı yerlerde ölçülmesinden
doğan ayrımlar. Ama sonuç hesaplarını etkiledikleri için kaydedildi.

| Bölüm | Konu | Videoda | Depoda / belgede |
|---|---|---|---|
| 78.4 | APU frekansı | 666,67 MHz (çipin -1 sınıfı tavanı) | **650 MHz** (`PCW_APU_PERIPHERAL_FREQMHZ`) |
| 85.2 | Araç sürümü | 2020.1 | `.xsa` bitstream başlığı: **2094.1**, 15.01.2023 |
| 89.5 | Scatter-gather | Değiniliyor | Tasarımda **kapalı** (`C_INCLUDE_SG {0}`) |
| 89.2 | "Kesme kurulmalı" | Öneri olarak veriliyor | `XAxiCdma_IntrEnable` kodda **zaten var**; eksik olan beklemenin kaldırılması |

Birinci satırın bedeli ölçülebilir çıktı. Bölüm 78.4'te "başarım hesabı
yapılacaksa doğru payda 650 MHz'dir, o bölümlerde tekrar gerekecek"
diye not düşmüştüm; on bölüm sonra Ders 14 ve 15'in kodunda
zamanlayıcı bölenini `333333333.3` (yani 666,67/2) olarak buldum. Bu,
bildirilen bütün sürelerin gerçeğinden **%2,6 kısa** olması demek.

## 92.3 Depodaki kodda bulunan sorunlar

Üç tanesi gerçek, tekrarlanabilir bulgu. Hiçbiri dersin sonucunu
çürütmüyor, ama kodu başka bir ortamda kullanacak birini doğrudan
ilgilendiriyor.

**1. `ders9` GHDL'de simülasyon anında çöküyor (Bölüm 83.6).**

```vhdl
signal aw_wrap_size : integer;      -- baslangic degeri yok
```

Başlangıç değeri verilmemiş bir `integer` sinyal `integer'left` ile
başlar; sıfırıncı anda `to_unsigned(-2147483648, 10)` sınır ihlaline
yol açıyor. İki satırlık düzeltme (`:= 0`) yetiyor ve simülasyon sonuna
kadar koşuyor. Kod Vivado'nun kendi şablonundan geldiği ve XSIM'de
sorun çıkarmadığı için bu bir simülatör katılık farkı — ama açık kaynak
araçlarla çalışan herkes bu duvara çarpar.

**2. `Done` bayrağı `volatile` değil (Bölüm 88.4).**

```c
int Done = 0;                            /* volatile yok */
while (Done == 0);                       /* main() burada bekliyor */
void DmaDoneHandler(...) { Done = 1; }   /* kesme isleyicisi set ediyor */
```

Vitis'in varsayılan `-O0` hata ayıklama derlemesinde çalışıyor; `-O2`
ile derleyici döngüyü sonsuz döngüye çevirebilir. Tek kelimelik
düzeltme. Bölüm 81.2'de `Xil_In8`'in tanımındaki `volatile`i anlatırken
aynı tehlikeyi yazmıştım — burada karşılığı çıktı.

**3. `ders17` işaretli/işaretsiz karma davranıyor (Bölüm 91.6).**

`(-2) × 3` sonucu −6 değil, `0x00000002FFFFFFFA`. Toplama ve çıkarma
elle işaret genişletildiği için işaretli davranıyor; çarpmada böyle bir
müdahale olmadığı için işaretsiz kalıyor. Kökeni `std_logic_unsigned`
kullanımı. Videoda operandların işaretli olduğu iddia edilmediği için
spesifikasyon ihlali değil, ama IP'yi kullanacak birinin bilmesi
gereken bir davranış.

Ayrıca `ders18/tb_coprocessor_axistream_v1_0.vhd` **tamamlanmamış**
(Bölüm 91.9): varlık adı uyuşmuyor, iki sabit bildirilmemiş ve DUT'un
AXI4-Lite portları hiç bağlanmamış. Çekilmemiş bir dersin taslağı
olduğu için bilinçli olarak tamamlanmadı.

## 92.4 Kart olmadan doğrulanamayanlar

Dürüstlük gereği bu listenin de yazılması gerekiyor. Kitaptaki şu
iddialar **yalnızca videoya dayanıyor** ve bu ortamda sınanamadı:

- Bölüm 88.3 ve 89.3'teki bütün süre ölçümleri (73 µs, 85 µs, 125 µs,
  19.000 µs). Bunlardan hesaplanan MB/s değerleri de aynı ölçüde
  kaynağına bağlı.
- Bölüm 90.5'teki ILA dalga formu gözlemleri.
- Bölüm 81.4'teki 49 LUT rakamı (146 flip-flop RTL'den doğrulandı, LUT
  eşlemesi GHDL'in yapmadığı bir iş).
- Bölüm 85.5'teki QSPI jumper kombinasyonu (`100`). SD kombinasyonu
  (`110`) kart kılavuzundan doğrulandı; QSPI değeri videodan alınıp
  standart kodlamayla tutarlılık kontrolünden geçirildi, birincil bir
  tablodan okunmadı.
- Bölüm 87.7'deki bellek pazarı ciro payı. Sayı yıllara göre ciddi
  dalgalandığı için tek bir değer olarak aktarılmadı.
- Bütün Vivado sentez/implementation raporları ve kart üzerinde
  çalıştırma gösterimleri.

Buna karşılık, kart gerektirmeyen her şey doğrulandı.

## 92.5 Bu kitapta fiilen ne koşturuldu?

| Ne | Nerede |
|---|---|
| Ders 3'ün tasarımı (yeniden kurulmuş) + iki sürümün sentez karşılaştırması | Bölüm 77.2, Ek I.1 |
| Xilinx'in gerçek `xgpio.c` sürücüsü, sahte yazmaç bloğuna karşı | Bölüm 79.3, Ek I.2 |
| `ders6` custom AXI4-Lite IP + kendi AXI4-Lite master testbench'im | Bölüm 80.7, Ek I.3 |
| Aynı IP üzerinde çevrim çevrim el sıkışma izi | Bölüm 82.3 |
| Aynı IP üzerinde bayt yazma (WSTRB) sınaması | Bölüm 81.3 |
| Hocanın AXI-Lite UVVM testbench'i (`apis_anatolia`) | Bölüm 82.9 |
| Hocanın AXI4-Full UVVM testbench'i + bulunan hatanın düzeltilmesi | Bölüm 83.7, Ek I.4 |
| `ders17` AXI-Stream yardımcı işlemci + kendi testbench'im | Bölüm 91.5, Ek I.5 |
| `.xsa` arşivinin açılıp `ps7_init.c`'nin ayrıştırılması | Bölüm 85.2–85.3 |
| Bütün `.tcl` betiklerinin taranması (adres, port, saat, genişlik) | Bölüm 76.3–76.4, 78.2–78.4, 89.3 |

Kaynak notlarındaki 137 maddenin dağılımı:

| Seviye | Sayı | Oran |
|---|---|---|
| ✔ Kod, dosya, betik ya da araçla doğrulandı | 61 | %45 |
| ◐ Üretici belgesi ya da kart kılavuzuyla doğrulandı | 16 | %12 |
| ○ Yalnızca videoya dayanıyor | 49 | %36 |
| Kitaba eklenen açıklama, tablo ya da değerlendirme | 11 | %8 |

Üçüncü satırın büyüklüğü bir kusur değil. Hocanın sözlü katmanı —
uyarıları, sektörel gözlemleri, canlı çözdüğü tıkanmalar, "bunu geç
fark ettim" itirafları — başka hiçbir yerde yazılı değil ve serinin en
değerli kısmı büyük ölçüde orada. Önemli olan okuyucunun hangisini
okuduğunu bilmesi.

## 92.6 Kitabın kendi içinde kurduğu bağlar

Konu bazlı düzenin karşılığı, bir bölümde bulunan şeyin başka bir
bölümde açıklayıcı olması. En belirgin örnekler:

- **İki osilatör → ILA tuzağı.** Bölüm 77.5'te ZedBoard'un PS ve PL için
  ayrı osilatörleri belgelendi. Bölüm 90.4'te ILA'nın neden görünmediği
  tam olarak bununla açıklandı: saat PS'ten geliyor, PS boot etmeden
  saat yok.
- **385 satırlık Tcl → 204 yazmaç yazması.** Bölüm 78.2'de Vivado'nun PS
  yapılandırma satırları sayıldı; Bölüm 85.3'te `.xsa` içindeki
  `ps7_init.c` ayrıştırılıp bunların FSBL tarafından donanıma nasıl
  yazıldığı gösterildi.
- **Linker script → ölçüm düzeneği.** Bölüm 86.4'te `.mba_ocm_section`
  ve `.mba_bram_section` bulundu ve "bu, Ders 14–15'in terazisi"
  denildi; Bölüm 88.2 ve 89.2'de fiilen öyle kullanıldıkları görüldü.
- **650 MHz → %2,6'lık ölçüm sapması.** Bölüm 78.4'te not düşüldü,
  Bölüm 88.4'te karşılığı bulundu.
- **`volatile` → `Done` bayrağı.** Bölüm 81.2'de kural yazıldı, Bölüm 88.4'te ihlali bulundu.
- **32 bit × 100 MHz = 400 MB/s.** Bölüm 82.3'te simülasyondan, Bölüm 88.3'te GP0'dan, Bölüm 89.3'te CDMA'dan — aynı tavan üç kez.
- **AD7960'ın 90 Mbit/s'i → AXI-Stream.** Bölüm 75.6'da "bunu bir `for`
  döngüsü karşılayamaz" denildi; Bölüm 90.2'de protokolün karşılığı
  geldi.

## 92.7 Serinin öğrettiği şey

Kitap boyunca aynı fikir üç kez, üç farklı ölçekte tekrarlandı:

| Bölüm | Neyden kurtarıldı | Nasıl |
|---|---|---|
| 4 | İşlemci **hiç kullanılmadı** | Saf PL tasarımı, 10 ns gecikme |
| 14–16 | İşlemci **veri taşımaktan** kurtarıldı | DMA |
| 18 | İşlemci **hesaplamaktan** kurtarıldı | Yardımcı işlemci |

Bölüm 74.2'de FPGA'in evrimi için kurulan cümle bunların hepsini
kapsıyor: *sık kullanılan ve genel amaçlı mantıkla verimsiz gerçeklenen
bir işlev varsa, onu donanıma çevir.* LUT'lardan BRAM ve DSP'ye geçiş
bu cümleydi; Zynq'in içine gömülü ARM çekirdeği bu cümleydi; DMA ve
yardımcı işlemci de aynı cümle.

Ve Bölüm 81.8'de üçlemenin sonunda söylenen şey kitabın tamamı için
geçerli kaldı: **en iyi yöntem yok, işe uygun olan var.** Bölüm 89'da
CDMA'nın PS DMA'ya yenilmesi bunun en net örneği — kaybetmesinin sebebi
kötü olması değil, 32 bitte kurulmuş olmasıydı.

## 92.8 Serinin durumu

Oynatma listesi Ders 17'de bitiyor (23 Ağustos 2023). Hocanın videonun
sonunda duyurduğu Ders 18 — bu IP'nin ModelSim ve UVVM ile
doğrulanması — çekilmemiş; yalnızca tamamlanmamış testbench'i depoda
duruyor.

Yani bu kitap, yayınlandığı haliyle serinin tamamını kapsıyor.

---

## Bölüm 92 kaynak notu

Bu bölümdeki bütün tablolar kitabın kendi bölümlerinden derlendi;
her satır ilgili bölüme atıf veriyor ve orada kendi kaynak notunu
taşıyor. Doğrulama seviyesi dağılımı, kaynak notlarındaki 137 maddenin
programatik olarak sayılmasıyla elde edildi. Yeni bir iddia
içermiyor.

---
