#!/usr/bin/env bash
# Kısım III doğrulaması. Kullanım: calistir.sh <computer-architecture klonu> <çıktı klasörü> [sınama adı ...]
# Her sınama kendi geçici klasöründe, dördü aynı anda çalışır. Çıktıda komutlar "$ " ile başlar.
set -u
C="$(cd "$1" && pwd)"; mkdir -p "$2"; O="$(cd "$2" && pwd)"; shift 2
K="$(cd "$(dirname "$0")" && pwd)"; V="$C/verilog"
B="python3 $K/../araclar/blok_cikar.py"
export C V O K B

calis() { echo "\$ $*"; "$@" 2>&1; local k=$?; [ $k -eq 0 ] || echo "(çıkış kodu $k)"; }
iv() { iverilog -g2005 -o x.vvp "$@" 2>&1 && vvp -n x.vvp 2>&1; }      # derle ve çalıştır
hucre() { yosys -q -p "read_verilog $2; synth_xilinx -family xc7 -flatten -noiopad -top $1; tee -o l.txt stat" 2>&1 | grep -v '^Warning: Replacing memory'; awk '/LUT|CARRY|MUXF|DSP|FD|SRL|RAM/{printf " %s=%s",$1,$2} END{print ""}' l.txt; }   # Yosys, 7 serisi
duz() { tr -d '\r' < "$1"; }

s_bolum42_hesaplar() { python3 -I "$K/hesaplar.py" "$V/week6/filter_fixed.v"; }

