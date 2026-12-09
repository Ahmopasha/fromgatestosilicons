# Ek J — `config` değişken referansı

Bu ek, kitap boyunca doğrulanan OpenLane değişkenlerini aşama aşama
topluyor. Varsayılanlar `2023.09.21` sürümünün `configuration/`
dizininden ve `open_pdks` sky130 yapılandırmasından alındı ✔.

**Nereden geldiğini bilmek önemli:** OpenLane'in kendi varsayılanları
`configuration/*.tcl` içinde, PDK'ya özgü olanlar
`open_pdks/sky130/openlane/` altında. Tasarımın `config.tcl` /
`config.json` dosyası ikisinin de üzerine yazar. Nihai değer için
`runs/<tag>/config.tcl` (Bölüm 98.5).

## J.1 Zorunlu değişkenler

| Değişken | Anlamı |
|---|---|
| `DESIGN_NAME` | En üst Verilog modülünün adı |
| `VERILOG_FILES` | Kaynak dosyaların yolu |
| `CLOCK_PERIOD` | Saat periyodu, **nanosaniye** (varsayılan 10,0) |
| `CLOCK_PORT` | STA'daki saat portu |
| `CLOCK_NET` | CTS'in kök net'i |

## J.2 Genel (`general.tcl`, 46 değişken)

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

## J.3 Linting (Bölüm 101.3)

| Değişken | Varsayılan |
|---|---|
| `QUIT_ON_LINTER_ERRORS` | 1 |
| `QUIT_ON_LINTER_WARNINGS` | 0 |
| `LINTER_INCLUDE_PDK_MODELS` | 1 |
| `LINTER_RELATIVE_INCLUDES` | 1 |
| `LINTER_DEFINES` | (yok, `SYNTH_DEFINES`'a düşer) |

## J.4 Sentez (`synthesis.tcl`, 19 değişken — Bölüm 102.3–102.4)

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
| `CLOCK_BUFFER_FANOUT` | 16 |

> Tuzak: Temmuz 2022 öncesi sürümlerde bu değişkenin adı yazım hatalıydı
> (`SYNTH_CLOCK_UNCERTAINITY`). Bkz. Bölüm 100.6.

## J.5 Floorplan (`floorplan.tcl`, 33 değişken — Bölüm 104)

| Değişken | Varsayılan |
|---|---|
| `FP_SIZING` | `relative` (alternatif: `absolute` + `DIE_AREA`) |
| `FP_CORE_UTIL` | 50 |
| `FP_ASPECT_RATIO` | 1 |
| `FP_IO_MODE` | 1 (rastgele eşit aralıklı) |
| `FP_PDN_AUTO_ADJUST` | 1 |
| `FP_PDN_CORE_RING` | 0 |
| `FP_PDN_CHECK_NODES` | 1 |
| `RUN_TAP_DECAP_INSERTION` | 1 |
| `BOTTOM/TOP_MARGIN_MULT` | 4 |
| `LEFT/RIGHT_MARGIN_MULT` | 12 |
| `FP_PDN_MULTILAYER` | 1 (eski adı `DESIGN_IS_CORE`, Ara. 2023'te değişti) |

PDK'dan gelenler:

| Değişken | Değer |
|---|---|
| `FP_TAPCELL_DIST` | 13 µm |
| `FP_PDN_RAILS_LAYER` | met1 |
| `FP_PDN_LOWER_LAYER` | met4 |
| `FP_PDN_UPPER_LAYER` | met5 |
| `FP_PDN_VWIDTH` / `HWIDTH` | 1,6 µm |
| `FP_PDN_VSPACING` / `HSPACING` | 1,7 µm |
| `FP_PDN_CORE_RING_VWIDTH` / `HWIDTH` | 1,6 µm |
| `FP_WELLTAP_CELL` | `sky130_fd_sc_hd__tapvpwrvgnd_1` |
| `FP_ENDCAP_CELL` | `sky130_fd_sc_hd__decap_3` |
| `DIODE_CELL` | `sky130_fd_sc_hd__diode_2` |

## J.6 Placement (`placement.tcl`, 26 değişken — Bölüm 105)

| Değişken | Varsayılan |
|---|---|
| `PL_TARGET_DENSITY` | `(FP_CORE_UTIL + 10 + 5×GPL_CELL_PADDING)/100` |
| `PL_RESIZER_DESIGN_OPTIMIZATIONS` | 1 |
| `PL_RESIZER_TIMING_OPTIMIZATIONS` | 1 |
| `PL_RESIZER_BUFFER_INPUT_PORTS` | 1 |
| `PL_RESIZER_BUFFER_OUTPUT_PORTS` | 1 |
| `PL_RESIZER_HOLD_SLACK_MARGIN` | 0,1 ns |
| `PL_RESIZER_SETUP_SLACK_MARGIN` | 0,05 ns |
| `PL_RESIZER_MAX_SLEW_MARGIN` | 20 |
| `PL_RESIZER_MAX_CAP_MARGIN` | 20 |
| `PL_OPTIMIZE_MIRRORING` | 1 |
| `PL_ESTIMATE_PARASITICS` | 1 |

## J.7 CTS (`cts.tcl`, 9 değişken — Bölüm 106.4)

| Değişken | Varsayılan |
|---|---|
| `RUN_CTS` | 1 |
| `CTS_SINK_CLUSTERING_SIZE` | 25 |
| `CTS_SINK_CLUSTERING_MAX_DIAMETER` | 50 µm |
| `CTS_TOLERANCE` | 100 |
| `CTS_MULTICORNER_LIB` | 1 |
| `CTS_REPORT_TIMING` | 1 |

PDK'dan:

| Değişken | Değer |
|---|---|
| `CTS_ROOT_BUFFER` | `sky130_fd_sc_hd__clkbuf_16` |
| `CTS_CLK_BUFFER_LIST` | `clkbuf_8 clkbuf_4 clkbuf_2` |
| `CTS_MAX_CAP` | 1,53169 pF |

## J.8 Routing (`routing.tcl`, 22 değişken — Bölüm 107.2)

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

PDK'dan:

| Değişken | Değer |
|---|---|
| `RT_MIN_LAYER` | met1 |
| `RT_MAX_LAYER` | **met5** |
| `GLB_RT_LAYER_ADJUSTMENTS` | `0.99,0,0,0,0,0` (li1 kapalı) |

## J.9 Sign-off denetleyicileri (`checkers.tcl` — Bölüm 108.2)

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

## J.10 Makro entegrasyonu (Bölüm 112.4)

| Değişken | İşlevi |
|---|---|
| `EXTRA_LEFS` | Makronun fiziksel sınırı ve pinleri |
| `EXTRA_GDS_FILES` | Makronun layout'u |
| `EXTRA_LIBS` | Makronun zamanlama modeli |
| `EXTRA_SPEFS` | Makronun parazitikleri (min/nom/max) |
| `MACRO_PLACEMENT_CFG` | Yerleşim koordinatları |
| `FP_PDN_MACRO_HOOKS` | Makronun güç bağlantıları |

---
