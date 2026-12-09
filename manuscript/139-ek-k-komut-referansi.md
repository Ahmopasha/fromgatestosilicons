# Ek K — Komut referansı

## K.1 Standalone OpenLane

```bash
# Kurulum
git clone https://github.com/The-OpenROAD-Project/OpenLane.git
cd OpenLane
make                          # = make get-openlane + make pdk
make test                     # spm tasarımıyla uçtan uca doğrulama

# Konteynere girme
make mount

# Tam akış (otomatik)
./flow.tcl -design <klasör>
./flow.tcl -design <klasör> -tag <etiket> -overwrite
./flow.tcl -design <yol/klasör>          # designs/ altında olmak zorunda değil

# Etkileşimli akış
./flow.tcl -interactive
  prep -design <klasör>
  run_synthesis
  run_floorplan
  run_placement
  run_cts
  run_routing

# Yardımcılar
./flow.tcl -design <klasör> -init_design_config   # config.json iskeleti
./flow.tcl -design <klasör> -last_run             # son çalışmayı aç
make clean_runs
```

## K.2 Caravel kullanıcı projesi

```bash
# Şablondan depo türet (GitHub: "Use this template")
git clone git@github.com:<kullanici>/<depo>.git
cd <depo>

export PDK=sky130A            # zaten varsayılan
make setup                    # 9 hedef: bağımlılıklar, OpenLane, PDK (volare), precheck

# Blok sertleştirme (klasör adı = hedef adı)
make user_proj_example
make user_project_wrapper
make <kendi_bloğunuz>

# Ön kontrol
make precheck
```

## K.3 Doğrulama araçları (kitapta kullanılanlar)

```bash
# Linting — OpenLane'in kullandığı tam komut
verilator -Wall --lint-only --Wno-DECLFILENAME \
          --top-module <tasarım> <dosyalar> -Wno-fatal --relative-includes

# Sentez — OpenLane'in adım sırası
yosys -s syn.ys
#   read_verilog / hierarchy -check -top / proc_* / opt_expr
#   [flatten] / fsm / alumacc / share / memory_map / techmap
#   dfflibmap -liberty <lib> / abc -D <ps> -liberty <lib> -script <strateji>
#   setundef -zero / hilomap / splitnets / insbuf
#   stat -top <tasarım> -liberty <lib>
```

## K.4 Önemli dosya yolları

```
runs/<tag>/
├── config.tcl                          ← çözümlenmiş nihai yapılandırma
├── logs/synthesis/linter.log           ← linter (sayı öneki YOK)
├── logs/routing/<n>-detailed.log       ← TritonRoute
├── reports/synthesis/<n>-synthesis.<strateji>.stat.rpt
├── reports/signoff/<tasarım>.xor.gds
├── results/synthesis/<tasarım>.nl.v    ← güçsüz netlist
├── results/synthesis/<tasarım>.pnl.v   ← güçlü netlist (LVS için)
├── results/floorplan/<tasarım>.def
├── results/cts/                        ← .def/.sdc/.odb var, .v YOK
├── tmp/cts/<tasarım>.resized.*         ← saat tamponlu netlist burada
└── results/signoff/<tasarım>.gds       ← NİHAİ ÇIKTI
```

---
