# Bölüm 106 — Clock Tree Synthesis

Yerleştirme bitti, hücreler yerinde. Ama saat sinyali hâlâ tek bir
kaynaktan yüzlerce flip-flop'a doğrudan gidiyor. Saat ağacı sentezi
(Clock Tree Synthesis, CTS) bu dağıtımı dengeli bir ağaca dönüştürüyor.
Bu bölümde videodan (Ders 10) aktarılan ifadeler dersin transkriptiyle
karşılaştırılmıştır.

## 106.1 Neden gerekli: skew ve fan-out ◐

Hocanın iki gerekçesi de doğru ve birbirini tamamlıyor.

**Skew.** Aynı saat kenarının farklı flip-flop'lara farklı anlarda
ulaşmasına skew denir. Saat sinyali çipin bir köşesinden girip tamponsuz
dağıtılırsa yakındaki flip-flop'a önce, uzaktakine sonra ulaşır. Bu fark
setup ve hold paylarını etkiler; büyürse zamanlama ihlaline yol
açabilir. `set_clock_uncertainty` (Bölüm 103.3) ile ayrılan pay, CTS öncesinde henüz bilinmeyen skew'u, ayrıca
jitter'ı ve kestirim hatasını karşılar.

**Fan-out.** Tek bir sürücü, eğim ve kapasitans sınırlarını aşmadan
yüzlerce kapıyı besleyemez; yük büyüdükçe saat kenarları yavaşlar.
OpenLane ayrıca fan-out sayısına `MAX_FANOUT_CONSTRAINT` ile bir üst
sınır koyar ve bunu `base.sdc` içinde `set_max_fanout` olarak uygular
(Bölüm 103.3). Değer PDK yapılandırmasından gelir; OpenLane belgesinde
(`datapoint_definitions.md`, 2023.09.21) varsayılanı 10 olarak geçer.
(Bu sürümün sabitlediği `open_pdks` dd7771c384ed yapılandırmasında da 10
olarak tanımlıdır.) 154 flip-flop'u tek bir sürücüye bağlamak bu değerin
çok üstünde bir yüktür; bu yüzden yük kademelere bölünür. Saat ağacının
nasıl dallanacağına ise CTS kendi ayarlarıyla karar verir (106.4);
videodaki ağaçta 10'dan büyük dallanmalar da görülür (kökte 16 dal, küme
başına 13'e varan flip-flop; 106.3).

## 106.2 "157 satır": 154 flip-flop ve üç bildirim ✔

Videoda `.nl.v` dosyasında `wb_clk_i` aranıyor ve **157 satırda**
bulunuyor. Hoca bunlardan modül başlığını ve giriş bildirimini, ardından
bir de `wire` satırını düşüyor; GUI'de saat ağının sürdüğü flip-flop
sayısını da **154** olarak okuyor ○.

Kitap için OpenLane ile üretilen netlist'te (Bölüm 97.6; hem `2023.09.21`
hem `2024.01.12` sürümünde) aynı arama şu sonucu verir:

```
$ grep -c "wb_clk_i" results/synthesis/i2c_master_top.v
157
```

**Toplam da ayrışım da videodakiyle birebir tuttu** ✔:

| Satır türü | Adet |
|---|---|
| `.CLK(wb_clk_i),` — flip-flop saat bağlantısı | **154** |
| `input wb_clk_i;` | 1 |
| `wire wb_clk_i;` | 1 |
| `module i2c_master_top(wb_clk_i, ...);` — port listesi | 1 |
| **Toplam** | **157** |

Aynı netlist'in `stat` çıktısı (Bölüm 102.5) ve CTS'nin kendi günlüğü
(`Clock net "wb_clk_i" has 154 sinks`) da 154 flip-flop gösterir. Bu sayı
denenen bütün sentez stratejilerinde aynı kaldı.

