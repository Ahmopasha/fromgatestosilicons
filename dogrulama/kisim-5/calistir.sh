#!/usr/bin/env bash
# Kısım V doğrulaması: hocanın tasarımlarını OpenLane 1 ile çalıştırır (Docker gerekmez, root yetkisi gerekir).
# Kullanım: calistir.sh <hazirla|akis|sentez|kesif|linter|topla> <OpenLane klasörü> <iş klasörü> [...]
#   hazirla … <openlane-designs klonu> <apis_anatolia klonu>   tasarımları iş klasörüne kopyalar
#   akis    … [süzgeç]                   calismalar.txt'teki akışları dörder dörder çalıştırır (süzgeç: grep -E deseni)
#   sentez  …                            strateji taraması: 9 strateji × düz/hiyerarşik × r23 ve r24 (yalnızca sentez)
#   kesif   …                            OpenLane'in kendi strateji taraması (-synth_explore; önce 'r23 hoca' akışı bitmiş olmalı)
#   linter  …                            r23 imajındaki Verilator'la uyarıları sayar (önce 'r23 hoca' akışı bitmiş olmalı)
#   topla   … <çıktı klasörü>            biten çalışmaların sayılarını ve kitaptaki rapor örneklerini yazar
# OpenLane klasörünü önce openlane_kur.sh ile r22, r23 ve r24 için hazırlayın.
set -u; [ $# -ge 3 ] || { sed -n 2,10p "$0"; exit 1; }
B=$(dirname "$(realpath "$0")") IS_=$1; export OLKLASOR=$(realpath "$2") ISKLASOR=$(realpath -m "$3") B; shift 3
T=$ISKLASOR/tasarim
kuyruk() { tr '\n' '\0' | xargs -0 -P4 -I{} bash -c 'IFS="|" read -ra p <<< "{}"; "$B/akis.sh" "${p[@]}"'; }
case $IS_ in
hazirla)
  mkdir -p "$T/counter/src"
  for d in i2c_master_top picorv32; do cp -r "$1/designs/$d" "$T/"; done
  cp "$2/OPEN_SOURCE_ASIC_DESIGN/rtl/counter.v" "$T/counter/src/"
  printf 'set ::env(DESIGN_NAME) "counter"\nset ::env(VERILOG_FILES) [glob $::env(DESIGN_DIR)/src/*.v]\nset ::env(CLOCK_PORT) "clk"\nset ::env(CLOCK_PERIOD) "10"\n' > "$T/counter/config.tcl" ;;
akis) grep -v '^#' "$B/calismalar.txt" | grep -E "${1:-.}" | kuyruk ;;
sentez)
  for r in r23 r24; do for s in "AREA 0" "AREA 1" "AREA 2" "AREA 3" "DELAY 0" "DELAY 1" "DELAY 2" "DELAY 3" "DELAY 4"; do for n in 0 1; do
    echo "-s|$r|i2c_master_top|s-${s/ /}-nf$n|QUIT_ON_LINTER_ERRORS=0|SYNTH_STRATEGY=$s|SYNTH_NO_FLAT=$n"; done; done; done | kuyruk > /dev/null
  for d in "$T"/i2c_master_top/runs/r2[34]-s-*; do f=$(ls "$d"/reports/synthesis/1-synthesis.*.stat.rpt)
    echo "$(basename "$d") $(awk '/Number of cells/{c=$4} /Chip area/{a=$NF} /__(df|edf|sdf)/{f+=$2} END{print "hücre", c, "alan", a, "ff", f}' "$f")"; done ;;
kesif)
  "$B/kap.sh" r23 './flow.tcl -design /is/tasarim/i2c_master_top -config_file /is/tasarim/i2c_master_top/ek-r23-hoca.tcl -tag r23-kesif -overwrite -ignore_mismatches -synth_explore' < /dev/null | tail -3 ;;
linter)
  "$B/kap.sh" r23 'cd /is/tasarim/i2c_master_top/runs/r23-hoca; for ek in "" --no-timing --timing; do
    verilator -Wall --lint-only --Wno-DECLFILENAME --top-module i2c_master_top $ek tmp/synthesis/blackbox/sky130_fd_sc_hd__blackbox.v /is/tasarim/i2c_master_top/src/*.v -Wno-fatal --relative-includes > /tmp/l 2>&1
    echo "[${ek:-seçeneksiz}] uyarı $(grep -c %Warning /tmp/l), hata $(grep -c %Error /tmp/l): $(grep -oE "%(Warning|Error)[-A-Z]*" /tmp/l | sort | uniq -c | tr -s " " | paste -sd";")"; done' ;;
topla)
  O=$(realpath -m "$1"); mkdir -p "$O"; A=$T/i2c_master_top/runs/r23-hoca; cd "$T" || exit
  grep -v '^#' "$B/calismalar.txt" | while IFS='|' read -r r d t _; do [ -d "$d/runs/$r-$t" ] && python3 -I "$B/ozet.py" "$d/runs/$r-$t"; done > "$O/akislar.txt"
  grep -v '^#' "$B/calismalar.txt" | while IFS='|' read -r r d t _; do
    C="$d/runs/$r-$t"; [ -d "$C" ] || continue
    if grep -q "Flow complete" "$C/openlane.log"; then s="tamamlandı"
    else s="durdu: $(cat "$C/openlane.log" "$C"/logs/*/*.log | grep -E '^\[ERROR [A-Z]+-[0-9]+\]|^Error: |Number of violations is|Suggested target' | sort -u | paste -sd'|' | cut -c1-300)"; fi
    echo "$r $d $t: $s"; done > "$O/durumlar.txt"
  for d in "$OLKLASOR"/r2*/openlane/designs/spm/runs/deneme; do [ -d "$d" ] && { echo "## $(echo "$d" | grep -oE 'r2[234]' | head -1)"; python3 -I "$B/ozet.py" "$d"; }; done > "$O/spm.txt"
  for f in "$T"/i2c_master_top/runs/r23-kesif/reports/synthesis/*exploration_analysis.html; do [ -f "$f" ] && python3 -I "$B/tablo.py" "$f" > "$O/strateji_kesif.txt"; done
  cp "$A"/reports/manufacturability.rpt "$O/A_manufacturability.rpt"
  cp "$A"/reports/signoff/*antenna_violators.rpt "$O/A_anten.rpt"
  cp "$A"/reports/synthesis/1-synthesis.*.stat.rpt "$O/A_sentez.rpt"
  grep -hE "Completing 100%|Start [0-9]+(st|nd|rd|th) opt|Total (wire length|number of vias)" "$A"/logs/routing/*-detailed.log | head -60 > "$O/A_yonlendirme.txt" ;;
*) sed -n 2,10p "$0"; exit 1 ;;
esac
