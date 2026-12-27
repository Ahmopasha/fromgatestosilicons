#!/usr/bin/env bash
# Kısım II'deki UART'ı (Ders 17 ve 18, VHDL) GDSII'ye götürür ve çıkan netlist'i simüle eder (Bölüm 109.7).
# Kullanım: uart.sh <hazirla|akis|sina|rastgele> <OpenLane klasörü> <iş klasörü> <apis_anatolia klonu | Icarus 13 bin klasörü>
#   hazirla … <apis_anatolia klonu>    VHDL'i GHDL ile Verilog'a çevirir; reset'siz (hocanınki) ve reset'li iki tasarım kurar
#   akis    …                          ikisini de OpenLane r23 ile RTL'den GDSII'ye götürür
#   sina    … <Icarus 13 bin klasörü>  RTL'i, sentez netlist'ini ve yerleşim sonrası netlist'i (SDF ile de) aynı testbench'le sınar
#   rastgele … <Icarus 13 bin klasörü> yazmaçların açılış değerini rastgele verip RTL'i 100'er kez sınar
set -u; [ $# -ge 3 ] || { sed -n 2,7p "$0"; exit 1; }
B=$(dirname "$(realpath "$0")") I=$(realpath -m "$3") O=$(realpath "$2"); export B I O
T=$I/tasarim
case $1 in
hazirla)
  V=$(realpath "$4")/VHDL_ile_FPGA_PROGRAMLAMA
  for s in uart_resetsiz uart_resetli; do
    D=$T/$s; mkdir -p "$D/src" "$D/vhdl"
    if [ $s = uart_resetli ]; then
      for f in ders17/uart_tx ders18/uart_rx; do python3 -I "$B/reset_ekle.py" "$V/$f.vhd" "$D/vhdl/$(basename $f).vhd"; done
      sed 's/port map (clk => clk,/port map (clk => clk, rst_i => rst_i,/' "$B/uart_ust.vhd" > "$D/vhdl/uart_ust.vhd"
    else cp "$V/ders17/uart_tx.vhd" "$V/ders18/uart_rx.vhd" "$B/uart_ust.vhd" "$D/vhdl/"; fi
    (cd "$D/vhdl" && rm -f work-obj*.cf && ghdl --synth --std=08 --out=verilog uart_tx.vhd uart_rx.vhd uart_ust.vhd -e uart_ust > "$D/src/uart_ust.v" && rm -f work-obj*.cf) || exit 1
    printf 'set ::env(DESIGN_NAME) "uart_ust"\nset ::env(VERILOG_FILES) [glob $::env(DESIGN_DIR)/src/*.v]\nset ::env(CLOCK_PORT) "clk"\nset ::env(CLOCK_PERIOD) "10"\nset ::env(FP_CORE_UTIL) 45\nset ::env(QUIT_ON_LINTER_ERRORS) 0\n' > "$D/config.tcl"
  done ;;
akis) export OLKLASOR=$O ISKLASOR=$I; for s in uart_resetsiz uart_resetli; do "$B/../akis.sh" r23 $s son & done; wait ;;
sina)
  V=$(realpath "$4") H=$O/r23/pdk/sky130A/libs.ref/sky130_fd_sc_hd/verilog; H="$H/primitives.v $H/sky130_fd_sc_hd.v"; export V H T
  FF='-DFUNCTIONAL -DUNIT_DELAY=#0.1'; export FF
  kos() { local w; w=$(mktemp -d); "$V/iverilog" -g2012 -s tb_uart_ust -o $w/s "${@:2}" "$B/tb_uart_ust.v" 2> $w/u && printf '%-58s %s\n' "$1" "$("$V/vvp" -n $w/s 2>&1 | grep gonderilen)"; rm -rf $w; }
  export -f kos
  { for s in uart_resetsiz uart_resetli; do R=$T/$s/runs/r23-son/results
      printf '%s\0' "kos '$s, RTL' $T/$s/src/uart_ust.v" "kos '$s, sentez netlisti' $FF $R/synthesis/uart_ust.v $H" \
        "kos '$s, yerlesim sonrasi netlist' $FF -DNETLIST -DUSE_POWER_PINS $R/routing/uart_ust.pnl.v $H"; done
    for k in Fastest Typical Slowest; do printf '%s\0' "kos 'uart_resetli, netlist + SDF, $k, 100 MHz' -gspecify -ginterconnect -Ttyp -DNETLIST -DUSE_POWER_PINS -DSDF='\"$T/uart_resetli/runs/r23-son/results/routing/mca/process_corner_nom/uart_ust.$k.sdf\"' $T/uart_resetli/runs/r23-son/results/routing/uart_ust.pnl.v $H"; done
  } | xargs -0 -P4 -I{} bash -c '{}' | sort -s -k1,1r ;;
rastgele)
  V=$(realpath "$4"); export V T
  dene() {  # dene <tasarım> <bekleme> <tohum>: yazmaçların açılış değeri rastgele, dört bayt
    local w; w=$(mktemp -d); python3 -I "$B/acilis_rastgele.py" "$T/$1/src/uart_ust.v" $3 > $w/r.v
    "$V/iverilog" -g2012 -s tb_uart_ust -Ptb_uart_ust.BAYT=4 -Ptb_uart_ust.BEKLE=$2 -o $w/s $w/r.v "$B/tb_uart_ust.v" && "$V/vvp" -n $w/s | sed "s/^/$1 $2 /"; rm -rf $w; }
  export -f dene; echo "Yazmaçların açılış değeri rastgele, 100 deneme, dörder bayt:"
  for a in "uart_resetsiz 20" "uart_resetsiz 20000" "uart_resetli 20"; do for t in $(seq 100); do echo $a $t; done; done | xargs -P4 -L1 bash -c 'dene "$@"' _ | tr -d , |
    awk '{a=$1" "$2; n[a]++; if ($7==4 && $10==4) k[a]++; else if ($7<4) e[a]++; else f[a]++} END{for (a in n) {split(a,p," "); printf "%-14s ilk bayttan önce %5d çevrim: hatasız %d, bayt kaybı %d, yalnızca fazladan bayt %d\n",p[1],p[2],k[a],e[a],f[a]}}' | sort ;;
*) sed -n 2,7p "$0"; exit 1 ;;
esac