> **Yöntem notu**
> `grep -c` ile netlist'te sinyal saymak pratik bir alışkanlık, ama
> bildirim satırlarını da sayar; hocanın yaptığı gibi bunlar tek tek
> düşülmelidir. CTS öncesi bu netlist için doğrudan sayım bağlantı
> deseniyle yapılır: `grep -c "\.CLK(wb_clk_i)"`. CTS
> sonrasında flip-flop'lar ağacın ara netlerine bağlandığı için bu desen
> onları bulmaz.

## 106.3 `clkbuf_16`'daki "16" fan-out değil ✔

Videoda merkezdeki tamponun `clkbuf_16` olduğu görülüyor ("16'lı bir
clock buffer") ve çıkışının 16 yere gittiği sayılıyor; alt kademedeki
`clkbuf_8`'lerin ise 8–13 flip-flop sürdüğü gözleniyor. Hoca "8'li" bir
tamponun 12 flip-flop sürmesini, çıkışlarının birden fazla kez kullanılmış
olmasıyla açıklıyor; yani addaki sayı fan-out gibi okunuyor. ○ Aynı okuma
Ders 13'te yineleniyor: `clkbuf_16` için "16 tane çıkış veren" diyor. ○

**Sonek fan-out değil, sürücü gücüdür.** Bölüm 95.5'te anlatılan
`_1/_2/_4/_8` ekinin aynısı. `sky130_fd_sc_hd` kütüphanesindeki `clkbuf`
ailesi:

| Hücre | Genişlik | Alan | `clkbuf_1` katı |
|---|---|---|---|
| `clkbuf_1` | 1,38 µm | 3,75 µm² | 1,0× |
| `clkbuf_2` | 1,84 µm | 5,00 µm² | 1,3× |
| `clkbuf_4` | 2,76 µm | 7,51 µm² | 2,0× |
| `clkbuf_8` | 5,06 µm | 13,76 µm² | 3,7× |
| `clkbuf_16` | 9,20 µm | 25,02 µm² | 6,7× |

Sonek büyüdükçe **hücre genişliyor**, çünkü içindeki transistörler
büyüyor. Kaç yükü sürebileceği bundan etkilenir ama sayıyla eşit
değildir. Karşılaştırma için: `clkbuf_16` tam 25,02 µm² — bir asenkron
resetli flip-flop (`dfrtp_1`) ile aynı alan (Bölüm 95.7).

Kökün 16 dala ayrılması gerçekten de oluyor, ama nedeni hücrenin adı
değil ✔. Kitap için çalıştırılan akışta (A çalıştırması, Bölüm 97.6) CTS
günlüğü ağacın nasıl kurulduğunu satır satır yazar:

```
Clock net "wb_clk_i" has 154 sinks.
 Level 1    Sinks per sub-region: 77
 Level 2    Sinks per sub-region: 39
 Level 3    Sinks per sub-region: 20
 Level 4    Sinks per sub-region: 10
Stop criterion found. Max number of sinks is 15.
Created 17 clock buffers.
Fanout distribution for the current clock = 6:1, 7:2, 8:1, 9:4, 10:2, 11:3, 12:2, 13:1..
```

Günlükteki sink, ağacın ucundaki flip-flop saat girişidir (yaprak).
CTS alanı dört kez ikiye böler: 2 × 2 × 2 × 2 = **16 bölge**. Bölge başına
yaprak sayısı 10'a inince, yani 15 sınırının altına düşünce durur. Kökteki
bir `clkbuf_16`, her bölgede birer tane olmak üzere 16 `clkbuf_8`'i sürer:
1 + 16 = 17 tampon. Dallara düşen flip-flop sayısı 6 ile 13 arasındadır
(`9:4`, dokuz yapraklı dört dal demektir).

Videodaki gözlem böylece birebir yeniden üretildi: kökte `clkbuf_16`, 16
dal, dalların ucunda `clkbuf_8`. Dört çalıştırmada da (iki sürüm, iki çekirdek
boyutu) sonuç aynıydı; yalnızca yaprak dağılımı biraz değişti. 16 sayısı
hücre adındaki 16'dan değil, dört kez ikiye bölmekten gelir: iki kat fazla
flip-flop'u olan bir tasarımda kök yine `clkbuf_16` olur, ama dal sayısı
değişebilir.

## 106.4 Ağacın biçimini belirleyen ayarlar ✔

Videoda gözlenen yapının (kökte `clkbuf_16`, ikinci kademede `clkbuf_8`)
hücre türleri PDK yapılandırmasıyla sınırlanmıştır.

`open_pdks/sky130/openlane/sky130_fd_sc_hd/config.tcl` (`open_pdks`
sürümü 41c0908):

```tcl
set ::env(CTS_ROOT_BUFFER)    sky130_fd_sc_hd__clkbuf_16
set ::env(ROOT_CLK_BUFFER)    sky130_fd_sc_hd__clkbuf_16
set ::env(CLK_BUFFER)         sky130_fd_sc_hd__clkbuf_4
set ::env(CTS_CLK_BUFFER_LIST) "sky130_fd_sc_hd__clkbuf_8 \
                                sky130_fd_sc_hd__clkbuf_4 \
                                sky130_fd_sc_hd__clkbuf_2"
set ::env(CTS_MAX_CAP) 1.53169
```

Aşağıdaki iki sonuç `CTS_ROOT_BUFFER` ve `CTS_CLK_BUFFER_LIST` satırlarından çıkar:

- Bu yapılandırmada kök tampon `clkbuf_16` olarak sabitlenmiştir; bir
  eniyileme sonucu değil, tasarım yapılandırmasıyla değiştirilebilen bir
  varsayılandır.
- Ağaç gövdesinde kullanılabilecek hücreler `clkbuf_8`, `clkbuf_4` ve
  `clkbuf_2` ile sınırlıdır; aralarından hangisinin seçileceğine ve
  ağacın nasıl dallanacağına CTS aracı karar verir. İkinci kademede
  `clkbuf_8` görülmesi CTS'nin bu listeden yaptığı seçimdir.

OpenLane tarafındaki ayarlar (`configuration/cts.tcl`, OpenLane
2023.09.21):

| Değişken | Varsayılan | İşlevi |
|---|---|---|
| `RUN_CTS` | 1 | Aşamayı açar |
| `CTS_SINK_CLUSTERING_SIZE` | **25** | Bir kümedeki azami yaprak sayısı |
| `CTS_SINK_CLUSTERING_MAX_DIAMETER` | 50 µm | Bir kümenin azami fiziksel çapı |
| `CTS_MULTICORNER_LIB` | 1 | Çok köşeli kütüphaneyle çalış |
| `CTS_REPORT_TIMING` | 1 | CTS sonrası STA çalıştır |
| `CTS_CLK_MAX_WIRE_LENGTH` | 0 | Saat teli için azami uzunluk sınırı (0: sınır uygulanmaz) |

Bir tamponun kaç flip-flop süreceğini etkileyen başlıca ayarlar
şunlardır: `CTS_SINK_CLUSTERING_SIZE` (küme başına en fazla 25 yaprak) ve
`CTS_SINK_CLUSTERING_MAX_DIAMETER` (50 µm). Sonuç flip-flop'ların
yerleşimine ve kurulan ağacın topolojisine de bağlıdır. Hücre adındaki
sayı bunlardan biri değildir. `CTS_MAX_CAP` ise CTS'nin karakterizasyon
komutuna (`configure_cts_characterization -max_cap`) azami kapasitans
olarak verilmek üzere tasarlanmıştır. Ancak aynı sürümde
`scripts/openroad/cts.tcl` satır 33'teki `lappend`, değeri komutun
argüman listesine değil `-max_cap` adlı ayrı bir değişkene ekler; bu
yüzden değer komuta ulaşmaz (kaynak koddan okuma ✔, çalıştırılarak
sınanmadı).

Videoda gözlenen 8–13 yaprak ve kitaptaki çalıştırmanın 6–13 yaprağı,
25'lik üst sınırın altındadır: burada dallanmayı belirleyen küme sınırı
değil, 106.3'teki ikiye bölme olmuştur.

## 106.5 CTS'nin `.v` üretmemesi — doğrulandı; netlist'i sonraki adım yazabilir ✔

Videoda hoca CTS sonrası netlist'i açıp tamponların eklendiği hali
görmek istiyor, `results/cts/` altında `.v` bulamıyor ve GUI'ye
dönüyor.

Gözlemi doğru. `scripts/tcl_commands/cts.tcl` (OpenLane 2023.09.21),
satır 40:

```tcl
-save "to=$::env(cts_results),noindex,def,sdc,odb"
```

`results/cts/` dizinine yalnızca **`.def`, `.sdc`, `.odb`** yazılıyor;
netlist listede yok ✔. (`noindex` bayrağı da bu dosyaların Bölüm 98.6'daki
sayı önekini almamasını sağlıyor.)

`PL_RESIZER_TIMING_OPTIMIZATIONS` 1 ise (OpenLane 2023.09.21'de
varsayılanı 1'dir), CTS'den sonra çalışan zamanlama resizer'ı netlist'i
de kaydeder (aynı sürümde, aynı dosyanın 65. satırı):

```tcl
run_openroad_script $::env(SCRIPTS_DIR)/openroad/resizer_timing.tcl \
    -save "to=$::env(cts_tmpfiles),name=$::env(DESIGN_NAME).resized,def,sdc,odb,netlist,powered_netlist"
```

Bu durumda saat tamponlarını ve resizer'ın değişikliklerini içeren
netlist `tmp/cts/` altına `<tasarım>.resized` taban adıyla yazılır — hem
normal hali hem de güç bağlantılarını içeren (powered) hali. Bu satırda
`noindex` bulunmadığı için dosya adının başında Bölüm 98.6'daki sayı
öneki yer alır (`<sayı>-<tasarım>.resized…`).

Bu, Bölüm 98.2'deki tabloyu somutlaştırıyor: `tmp/` "normalde bakılmaz"
ama derin incelemede işe yarayabilir. Yönlendirme bittiğinde
`results/routing/` altında da saat ağacını içeren bir netlist bulunur.

## 106.6 CTS sonrası ne değişir ✔

`run_cts` bittiğinde `CTS_REPORT_TIMING` açıksa STA tekrar çalışıyor
(aynı sürümde `scripts/tcl_commands/cts.tcl` satır 50):

```tcl
run_sta -estimate_placement -no_save $::env(cts_results) -log $::env(cts_logs)/cts_sta.log
```

Bölüm 105.1'deki üç kademeli tablo burada bir satır daha kazanıyor. CTS
sonrasında saat ağacı artık gerçektir: ağaçtaki tamponların gecikmesi
hücrelerden, tellerin gecikmesi yönlendirmeye kadar yerleşimden kestirilerek
hesaplanabilir; tellerin çıkarılmış değerleri yönlendirme sonrasında SPEF ile
gelir.

| Aşama | Saat ağacının gecikmesi | Veri yolu kablo gecikmesi |
|---|---|---|
| Sentez sonrası | Ağaç yok (ideal saat) | Sıfır |
| Yerleştirme sonrası | Ağaç yok (ideal saat) | Tahmini |
| **CTS sonrası** | **Gerçek tamponlar, tahmini tel** | Tahmini |
| Yönlendirme sonrası | Gerçek | Gerçek (SPEF) |

Sayılarla ✔ (A çalıştırması): yerleştirme sonrasında OpenSTA'nın saat kayması
raporu iki flip-flop arasındaki skew'u 0,00 ns gösterir. CTS sonrasında en
büyük skew 0,02 ns, sign-off'ta üç köşenin en kötüsünde 0,03 ns'dir; saatin
kökten flip-flop'a gecikmesi (latency) CTS sonrasında yaklaşık 0,3 ns'dir.
Ağaç dengeli olduğu için gecikme hepsinde neredeyse aynıdır; önemli olan
gecikmenin kendisi değil, farkıdır.

**Setup ve hold raporları ise bu gecikmeyi kullanmıyor ✔.** STA saat ağacını
hesaba ancak SDC'de `set_propagated_clock` varsa katar. `cts.tcl` bu komutu
verir, ama sonraki adımlar kullanıcının SDC dosyasını yeniden okur; ne
hocanın iki satırlık SDC'sinde ne de `2023.09.21` ve `2024.01.12`
sürümlerinin `base.sdc` dosyasında bu komut vardır. Bu yüzden akışın sign-off
raporlarındaki her yolda `clock network delay (ideal)` yazar. Aynı netlist
ve SPEF ile STA iki türlü çalıştırıldı:

| Köşe | Setup payı, ideal / gerçek saat | Hold payı, ideal / gerçek saat |
|---|---|---|
| Hızlı | 8,394 / 8,382 ns | 0,281 / 0,297 ns |
| Tipik | 7,418 / 7,412 ns | 0,454 / 0,473 ns |
| Yavaş | 4,883 / 4,859 ns | 0,920 / 0,958 ns |

Bu küçük ve dengeli ağaçta fark en çok 0,04 ns'dir ve sonucu değiştirmez.
Büyük bir tasarımda değiştirebilir; sign-off SDC'sine
`set_propagated_clock [all_clocks]` eklenmelidir. Caravel şablonunun
sarmalayıcı için verdiği SDC dosyasında bu satır vardır.

CTS'nin bir yan etkisi de var: eklenen tamponlar alan ve güç tüketiyor.
Bu tasarımda 16 `clkbuf_8` (13,76 µm²) ve bir `clkbuf_16` (25,02 µm²)
toplam 245 µm² eder; bu, sentez sonrası 9.298 µm²'lik hücre alanının
(Bölüm 102.5) yaklaşık %2,6'sıdır.

## 106.7 NRE maliyeti ○

Hoca, üretimden sonra bulunan bir hatanın bedelini düğüme göre on
binlerce dolardan milyonlarca dolara kadar veriyor. Maske seti üretimi,
tekrarlanmayan mühendislik maliyetinin (NRE) önemli bir kalemidir; hata
maskeler üretildikten sonra, silikonda bulunursa maske maliyetinin tümü
ya da önemli bir bölümü yeniden ödenir.
130 nm'de bu rakam ileri düğümlerdekinden çok daha düşüktür. Open MPW
turlarında (Bölüm 96) maske maliyeti ayrıca projeler arasında
paylaşılıyor ve sponsor tarafından karşılanıyordu; düğüm maliyetinin
düşüklüğü bunu kolaylaştıran etkenlerden biriydi.

Kitap açısından bu kavram, Bölüm 93.2'de kurulan asimetriye bağlanır:
sign-off adımlarının (Bölüm 108) neden bu kadar çok olduğunun ekonomik
gerekçesi budur.

## 106.8 Bu bölümün sınırları ◐

Netlist sayımı, saat ağacı ve skew değerleri kitap için çalıştırılan
OpenLane akışlarından alınmıştır (Bölüm 97.6). Öteki bilgiler ders
videosuna (○), PDK'nin yapılandırma ve LEF dosyalarına, OpenLane kaynak
koduna ve belgesine dayanır. Videodaki çalışmanın kendi saat ağacı raporu
elde olmadığı için 8–13 aralığı hocanın derste okuduğu değerlerdir (○).
