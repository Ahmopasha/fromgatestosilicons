# Ek J — `config` değişken referansı

Bu ek, Kısım V'te geçen OpenLane değişkenlerini aşama aşama toplar.
Varsayılanlar `2023.09.21` sürümünün `configuration/` dizininden,
PDK değerleri `open_pdks`'in sky130 yapılandırmasından
(`sky130_fd_sc_hd`) alınmıştır ✔. Başka sürümlerde adlar ve
varsayılanlar farklı olabilir.

Bir değişkenin değeri başlıca üç yerden gelir: OpenLane'in varsayılanları
`configuration/*.tcl` dosyalarında, PDK'ye özgü değerler `open_pdks`'in
kurduğu OpenLane yapılandırmasındadır; tasarımın `config.tcl` ya da
`config.json` dosyası ikisinin de üzerine yazar. Bir çalışmada
gerçekten kullanılan değer `runs/<tag>/config.tcl` dosyasında görülür
(Bölüm 98.5). Tablolarda ondalık ayırıcı virgüldür; tek istisna J.8'deki
`GRT_LAYER_ADJUSTMENTS` değeridir, o dosyadaki yazımıyla verilmiştir.
`config.tcl` ve `config.json` içinde nokta kullanılır (`0.25`) ve birim
yazılmaz.

## J.1 Tasarımın tanımı

| Değişken | Anlamı |
|---|---|
| `DESIGN_NAME` | En üst Verilog modülünün adı |
| `VERILOG_FILES` | Kaynak dosyaların yolu |
| `CLOCK_PERIOD` | Saat periyodu, **nanosaniye** (varsayılan 10,0) |
| `CLOCK_PORT` | Tasarımın saat portu |
| `CLOCK_NET` | CTS'nin başladığı net; verilmezse `CLOCK_PORT` kullanılır |

İlk ikisi her tasarımda yazılır. Saatli bir tasarımda `CLOCK_PORT` da
verilmelidir; ne o ne de `CLOCK_NET` tanımlıysa CTS atlanır.

## J.2 Genel (`general.tcl`)

| Değişken | Varsayılan |
|---|---|
| `STD_CELL_LIBRARY` | `sky130_fd_sc_hd` |
| `RUN_LINTER` | 1 |
| `RUN_SPEF_EXTRACTION` | 1 |
| `RUN_IRDROP_REPORT` | 1 |
| `RUN_MAGIC` / `RUN_MAGIC_DRC` | 1 / 1 |
| `RUN_KLAYOUT` / `RUN_KLAYOUT_XOR` | 1 / 1 |
| `RUN_KLAYOUT_DRC` | **0** |
| `RUN_LVS` | 1 |
| `RUN_CVC` | 1 |

Linter Bölüm 101'de, KLayout Bölüm 109'da, öbür denetim adımları
Bölüm 108'de anlatılır.

## J.3 Linting (Bölüm 101.3)

| Değişken | Varsayılan |
|---|---|
| `QUIT_ON_LINTER_ERRORS` | 1 |
| `QUIT_ON_LINTER_WARNINGS` | 0 |
| `LINTER_INCLUDE_PDK_MODELS` | 1 |
| `LINTER_RELATIVE_INCLUDES` | 1 |
| `LINTER_DEFINES` | (yok; `SYNTH_DEFINES` kullanılır) |

## J.4 Sentez (`synthesis.tcl`; Bölüm 102.3–102.4)

| Değişken | Varsayılan |
|---|---|
| `SYNTH_STRATEGY` | `"AREA 0"` (seçenekler: `AREA 0-3`, `DELAY 0-4`) |
| `SYNTH_NO_FLAT` | 0 |
| `SYNTH_FLAT_TOP` | 0 |
| `SYNTH_SHARE_RESOURCES` | 1 |
| `SYNTH_CLOCK_UNCERTAINTY` | 0,25 ns |
| `SYNTH_CLOCK_TRANSITION` | 0,15 ns |
| `SYNTH_TIMING_DERATE` | 0,05 |
| `IO_PCT` | 0,2 |

PDK'den gelenler:

| Değişken | Değer |
|---|---|
| `MAX_FANOUT_CONSTRAINT` | 10 |
| `SYNTH_DRIVING_CELL` | `sky130_fd_sc_hd__inv_2` |

> **Dikkat.** Eylül 2022'den önceki sürümlerde saat belirsizliği
> değişkeninin adı yazım hatalıydı: `SYNTH_CLOCK_UNCERTAINITY`
> (Bölüm 100.6).

## J.5 Floorplan (`floorplan.tcl`; Bölüm 104)

