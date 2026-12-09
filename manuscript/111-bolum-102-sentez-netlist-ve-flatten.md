# Bölüm 102 — Sentez, netlist ve flatten

Ders 5'te kod temizlendi (0. aşama), Ders 6'da o kod standart hücrelere
dönüşüyor (1. aşama). Videonun ilk on dakikası slayt, kalanı `-interactive`
kipinde canlı sentez ve rapor okuma.

## 102.1 ASIC sentezi ile FPGA sentezi arasındaki fark ○

Hocanın en net ayrımlarından biri, ve VHDL/FPGA kitabından buraya
geçenler için kritik:

| | Hedef kütüphane | Sonuç |
|---|---|---|
| **FPGA sentezi** | LUT, flip-flop, BRAM, DSP dilimi | Bitstream |
| **ASIC sentezi** | PDK'nın standart hücreleri (NAND, NOR, inverter…) | Gate-level netlist |

FPGA'de sentezleyici mantığı LUT'lara *paketler*; ASIC'te fiziksel
transistör çizimleri olan hücrelere *eşler* (technology mapping). Bölüm 95.4'teki 163 hücre tipi ve 437 fiziksel varyant tam olarak bu eşlemenin
hedef kümesi.

## 102.2 Etkileşimli kip ✔

Videoda kullanılan üç komut:

```bash
./flow.tcl -interactive          # Tcl konsolunu açar
prep -design <tasarım>           # yapılandırmayı okur, runs/ dizinini kurar
run_synthesis                    # yalnızca sentez adımını çalıştırır
```

`prep` Bölüm 100.2–100.3'te anlatılan çözümlemeyi yapar; `run_synthesis`
arka planda Yosys'i ve onun içinden ABC'yi çağırır. Ders 5'teki
`Ctrl+C` yönteminin (Bölüm 101.9) temiz karşılığı budur: akış aşama aşama
yürütülür, her adımdan sonra raporlara bakılabilir.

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
```

Kritik satır 274:

```tcl
if { $::env(SYNTH_NO_FLAT) != 1 } {
    flatten
}
```

`flatten` **teknoloji eşlemesinden önce**, optimizasyon zincirinin
başında çalışıyor. Bu yüzden etkisi yalnızca netlist görünümüyle sınırlı
değil — sonraki bütün optimizasyon adımları modül sınırlarını görmeden
çalışıyor.

## 102.4 Sentez stratejileri ✔

`SYNTH_STRATEGY` varsayılanı **`"AREA 0"`**. Seçenekler
`AREA 0-3` ve `DELAY 0-4`, yani toplam dokuz strateji. Her biri ABC'ye
verilen farklı bir komut zinciri; `synth.tcl` içinde `area_scripts` ve
`delay_scripts` listelerinde tanımlı.

`AREA 0` zincirinin özü (kısaltılmış):

```
read_constr → fx → mfs → strash → refactor → resyn2 →
retime(-M,5) → scleanup → choice2 → amap → retime → &dch → &nf → buffer/upsize/dnsize
```

`amap` (area mapping) ve `choice2` (fraig tabanlı seçenek üretimi) bu
stratejinin alan odaklı olmasını sağlayan iki adım.

Videoda hoca slaytta bu tabloyu gösteriyor ama ekranda değiştirdiği
değişken `SYNTH_STRATEGY` değil, `SYNTH_NO_FLAT`. Dokuz stratejinin
karşılaştırması OpenLane'de ayrı bir kip: `SYNTH_EXPLORE` açıldığında
hepsi tek tek çalıştırılıp `reports/synthesis/exploration_analysis.html`
üretiliyor (Bölüm 99.1).

## 102.5 Flatten deneyini yeniden ürettim ✔

Videonun ölçülebilir tek iddiası bu, dolayısıyla test ettim.

**Kurulum:** Ders 5'te doğrulanan aynı tasarım (OpenCores I2C master,
SVN rev 76), Yosys 0.33, `sky130_fd_sc_hd__tt_025C_1v80.lib`,
OpenLane'in `synth.tcl` adım sırası ve `AREA 0` ABC zinciri, PDK'nın
kendi sürücü hücresi (`sky130_fd_sc_hd__inv_2`) ve 33,442 fF yük.

| | Hücre | Alan |
|---|---|---|
| `SYNTH_NO_FLAT = 0` (flatten) | 769 | **7.125,58 µm²** |
| `SYNTH_NO_FLAT = 1` (hiyerarşik) | 748 | **7.284,49 µm²** |
| Fark | −21 | **+158,91 µm² (%+2,2)** |

Flip-flop sayısı iki durumda da aynı: **154**. Beklenen — flatten
sıralı elemanları değiştirmez, yalnızca kombinasyonel mantığın
optimizasyon alanını genişletir.

**Hocanın sonucu doğrulanıyor: hiyerarşiyi korumak alana mal oluyor.**
%2,2 küçük görünebilir, ama bu 234 satırlık bir çevre biriminde; büyük
tasarımlarda modül sınırı sayısı arttıkça fark büyür.

## 102.6 Ama sayılar birebir tutmadı — ve bu önemli ◐

Videoda verilen rakamlar 691 (flatten) ve 774 (hiyerarşik). Benim
ölçtüğüm 769 ve 748.

Büyüklük mertebesi aynı, ama **yön farklı**: videoda flatten hücre
sayısını *düşürüyor*, bende *yükseltiyor*. Alan tarafında ise ikimiz de
aynı yöndeyiz.

Neyi denediğimi ve elediğimi yazayım:

- **Saat periyodu değil.** 10, 20, 50 ve 100 ns için çalıştırdım; dört
  değerde de sonuç birebir aynı (769 / 748). Tasarım küçük olduğu için
  ABC alan odaklı zincirde aynı noktaya yakınsıyor.
- **Okunan rapor değil.** Teknoloji eşlemesi öncesi `_pre.stat`
  sayımına da baktım: flatten 971, hiyerarşik 931 — yön yine aynı.
- **Geriye Yosys/ABC sürümü kalıyor.** OpenLane `2023.09.21`
  sürümünde Yosys'i kendi sabitlediği commit'ten derliyor; bende
  Debian paketinden gelen Yosys 0.33 var. `share -aggressive` ve
  `amap` gibi adımların davranışı sürümler arasında değişebiliyor.

**Buradan çıkan asıl ders şu:** hücre sayısı ile alan aynı şey değil.
Benim ölçümümde hiyerarşik sürüm *daha az* hücre kullanıyor ama *daha
fazla* alan kaplıyor — çünkü sentezleyici daha az ama daha büyük,
yüksek sürücülü hücreler seçiyor. Videoda hücre sayısına bakılarak alan
hakkında çıkarım yapılıyor; bu genelde işe yarar ama garanti değil.
Karar verirken bakılması gereken sayı `.stat.rpt` dosyasının en altındaki
`Chip area` satırı.

> **Not** ◐
> Videodaki 691/774 rakamlarının yanlış olduğunu söylemiyorum —
> kendi ortamında ölçülmüş gerçek sayılar. Söylediğim, bu deneyin
> araç sürümüne duyarlı olduğu ve tek bir ölçümün genel kural olarak
> alınamayacağı.

## 102.7 Netlist'te ne değişiyor ✔

Asıl gözle görülür fark `results/synthesis/` altındaki `.v` dosyasında.

**Flatten (varsayılan):** tek bir modül tanımı.

```verilog
module i2c_master_top(wb_clk_i, wb_rst_i, arst_i, wb_adr_i, ...);
  // 769 hücrenin tamamı burada, düz liste halinde
