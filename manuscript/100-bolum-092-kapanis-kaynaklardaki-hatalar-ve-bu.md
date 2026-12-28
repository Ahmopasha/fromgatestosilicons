# Bölüm 92 — Kapanış: Kaynaklardaki Hatalar ve Bu Kitabın Yöntemi

Bu kısım (Bölüm 74–92) on yedi videoya dayanır, ancak yalnızca videolarla yetinmez.
Her bölümün sonundaki kısa not, o bölümün dayandığı dersi ve doğrulama düzeyini belirtir.
Bu son bölüm, öne çıkan noktaları tek yerde toplar.

Amacı öncelikle **kaydı kapatmak**: hangi bilginin koda ya da belgeye, hangisinin yalnızca videoya dayandığını ve kaynakların nerede ayrıştığını göstermek. Sonda bölümler arasındaki bağlar ve serinin ana fikri kısaca özetlenir.

## 92.1 Kolay karıştırılan noktalar

Aşağıdaki tablo, bu kısımda kolay karıştırılan noktaların doğru değerlerini ve geçtikleri bölümleri verir.

| Konu | Doğru değer | Bölüm |
|---|---|---|
| `mba_ledsw` IP'sinin yazmaç eşlemesi (AXI4-Lite) | `slv_reg0` (0x00) anahtarları, `slv_reg1` (0x04) LED'leri taşır; eşleme IP'nin kullanıcı mantığında görülür | 80.5, 81.2 |
| DDR kapasitesi | ZedBoard'da 512 MB DDR vardır; 1 GB, DDR için ayrılan azami adres alanıdır | 76.3 |
| FIFO'ya gönderilen veri | 256 sözcük = 1.024 bayt | 90.3 |
| AXI4-Lite IP'sinin adı | IP `mba_ledsw`, port `sw_i` | 80 |
| AXI4-Full IP'sinin adı | `uart_axifull` | 83 |
| PS DMA'nın tamamlanması | Kesme işleyicisinin kurduğu `Done` bayrağıyla izlenir | 88.4 |
| FIFO işlevleri | `XLlFifo_iTxSetLen`, `XLlFifo_TxPutWord`, `XLlFifo_iTxVacancy` | 90.3 |
| Boot pinleri | Açılışta örneklenen mod pinleri MIO[8:2]'dir; boot aygıtını yalnızca MIO[5:3] seçer | 84.6 |

Birinci satır en önemlisi. Eşlemeyi ters varsayan biri C kodunda LED verisini yanlış adrese yazar, anahtarları da yanlış adresten okur; LED'ler beklendiği gibi yanmaz. Böyle bir durumda ilk denetlenecek şey, kodun dayandığı yazmaç eşlemesidir.

## 92.2 Video ile araç yapılandırması arasındaki farklar

Bunlar "hata" değil; videoda söylenen ile depodaki yapılandırma ya da kod arasındaki farklar. İlk ikisi farklı zamanlarda kurulmuş tasarımlardan doğuyor, ama birincisi ölçüm sonuçlarını etkiler.

| Bölüm | Konu | Videoda | Depoda / belgede |
|---|---|---|---|
| 78.4 | APU frekansı | Ders 3–4'ün tasarımında 666 MHz | Ders 14 ve sonrasında **650 MHz** (`PCW_APU_PERIPHERAL_FREQMHZ`) |
| 85.2 | Araç sürümü | İlk derslerde 2020.1, Ders 14'ten itibaren 2021.1 | `.xsa` dosyası: **2021.1**, 15.01.2023 |
| 89.2 | "Kesme kurulmalı" | Öneri olarak veriliyor | `XAxiCdma_IntrEnable` kodda **zaten var**; eksik olan, aktarım bitene kadar süren meşgul beklemenin (`while (!Done && !Error);`) kaldırılması |