| Değişken | Varsayılan |
|---|---|
| `FP_SIZING` | `relative` (alternatif: `absolute` + `DIE_AREA`) |
| `FP_CORE_UTIL` | %50 |
| `FP_ASPECT_RATIO` | 1 |
| `FP_IO_MODE` | 1 (rastgele eşit aralıklı) |
| `FP_PDN_AUTO_ADJUST` | 1 |
| `FP_PDN_CORE_RING` | 0 |
| `FP_PDN_CHECK_NODES` | 1 |
| `RUN_TAP_DECAP_INSERTION` | 1 |
| `BOTTOM_MARGIN_MULT` / `TOP_MARGIN_MULT` | 4 |
| `LEFT_MARGIN_MULT` / `RIGHT_MARGIN_MULT` | 12 |
| `DESIGN_IS_CORE` | 1 (sonraki sürümlerdeki adı `FP_PDN_MULTILAYER`) |

PDK'den gelenler:

| Değişken | Değer |
|---|---|
| `FP_TAPCELL_DIST` | 13 µm |
| `FP_PDN_RAIL_LAYER` | met1 (eski adı `FP_PDN_RAILS_LAYER`) |
| `FP_PDN_VERTICAL_LAYER` | met4 (eski adı `FP_PDN_LOWER_LAYER`) |
| `FP_PDN_HORIZONTAL_LAYER` | met5 (eski adı `FP_PDN_UPPER_LAYER`) |
| `FP_PDN_VWIDTH` / `FP_PDN_HWIDTH` | 1,6 µm |
| `FP_PDN_VSPACING` / `FP_PDN_HSPACING` | 1,7 µm |
| `FP_PDN_VPITCH` / `FP_PDN_HPITCH` | 153,6 µm / 153,18 µm |
| `FP_PDN_CORE_RING_VWIDTH` / `FP_PDN_CORE_RING_HWIDTH` | 1,6 µm |
| `FP_WELLTAP_CELL` | `sky130_fd_sc_hd__tapvpwrvgnd_1` |
| `FP_ENDCAP_CELL` | `sky130_fd_sc_hd__decap_3` |

## J.6 Placement (`placement.tcl`; Bölüm 105)

