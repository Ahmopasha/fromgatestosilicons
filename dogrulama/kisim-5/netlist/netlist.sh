#!/usr/bin/env bash
# I2C tasarımını yerleşim sonrası netlist'i ve SDF gecikmeleriyle simüle eder (Bölüm 103.8).
# Kullanım: netlist.sh <OpenLane klasörü> <iş klasörü> <Icarus 13 bin klasörü> [süzgeç]
# Önce: ../calistir.sh akis … 'r23.*i2c.*hoca'. Icarus 13 gerekir: Ubuntu 24.04'teki 12.0, SDF'nin INTERCONNECT
# satırlarını uygulamaz (github.com/steveicarus/iverilog, v13_0 etiketi; autoconf.sh, configure, make).
set -u; [ $# -ge 3 ] || { sed -n 2,5p "$0"; exit 1; }
B=$(dirname "$(realpath "$0")") O=$(realpath "$1") I=$(realpath "$2") V=$(realpath "$3"); export B O I V
export R=$I/tasarim/i2c_master_top/runs/r23-hoca H=$O/r23/pdk/sky130A/libs.ref/sky130_fd_sc_hd/verilog
S=$I/tasarim/i2c_master_top/src
dene() {  # dene <köşe> <periyot, ps> [+sayac]: SDF'li simülasyon, tek satır sonuç
  local w s o; w=$(mktemp -d) s=$R/results/routing/mca/process_corner_nom/i2c_master_top.$1.sdf
  python3 "$B/sdf_denetim.py" "$s" "$w/d.v" > "$w/flop"
  "$V/iverilog" -g2012 -gspecify -ginterconnect -Ttyp -s tb_i2c -s sdf_denetim -DDUT=tb_i2c.dut -DNETLIST -DUSE_POWER_PINS \
    -DSDF="\"$s\"" -Ptb_i2c.PERIYOT="$2" -o "$w/s" "$B/tb_i2c.v" "$w/d.v" "$R/results/routing/i2c_master_top.pnl.v" \
    "$H/primitives.v" "$H/sky130_fd_sc_hd.v" 2> "$w/uyari"
  "$V/vvp" -n "$w/s" "+denetim_basla=$(python3 -c "print(10*$2/1000)")" ${3:-} > "$w/o" 2>&1
  o=$(grep -c HATA "$w/o"); [ "$o" = 0 ] && o=doğru || o=yanlış
  printf '%-8s %6s ps  işlev %-7s %s%s\n' "$1" "$2" "$o" "$(grep '^zamanlama' "$w/o")" "${3:+  [$3]}"
  [ "${AYRINTI:-}" ] && cat "$w/o"; rm -rf "$w"; }
export -f dene
echo '$ RTL, sentez netlist'"'"'i ve yerleşim sonrası netlist (gecikmesiz)'; "$V/iverilog" -V 2> /dev/null | head -1
w=$(mktemp -d); F="-g2012 -s tb_i2c -DFUNCTIONAL -DUNIT_DELAY=#0.1"
"$V/iverilog" -g2012 -s tb_i2c -I"$S" -o $w/a "$B/tb_i2c.v" "$S"/timescale.v "$S"/i2c_master_{top,byte_ctrl,bit_ctrl}.v && "$V/vvp" -n $w/a | grep -v finish
"$V/iverilog" $F -o $w/b "$B/tb_i2c.v" "$R/results/synthesis/i2c_master_top.v" "$H"/{primitives,sky130_fd_sc_hd}.v && "$V/vvp" -n $w/b | grep hata,
"$V/iverilog" $F -DNETLIST -DUSE_POWER_PINS -o $w/c "$B/tb_i2c.v" "$R/results/routing/i2c_master_top.pnl.v" "$H"/{primitives,sky130_fd_sc_hd}.v && "$V/vvp" -n $w/c | grep hata,; rm -rf $w
echo; echo '$ SDF gecikmeleriyle, üç köşe'
for k in Fastest Typical Slowest; do for p in 100000 10000; do echo $k $p; done; done | xargs -P4 -L1 bash -c 'dene "$@"' _ | sort
echo; echo '$ periyot taraması (Slowest: STA en kısa periyodu 5,12 ns veriyor)'
{ for p in $(seq 5200 -200 3800); do echo Slowest $p; echo Slowest $p +sayac; done; for p in $(seq 2600 -200 1600); do echo Typical $p +sayac; done; } |
  xargs -P4 -L1 bash -c 'dene "$@"' _ | sort -k1,1 -k7,7 -k2,2nr
