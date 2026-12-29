#!/usr/bin/env bash
# Kısım I doğrulaması. Kullanım: calistir.sh <digital-logic-design klonu> <çıktı klasörü>
set -u
D="$(cd "$1" && pwd)/verilog"; mkdir -p "$2"; O="$(cd "$2" && pwd)"; K="$(cd "$(dirname "$0")" && pwd)"; B="python3 $K/../araclar/blok_cikar.py"
T="$(mktemp -d)"; cd "$T"
kos() { local ad="$1"; shift; { iverilog -g2005 -o "$ad.vvp" "$@" 2>&1 && vvp -n "$ad.vvp" 2>&1; } | sed "s#$T/##g; s#$D/##g; s#$K/##g" > "$O/$ad.txt"; echo "== $ad"; cat "$O/$ad.txt"; }

kos bolum06 "$K/tb_bolum06.v" "$D"/week3/ornek{1,2,3}.v
# Bölüm 7: kitaptaki bloklar
{ $B 012 'module half_adder'; $B 012 'module full_adder ('; $B 012 'module full_adder_hier'; $B 012 'module binary_adder_2bit'; } > b7.v
kos bolum07 "$K/tb_bolum07.v" b7.v
{ $B 012 'module tb_binary_adder_2bit' | sed '/^endmodule/d'; $B 012 'dumpfile'; echo 'initial $monitor("t=%0t a=%b b=%b cin=%b -> cout=%b s=%b",$realtime,a_i,b_i,cin_i,cout_o,s_o);'; echo endmodule; } > b7tb.v
kos bolum07_testbench b7tb.v b7.v
{ W="$D/week3"; F="$W/full_adder_hier.v $W/half_adder.v"
  echo "--- duz"; iverilog -o x "$W/binary_adder_2bit.v" $F && echo "derlendi"
  echo "--- -Wimplicit"; iverilog -Wimplicit -o x "$W/binary_adder_2bit.v" $F && echo "derlendi"
  echo "--- default_nettype none"; { echo '`default_nettype none'; cat "$W/binary_adder_2bit.v"; } > n.v; iverilog -o x n.v $F || echo "derlenmedi"
  echo "--- FA2 .cin_i(cout_fa2) yazilirsa"; tr -d '\r' < "$W/binary_adder_2bit.v" | sed -E 's/(\.cin_i *\()cout_fa( *\))/\1cout_fa2\2/' > y.v; grep -c cout_fa2 y.v
  iverilog -o x b7tb.v y.v $F && vvp -n x; } 2>&1 | sed "s#$D/##g" > "$O/bolum07_ortuk_kablo.txt"; echo "== bolum07_ortuk_kablo"; cat "$O/bolum07_ortuk_kablo.txt"
# Bölüm 8-9
{ $B 014 'module priority_encoder_4_2'; $B 014 'module add_sub_8bit'; echo 'module mux8_vektor(input [7:0] i0_i,i1_i,i2_i,i3_i, input [1:0] sel_i, output [7:0] out_o);'; $B 013 "(sel_i == 2'b01) ? i1_i"; echo endmodule; } > b89.v
kos bolum08_09 "$K/tb_bolum08_09.v" b89.v "$D"/week4/{mux_2_1,mux_2_1_assign,mux_2_1_behav,half_adder_assign,half_adder_behav,mux_4_1,mux_4_1_assign,mux_4_1_8bit_assign,decoder_2_4,decoder_2_4_behav,full_adder_assign,binary_adder_2bit_assign}.v "$D"/week3/half_adder.v
$B 014 'module buggy_and' > b9.v; kos bolum09_hassasiyet "$K/tb_bolum09_hassasiyet.v" b9.v
kos bolum03_kapi "$K/tb_bolum03_kapi.v"; kos bolum03_darbe "$K/tb_bolum03_darbe.v"
$B 015 'module d_ff_2latch' > b10.v; kos bolum10_usta "$K/tb_bolum10_usta.v" b10.v "$D"/week5/{d_latch,d_ff}.v
kos bolum11_dizi "$K/tb_bolum11_dizi.v"; kos bolum13_cikis "$K/tb_bolum13_cikis.v" "$D"/week7/fsm_ornek4.v
kos bolum10 "$K/tb_bolum10.v" "$D"/week5/{d_latch,d_ff,d_ff_rst}.v
{ $B 018 'module fsm_moore_3block'; $B 017 'module counter_2bit'; $B 017 'module counter_param'; } > b13.v
kos bolum12_13 "$K/tb_bolum12_13.v" b13.v "$D"/week7/fsm_ornek4.v
$B 019 'assign mean_val' > ortalama_kitap.vh; kos bolum14_ortalama -I. "$K/tb_bolum14_ortalama.v"
kos bolum14_otopilot -s tb_fsm_otopilot -s izle_otopilot "$K/izle_otopilot.v" "$D"/week8/{tb_fsm_otopilot,fsm_otopilot}.v
kos bolum15 "$K/tb_bolum15.v" "$D"/week8/fsm_adas.v
$B 023 'module kasa_kontrolcusu' > b18.v; kos bolum18 "$K/tb_bolum18.v" b18.v
kos bolum19 "$K/tb_bolum19.v" "$D"/week10/{ram,ram_ornek}.v
kos bolum20_21 "$K/tb_bolum20_21.v" "$D"/week11/{pipeline,pipeline_solved,pipeline_shared}.v
kos bolum23 "$K/tb_bolum23.v" "$D"/final/{soru1,soru2,soru3}.v
# LUT eşlemesi (Yosys, Xilinx 7 serisi hücreleri; Vivado değildir)
lut() { yosys -q -p "read_verilog $1; synth_xilinx -family xc7 -top $2 -noiopad; tee -a l.txt stat" >/dev/null 2>&1; echo "$2:"; awk '/LUT|CARRY|FD|RAM|DSP/{print "   "$0}' l.txt; rm -f l.txt; }
{ yosys -V; lut "$D/week3/ornek2.v" ornek2; lut "$D/week3/ornek3.v" ornek3; lut "$D/week4/mux_4_1_assign.v" mux_4_1_assign; lut "$D/week4/mux_2_1_behav.v" mux_2_1_behav; lut "$D/week4/half_adder_behav.v" half_adder_behav; lut "$D/week8/fsm_adas.v" fsm_adas; for m in pipeline pipeline_solved pipeline_shared; do lut "$D/week11/$m.v" $m; done; } > "$O/lut_esleme.txt" 2>&1; echo "== lut_esleme"; cat "$O/lut_esleme.txt"
python3 "$K/cebir.py" > "$O/cebir.txt"; tail -1 "$O/cebir.txt"
rm -rf "$T"