Ders 14 ve 15'in tasarımlarında APU, Tcl'de 650 MHz'e ayarlıdır (Bölüm 78.4).
Bölüm 88 ve 89'daki kod ise zamanlayıcı bölenini 666,67 MHz'e göre (`333333333.3`, yani 666,67/2) alır; bu nedenle süreler olduğundan kısa bildirilir (Bölüm 88.4).
Gerçek süreler, bu bölenle hesaplanıp bildirilen sürelerden yaklaşık %2,6 uzundur (666,67 / 650 ≈ 1,026).

## 92.3 Depodaki kodda bulunan sorunlar

Beş bulgu öne çıkıyor. Hepsi kod okunarak saptandı, sonra çalıştırılarak ya da derleyici çıktısına bakılarak doğrulandı; kodu yeniden kullanacak ya da değiştirecek birini doğrudan ilgilendiriyor.

**1. `ders9`'da iki sinyalin başlangıç değeri yok (Bölüm 83.6).**

```vhdl
signal aw_wrap_size : integer;      -- baslangic degeri yok
signal ar_wrap_size : integer;      -- baslangic degeri yok
```

Başlangıç değeri verilmemiş bir `integer` sinyal `integer'left` ile başlar.
Bu negatif değer `to_unsigned`'ın `natural` parametresine uymadığı için simülasyon GHDL'de sıfırıncı anda sınır hatasıyla durur.
İki bildirime `:= 0` eklemek hatayı giderir; hocanın testbench'i bundan sonra hatasız tamamlanır. Bildirimler Vivado'nun kendi şablonundan gelir.

**2. `ders14`'te `Done` bayrağı `volatile` değil (Bölüm 88.4).**

```c
int Done = 0;                            /* volatile yok */
while (Done == 0);                       /* main() burada bekliyor */
void DmaDoneHandler(...) { Done = 1; }   /* kesme isleyicisi set ediyor */
```

Vitis'in varsayılan `-O0` hata ayıklama derlemesinde çalışması beklenir; `-O2` ile ARM GCC 13.2, `Done` değerini döngüde yeniden okumayan bir sonsuz döngü üretiyor.
Düzeltme tek sözcüktür: `volatile int Done = 0;`
Bölüm 81.2'de anlatılan tehlikenin örneği budur.
Aynı eksik Bölüm 89.2'deki kodda da vardır; orada döngü `Error` bayrağını da okuduğu için iki bildirimin de `volatile` olması gerekir.

**3. `ders17` aritmetiği işaretsizdir (Bölüm 91.6).**

`(-2) × 3` için simülasyonda çıkan değer −6 değil, `0x00000002FFFFFFFA`'dır.
Toplama ve çıkarmada, sonuç işaretli 32 bit aralığına sığdığı sürece alt 32 bit işaretli okunabilir (Bölüm 91.6).
2'ye tümleyen gösterimde üç işlemin de alt 32 biti işaretli ve işaretsiz yorumda aynıdır; örnekteki alt 32 bit `0xFFFFFFFA`, yani −6'dır.
Fark, 64 bitlik çarpımın üst 32 bitindedir: işaretli çarpımda `0xFFFFFFFF` olması gerekirken `0x00000002` çıkar; bu yüzden operandlardan en az biri negatifken 64 bitlik çarpım sonucu genel olarak işaretli sayı gibi okunamaz; iki operand da negatif değilse sonuç iki yorumda aynıdır.
Çarpmanın işaretsiz kalması `std_logic_unsigned` kullanımından gelir. Videoda operandların işaretli olduğu iddia edilmediği için
spesifikasyon ihlali değil, ama IP'yi kullanacak birinin bilmesi
gereken bir davranış.

**4. `ders17` akış denetimi (Bölüm 91.3).**

Alıcı durakladığında veri kaybolur ve yinelenir: çevrimlerin %30'unda duraklayan bir alıcıyla 1.000 verinin 480'i kayboldu, 153'ü iki kez geldi.
Hazır olmak için `tvalid`'i bekleyen bir alıcıyla ise IP kilitlenir (Bölüm 91.9). Düzeltilmiş hâli Bölüm 91.10'dadır; aynı sınamada kayıp ve yineleme olmaz.

