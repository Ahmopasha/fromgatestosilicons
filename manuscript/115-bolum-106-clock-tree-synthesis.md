# Bölüm 106 — Clock Tree Synthesis

Yerleştirme bitti, hücreler yerinde. Ama saat sinyali hâlâ tek bir
kaynaktan yüzlerce flip-flop'a doğrudan gidiyor. CTS bu dağıtımı
dengeli bir ağaca dönüştürüyor.

## 106.1 Neden gerekli: skew ve fan-out ○

Hocanın iki gerekçesi de doğru ve birbirini tamamlıyor.

**Skew.** Saat sinyali çipin bir köşesinden girip tamponsuz dağıtılırsa
yakındaki flip-flop'a önce, uzaktakine sonra ulaşır. Bu fark tasarımın
setup/hold hesabını bozar — Ders 7'deki `set_clock_uncertainty` (Bölüm 103.3) tam olarak bu belirsizliğe karşı ayrılan paydır.

**Fan-out.** Tek bir sürücü yüzlerce kapıyı besleyemez. OpenLane bunun
sayısal sınırını `MAX_FANOUT_CONSTRAINT` ile koyuyor ve `base.sdc`
içinde `set_max_fanout` olarak uyguluyor (Bölüm 103.3). Değeri PDK'den
geliyor; elimdeki `open_pdks` sürümünde bu değişkenin tanımını
bulamadım ◐. Mertebesi ne olursa olsun sonuç aynı: 154 flip-flop tek
kademede sürülemez, ağaç zorunlu.

## 106.2 "157 satır" — birebir doğrulandı, ama ayrışımı farklı ✔

Videoda `.nl.v` dosyasında `wb_clk_i` aranıyor ve **157 satırda**
bulunduğu, bunun "155 flip-flop + 2 wire" olduğu söyleniyor.

Bölüm 102.5'te ürettiğim netlist'te aynı aramayı yaptım:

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

Yani flip-flop sayısı 155 değil **154**. Aradaki bir fark, modül başlığı
satırının da sayıma girmesinden geliyor. Bu, Bölüm 102.5'teki bağımsız
ölçümle de tutarlı — orada `stat` çıktısından flip-flop sayısını 154
bulmuştum. İki farklı yöntem aynı sayıyı veriyor.

> **Yöntem notu**
> `grep -c` ile netlist'te sinyal saymak pratik bir alışkanlık, ama
> bildirim satırlarını da sayar. Doğrusu bağlantı deseniyle aramak:
> `grep -c "\.CLK(wb_clk_i)"`.

## 106.3 `clkbuf_16`'daki "16" fan-out değil ✔

Bu bölümün en önemli düzeltmesi.

Videoda merkezdeki tamponun `clkbuf_16` olduğu tespit ediliyor ve
çıkışının "tam 16 farklı yere" dağıldığı söyleniyor; alt kademedeki
`clkbuf_8`'in ise 8–13 flip-flop sürdüğü gözleniyor. Buradan sayının
fan-out anlamına geldiği izlenimi doğuyor.

**Sonek fan-out değil, sürücü gücüdür.** Bölüm 95.5'te anlatılan
`_1/_2/_4/_8` ekinin aynısı. `sky130_fd_sc_hd` kütüphanesindeki tüm saat
tamponları:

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

Gözlenen 16 ve 8–13 sayıları büyük olasılıkla rastlantı. Gerçek fan-out
başka değişkenlerle belirleniyor — bir sonraki başlık.

## 106.4 Ağacın biçimini belirleyen ayarlar ✔

Videoda gözlenen yapı (kökte `clkbuf_16`, ikinci kademede `clkbuf_8`)
CTS'nin keşfi değil, **PDK'nin önceden söylediği şey.**

`open_pdks/sky130/openlane/sky130_fd_sc_hd/config.tcl`:

```tcl
set ::env(CTS_ROOT_BUFFER)    sky130_fd_sc_hd__clkbuf_16
set ::env(ROOT_CLK_BUFFER)    sky130_fd_sc_hd__clkbuf_16
set ::env(CLK_BUFFER)         sky130_fd_sc_hd__clkbuf_4
set ::env(CTS_CLK_BUFFER_LIST) "sky130_fd_sc_hd__clkbuf_8 \
                                sky130_fd_sc_hd__clkbuf_4 \
                                sky130_fd_sc_hd__clkbuf_2"
set ::env(CTS_MAX_CAP) 1.53169
```

Yani:

- **Kök tampon her zaman `clkbuf_16`.** En büyüğü seçilmiş olması bir
  optimizasyon sonucu değil, sabit bir yapılandırma.
- **Ağacın içinde yalnızca `clkbuf_8`, `clkbuf_4`, `clkbuf_2`
  kullanılabilir.** İkinci kademede `clkbuf_8` görülmesinin sebebi bu
  liste; `clkbuf_1` ve `clkbuf_16` ağaç gövdesinde kullanılmıyor.

OpenLane tarafındaki ayarlar (`configuration/cts.tcl`):

