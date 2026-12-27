# Ek K — Komut referansı

Bu ek, Kısım V'te geçen komutları ve dosya yollarını toplar. OpenLane
komutları `2023.09.21` sürümüne göredir. Caravel projesi, kendi Makefile'ındaki `OPENLANE_TAG` ile belirlenen sürümü kurar (incelenen şablonda 2023.07.19-1, Bölüm 111.5); K.4'teki dosya adları o sürümde küçük farklar gösterebilir.

## K.1 Bağımsız OpenLane kurulumu

```bash
# Kurulum
git clone https://github.com/The-OpenROAD-Project/OpenLane.git
cd OpenLane
git checkout 2023.09.21       # bu ekin esas aldığı sürüm
make                          # = make get-openlane + make pdk
make test                     # spm tasarımıyla uçtan uca deneme

# Konteynere girme
make mount

# Tam akış (konteynerin içinde)
./flow.tcl -design <klasör>
./flow.tcl -design <klasör> -tag <etiket> -overwrite   # aynı etiketli önceki çalışmayı siler
./flow.tcl -design <yol/klasör>                        # designs/ altında olması gerekmez
./flow.tcl -design <klasör> -last_run                  # en son çalışmanın etiketiyle sürdür

# Yapılandırma iskeleti (config.json) oluşturma
./flow.tcl -design <klasör> -init_design_config -add_to_designs

# Etkileşimli kip: Tcl konsolunu açar
./flow.tcl -interactive
```

Konsolda yazılan komutlar Tcl'dir; aşağıdaki dizi yönlendirmeye kadarki ana adımları verir, akışın tamamı değildir (CTS sonrası zamanlama onarımı ve sign-off adımları yoktur; sign-off için Bölüm 108):

```tcl
prep -design <klasör>
run_synthesis
run_floorplan
run_placement
run_cts
run_routing
```

Docker kurulamayan bir Linux makinesinde aynı araçlar, kitabın deposundaki
betiklerle de çalıştırılabilir (`dogrulama/kisim-5`; `root` yetkisi ve
yaklaşık 6 GB disk ister). Betikler, OpenLane'in Docker imajını ve hazır
PDK'yi indirip bir klasöre açar (Bölüm 97.6):

```bash
./openlane_kur.sh r23 ~/ol                       # r23 = 2023.09.21
./calistir.sh hazirla ~/ol ~/is <openlane-designs klonu> <apis_anatolia klonu>
sudo ./calistir.sh akis ~/ol ~/is 'r23.*hoca'    # sonuç: ~/is/tasarim/<tasarım>/runs/
```

Konteynerin dışında, `make clean_runs` `designs/`, `designs/ci/` ve `tests/` altındaki bütün tasarımların `runs/` dizinlerini ve `_build/it_tc_logs` dizinini siler (Bölüm 97.3).

## K.2 Caravel kullanıcı projesi

```bash
# Önce GitHub'da "Use this template" ile depo türetilir (Bölüm 111.1)
git clone git@github.com:<kullanici>/<depo>.git
cd <depo>

export PDK=sky130A            # Makefile'daki varsayılan da budur
# OPENLANE_ROOT tanımlıysa K.1'deki klonu göstermesin: make setup o dizini silip yeniden klonlar
make setup                    # bağımlılıklar, OpenLane, PDK, precheck (Bölüm 111.4)

# Blok sertleştirme: hedefin adı openlane/ altındaki klasörün adıdır
make user_proj_example        # örnek blok
make <blok_klasoru>           # kendi bloğunuz
make user_project_wrapper     # en son: blokları içeren wrapper

# Tape-out ön kontrolü (Bölüm 112.7)
make run-precheck
DISABLE_LVS=1 make run-precheck   # LVS, OEB ve PDN denetimleri olmadan
```

## K.3 Linter ve sentez araçları

```bash
# Linter: OpenLane'in çağırdığı komutun çekirdeği (Bölüm 101.2)
verilator -Wall --lint-only --Wno-DECLFILENAME \
          --top-module <tasarım> <dosyalar> -Wno-fatal --relative-includes
```

OpenLane sentezi `scripts/yosys/synth.tcl` ile yapar; adımların sırası
Bölüm 102.3'tedir. Yosys tek başına kullanılacaksa hücre sayısını ve alanı görmek için sadeleştirilmiş bir dizi yeterlidir (Bölüm 99.2):

```text
read_verilog <dosyalar>
synth -top <tasarım> -flatten
dfflibmap -liberty <lib>
abc -liberty <lib>
stat -top <tasarım> -liberty <lib>
```

## K.4 Önemli dosya yolları

Yollar, hocanın I2C tasarımı `2023.09.21` ile GDSII'ye kadar götürülürken
oluşan dizinle karşılaştırıldı ✔ (Bölüm 97.6).

`<n>`, dosyayı üreten adımın sıra numarasıdır (Bölüm 98.6). `<tasarım>`, yapılandırmadaki `DESIGN_NAME` değeridir (üst modülün adı); klasör adıyla aynı olmayabilir. Yollar tasarım klasörüne göredir; Caravel projesinde bu klasör `openlane/<blok_klasoru>/`'dur.

```
<tasarım klasörü>/runs/<etiket>/
├── config.tcl                             ← çözümlenmiş yapılandırma
├── logs/synthesis/linter.log              ← linter; sayı öneki yok
├── logs/routing/<n>-detailed.log          ← ayrıntılı yönlendirme
├── reports/synthesis/<n>-synthesis.<strateji>.stat.rpt
├── reports/signoff/<n>-xor.rpt, .xml      ← Magic ile KLayout farkı
├── results/synthesis/<tasarım>.v          ← sentez netlist'i
├── results/floorplan/<tasarım>.def
├── results/cts/<tasarım>.def, .sdc, .odb  ← netlist yok (Bölüm 106.5)
├── tmp/cts/<n>-<tasarım>.resized.nl.v     ← saat tamponlu netlist
├── results/routing/<tasarım>.nl.v         ← yönlendirme sonrası netlist
├── results/routing/<tasarım>.pnl.v        ← aynısı, güç bağlantılarıyla
├── results/signoff/<tasarım>.gds          ← nihai GDS
└── results/final/                         ← nihai çıktıların kopyaları
```

`tmp/cts/` altındaki netlist'i CTS sonrası zamanlama onarımı adımı yazar; bu adım tam akışta `PL_RESIZER_TIMING_OPTIMIZATIONS` açıkken (varsayılan) çalışır, K.1'deki etkileşimli dizide yoktur.