**5. AXI4-Lite iskeleti bir okuma yanıtını yitirebiliyor (Bölüm 82.8).**

İlk okumanın yanıtı alınmadan ikinci bir okuma adresi verilirse iskelet iki adresi de kabul eder, ama tek yanıt döndürür. Kusur hocanın kodunda değil, Vivado'nun ürettiği şablondadır; `ders6` IP'si bu şablonu kullanır. Bölüm 82.8'deki tek satırlık değişiklik bunu giderir.

Daha küçük bir bulgu: `ders15` linker script'i `Dst_BRAM`'i tanımsız bir bellek bölgesine yolluyor (Bölüm 86.4).

Ayrıca `ders18/tb_coprocessor_axistream_v1_0.vhd` **tamamlanmamış** (Bölüm 91.9): varlık adı uyuşmuyor, dört sabit bildirilmemiş, iki değişkene `<=` ile atama yapılmış ve DUT'un AXI4-Lite portları bağlanmamış.
Kitap için tamamlandı ve çalıştırıldı; sonuçları aynı bölümdedir.

## 92.4 Kart olmadan doğrulanamayanlar

Dürüstlük gereği bu listenin de yazılması gerekiyor.
Bu kısımdaki şu bilgiler **yalnızca videoya dayanır**; kart ve araçlar olmadan sınanamadı:

- Bölüm 88.3 ve 89.3'teki bütün süre ölçümleri (PS DMA: DDR → DDR 73 µs, DDR → OCM 70 µs, DDR → BRAM 125 µs; AXI CDMA: DDR → DDR 85 µs, 64 bitlik kurulumda yaklaşık 40 µs; CPU `for` döngüsü: DDR → DDR 19.000 µs). Bunlardan hesaplanan MB/s değerleri de aynı ölçüde
  kaynağına bağlı.
- Bölüm 90.5'teki ILA dalga formu gözlemleri.
- Bölüm 81.4'teki 49 LUT rakamı (aynı yerdeki 146 flip-flop bu listeye girmez; RTL'den ve Yosys'ten sayılmıştır).
- Bölüm 87.7'deki, belleğin yarı iletken cirosundaki payının büyük olduğu değerlendirmesi; sayı verilmemiştir.
- Bütün Vivado sentez/implementation raporları ve kart üzerinde
  çalıştırma gösterimleri.

Vivado, Vitis ve kart kullanılmadı: Vivado ve Vitis, AMD hesabı isteyen, onlarca gigabaytlık kurulumlardır; kart ise fiziksel olarak gerekir. C kodları bunun yerine açık kaynak derleyici ve QEMU ile, donanım kodları GHDL ile çalıştırıldı (Ek H.5).
Hocanın sözlü uyarıları, sektör gözlemleri ve canlı çözdüğü sorunlar da yalnızca videoya dayanır (Bölüm 92.5).
Bunların dışındaki bilgiler için her bölümün doğrulama düzeyi kendi sonundaki notta belirtilir.

## 92.5 Neyin neye dayanarak incelendiği