| Değişken | Varsayılan | İşlevi |
|---|---|---|
| `RUN_CTS` | 1 | Aşamayı açar |
| `CTS_SINK_CLUSTERING_SIZE` | **25** | Bir kümedeki azami yaprak sayısı |
| `CTS_SINK_CLUSTERING_MAX_DIAMETER` | 50 µm | Kümenin fiziksel çapı |
| `CTS_TOLERANCE` | 100 | Skew eniyilemesinde tolerans |
| `CTS_MULTICORNER_LIB` | 1 | Çok köşeli kütüphaneyle çalış |
| `CTS_REPORT_TIMING` | 1 | CTS sonrası STA çalıştır |
| `CTS_CLK_MAX_WIRE_LENGTH` | 0 | Sınırsız (0 = kapalı) |

Bir tamponun kaç flip-flop süreceğini belirleyen üç şey var:
`CTS_SINK_CLUSTERING_SIZE` (en fazla 25), `CTS_SINK_CLUSTERING_MAX_DIAMETER`
(50 µm içinde kalmalı) ve `CTS_MAX_CAP` (1,53 pF yük sınırı). Hücre
adındaki sayı bu üçünden hiçbiri değil.

Videoda gözlenen 8–13 yaprak, 25'lik üst sınırın altında ve 50 µm çap
kısıtıyla uyumlu ◐. 154 flip-flop bu ölçüde kümelenirse yaklaşık 12–19
adet ikinci kademe tampon çıkar.

## 106.5 CTS'nin `.v` üretmemesi — doğrulandı, ama dosya var ✔

Videoda hoca CTS sonrası netlist'i açıp tamponların eklendiği hali
görmek istiyor, `results/cts/` altında `.v` bulamıyor ve GUI'ye
dönüyor.

Gözlemi doğru. `scripts/tcl_commands/cts.tcl`, satır 40:

```tcl
-save "to=$::env(cts_results),noindex,def,sdc,odb"
```

`results/cts/` dizinine yalnızca **`.def`, `.sdc`, `.odb`** yazılıyor;
netlist listede yok ✔. (`noindex` bayrağı da bu dosyaların Bölüm 98.6'daki
sayı önekini almamasını sağlıyor.)

**Ama netlist üretiliyor** — sadece başka bir yere. Aynı dosyanın 65.
satırında, CTS'den sonra çalışan zamanlama resizer'ı şunu kaydediyor:

```tcl
run_openroad_script $::env(SCRIPTS_DIR)/openroad/resizer_timing.tcl \
    -save "to=$::env(cts_tmpfiles),name=$::env(DESIGN_NAME).resized,def,sdc,odb,netlist,powered_netlist"
```

Yani saat tamponlarını içeren netlist `tmp/cts/` altında,
`<tasarım>.resized` taban adıyla duruyor — hem normal hem güçlü
(powered) hali. Videoda aranan dosya bir dizin ötedeydi.

Bu, Bölüm 98.2'deki tabloyu somutlaştırıyor: `tmp/` "normalde bakılmaz"
ama derin inceleme gerektiğinde tek kaynak orası olabiliyor.

## 106.6 CTS sonrası ne değişir ✔

`run_cts` bittiğinde `CTS_REPORT_TIMING` açıksa STA tekrar çalışıyor
(`cts.tcl` satır 50):

```tcl
run_sta -estimate_placement -no_save $::env(cts_results) -log $::env(cts_logs)/cts_sta.log
```

Bölüm 105.1'deki üç kademeli tablo burada bir satır daha kazanıyor: CTS
sonrası STA, artık **gerçek saat ağacı gecikmeleriyle** çalışıyor. Saat
tarafındaki tahmin ortadan kalkıyor, veri tarafındaki kablo tahmini
sürüyor.

| Aşama | Saat gecikmesi | Veri yolu kablo gecikmesi |
|---|---|---|
| Sentez sonrası | İdeal (sıfır) | Sıfır |
| Yerleştirme sonrası | İdeal (sıfır) | Tahmini |
| **CTS sonrası** | **Gerçek ağaç** | Tahmini |
| Yönlendirme sonrası | Gerçek | Gerçek (SPEF) |

CTS'nin bir yan etkisi de var: eklenen tamponlar alan ve güç tüketiyor.
154 yaprak için 12–19 adet `clkbuf_8` (13,76 µm²) ve bir `clkbuf_16`
kabaca 190–290 µm² eder — Bölüm 102.5'te ölçülen 7.126 µm²'lik tasarım
alanının yaklaşık %3'ü.

## 106.7 NRE maliyeti ○

Hocanın FPGA/ASIC karşılaştırmasında geçen kavram: maske seti üretimi
tekrarlanmayan bir mühendislik maliyeti (NRE) doğuruyor ve hata
bulunursa bu maliyet baştan ödeniyor. 130 nm için bu rakam ileri
düğümlerdekinden çok daha düşük, ki Open MPW'nin (Bölüm 96) mümkün olmasının
sebebi de bu.

Kitap açısından bağlantısı Bölüm 93.2'de kurulan asimetri: sign-off
adımlarının (Ders 12) neden bu kadar çok olduğunun ekonomik gerekçesi.

## 106.8 Bu bölümde neyi üretemedim ◐

CTS OpenROAD gerektiriyor, bu ortamda yok (Bölüm 103.8, 104.10). Bu
bölümdeki doğrulamalar netlist (kendi ürettiğim), PDK yapılandırması ve
OpenLane kaynağı üzerinden yapıldı.

Üretilemeyen: gerçek saat ağacı DEF'i, eklenen tampon sayısı ve
`reports/cts/` altındaki skew raporu. Videoda gözlenen 16 ve 8–13
sayıları bu yüzden ○ olarak kalıyor.
