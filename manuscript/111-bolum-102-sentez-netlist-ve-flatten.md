# Bölüm 102 — Sentez, netlist ve flatten

Bölüm 101'de kod temizlendi (0. aşama); bu bölümde (Ders 6) o kod standart hücrelere dönüşüyor (1. aşama).
Netlist, tasarımın hücreler ve aralarındaki bağlantılar olarak yazılmış listesidir.
Flatten (düzleştirme), alt modüllerin içeriğini üst modüle açarak modül sınırlarını kaldırma işlemidir.
Videonun ilk on beş dakikası slayttır; ardından dokuz sentez stratejisi canlı olarak denenir (102.4), son bölümde ise `-interactive`
kipinde sentez yapılıp raporlar okunur (102.5).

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

Dokuz stratejinin
karşılaştırması OpenLane'de ayrı bir kip: `SYNTH_EXPLORE` açıldığında
hepsi tek tek çalıştırılıp `reports/synthesis/0-exploration_analysis.html`
üretiliyor (Bölüm 99.1). Hoca bu kipi derste canlı çalıştırıp raporu okuyor ○:
en küçük alan `AREA 1`'de, en kısa gecikme `AREA 3`'te çıkmış, ama `AREA 3` aynı zamanda en çok alanı kaplamış.
Bu yüzden ikisinin arasında kalan `DELAY 3`'ü seçip `config.tcl`'e yazıyor.
Aynı deney kitap için de yapıldı ve aynı sıralamayı verdi ✔ (Bölüm 97.6;
rapordaki hücre sayıları flip-flop'ları içermez):

| Strateji | Kombinasyonel hücre | Alan | Gecikme |
|---|---|---|---|
| `AREA 1` (en az hücre, en küçük alan) | 485 | 4.070 µm² | 3.872 ps |
| `AREA 0` (varsayılan) | 514 | 4.257 µm² | 3.889 ps |
| `DELAY 3` (hocanın seçimi) | 583 | 5.299 µm² | 2.241 ps |
| `AREA 3` (en hızlı) | 832 | 6.401 µm² | 1.534 ps |

Adlar yanıltıcı olabilir. Hocanın da dikkat çektiği gibi, bu tasarımda en hızlı sonucu gecikme için yazılmış `DELAY` ailesi değil
`AREA 3` verdi. Strateji adına değil rapora bakılmalıdır.

## 102.5 Flatten deneyi ✔

Videoda flatten'in hücre sayısını düşürdüğü söyleniyor: `SYNTH_NO_FLAT = 1` iken 774, `0` iken 691 hücre.
Slaytta ise daha önce alınmış başka bir çift duruyor: 712 ve 674.
Bu, videonun ölçülebilir iddialarından biridir; kitap için OpenLane'in kendi sentez adımı çalıştırılarak sınandı.

**Kurulum:** Bölüm 101'de doğrulanan tasarımın hocanın `mbaykenar/openlane-designs` deposundaki hali ve aynı depodaki `config.tcl`; OpenLane `2023.09.21` imajı (Yosys 0.30+48) ve o sürümün PDK'si (Bölüm 97.6).
Hocanın dosyasında strateji `DELAY 3`'tür; karşılaştırma için OpenLane'in varsayılanı olan `AREA 0` da ölçüldü.

| Strateji | `SYNTH_NO_FLAT` | Hücre | Hücre alanı |
|---|---|---|---|
| `DELAY 3` (hocanın dosyası) | 0 (flatten) | **739** | **9.297,67 µm²** |
| `DELAY 3` | 1 | 790 | 9.975,82 µm² |
| `AREA 0` (varsayılan) | 0 (flatten) | **670** | **8.255,42 µm²** |
| `AREA 0` | 1 | 705 | 8.550,70 µm² |

**Hocanın gözlemi doğru:** flatten hem hücre sayısını hem alanı düşürüyor.
Fark `DELAY 3` ile 51 hücre ve %6,8 alan, `AREA 0` ile 35 hücre ve %3,5 alandır (oranlar hiyerarşik sonuca göre).
Aynı deney dokuz stratejinin dokuzunda ve iki OpenLane sürümünde (`2023.09.21` ve `2024.01.12`) yinelendi; on sekiz karşılaştırmanın hepsinde düz sentez daha az hücre ve daha az alan verdi.
Kazancın büyüklüğü ise stratejiye göre çok değişti: alanda en az %2,2, en çok %14,1.

Bu tasarımda flip-flop sayısı bütün ölçümlerde aynı: **154**; fark kombinasyonel mantıktan geliyor.
Başka tasarımlarda düzleştirme, sınır ötesinde sabit kalan, kullanılmayan ya da yinelenen flip-flop'ların silinmesine yol açarak bu sayıyı da değiştirebilir.

Bu oranlar üç kaynak dosyada toplam 1.220 satırlık bir çevre biriminde ölçüldü; farkın büyüklüğü tasarıma bağlıdır ve genel bir oran sayılmamalıdır.

## 102.6 Sayılar neden birebir tutmuyor ◐

Yön aynı, büyüklük mertebesi aynı, ama sayılar birebir değil: canlı çalıştırmada 691 ve 774, hocanın sonradan yayımladığı dosyayla burada 739 ve 790.
Slayttaki çift (674 ve 712) ise buradaki `AREA 0` sonucuna (670 ve 705) çok yakındır; o çalıştırmanın varsayılan stratejiyle yapılmış olması beklenir, ama videoda söylenmiyor.
Canlı çalıştırmadaki iki sayı denenen bileşimlerin (dokuz strateji, iki OpenLane sürümü; ayrıca tampon ekleme, boyutlandırma ve toplayıcı ayarları) hiçbirinde çıkmadı.
Hoca o çalıştırmadan önce stratejiyi `DELAY 3` yapıyor; kullandığı sürüm ve öteki ayarlar bilinmediği için farkın nedeni kesinleştirilemez; ama aşağıdaki aralık, bu büyüklükte bir farkın yalnızca ayarlardan doğabileceğini gösterir:

| OpenLane `2023.09.21`, `SYNTH_NO_FLAT = 0` | Hücre | Hücre alanı |
|---|---|---|
| En az hücre (`AREA 1`) | 641 | 8.068,99 µm² |
| Hocanın dosyası (`DELAY 3`) | 739 | 9.297,67 µm² |
| En çok hücre (`AREA 3`) | 988 | 10.399,97 µm² |

Aynı kod, aynı araç ve aynı kütüphaneyle, yalnızca strateji değiştirilerek hücre sayısı 641 ile 988 arasında oynuyor.
Bu yüzden bir hücre sayısı, hangi sürüm ve hangi stratejiyle alındığı yazılmadan karşılaştırılmamalıdır.

> **Bu kitabın eski ölçümü yanıltıcıydı** ✔
> Kitabın önceki sürümünde bu deney OpenLane'in kendisiyle değil, ayrı kurulmuş bir Yosys 0.33 ile, sentez betiğinin adımları elle taklit edilerek yapılmıştı.
> O ölçüm düz sentez için 769, hiyerarşik sentez için 748 hücre vermiş, kitap da hocanın gözleminin "doğrulanmadığını" yazmıştı.
> Gerçek akış çalıştırılınca yön tersine döndü ve hocanın haklı olduğu görüldü.
> Nedeni de bulundu ✔: OpenLane senteze kütüphanenin tamamını değil, PDK'nin `no_synth.cells` ve `drc_exclude.cells` listelerindeki hücreler çıkarılmış bir kopyasını (`trimmed.lib`) verir. Taklit edilen zincirde kütüphane kırpılmamıştı.
> Bu listeler boşaltılıp OpenLane yeniden çalıştırıldığında 769 hücre ve 7.126,84 µm² çıkar; yani eski ölçüm yinelenir. Akışın gerçekte kullandığı kütüphaneyle aynı tasarım %16 daha büyüktür (8.255,42 µm²).
> Ders: bir akışın sonucu, akışın bir parçası benzetilerek değil, akışın kendisi çalıştırılarak sınanır.

Hücre sayısı ile alan yine de aynı şey değildir.
Yukarıdaki tabloda `DELAY 0` ile alınan 704 hücre 9.057 µm², `DELAY 4` ile alınan 756 hücre 9.106 µm² tutar: hücre sayısı %7 artarken alan yalnızca %0,5 artar.
Alan karşılaştırılırken bakılması gereken değer, `.stat.rpt` dosyasının en altındaki `Chip area` satırıdır.
Bu değer yonganın fiziksel (die) alanı değil, netlist'teki standart hücre alanlarının toplamıdır.

## 102.7 Netlist'te ne değişiyor ✔

`results/synthesis/` altındaki nihai netlist iki durumda da tek modüldür; üç modüllü görünüm, `SYNTH_NO_FLAT = 1` iken ilk aşamanın çıktısı olan `<tasarım>.hierarchy.nl.v` dosyasındadır.
Aşağıdaki örnekler kısaltılmıştır; sayılar 102.5'teki `DELAY 3` çalıştırmasından gelir.

**Flatten (varsayılan):** tek bir modül tanımı.

```verilog
module i2c_master_top(wb_clk_i, wb_rst_i, arst_i, wb_adr_i, ...);
  // 739 hücrenin tamamı burada, düz liste halinde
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

`<tasarım>.hierarchy.nl.v` üzerinde çalıştırılan `stat` her modülü ayrı ayrı raporlar (yöntem 102.8'de); hangi alt modülün ne kadar alan kapladığını görmenin en kolay yolu budur:

| Modül | Hücre | Alan |
|---|---|---|
| `i2c_master_bit_ctrl` | 409 | 5.092,38 µm² |
| `i2c_master_byte_ctrl` (kendi mantığı) | 131 | 1.684,12 µm² |
| `i2c_master_top` (kendi mantığı) | 250 | 3.199,32 µm² |
| **Toplam** | **790** | **9.975,82 µm²** |

Toplam, 102.5'teki `SYNTH_NO_FLAT = 1` satırıyla birebir aynıdır.
Yosys'in modül başına raporunda son iki modülün sayısı birer fazla (132 ve 251) görünür, çünkü `stat` içerdikleri alt modül örneğini de hücre sayar.

Alanın yarısını bit kontrolcüsü kaplıyor.
Düz netlist'in `stat` raporunda, dolayısıyla OpenLane'in nihai `.stat.rpt` dosyasında modül başına bu döküm yer almaz.

## 102.8 Ne zaman hiyerarşi korunur ○ ✔

Hoca küçük tasarımlarda düzleştirmeyi öneriyor, ama hiyerarşiyi korumanın gerekçelerini de sayıyor ○: alt modüller ayrı ayrı izlenebilir, denetim ve doğrulama kolaylaşır.
OpenLane belgesinden de bir öneri okuyor; belge gerçekten öyle diyor ✔ (`hardening_macros.md`, `2023.09.21`): makro çok büyükse (200.000 hücre ve üzeri) `SYNTH_NO_FLAT` 1 yapılarak düzleştirme sentezin sonuna bırakılabilir.

Kitaptaki ölçümler bir yarar daha gösteriyor: alanın hangi modüle gittiği görülür (102.7'deki tablo).
Modül başına alan dökümü, `.hierarchy.nl.v` dosyası Yosys'te okunup `stat -liberty <lib>` çalıştırılarak alınır.
Bu döküm hiyerarşik sentezin sonucudur; düz sentezde (`SYNTH_NO_FLAT = 0`) mantık modül sınırlarını aşarak sadeleştirildiği için oranlar değişebilir.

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

Videonun başlarında, slaytlarda hoca çok köşeli STA'ya değiniyor: çip yalnızca tipik koşulda değil, yavaş ve hızlı köşelerde de çalışmalıdır. Yavaş köşe (yavaş transistörler, düşük gerilim, yüksek sıcaklık) genellikle setup süresi, hızlı köşe (hızlı transistörler, yüksek gerilim, düşük sıcaklık) genellikle hold süresi için belirleyicidir.
PVT; süreç (process), gerilim (voltage) ve sıcaklık (temperature) sözcüklerinin kısaltmasıdır; köşe adlarındaki `ss`, `tt` ve `ff` ön ekleri süreç köşesini (yavaş, tipik, hızlı) gösterir.

PDK'de 16 zamanlama köşesi bulunur (Bölüm 95.6); OpenLane `2023.09.21` sürümünde `sky130_fd_sc_hd` için çok köşeli STA varsayılan olarak bunlardan üçünü kullanır: `tt_025C_1v80`, `ff_n40C_1v95` ve `ss_100C_1v60`.
Sentez aşamasında yalnızca tipik köşe (`tt_025C_1v80`) kullanılıyor —
yukarıdaki bütün ölçümler de o köşede.
Bölüm 103'te STA işlenirken öbür iki köşenin ne zaman devreye girdiği görülecek.