| Ne | Dayanak | Nerede |
|---|---|---|
| Bölüm 77'nin tasarımı | Depoda kodu yok; videodaki anlatıma göre yazılan kod GHDL ile çalıştırıldı, Yosys ile sentezlendi | Bölüm 77.2 |
| Xilinx'in `xgpio.c` sürücüsü | Masaüstünde sahte yazmaçlarla çalıştırıldı | Bölüm 79.3 |
| `ders6` AXI4-Lite IP'si | GHDL ile çalıştırıldı (kitabın testbench'i), Yosys ile sentezlendi | Bölüm 80, 81.4 |
| Aynı IP'de el sıkışma ve bayt yazma (WSTRB) | GHDL ile çalıştırıldı | Bölüm 81.3, 82.3, 82.8 |
| `ders9` AXI4-Full IP'si | GHDL ile çalıştırıldı; ayrıca 1.200 rastgele burst | Bölüm 83 |
| Hocanın UVVM testbench'leri | GHDL ve UVVM ile çalıştırıldı | Bölüm 82.9, 83.7 |
| `ders14` C kodu | ARM GCC ile derlendi, QEMU'da çalıştırıldı (süreler hariç) | Bölüm 88 |
| `ders15` ve `ders16` C kodları | QEMU'da, PL'deki IP'lerin kitap için yazılan yazılım modeliyle çalıştırıldı; hız ölçülmedi | Bölüm 89.2, 90.3 |
| `ders17` AXI-Stream yardımcı işlemcisi | GHDL ile çalıştırıldı; akış denetimi düzeltilip yeniden sınandı | Bölüm 91 |
| `ders18` testbench'i | Kitap için tamamlandı, GHDL ve UVVM ile çalıştırıldı | Bölüm 91.9 |
| `.xsa` arşivi | Açılıp `ps7_init.c` içindeki yazmalar sayıldı | Bölüm 85.2–85.3 |
| `.tcl` betikleri | Bir programla tarandı: adres, port, saat, genişlik | Bölüm 76.3–76.4, 78.2–78.4, 89.3 |
| Üretici belgeleri ve belirtimler (başlıca DS190, UG585 ve ZedBoard Hardware User's Guide) | İlgili bilgiler belgeden doğrulandı | Bölüm 75–79, 81–87 ve 89 (ayrıntı bölüm sonu notlarında) |
| Testbench çekirdekleri | Tamamı ve çıktıları kitabın deposunda | Ek I, `dogrulama/kisim-4` |

Bölüm sonu notlarındaki doğrulama düzeyleri: ✔ kodla (çalıştırıldıysa "çalıştırılarak" diye yazılır), ◐ betikten ya da belgeden doğrulandı; ○ videoya özgü.

Hocanın videoda sözlü olarak verdiği uyarılar, sektör gözlemleri ve canlı çözdüğü sorunlar yalnızca videoya dayanır (○).
Önemli olan, okurun hangi düzeydeki bilgiyi okuduğunu bilmesidir.

## 92.6 Kısmın kendi içinde kurduğu bağlar

Bölümler ders sırasını izlese de bir bölümde görülen nokta çoğu zaman başka bir bölümdeki durumu açıklar. En belirgin örnekler:

- **PS saati → ILA tuzağı.** Bölüm 90'daki tasarımda ILA'nın saati PS'nin ürettiği `FCLK_CLK0`'dır; PS yapılandırılmadan bu saat çalışmaz, ILA da görünmez (Bölüm 90.4). PS ve PL'nin ayrı osilatörleri (Bölüm 77.5) bunun arka planıdır.
- **PS yapılandırması → `ps7_init.c`.** Tcl'deki PS ayarları, açılışta FSBL'nin uyguladığı yazmaç yazmaları olarak `ps7_init.c` dosyasına yansır. Bölüm 78.2'de PS yapılandırmasında yaklaşık 385 Tcl satırı sayıldı; Bölüm 85.3'te `ps7_init.c` içindeki, 3.0 silikon revizyonuna ait beş dizide 204 yazmaç yazması sayıldı. İki sayı birebir karşılık değildir.
- **Linker script → ölçüm düzeneği.** Bölüm 86.4'te görülen `.mba_ocm_section` ve `.mba_bram_section` bölümleri, Bölüm 88.2'deki kodda hedef tamponlarını OCM'ye ve BRAM'a yerleştirmek için kullanılır; Bölüm 89.2'nin kodunda da tanımlıdır, ama aktarımlar sabit adreslere yapılır.
- **666 ve 650 MHz → %2,6'lık ölçüm sapması.** Bölüm 78.4'te not düşüldü,
  Bölüm 88.4'te karşılığı bulundu.
- **`volatile` → `Done` bayrağı.** Bölüm 81.2'de kural yazıldı, Bölüm 88.4'te ihlali bulundu.
- **32 bit × 100 MHz = 400 MB/s.** Bu tavan Bölüm 88.3'te M_AXI_GP0, Bölüm 89.3'te CDMA'nın master portu için geçerlidir. Bölüm 82.3'teki yaklaşık 133 MB/s, aynı değerin işlem başına 3 çevrime bölünmesidir.
- **AD7960'ın 90 Mbit/s'i → AXI-Stream.** Bölüm 75.6'da, kesintisiz gelen örnekleri bir `for` döngüsüyle toplamanın işlemciyi sürekli meşgul edeceği ve örnek kaçırma riski doğuracağı anlatıldı; Bölüm 90.2'deki AXI-Stream bu tür sürekli veri akışı için tasarlanmış protokoldür.

## 92.7 Serinin öğrettiği şey

Bu kısım boyunca aynı fikir üç kez, üç farklı ölçekte tekrarlandı:

| Bölüm | İşlemci | Nasıl |
|---|---|---|
| 77 | **Hiç kullanılmadı** | Saf PL tasarımı, gecikme en çok bir saat çevrimi (10 ns) |
| 87–89 | **Veri taşımaktan** kurtarıldı | DMA |
| 91 | **Hesaplamaktan** kurtarıldı | Yardımcı işlemci |

Bölüm 88 ve 89'daki örnek kodlarda işlemci veriyi kendisi taşımaz, ama aktarım bitene kadar döngüde bekler; onu başka işe ayırmak için bu beklemenin de kaldırılması gerekir (Bölüm 92.2).

Bölüm 74.2'de FPGA'nın evrimi için kurulan cümle tablodaki üç durumu da kapsıyor: *sık kullanılan ve genel amaçlı mantıkla verimsiz gerçeklenen bir işlev varsa, onu sert (hard) bloğa çevir.* LUT'lardan BRAM ve DSP'ye geçiş
bu cümleydi; Zynq'in içine gömülü ARM çekirdeği bu cümleydi.
DMA ve yardımcı işlemcide aynı düşünce bu kez işlemcinin yüküne uygulanır: genel amaçlı işlemcinin verimsiz yaptığı iş donanıma aktarılır.

Ve Bölüm 81.8'in sonunda söylenen şey bu kısmın tamamı için geçerli kaldı: **en iyi yöntem yok, işe uygun olan var.**
Bölüm 89'daki DDR → DDR ölçümünde CDMA'nın, bu aktarımda M_AXI_GP0'dan geçmeyip PS içindeki 64 bitlik yolu kullanan PS DMA'nın gerisinde kalması, sonucun yalnızca seçilen yönteme değil, nasıl kurulduğuna da bağlı olduğunu gösterir.
Fark, CDMA'nın 32 bit genişlikte kurulmasından kaynaklanıyor: hoca 64 bitlik kurulumda sürenin yaklaşık yarıya, 40 µs dolayına indiğini söylüyor ○ (Bölüm 89.3, 89.6).

## 92.8 Serinin durumu

Oynatma listesi, 23 Ağustos 2023'te yayımlanan Ders 17 ile biter.
Ders 17 videosunun sonunda duyurulan Ders 18 (Bölüm 91'deki AXI-Stream yardımcı işlemcisinin ModelSim ve UVVM ile doğrulanması) oynatma listesinde yoktur; depodaki `ders18` klasöründe tamamlanmamış bir testbench bulunur (Bölüm 91.9).

Yani bu kısım, serinin oynatma listesindeki on yedi videonun tamamını kapsıyor.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisini ele alan Kısım IV'ün önceki bölümlerinden (74–91) derlenmiştir; bölümlerin dayandığı dersler ve doğrulama düzeyleri kendi sonlarındaki notlarda belirtilir. Vivado, Vitis ve kart kullanılmadı; kart ölçümleri videodan aktarılmıştır (○).*
