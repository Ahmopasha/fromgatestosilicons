# Bölüm 106 — Clock Tree Synthesis

Yerleştirme bitti, hücreler yerinde. Ama saat sinyali hâlâ tek bir
kaynaktan yüzlerce flip-flop'a doğrudan gidiyor. Saat ağacı sentezi
(Clock Tree Synthesis, CTS) bu dağıtımı dengeli bir ağaca dönüştürüyor.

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

## 106.2 "157 satır" — toplam aynı, ayrışım büyük olasılıkla farklı ◐

Videoda `.nl.v` dosyasında `wb_clk_i` aranıyor ve **157 satırda**
bulunduğu, bunun "155 flip-flop + 2 wire" olduğu söyleniyor.

Bölüm 102.5'te kitap hazırlanırken Yosys 0.33 ile üretilen netlist'te
aynı arama şu sonucu verir:

```
$ grep -c "wb_clk_i" i2c_master_top.nl.v
157
```

**Toplam birebir tuttu** ✔. Ama ayrışım şöyle:

| Satır türü | Adet |
|---|---|
| `.CLK(wb_clk_i),` — flip-flop saat bağlantısı | **154** |
| `input wb_clk_i;` | 1 |
| `wire wb_clk_i;` | 1 |
| `module i2c_master_top(wb_clk_i, ...);` — port listesi | 1 |
| **Toplam** | **157** |

Kitap hazırlanırken üretilen netlist'te flip-flop sayısı **154**'tür;
157'nin kalan üç satırı input, wire ve modül başlığıdır. Videodaki
netlist farklı bir çalışmadan geldiği için kesin söylenemez, ama 155
sayısı büyük olasılıkla modül başlığı satırının da flip-flop
sayılmasından kaynaklanıyor. Aynı netlist'in `stat` çıktısı da (Bölüm
102.5) 154 flip-flop gösteriyor; iki sayım birbiriyle tutarlı.

> **Yöntem notu**
> `grep -c` ile netlist'te sinyal saymak pratik bir alışkanlık, ama
> bildirim satırlarını da sayar. CTS öncesi bu netlist için daha doğru
> sayım bağlantı deseniyle yapılır: `grep -c "\.CLK(wb_clk_i)"`. CTS
> sonrasında flip-flop'lar ağacın ara netlerine bağlandığı için bu desen
> onları bulmaz.

## 106.3 `clkbuf_16`'daki "16" fan-out değil ✔

Bu bölümün en önemli düzeltmesi.

Videoda merkezdeki tamponun `clkbuf_16` olduğu tespit ediliyor ve
çıkışının "tam 16 farklı yere" dağıldığı söyleniyor; alt kademedeki
`clkbuf_8`'in ise 8–13 flip-flop sürdüğü gözleniyor. Buradan sayının
fan-out anlamına geldiği izlenimi doğuyor. ○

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

Kökün 16 dala ayrılmasının hücre adındaki 16 ile örtüşmesi büyük
olasılıkla rastlantıdır; bu sayılar sonekten çıkarılamaz, ağacın
topolojisine ve kümeleme ayarlarına bağlıdır. 154 flip-flop 16 kümeye
bölündüğünde küme başına ortalama 9,6 yaprak (ağacın ucundaki flip-flop
saat girişi; İngilizce sink) düşer; bu, gözlenen 8–13 aralığıyla
uyumludur.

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

Videoda gözlenen 8–13 yaprak, 25'lik üst sınırın altındadır; kümelerin
çapı videodan okunamadığı için 50 µm kısıtının etkisi bilinmiyor ◐. 154
flip-flop bu ölçüde kümelenirse yaklaşık 12–20 adet ikinci kademe tampon
çıkar (154/13 ≈ 11,8; 154/8 ≈ 19,3). Videodaki 16 dal bu aralığa düşer.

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
sonrası STA'da saat artık ideal kabul edilmez: ağaçtaki tamponların
gecikmesi gerçek hücrelerden hesaplanır. Saat tellerinin ve veri yolu
tellerinin gecikmesi ise yönlendirmeye kadar yerleşimden kestirilir;
tellerin çıkarılmış değerleri yönlendirme sonrasında SPEF ile gelir.

| Aşama | Saat gecikmesi | Veri yolu kablo gecikmesi |
|---|---|---|
| Sentez sonrası | İdeal (sıfır) | Sıfır |
| Yerleştirme sonrası | İdeal (sıfır) | Tahmini |
| **CTS sonrası** | **Gerçek tamponlar, tahmini tel** | Tahmini |
| Yönlendirme sonrası | Gerçek | Gerçek (SPEF) |

CTS'nin bir yan etkisi de var: eklenen tamponlar alan ve güç tüketiyor.
Ağaç iki kademeli ve yaprakları süren ikinci kademe tamponlarının tümü
`clkbuf_8` varsayılırsa, 154 yaprak için 12–20 adet `clkbuf_8` (13,76
µm²) ve bir `clkbuf_16` kabaca 190–300 µm² eder; bu, Bölüm 102.5'te
ölçülen 7.126 µm²'lik toplam hücre alanının (sentez sonrası) yaklaşık
%3–4'üdür. Bu, videoda gözlenen 8–13'lük küme boyutuna (○) dayanan bir
kestirimdir ◐.

## 106.7 NRE maliyeti ○

Hocanın FPGA/ASIC karşılaştırmasında geçen kavram: maske seti üretimi,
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

CTS adımı kitap hazırlanırken çalıştırılmadı. Bölümdeki bilgiler ders
videosuna (○), kitap hazırlanırken Yosys 0.33 ile alınan netlist'e,
PDK'nin yapılandırma ve LEF dosyalarına, OpenLane kaynak koduna ve
belgesine dayanır. Saat ağacının DEF'i, eklenen tampon
sayısı ve `reports/cts/` altındaki skew raporu bu yüzden verilmemiştir;
16 ve 8–13 sayıları videodan alınmıştır (○).
