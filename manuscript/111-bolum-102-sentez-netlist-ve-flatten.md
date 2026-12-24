# Bölüm 102 — Sentez, netlist ve flatten

Bölüm 101'de kod temizlendi (0. aşama); bu bölümde (Ders 6) o kod standart hücrelere dönüşüyor (1. aşama).
Netlist, tasarımın hücreler ve aralarındaki bağlantılar olarak yazılmış listesidir.
Flatten (düzleştirme), alt modüllerin içeriğini üst modüle açarak modül sınırlarını kaldırma işlemidir.
Videonun ilk on dakikası slayt, kalanı `-interactive`
kipinde canlı sentez ve rapor okuma.

## 102.1 ASIC sentezi ile FPGA sentezi arasındaki fark ○

Hocanın en net ayrımlarından biri, ve kitabın VHDL ve FPGA kısımlarından buraya
geçenler için kritik:

| | Hedef kütüphane | Sonuç |
|---|---|---|
| **FPGA sentezi** | LUT, flip-flop, BRAM, DSP dilimi | FPGA ilkellerinden (LUT, FF, BRAM, DSP) oluşan netlist |
| **ASIC sentezi** | PDK'nin standart hücreleri (NAND, NOR, inverter…) | Gate-level netlist |

Bitstream sentezin değil, yerleştirme-yönlendirmeden sonraki adımın çıktısıdır.

Her iki akışta da teknoloji eşlemesi (technology mapping) yapılır; fark hedeftedir.
FPGA'da mantık çipte hazır bulunan LUT'lara, ASIC'te ise fiziksel transistör çizimleri olan standart hücrelere eşlenir.
Eşleme, Bölüm 95.4'teki standart hücre kitaplığından (163 hücre tipi, 437 fiziksel varyant) seçim yapar; dolgu, tap ve decap gibi yalnızca fiziksel amaçlı hücreler ile akışın sentez dışında tuttuğu hücreler eşlemede kullanılmaz.

## 102.2 Etkileşimli kip ✔

Videoda kullanılan üç komut; ilki kabukta, öbür ikisi açılan Tcl konsolunda yazılır:

```bash
./flow.tcl -interactive          # Tcl konsolunu açar
```

```tcl
prep -design <tasarım>           ;# yapılandırmayı okur, runs/ dizinini kurar
run_synthesis                    ;# Yosys sentezini ve ardından ilk STA'yı çalıştırır (2023.09.21)
```

