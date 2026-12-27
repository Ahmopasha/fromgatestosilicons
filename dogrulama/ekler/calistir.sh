#!/usr/bin/env bash
# Ek D, E ve F doğrulaması. Kullanım: calistir.sh <apis_anatolia klonu> <çıktı klasörü> [sınama adı ...]
set -u; [ $# -ge 2 ] || { sed -n 2p "$0"; exit 1; }
V="$(cd "$1" && pwd)/VHDL_ile_FPGA_PROGRAMLAMA"; mkdir -p "$2"; O="$(cd "$2" && pwd)"; shift 2
K="$(cd "$(dirname "$0")" && pwd)"; B="python3 $K/../araclar/blok_cikar.py"; export V O K B
calis() { echo "\$ $*"; "$@" 2>&1; local k=$?; [ $k -eq 0 ] || echo "(çıkış kodu $k)"; }
iki() {                                            # iki <ad>: kitaptaki iki sürümü çalıştır, satırları karşılaştır
  $B 132 "entity $1 is" > $1.vhd; $B 132 "module $1 " > $1.v
  ghdl -a --std=08 $1.vhd "$K/tb_$1.vhd" && ghdl -e --std=08 tb_$1 && ghdl -r --std=08 tb_$1 | grep -v '^simulation finished' > vhdl.out
  iverilog -o v.vvp $1.v "$K/tb_$1.v" && vvp v.vvp > verilog.out
  head -"$2" vhdl.out; diff vhdl.out verilog.out > fark && echo "iki dilin çıktısı aynı ($(wc -l < vhdl.out) satır)" || { echo "FARK VAR"; head fark; }
}
s_ekd_sayac() {
  iki counter 26
  echo "--- N = 30 ve N = 31 (2**N - 1 tamsayı olarak hesaplanır)"
  for n in 30 31; do echo "N=$n"; ghdl --synth --std=08 -gN=$n counter.vhd -e counter 2>&1 | grep -iE "error|overflow|^architecture" | head -2
    printf 'entity t is end entity; library ieee; use ieee.std_logic_1164.all; architecture a of t is signal c,x : std_logic := %s; begin u : entity work.counter generic map (%d) port map (c,c,c,open,x); end architecture;\n' "'0'" $n > t.vhd; ghdl -a --std=08 t.vhd; ghdl -e --std=08 t; ghdl -r --std=08 t --stop-time=1ns 2>&1 | head -2; done
}
s_ekd_fsm() {
  iki fsm 12
  echo "--- default dalı silinirse (Yosys)"; sed '/default: sonraki/d' fsm.v > f2.v
  for f in fsm f2; do echo "$f.v: $(yosys -p "read_verilog $f.v; proc; stat" | grep -cE '^Latch inferred') latch"; yosys -p "read_verilog $f.v; proc" | grep -iE "^Latch inferred" ; done
  echo "--- VHDL'de S2 dalı silinirse"; sed '/when S2 =>/d' fsm.vhd > f3.vhd; calis ghdl -a --std=08 f3.vhd
}
s_ekd_farklar() {
  echo "--- Verilog (Icarus)"; iverilog -o f.vvp "$K/farklar.v" && vvp f.vvp
  echo "--- VHDL (GHDL)"; ghdl -a --std=08 "$K/farklar.vhd" && ghdl -e --std=08 farklar && ghdl -r --std=08 farklar 2>&1 | sed 's/^.*farklar.vhd:[0-9]*:[0-9]*:@//'
}
s_eke_kaliplar() {
  $B 133 'entity tb_tasarim is' > tb_tasarim.vhd; calis ghdl -a --std=08 "$K/tasarim.vhd" tb_tasarim.vhd; calis ghdl -r --std=08 tb_tasarim
  $B 133 'clk <= not clk after c_clkperiod/2;' 2 > E2A; $B 133 "tick <= '0';" > E8
  sed -e '/@E2A@/{r E2A
d}' -e '/@E8@/{r E8
d}' "$K/kaliplar.vhd" > kaliplar.vhd
  calis ghdl -a --std=08 kaliplar.vhd; calis ghdl -r --std=08 kaliplar
  $B 133 'hread    (L_RD, V_RD);' | sed -e '/^use std/d' -e '/^\.\.\.$/d' -e 's/^        \.\.\.$/        cikis <= not V_RD; wait for 1 ns;/' > E10
  sed -e '/@E10@/{r E10
d}' "$K/dosya.vhd" > dosya.vhd; printf '0000FFFF\nDEADBEEF\n' > girdi.txt
  calis ghdl -a --std=08 dosya.vhd; calis ghdl -r --std=08 dosya; echo "cikti.txt:"; cat cikti.txt
}
s_ekf_klasor() {                                   # bütün klasör: her ders kendi kütüphanesinde, bağımlılık sırası bulunana dek yinelenir
  local d f n t=0 h=0 k eski
  for d in "$V"/*/; do
    n=$(basename "$d"); mkdir -p "w/$n"; find "$d" -name '*.vhd' | sort > kalan; [ -s kalan ] || continue
    k=$(wc -l < kalan); t=$((t+k)); eski=0
    while [ "$(wc -l < kalan)" != "$eski" ]; do eski=$(wc -l < kalan); : > yeni
      while read -r f; do ghdl -a --std=08 -fsynopsys --workdir="w/$n" "$f" > /dev/null 2>&1 || echo "$f" >> yeni; done < kalan; mv yeni kalan; done
    h=$((h+$(wc -l < kalan))); while read -r f; do echo "$n/${f#"$d"}: $(ghdl -a --std=08 -fsynopsys --workdir="w/$n" "$f" 2>&1 | grep -v note: | head -1 | sed 's/^[^ ]*\.vhd://')"; done < kalan
  done; echo "$t VHDL dosyasının $h tanesi analizden geçmedi"
}
bir() { local T; T=$(mktemp -d); cd "$T" || exit 1; "s_$1" 2>&1 | sed -E "s#$T/##g; s#$K/##g; s#$V/##g" > "$O/$1.txt"; rm -rf "$T"; echo "bitti: $1"; }
export -f $(declare -F | awk '{print $3}')
if [ $# -eq 0 ]; then set -- $(declare -F | awk '{print $3}' | sed -n 's/^s_//p'); fi
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'bir {}'