| Değişken | Varsayılan |
|---|---|
| `PL_TARGET_DENSITY` | `(FP_CORE_UTIL + 10 + 5×GPL_CELL_PADDING)/100` (`GPL_CELL_PADDING` PDK'den gelir; `sky130_fd_sc_hd` için 0) |
| `PL_RESIZER_DESIGN_OPTIMIZATIONS` | 1 |
| `PL_RESIZER_TIMING_OPTIMIZATIONS` | 1 |
| `PL_RESIZER_BUFFER_INPUT_PORTS` | 1 |
| `PL_RESIZER_BUFFER_OUTPUT_PORTS` | 1 |
| `PL_RESIZER_HOLD_SLACK_MARGIN` | 0,1 ns |
| `PL_RESIZER_SETUP_SLACK_MARGIN` | 0,05 ns |
| `PL_RESIZER_MAX_SLEW_MARGIN` | %20 |
| `PL_RESIZER_MAX_CAP_MARGIN` | %20 |
| `PL_OPTIMIZE_MIRRORING` | 1 |
| `PL_ESTIMATE_PARASITICS` | 1 |

## J.7 CTS (`cts.tcl`; Bölüm 106.4)

| Değişken | Varsayılan |
|---|---|
| `RUN_CTS` | 1 |
| `CTS_SINK_CLUSTERING_SIZE` | 25 |
| `CTS_SINK_CLUSTERING_MAX_DIAMETER` | 50 µm |
| `CTS_MULTICORNER_LIB` | 1 |
| `CTS_REPORT_TIMING` | 1 |

PDK'den:

| Değişken | Değer |
|---|---|
| `CTS_ROOT_BUFFER` | `sky130_fd_sc_hd__clkbuf_16` |
| `CTS_CLK_BUFFER_LIST` | `sky130_fd_sc_hd__clkbuf_8 sky130_fd_sc_hd__clkbuf_4 sky130_fd_sc_hd__clkbuf_2` |
| `CTS_MAX_CAP` | 1,53169 pF |

`configuration/` altında `CLOCK_BUFFER_FANOUT` (16) ve `CTS_TOLERANCE`
(100) da tanımlıdır, ama aynı sürümün belgesi ikisini de kaldırılmış ve
kullanılmayan değişken olarak işaretler; değiştirilmeleri sonucu
etkilemez.

## J.8 Routing (`routing.tcl`; Bölüm 107.2)

| Değişken | Varsayılan |
|---|---|
| `GLOBAL_ROUTER` | `fastroute` |
| `DETAILED_ROUTER` | `tritonroute` |
| `GRT_ADJUSTMENT` | 0,3 |
| `GRT_OVERFLOW_ITERS` | 50 |
| `GRT_ALLOW_CONGESTION` | 0 |
| `GRT_ANT_ITERS` | 15 |
| `GRT_REPAIR_ANTENNAS` | 1 |
| `DRT_OPT_ITERS` | 64 |
| `ROUTING_CORES` | 2 |
| `RUN_FILL_INSERTION` | 1 |

PDK'den:

| Değişken | Değer |
|---|---|
| `RT_MIN_LAYER` | met1 |
| `RT_MAX_LAYER` | **met5** |
| `DIODE_CELL` | `sky130_fd_sc_hd__diode_2` |
| `GRT_LAYER_ADJUSTMENTS` | `0.99,0,0,0,0,0` (dosyadaki yazımıyla: nokta ondalık ayırıcı, virgüller katmanları ayırır; li1'in kapasitesi neredeyse sıfır) |

Son değişkenin adı, OpenLane `2023.09.21`'in sabitlediği PDK sürümünde
(`dd7771c`) böyledir. Daha eski PDK sürümleri onu
`GLB_RT_LAYER_ADJUSTMENTS` adıyla tanımlar; OpenLane eski adı yenisine
çevirir.

## J.9 Sign-off denetleyicileri (`checkers.tcl`; Bölüm 108.2)

| Değişken | Varsayılan |
|---|---|
| `QUIT_ON_TIMING_VIOLATIONS` | 1 |
| `QUIT_ON_SETUP_VIOLATIONS` | 1 |
| `QUIT_ON_HOLD_VIOLATIONS` | 1 |
| `QUIT_ON_TR_DRC` | 1 |
| `QUIT_ON_MAGIC_DRC` | 1 |
| `QUIT_ON_ILLEGAL_OVERLAPS` | 1 |
| `QUIT_ON_LVS_ERROR` | 1 |
| `QUIT_ON_XOR_ERROR` | 1 |
| `QUIT_ON_UNMAPPED_CELLS` | 1 |
| `QUIT_ON_LONG_WIRE` | 0 |

Setup ve hold denetimleri yalnızca `QUIT_ON_TIMING_VIOLATIONS` açıkken
etkilidir ve tipik köşeye bakar; öbür köşelerin raporları ayrıca
incelenmelidir (Bölüm 108.2).

## J.10 Makro entegrasyonu (Bölüm 112.4)

| Değişken | İşlevi |
|---|---|
| `EXTRA_LEFS` | Makronun fiziksel sınırı ve pinleri |
| `EXTRA_GDS_FILES` | Makronun layout'u |
| `EXTRA_LIBS` | Makronun zamanlama modeli |
| `EXTRA_SPEFS` | Makronun parazitikleri (min/nom/max) |
| `MACRO_PLACEMENT_CFG` | Yerleşim koordinatları |
| `FP_PDN_MACRO_HOOKS` | Makronun güç bağlantıları |
| `VERILOG_FILES_BLACKBOX` | Kara kutu olarak okunan makronun Verilog dosyası |

## J.11 Örnek: hocanın I2C yapılandırması

Derslerde işlenen I2C tasarımının yapılandırması iki depoda bulunur ✔:
tek başına üretilen makro için `mbaykenar/openlane-designs`
(`designs/i2c_master_top/config.tcl`), Caravel'e yerleştirilecek makro
için `mbaykenar/caravel-test` (`openlane/i2c_master_top/config.json`).
Varsayılandan ayrıldıkları başlıca yerler şunlardır:

| Değişken | Varsayılan | `openlane-designs` | `caravel-test` |
|---|---|---|---|
| `CLOCK_PERIOD` | 10,0 | 100 | 25 |
| `SYNTH_STRATEGY` | `AREA 0` | `DELAY 3` | `DELAY 3` |
| `QUIT_ON_LINTER_ERRORS` | 1 | 1 | 0 |
| `FP_SIZING` | `relative` | `absolute` | `absolute` |
| `DIE_AREA` | (hesaplanır) | `0 0 300 300` | `0 0 300 300` |
| `FP_CORE_UTIL` | 50 | 45 (`absolute` kipte alanı belirlemez) | 45 (aynı) |
| `FP_PDN_MULTILAYER` | 1 (`DESIGN_IS_CORE`) | 0 | 0 |
| `RT_MAX_LAYER` | `met5` | `met4` | `met4` |
| `ROUTING_CORES` | 2 | 4 | 4 |
| `GRT_ALLOW_CONGESTION` | 0 | 1 | 1 |
| `DRT_OPT_ITERS` | 64 | 10 | 10 |
| `RUN_IRDROP_REPORT` | 1 | 0 | 0 |

`FP_PDN_MULTILAYER`, `2023.09.21` sürümünde `DESIGN_IS_CORE` adını taşır
(J.5); bu sürüm yeni adı tanımaz, aynı ayar için `DESIGN_IS_CORE` 0
yapılmalıdır. `caravel-test` dosyası iki adı da 0 olarak yazar,
`openlane-designs` yalnızca yeni adı yazar. İki depoda da yapılandırmanın
gösterdiği (`BASE_SDC_FILE`) tasarıma özgü SDC dosyası 10 ns'lik sabit
bir saat tanımlar; bu yüzden bu tasarımlarda STA `CLOCK_PERIOD`'u değil
bu değeri kullanır. Varsayılan SDC dosyası ise periyodu
`CLOCK_PERIOD`'dan alır (Bölüm 103).