`prep` Bölüm 100.2–100.3'te anlatılan çözümlemeyi yapar; `run_synthesis`
arka planda Yosys'i ve ABC'yi (Yosys'in mantık optimizasyonu ve eşleme için çağırdığı araç), ardından da ilk STA'yı (statik zamanlama analizi, Bölüm 103) çağırır.
Bölüm 101.9'daki `Ctrl+C` yönteminin temiz karşılığı budur: akış aşama aşama yürütülür, her adımdan sonra raporlara bakılabilir.

## 102.3 Yosys akışının iskeleti ✔

`scripts/yosys/synth.tcl`, sürüm `2023.09.21`. Sıra şöyle:

```
hierarchy -check -auto-top
proc_* ...                        ← always blokları mantığa çevrilir
opt_expr
flatten                           ← SYNTH_NO_FLAT != 1 ise
opt_expr / opt_clean / opt
fsm                               ← durum makineleri tanınır ve kodlanır
wreduce / peepopt / alumacc / share
memory -nomap / memory_map
techmap                           ← genel hücrelere eşleme
abc -fast
share -aggressive                 ← SYNTH_SHARE_RESOURCES
tee -o <n>-synthesis_pre.stat stat
dfflibmap -liberty <lib>          ← flip-flop'lar PDK hücrelerine
tee -o <n>-synthesis_dff.stat stat
abc -D <periyot> -constr <sdc> -liberty <lib> -script <strateji>
setundef -zero / hilomap / splitnets / insbuf
tee -o <n>-synthesis.<strateji>.stat.rpt stat -top <tasarım> -liberty <lib>
write_verilog -noattr -noexpr -nohex -nodec -defparam <netlist>
                                  ↓ yalnızca SYNTH_NO_FLAT = 1 ise
<netlist> → <tasarım>.hierarchy.nl.v olarak kopyalanır
read_verilog <netlist>
synth -top <tasarım> -flatten
<strateji> yeniden çalıştırılır   ← nihai netlist; .stat.rpt aynı adla yeniden yazılır
```

Kritik satır 274:

```tcl
if { $::env(SYNTH_NO_FLAT) != 1 } {
    flatten
}
```

OpenLane `2023.09.21` sürümünde `SYNTH_NO_FLAT` varsayılanı `0`'dır.
Değişken 0 iken `flatten` **teknoloji eşlemesinden önce**, optimizasyon zincirinin başında çalışır ve sonraki bütün optimizasyon adımları modül sınırlarını görmez.
1 iken (`2023.09.21`) tasarım önce hiyerarşi korunarak sentezlenir ve `<tasarım>.hierarchy.nl.v` yazılır; düzleştirme sentez ve eşlemeden sonra uygulanıp strateji yeniden çalıştırılır.
Yani sentez yalnızca `SYNTH_NO_FLAT = 0` iken baştan düz tasarım üzerinde yapılır; 1 iken ilk aşamada modül sınırları korunur. Nihai netlist iki durumda da düzdür.

## 102.4 Sentez stratejileri ✔

OpenLane `2023.09.21` sürümünde `SYNTH_STRATEGY` varsayılanı **`"AREA 0"`**. Seçenekler
`AREA 0-3` ve `DELAY 0-4`, yani toplam dokuz strateji. Her biri ABC'ye
verilen farklı bir komut zinciri; `synth.tcl` içinde `area_scripts` ve
`delay_scripts` listelerinde tanımlı.

`AREA 0` zincirinin özü (kısaltılmış):

```
read_constr → fx → mfs → strash → refactor → resyn2 →
retime(-M,5) → scleanup → choice2 → amap → retime → &dch → &nf → [buffer/upsize/dnsize]
```

`choice2` eşleyiciye seçenek üretir, `amap` alan öncelikli eşleme yapar. Zincirin sonundaki `&dch` ve `&nf` yeni seçenekler üretip eşlemeyi yeniden yapar.
Köşeli ayraçtaki son halka yapılandırmaya bağlı ince ayardır: `SYNTH_BUFFERING` 1 iken üç komut da, yalnızca `SYNTH_SIZING` 1 iken `upsize` ve `dnsize` çalışır, ikisi de 0 iken halka boştur; `2023.09.21` varsayılanında (sırasıyla 1 ve 0) üçü de yer alır.
`amap` DELAY 3 zincirinde de geçer; stratejileri ayıran tek bir adım değil, adımların bütünü ve sırasıdır.

Videodaki slaytta strateji listesi gösteriliyor, ancak ekranda değiştirilen değişken `SYNTH_STRATEGY` değil, `SYNTH_NO_FLAT`.
Dokuz stratejinin
karşılaştırması OpenLane'de ayrı bir kip: `SYNTH_EXPLORE` açıldığında
hepsi tek tek çalıştırılıp `reports/synthesis/exploration_analysis.html`
üretiliyor (Bölüm 99.1).

## 102.5 Flatten deneyi ◐

Videoda flatten'in hücre sayısını düşürdüğü söyleniyor. Bu, videonun ölçülebilir iddialarından biri; kitap hazırlanırken sınandı.

**Kurulum:** Bölüm 101'de doğrulanan aynı tasarım (OpenCores I2C master,
SVN rev 76), Yosys 0.33, `sky130_fd_sc_hd__tt_025C_1v80.lib`,
OpenLane `2023.09.21` sürümündeki `synth.tcl` adım sırası ve `AREA 0` ABC zinciri, PDK'nin
kendi sürücü hücresi (`sky130_fd_sc_hd__inv_2`) ve 33,442 fF yük.