endmodule
```

**`SYNTH_NO_FLAT = 1`:** üç modül tanımı ve gerçek örneklemeler.

```verilog
module i2c_master_bit_ctrl(clk, rst, nReset, ena, clk_cnt, cmd, ...);
module i2c_master_byte_ctrl(clk, rst, nReset, ena, clk_cnt, start, ...);
module i2c_master_top(wb_clk_i, wb_rst_i, arst_i, ...);
  ...
  i2c_master_bit_ctrl  bit_controller  ( ... );   // satır 3550
  i2c_master_byte_ctrl byte_controller ( ... );   // satır 5153
endmodule
```

Hiyerarşik netlist ayrıca daha küçük: 91.326 bayta karşılık 112.946
bayt. Tekrar eden alt modüller bir kez tanımlanıp örneklendiği için.
Bu tasarımda her alt modül birer kez kullanılıyor, ama aynı modülün
onlarca örneği olan bir tasarımda fark çok büyür.

Hiyerarşik sürümde `stat` her modülü ayrı ayrı raporluyor — hangi alt
modülün ne kadar alan yediğini görmek istiyorsanız tek yol bu:

| Modül | Hücre | Alan |
|---|---|---|
| `i2c_master_bit_ctrl` | 370 | 3.580,93 µm² |
| `i2c_master_byte_ctrl` | 145 | 1.296,24 µm² |
| `i2c_master_top` (kendi mantığı) | 229 | 2.414,82 µm² |

Alanın yarısına yakınını bit kontrolcüsü yiyor. Flatten edilmiş
netlist'te bu bilgi tamamen kayboluyor.

## 102.8 Ne zaman hiyerarşi korunur ○ ✔

Videoda flatten'in üstünlüğü vurgulanıyor ve haklı olarak. Yine de
`SYNTH_NO_FLAT = 1`'in gerekli olduğu durumlar var:

- **Hata ayıklama.** Alanın nereye gittiğini görmek için (yukarıdaki
  tablo).
- **Makro üretimi.** Bir alt modül ayrı bir bloke (hard macro) olarak
  sertleştirilecekse sınırının korunması gerekir.
- **Eşdeğerlik kontrolü.** `LEC_ENABLE` ile yapılan mantıksal
  eşdeğerlik kontrolü hiyerarşi korunduğunda daha okunaklı sonuç verir.

Hocanın kendi `config.tcl`'i (picorv32) varsayılanı koruyor:

```tcl
set ::env(SYNTH_NO_FLAT) 0
set ::env(SYNTH_FLAT_TOP) 0
```

Buradaki ikinci değişkene dikkat: `SYNTH_FLAT_TOP` ayrı bir şey ve
`scripts/yosys/elaborate.tcl` içinde, **elaborasyon sırasında** en üst
modülü düzleştiriyor. `SYNTH_NO_FLAT` ise sentez sırasındaki genel
`flatten` adımını kontrol ediyor. İkisi karıştırılmamalı.

## 102.9 PVT köşeleri — Ders 7 fragmanı ○ ✔

Videonun sonunda hoca çok köşeli STA'ya değiniyor: çipin en kötü
senaryoda (düşük gerilim, yüksek sıcaklık) da çalışması gerektiği.

Bölüm 95.6'da saydığım 16 zamanlama köşesi tam olarak bunun için var.
Sentez aşamasında yalnızca tipik köşe (`tt_025C_1v80`) kullanılıyor —
yukarıdaki bütün ölçümler de o köşede. Ders 7'de STA işlenirken diğer
köşelerin ne zaman devreye girdiği görülecek.
