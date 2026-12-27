#!/usr/bin/env bash
# Vivado yerine açık kaynak akış: Yosys (sentez) + nextpnr-himbaechel (yerleştirme, yönlendirme, zamanlama raporu).
#   fpga.sh kur <araç klasörü>                                    nextpnr'ı derler, Artix-7 veri tabanlarını üretir (~40 dk)
#   fpga.sh dene <araç klasörü> <hoca depoları> <çıktı klasörü> [tasarım ...]
# "Hoca depoları": digital-logic-design, computer-architecture ve apis_anatolia klonlarının bulunduğu klasör.
# Gereken paketler: yosys ghdl cmake g++ libboost-all-dev libeigen3-dev pypy3
set -euo pipefail; [ $# -ge 2 ] || { sed -n 2,6p "$0"; exit 1; }
IS=$1; A="$(mkdir -p "$2" && cd "$2" && pwd)"; NP=12b4fb47; TOHUM="${TOHUM:-1 2 3 4 5 6 7 8}"

kur() {
  cd "$A"; [ -d nextpnr ] || git clone https://github.com/openXC7/nextpnr; git -C nextpnr checkout -q $NP; git -C nextpnr submodule update --init --recursive
  [ -d prjxray-db ] || git clone --depth 1 https://github.com/openXC7/prjxray-db
  cmake -S nextpnr -B nextpnr/build -DARCH=himbaechel -DHIMBAECHEL_UARCH=xilinx -DBUILD_GUI=OFF -DBUILD_PYTHON=OFF -DUSE_OPENMP=ON \
    -DCMAKE_BUILD_TYPE=Release -DHIMBAECHEL_PRJXRAY_DB="$A/prjxray-db" -DHIMBAECHEL_XILINX_DEVICES=
  make -C nextpnr/build -j"$(nproc)" nextpnr-himbaechel bbasm
  local g=nextpnr/himbaechel/uarch/xilinx/gen d; mkdir -p db
  for d in xc7a100t xc7a50t; do         # hız derecesi -1, yavaş köşe: nextpnr'ın Vivado'ya göre ayarlanmış gecikmeleri
    pypy3 $g/xilinx_gen.py --xray prjxray-db/artix7 --device $d --timing-cal $g/timing-cal/xc7a50t-1.slow.cal.json --bba db/$d.bba
    nextpnr/build/bba/bbasm --le db/$d.bba db/$d.bin; rm db/$d.bba; done
}
[ "$IS" = kur ] && { kur; exit; }

[ $# -ge 4 ] || { sed -n 2,6p "$0"; exit 1; }
H="$(cd "$3" && pwd)"; mkdir -p "$4"; O="$(cd "$4" && pwd)"; B="$(cd "$(dirname "$0")" && pwd)"; shift 4
export PATH="$A/nextpnr/build:$PATH" A H O B TOHUM
M=$H/digital-logic-design/verilog; W5=$H/computer-architecture/verilog/week5; W3=$H/computer-architecture/verilog/week3; V=$H/apis_anatolia/VHDL_ile_FPGA_PROGRAMLAMA; export M W5 W3 V

# yerlestir <ad> <üst modül> <aygıt> <xdc> <Yosys okuma komutları>
yerlestir() {
  local ad=$1 ust=$2 ayg=$3 xdc=$4 oku=$5 yonga s
  yonga=$(sed -E 's/(xc7a[0-9]+t).*/\1/' <<< "$ayg"); [ "$yonga" != xc7a35t ] || yonga=xc7a50t    # 35T, 50T ile aynı yongadır
  yosys -q -l $ad.yosys.log -p "$oku; synth_xilinx -flatten -abc9 -arch xc7 -top $ust; write_json $ad.json" > /dev/null || { tail -n 5 $ad.yosys.log; return 1; }
  for s in $TOHUM; do nextpnr-himbaechel --device $ayg --chipdb "$A/db/$yonga.bin" --json $ad.json -o "xdc=$xdc" --seed $s --timing-allow-fail \
      --report $ad.$s.rapor.json -q -l $ad.$s.log > /dev/null 2>&1 || { grep -m3 ERROR $ad.$s.log; return 1; }; done
  python3 -I "$B/rapor.py" $ad "$ayg" $ad.yosys.log $(for s in $TOHUM; do echo $ad.$s.rapor.json; done)
}
# sarili <ad> <modül> <Yosys okuma komutları>: modülü yazmaçlar arasına koyup yerleştirir
sarili() {
  yosys -q -l $1.tek.log -p "$3; synth_xilinx -flatten -abc9 -arch xc7 -top $2; write_json $1.tek.json" > /dev/null || { tail -n 5 $1.tek.log; return 1; }
  echo "$1, tek başına: $(sed -n '/Printing statistics/,$p' $1.tek.log | awk '/Number of cells/{t=$4} /^ +[A-Z][A-Z0-9_]+ +[0-9]+$/{printf " %s=%s",$1,$2} END{print "; toplam " t}')"
  python3 -I "$B/sar.py" $1.tek.json $2 > $1.sarili.v
  { echo "create_clock -period 5.000 [get_ports clk]"; for p in "clk E3" "si C17" "al D18" "so H17"; do set -- $p "$@"; echo "set_property PACKAGE_PIN $2 [get_ports $1]"; echo "set_property IOSTANDARD LVCMOS33 [get_ports $1]"; shift 2; done; } > $1.xdc
  yerlestir $1 sarili $ARTIX $1.xdc "$3; read_verilog $1.sarili.v"
}
tek() { local t; t=$(mktemp -d); (cd "$t" && "s_$1") > "$t/cikti" 2>&1 || true; cp "$t/cikti" "$O/$1.txt"; echo "bitti: $1 ($t)"; }

ARTIX=xc7a100tcsg324-1
s_bolum53_toplayicilar() {
  sarili rca ripple_carry_adder "read_verilog $W5/ripple_carry_adder.v $W3/full_adder.v"
  sarili cla cla32 "read_verilog $W5/cla32.v $W5/cla16.v $W5/cla8.v $W5/cla4.v $W5/cla2.v $W5/cla1.v $W5/prop_gen.v"
  sarili arti arti "read_verilog $B/arti.v"
  sarili add_sub add_sub "read_verilog -I$W5 $W5/add_sub.v"
}
s_bolum54_carpicilar() {
  mkdir -p lut; grep -v 'define USE_DSP' "$W5/defines.vh" > lut/defines.vh; cp "$W5/multu.v" lut/
  sarili multu_lut multu "read_verilog -Ilut lut/multu.v"
  sarili multu_dsp multu "read_verilog -I$W5 $W5/multu.v"
}
s_bolum67_islemci() { sarili rv32i_cekirdek cekirdek "read_verilog -sv $B/../kisim-3/rv32i/cekirdek.v"; }     # önbelleksiz çekirdek
s_bolum17_fsm_adas() { kisit "$M/week9/constr.xdc" > k.xdc; yerlestir fsm_adas fsm_adas xc7a35tcpg236-1 k.xdc "read_verilog $M/week8/fsm_adas.v"; }
s_bolum20_21_pipeline() {
  local f; kisit "$M/week11/constr_pipeline.xdc" > k.xdc
  for f in pipeline pipeline_solved pipeline_shared; do yerlestir $f "$(sed -nE 's/^module +([a-z_]+).*/\1/p' "$M/week11/$f.v" | head -1)" xc7a35tcpg236-1 k.xdc "read_verilog $M/week11/$f.v"; done
}
s_bolum37_toplayici() {
  local d=$V/ders35 a; kisit "$d/top.xdc" > k.xdc
  for a in seq pip; do sed "s/component adder_seq is/component yok is/; s/^I_adder_seq : adder_seq/I_adder_seq : adder_$a/; /^-- /!s/component yok is/component adder_seq is/" "$d/top.vhd" > top.vhd
    ghdl --synth -fsynopsys --std=08 --out=verilog "$V/ders34/adder_seq.vhd" "$V/ders34/adder_pip.vhd" top.vhd -e top > $a.v 2> $a.log || { cat $a.log; return 1; }
    yerlestir ders35_$a top $ARTIX k.xdc "read_verilog $a.v"; done
}
kisit() {                                          # hocanın XDC dosyası; her pine G/Ç standardı yazılır (nextpnr ister)
  tr -d '\r' < "$1" | grep -v IOSTANDARD; echo
  tr -d '\r' < "$1" | sed -nE 's/^set_property PACKAGE_PIN [A-Z0-9]+ (\[get_ports .*\])$/set_property IOSTANDARD LVCMOS33 \1/p'
}

for f in $(declare -F | awk '{print $3}'); do export -f "$f"; done; export ARTIX
if [ $# -gt 0 ]; then ADLAR=("$@"); else mapfile -t ADLAR < <(declare -F | awk '$3 ~ /^s_/ {print substr($3,3)}'); fi
printf '%s\n' "${ADLAR[@]}" | xargs -P 4 -I{} bash -c 'tek {}'