| | Hücre | Alan |
|---|---|---|
| `SYNTH_NO_FLAT = 0` (flatten) | 769 | **7.125,58 µm²** |
| `SYNTH_NO_FLAT = 1` (hiyerarşik sentez, yalnızca ilk aşama) | 748 | **7.284,49 µm²** |
| Fark | −21 | **+158,91 µm² (%+2,2)** |

Hücre sayısına ilişkin iddia bu ölçümde doğrulanmadı: flatten 769, hiyerarşik ilk aşama 748 hücre verdi; flatten 21 hücre fazla, ama daha az alan kaplıyor (ayrıntısı 102.6'da).

Bu tasarımda flip-flop sayısı iki durumda da aynı: **154**; hücre sayısındaki fark kombinasyonel mantıktan geliyor.
Başka tasarımlarda düzleştirme, sınır ötesinde sabit kalan, kullanılmayan ya da yinelenen flip-flop'ların silinmesine yol açarak bu sayıyı da değiştirebilir.

**Bu ölçümde hiyerarşi korunarak yapılan ilk aşama sentezi %2,2 daha fazla alan kaplıyor; OpenLane'in ikinci (düzleştirme ve strateji) geçişi ölçülmediğinden akışın nihai sonucu farklı olabilir.**
Bu oran üç kaynak dosyada toplam 1.220 satırlık bir çevre biriminde ölçüldü; farkın büyüklüğü tasarıma bağlıdır, modül sınırlarının ne kadar optimizasyonu engellediğine göre daha büyük ya da daha küçük olabilir.
Bu ölçüm genel bir oran vermez.

## 102.6 Ama sayılar birebir tutmadı — ve bu önemli ◐

Videoda I2C master tasarımı için verilen rakamlar 691 (`SYNTH_NO_FLAT = 0`) ve 774 (`SYNTH_NO_FLAT = 1`).
Kitap hazırlanırken Yosys 0.33 ile alınan ölçümde 769 ve 748 çıktı.
774 iki aşamalı akışın nihai sonucu olabilir; buradaki 748 ise yalnızca ilk aşamaya aittir.

Büyüklük mertebesi aynı, ama **yön farklı**: videoda flatten hücre
sayısını *düşürüyor*, buradaki ölçümde *yükseltiyor*.
Videoda alan ölçümü verilmiyor; alanın da azaldığı sonucuna hücre sayısından varılıyor.
Buradaki ölçümde flatten ile alan azalıyor, hücre sayısı ise artıyor.

Denenen ve elenen olasılıklar:

- **Saat periyodu değil.** 10, 20, 50 ve 100 ns için çalıştırıldı; dört değerde de sonuç birebir aynı (769 / 748).
- **Yalnızca PDK hücrelerine eşleme değil.** PDK hücrelerine eşlemeden önceki `_pre.stat` sayımında da flatten daha yüksek: 971'e karşı 931; bu ölçümdeki yön eşlemeden önce ortaya çıkıyor. Videonun bu aşamadaki sayıları bilinmediğinden bu sayım videoyla doğrudan karşılaştırılamaz.

**Sınanmamış olası nedenler.** (1) OpenLane'in `SYNTH_NO_FLAT = 1` iken yaptığı ikinci geçiş (düzleştirme ve strateji) bu ölçümde yoktur; 774/748 farkına ve yön değişimine katkısı olabilir, ancak bu geçiş zaten standart hücrelere eşlenmiş netlist üzerinde çalıştığından etkisi sınırlı kalabilir. İkinci geçişin çalışmadığı `SYNTH_NO_FLAT = 0` durumundaki 691/769 farkını açıklamaz. (2) Yosys/ABC sürümleri farklıdır: OpenLane `2023.09.21` Yosys'i kendi sabitlediği commit'ten derler, buradaki çıktı ise kitap hazırlanırken Yosys 0.33 ile alınmıştır; bu, iki durumu da etkileyebilir. Yapılandırma değişkenleri, sentez dışında tutulan hücre listesi, OpenLane sürümü, PDK sürümü ve RTL sürümü gibi başka farklar da dışlanmadı. (3) Sentez stratejisi farklı olabilir: hocanın `mbaykenar/openlane-designs` deposundaki I2C yapılandırması `SYNTH_STRATEGY` için `DELAY 3` kullanır, buradaki ölçüm ise varsayılan `AREA 0` ile alınmıştır; strateji, eşlenen hücre sayısını doğrudan etkiler. Videodaki çalışmanın da `DELAY 3` ile yapıldığı doğrulanmadı. Videoda kullanılan OpenLane sürümü doğrulanmadı; ikinci geçişe dayanan açıklama, o sürümün de `2023.09.21` gibi davrandığı varsayımına bağlıdır. Hangisinin belirleyici olduğu sınanmadı.

**Buradan çıkan asıl ders şu:** hücre sayısı ile alan aynı şey değil.
Buradaki ölçümde hiyerarşik sürüm *daha az* hücre kullanıyor ama *daha
fazla* alan kaplıyor:
hücre başına ortalama alan daha büyük (yaklaşık 9,74 µm²'ye karşı 9,27 µm²); bu, daha karmaşık ya da daha yüksek sürücülü hücrelerin seçilmesinden kaynaklanabilir, hücre dağılımı incelenmedi.
Hücre sayısı alan için kaba bir ipucu olabilir, ancak bu ölçümde olduğu gibi ters yönü de gösterebilir.
Alan karşılaştırılırken bakılması gereken değer, `.stat.rpt` dosyasının en altındaki `Chip area` satırıdır.
Bu değer yonganın fiziksel (die) alanı değil, netlist'teki standart hücre alanlarının toplamıdır.

> **Not** ◐
> Buradaki sonucun farklı çıkması, videodaki 691/774 değerlerinin yanlış olduğunu göstermez; bunlar videonun kendi ortamında alınmış, burada yeniden elde edilemeyen değerlerdir.
> Sonuç, akışın nasıl çalıştırıldığına ve olasılıkla araç sürümüne bağlıdır; tek bir ölçüm genel kural sayılmamalıdır.

## 102.7 Netlist'te ne değişiyor ◐

`results/synthesis/` altındaki nihai netlist iki durumda da tek modüldür; üç modüllü görünüm, `SYNTH_NO_FLAT = 1` iken ilk aşamanın çıktısı olan `<tasarım>.hierarchy.nl.v` dosyasındadır.
Aşağıdaki örnekler kısaltılmıştır; hücre ve alan sayıları OpenLane çalıştırmasından değil, 102.5'teki ölçümden (kitap hazırlanırken Yosys 0.33 ile alınan çıktı) gelir.

**Flatten (varsayılan):** tek bir modül tanımı.

```verilog
module i2c_master_top(wb_clk_i, wb_rst_i, arst_i, wb_adr_i, ...);
  // 769 hücrenin tamamı burada, düz liste halinde
endmodule
```

**`SYNTH_NO_FLAT = 1`, ilk aşama çıktısı (`<tasarım>.hierarchy.nl.v`):** üç modül tanımı ve gerçek örneklemeler.

```verilog
module i2c_master_bit_ctrl(clk, rst, nReset, ena, clk_cnt, cmd, ...);
  ...
endmodule

module i2c_master_byte_ctrl(clk, rst, nReset, ena, clk_cnt, start, ...);
  ...
  i2c_master_bit_ctrl bit_controller ( ... );
endmodule

module i2c_master_top(wb_clk_i, wb_rst_i, arst_i, ...);
  ...
  i2c_master_byte_ctrl byte_controller ( ... );
endmodule
```

`<tasarım>.hierarchy.nl.v` üzerinde çalıştırılan `stat` her modülü ayrı ayrı raporlar (yöntem 102.8'de); hangi alt modülün ne kadar alan kapladığını görmenin en kolay yolu budur.
Yaklaşık dağılım:

| Modül | Hücre | Alan |
|---|---|---|
| `i2c_master_bit_ctrl` | 370 | 3.580,93 µm² |
| `i2c_master_byte_ctrl` | 145 | 1.296,24 µm² |
| `i2c_master_top` (kendi mantığı) | 229 | 2.414,82 µm² |

Tablonun toplamı (744 hücre; 7.291,99 µm²) 102.5'teki hiyerarşik toplamla (748 hücre; 7.284,49 µm²) birebir tutmaz; ölçüm yinelenmedi, farkın nedeni bilinmiyor; değerler yaklaşık dağılım olarak okunmalıdır.

Alanın yarısına yakınını bit kontrolcüsü yiyor.
Düz netlist'in `stat` raporunda, dolayısıyla OpenLane'in nihai `.stat.rpt` dosyasında modül başına bu döküm yer almaz.

## 102.8 Ne zaman hiyerarşi korunur ○ ✔

Videoda flatten'in üstünlüğü vurgulanıyor. Yine de `SYNTH_NO_FLAT = 1` bir durumda yararlıdır: alanın hangi modüle gittiğini görmek (102.7'deki tablo).
Modül başına alan dökümü, `.hierarchy.nl.v` dosyası Yosys'te okunup `stat -liberty <lib>` çalıştırılarak alınır.
Bu döküm ilk aşamaya aittir; nihai netlist'in alan dağılımı olarak okunmamalıdır, toplamı nihai `.stat.rpt` dosyasındaki `Chip area` değeriyle birebir tutmayabilir.

Hocanın kendi `config.tcl`'i (picorv32) iki değişkende de `2023.09.21` sürümündeki varsayılanı koruyor:

```tcl
set ::env(SYNTH_NO_FLAT) 0
set ::env(SYNTH_FLAT_TOP) 0
```

Buradaki ikinci değişkene dikkat, ayrı bir şey:
`SYNTH_FLAT_TOP`, `scripts/yosys/elaborate.tcl` içinde (`2023.09.21`), **elaborasyon sırasında** en üst modülü düzleştirir; bu betik akışta yalnızca `SYNTH_ELABORATE_ONLY` açıkken, ayrıca bağımsız `verilog_elaborate` komutuyla çalışır.
`SYNTH_NO_FLAT` ise sentez sırasındaki genel `flatten` adımını kontrol ediyor; 1 yapıldığında düzleştirmeyi kaldırmaz, sentez ve eşlemeden sonraya erteler (`2023.09.21`).
İkisi karıştırılmamalı.

## 102.9 PVT köşeleri — Bölüm 103'e ön bakış ○ ✔

Videonun sonunda hoca çok köşeli STA'ya değiniyor: çip yalnızca tipik koşulda değil, yavaş ve hızlı köşelerde de çalışmalıdır. Yavaş köşe (yavaş transistörler, düşük gerilim, yüksek sıcaklık) genellikle setup süresi, hızlı köşe (hızlı transistörler, yüksek gerilim, düşük sıcaklık) genellikle hold süresi için belirleyicidir.
PVT; süreç (process), gerilim (voltage) ve sıcaklık (temperature) sözcüklerinin kısaltmasıdır; köşe adlarındaki `ss`, `tt` ve `ff` ön ekleri süreç köşesini (yavaş, tipik, hızlı) gösterir.

PDK'de 16 zamanlama köşesi bulunur (Bölüm 95.6); OpenLane `2023.09.21` sürümünde `sky130_fd_sc_hd` için çok köşeli STA varsayılan olarak bunlardan üçünü kullanır: `tt_025C_1v80`, `ff_n40C_1v95` ve `ss_100C_1v60`.
Sentez aşamasında yalnızca tipik köşe (`tt_025C_1v80`) kullanılıyor —
yukarıdaki bütün ölçümler de o köşede.
Bölüm 103'te STA işlenirken öbür iki köşenin ne zaman devreye girdiği görülecek.