s_bolum49_kombinasyonel() {
  iv -s tb_bolum49 "$K/tb_bolum49.v" "$V"/week3/*.v "$V/week4/ripple_carry_adder.v"
  echo "--- alt modül verilmeden"; calis iverilog -g2005 -o y "$V/week3/full_adder_hier.v"
  calis iverilog -g2005 -o y "$V/week3/full_adder_hier.v" "$V/week3/half_adder.v"
  echo "--- örnek adları"; echo 'module ad; ripple_carry_adder R(.a_i(4'"'"'d0), .b_i(4'"'"'d0), .cin_i(1'"'"'b0), .s_o(), .cout_o()); initial $dumpvars(0, ad); endmodule' > ad.v
  iv -s ad ad.v "$V/week4/ripple_carry_adder.v" "$V/week3/full_adder.v"; grep -E 'scope' dump.vcd
}
s_bolum49_gecikme() { iv -s tb_gecikme "$K/tb_bolum49.v" "$V"/week3/*.v "$V/week4/ripple_carry_adder.v"; }

s_bolum50_reset() { iv -s tb_bolum50_reset "$K/tb_bolum50.v" "$V"/week4/{counter,shreg,fsm_moore,fsm_mealy,dff}.v; }
s_bolum50_register() {
  $B 057 'birinci sorun burada' > slayt.v; echo "--- slayttaki"; calis iverilog -g2005 -o y slayt.v
  cp "$V/week4/register.v" .; echo "--- depodaki"; calis iverilog -g2005 -o y register.v
  sed 's/!rst)/!rstn)/' register.v > duzeltilmis.v; echo "--- düzeltilmiş"; calis iverilog -g2005 -o y duzeltilmis.v
  echo "--- depo geçmişi"; git -C "$C" log --format='%h %s' -- verilog/week4/register.v
}
s_bolum51_ardisil() { iv -s tb_bolum51 "$K/tb_bolum50.v" "$V"/week4/{counter,shreg,fsm_moore,fsm_mealy,dff}.v; }

CLA='cla1 cla2 cla4 cla8 cla16 cla32 prop_gen'; export CLA
s_bolum53_toplayici() {
  local f=(); for m in $CLA; do f+=("$V/week5/$m.v"); done; f+=("$V/week5/ripple_carry_adder.v" "$V/week3/full_adder.v")
  echo "--- deponun testbench'leri (gözlemciyle)"; iv -s tb_cla32 -s tb_ripple_carry_adder -s izle_toplayici "$K/tb_bolum53.v" "$V"/week5/tb_{cla32,ripple_carry_adder}.v "${f[@]}" "$V/week5/add_sub.v" -I "$V/week5"
  echo "--- rastgele"; iv -s tb_bolum53 "$K/tb_bolum53.v" "${f[@]}" "$V/week5/add_sub.v" -I "$V/week5"
  for g in USE_CARRY_LOOK_AHEAD ADD_SUB_OPERATOR HICBIRI; do
    mkdir -p $g; duz "$V/week5/add_sub.v" > $g/add_sub.v; printf '`define %s\n' $g > $g/defines.vh
    echo "--- add_sub, $g"; iv -s tb_addsub -I $g $g/add_sub.v "$K/tb_bolum53.v" "${f[@]}"; done
}
s_bolum53_kanit() {                                # SAT ile: bütün girişler için denklik
  local f=""; for m in $CLA; do f+=" $V/week5/$m.v"; done
  echo 'module ref(input [31:0] a_i,b_i, input cin_i, output cout_o, output [31:0] s_o); assign {cout_o,s_o}=a_i+b_i+cin_i; endmodule' > ref.v
  for m in cla32 ripple_carry_adder; do echo "--- $m = '+' (bütün girişler)"
    timeout 100 yosys -p "read_verilog $f $V/week5/ripple_carry_adder.v $V/week3/full_adder.v ref.v; proc; flatten; miter -equiv -flatten ref $m mit; hierarchy -top mit; opt -full; techmap; opt; freduce; opt; sat -verify -prove trigger 0 mit" 2>&1 | grep -E 'SAT proof|SUCCESS|FAIL|ERROR' ; done
}
s_bolum53_sentez() {
  local f=""; for m in $CLA; do f+=" $V/week5/$m.v"; done; yosys -V
  echo "--- cla32 içindeki örnekler"; yosys -q -p "read_verilog $f; hierarchy -top cla32; tee -o l.txt stat" ; sed -n '/design hierarchy/,$p' l.txt | grep -vE '^ *$|wire|memor|process'
  echo "--- mantık derinliği (iki girişli kapılar)"
  for m in cla32 ripple_carry_adder; do yosys -p "read_verilog $f $V/week5/ripple_carry_adder.v $V/week3/full_adder_hier.v $V/week3/half_adder.v; rename full_adder_hier full_adder; hierarchy -top $m; proc; flatten; opt; techmap; opt; ltp -noff" 2>&1 | grep -E 'Longest'; done
  echo "--- 7 serisi hücreleri (Yosys; Vivado değildir)"
  cat > top.v <<'V'
module arti(input [31:0] a_i,b_i, input cin_i, output cout_o, output [31:0] s_o); assign {cout_o,s_o}=a_i+b_i+cin_i; endmodule
V
  for m in ripple_carry_adder cla32 arti; do echo "$m:$(hucre $m "$f $V/week5/ripple_carry_adder.v $V/week3/full_adder.v top.v")"; done
  mkdir -p i; printf '`define ADD_SUB_OPERATOR\n' > i/defines.vh; duz "$V/week5/add_sub.v" > i/add_sub.v; echo "add_sub (ADD_SUB_OPERATOR):$(hucre add_sub "-Ii i/add_sub.v")"
}
s_bolum54_carpma() {
  cp "$V"/week5/{multu,mults}.v .; for g in USE_DSP HICBIRI; do mkdir -p $g; printf '`define %s\n' $g > $g/defines.vh; duz multu.v > $g/multu.v
    echo "--- multu gövdesi: $([ $g = USE_DSP ] && echo '*' || echo kaydır-topla)"; iv -s tb_multu -s izle_multu -I $g $g/multu.v "$K/tb_bolum54.v" "$V/week5/tb_multu.v"
    iv -s tb_bolum54 -I $g $g/multu.v mults.v "$K/tb_bolum54.v"; echo "7 serisi hücreleri:$(hucre multu "-I$g $g/multu.v")"; done
  echo "--- mults"; iv -s tb_mults -s izle_mults mults.v "$K/tb_bolum54.v" "$V/week5/tb_mults.v"
}
s_bolum55_filtre() {
  echo "--- MATLAB'ın testbench'i"; iv -s filter_tb "$V"/week6/{filter_tb,filter_fixed}.v | tail -3
  echo "--- filter_da ile filter_fixed"; iv -s tb_bolum55 "$K/tb_bolum55.v" "$V"/week6/{filter_da,filter_fixed}.v
  echo "--- 7 serisi hücreleri (Yosys; Vivado değildir)"; for m in filter_fixed filter_da; do echo "$m:$(hucre $m "$V/week6/$m.v")"; done
}
s_bolum56_fpu() {
  echo "--- IP olmadan"; (cd "$V/week6"; calis iverilog -g2005 -o /dev/null fpu.v)
  $B 135 'module fp_addsub' > fp_addsub_model.v; echo "--- Ek G.1 modeliyle"; iv -s tb_fpu -s izle_fpu "$V"/week6/{fpu,tb_fpu}.v fp_addsub_model.v "$K/tb_bolum56.v"
}

s_bolum48_odev() {                                 # 0.6 ve 48.6: aynı C kodu, çarpma uzantısı yok / var
  $B 004 "c = a * b;" > main.c; I=/usr/lib/picolibc/riscv64-unknown-elf/include
  for m in rv32i rv32imc; do echo "--- $m, -O0"; riscv64-unknown-elf-gcc -march=$m -mabi=ilp32 -I$I -c -O0 main.c -o $m.o || return 1
    riscv64-unknown-elf-nm -S --defined-only $m.o; riscv64-unknown-elf-objdump -dr -M no-aliases $m.o | grep -E '\bmul|__mulsi3'; done
}
for b in 58 59 60 61 62; do eval "s_bolum${b}_assembly() { asm $b; }"; done
s_ekG2_yorumlayici() { asm fark; }
asm() { python3 -I "$K/assembly.py" "$C/assembly" "$1" | cat -s; }
s_bolum63_67_islemciler() { python3 -I "$K/islemci.py"; }
s_bolum69_matris() {
  gcc --version | head -1; gcc -O0 -o m0 "$K/matris.c"; gcc -O1 -o m1 "$K/matris.c"
  echo "--- süre, eniyilemesiz (-O0)"; for n in 1024 1500; do for d in ijk ikj; do ./m0 $n $d; done; done
  echo "--- Cachegrind: 16 kB 8-way L1, 256 kB 16-way son seviye, 64 baytlık blok; -O1, n=300"
  for d in ijk ikj; do echo "$d:"; valgrind --tool=cachegrind --cache-sim=yes --cachegrind-out-file=/dev/null --D1=16384,8,64 --LL=262144,16,64 ./m1 300 $d 2>&1 | grep -E 'D refs|D1  miss|LLd miss' | sed 's/^==[0-9]*== /  /'; done
}

tek() { local t; t="$(mktemp -d)"; (cd "$t" && "s_$1") > "$t/cikti" 2>&1; sed -e "s#$t/\?##g; s#$V/#verilog/#g; s#$C/##g; s#$K/##g" "$t/cikti" > "$O/$1.txt"; rm -rf "$t"; echo "bitti: $1"; }
for f in $(declare -F | awk '$3 ~ /^s_/ {print $3}') tek calis iv duz hucre asm; do export -f "$f"; done
if [ $# -gt 0 ]; then ADLAR=("$@"); else mapfile -t ADLAR < <(declare -F | awk '$3 ~ /^s_/ {print substr($3,3)}'); fi
printf '%s\n' "${ADLAR[@]}" | xargs -P 4 -I{} bash -c 'tek {}'
