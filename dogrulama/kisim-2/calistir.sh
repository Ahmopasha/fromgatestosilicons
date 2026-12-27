#!/usr/bin/env bash
# Kısım II doğrulaması. Kullanım: calistir.sh <apis_anatolia klonu> <çıktı klasörü> [sınama adı ...]
# Her sınama kendi geçici klasöründe, dördü aynı anda çalışır. Çıktıda komutlar "$ " ile başlar.
set -u
V="$(cd "$1" && pwd)/VHDL_ile_FPGA_PROGRAMLAMA"; mkdir -p "$2"; O="$(cd "$2" && pwd)"; shift 2
K="$(cd "$(dirname "$0")" && pwd)"
B="python3 $K/../araclar/blok_cikar.py"; Y="python3 $K/yamala.py"
S="--std=08 -fsynopsys"
export V O K B Y S

calis() { echo "\$ $*"; "$@" 2>&1; local k=$?; [ $k -eq 0 ] || echo "(çıkış kodu $k)"; }
an() { calis ghdl -a $S "$@"; }                    # analiz
ko() { calis ghdl -e $S "$1"; calis ghdl -r $S "$@"; }   # kur ve çalıştır

s_bolum24_surum() { ghdl --version | sed -n 1,3p; }

s_bolum26_and() {                                  # kitaptaki kod ve komutlar
  $B 032 'entity and_gate' > and_gate.vhd; $B 032 'entity tb_and is' > tb_and.vhd
  calis ghdl -a --std=08 and_gate.vhd tb_and.vhd; calis ghdl -e --std=08 tb_and; calis ghdl -r --std=08 tb_and
  echo "--- kasten bozulmuş kapı (or)"
  sed 's/i0 and i1/i0 or i1/' and_gate.vhd > bozuk.vhd; calis ghdl -a --std=08 bozuk.vhd tb_and.vhd; calis ghdl -r --std=08 tb_and
}
s_bolum26_paketler() {
  cp "$V/ders4/packages.vhd" .; an packages.vhd; calis ghdl -e $S packages
  an "$K/tb_bolum26_packages.vhd"; ko tb_bolum26_packages
  echo "--- aritmetik paketi olmadan"; sed '/STD_LOGIC_ARITH/d;/STD_LOGIC_UNSIGNED/d' packages.vhd > paketsiz.vhd; calis ghdl -a --std=08 paketsiz.vhd
  echo "--- -fsynopsys olmadan"; calis ghdl -a --std=08 packages.vhd
  echo "--- numeric_std ile std_logic_arith birlikte"; an "$K/belirsiz_ad.vhd"
}
s_bolum26_iskelet() {
  cp "$V/ders5/vhdl_file_example.vhd" .; an vhdl_file_example.vhd
  echo "--- çoklu sürücü"; an "$K/tb_bolum26_surucu.vhd"; ko tb_bolum26_surucu
  an "$K/ulogic_surucu.vhd"; calis ghdl -e $S ulogic_surucu
}
s_bolum26_iskelet_duzeltilmis() {                  # sözdizimi hataları giderilince kalan anlamsal hatalar
  tr -d '\r' < "$V/ders5/vhdl_file_example.vhd" > d.vhd
  sed -i -E '81,83s/:([^:]*)$/:=\1/; 118s/<= (.*) xor/<= (\1) xor/; 119d; 157s/<= (.*) xor/<= (\1) xor/; 158s/<= (.*) xnor/<= (\1) xnor/' d.vhd
  sed -n '81,83p;118p;156,157p' d.vhd; an d.vhd
  echo "--- olmayan paket satırı da silinince"; sed -i '/PCK_MYPACKAGE/d' d.vhd; an d.vhd
}
s_bolum27_toplayici() {
  cp "$V"/ders6/*.vhd "$V/ders7/tb_top.vhd" .
  echo "--- kitaptaki komutlar"
  calis ghdl -a -fsynopsys half_adder.vhd full_adder.vhd nbit_adder.vhd top.vhd; calis ghdl -a -fsynopsys tb_top.vhd
  calis ghdl -e -fsynopsys tb_top; calis ghdl -r -fsynopsys tb_top --wave=tb_top.ghw
  rm -f *.cf
  echo "--- tb_top + kitaptaki denetim (gözlemci)"
  $Y gozle tb_top.vhd "$K/gozlemci/ders07.vhd" tb_g.vhd; an half_adder.vhd full_adder.vhd nbit_adder.vhd top.vhd tb_g.vhd; ko tb_top
  echo "--- nbit_adder, bütün girişler"; an "$K/tb_bolum27.vhd"; ko tb_bolum27
}
s_bolum28_mux() { cp "$V/ders9/mux2x1.vhd" .; an mux2x1.vhd "$K/tb_bolum28_mux.vhd"; ko tb_bolum28_mux; }
s_bolum28_timer() {
  cp "$V/ders10/top.vhd" .; $B 034 'entity tb_top10' > tb_top10.vhd
  an top.vhd tb_top10.vhd; ko tb_top10
  an "$K/tb_bolum28_timer.vhd"; ko tb_bolum28_timer
}
s_bolum29_debounce() {
  cp "$V"/ders12/{debounce,tb_debounce}.vhd .; $Y gozle tb_debounce.vhd "$K/gozlemci/ders12.vhd" tb_g.vhd
  an debounce.vhd tb_g.vhd; ko tb_debounce --wave=w.ghw; echo "dalga dosyası: $(stat -c %s w.ghw) bayt"
  echo "--- 100 kHz'e ölçeklenmiş (alıştırma)"
  $Y degis tb_g.vhd tb_o.vhd "c_clkfreq	: integer 	:= 100_000_000" "c_clkfreq	: integer 	:= 100_000" "c_clkperiod	: time := 10 ns" "c_clkperiod	: time := 10 us"
  an tb_o.vhd; ko tb_debounce
}
s_bolum29_kenar() { cp "$V"/ders12/{debounce,top}.vhd .; an debounce.vhd top.vhd "$K/tb_bolum29_kenar.vhd"; ko tb_bolum29_kenar; }
s_bolum29_bcd() {
  cp "$V"/ders14/bcd_*.vhd "$V/ders46/pck_bcd_2_7segment.vhd" .
  an pck_bcd_2_7segment.vhd bcd_incrementor.vhd bcd_to_sevenseg.vhd "$K/tb_bolum29_bcd.vhd"; ko tb_bolum29_bcd
}
s_bolum29_kronometre() {
  cp "$V"/ders14/*.vhd .; an debounce.vhd bcd_incrementor.vhd bcd_to_sevenseg.vhd top.vhd "$K/tb_bolum29_kronometre.vhd"; ko tb_bolum29_kronometre
}
s_bolum30_kronometre_paketli() {
  cp "$V"/ders46/*.vhd .
  calis ghdl -a $S --work=asil pck_bcd_2_7segment.vhd debounce.vhd bcd_incrementor.vhd top.vhd
  echo "--- paketteki c_clkfreq 100_000 yapıldı"
  $Y degis pck_bcd_2_7segment.vhd pck.vhd "c_clkfreq				: integer := 100_000_000" "c_clkfreq				: integer := 100_000"
  sed 's/generic map (c_clkfreq => 100_000)//' "$K/tb_bolum29_kronometre.vhd" > tb.vhd
  an pck.vhd debounce.vhd bcd_incrementor.vhd top.vhd tb.vhd; ko tb_bolum29_kronometre
}
s_bolum29_pwm() {
  cp "$V"/ders15/{pwm,tb_pwm}.vhd .; $Y gozle tb_pwm.vhd "$K/gozlemci/ders15.vhd" tb_g.vhd
  an pwm.vhd tb_g.vhd; ko tb_pwm
  echo "--- duty = 120 (100'ün üstü)"; sed 's/VECTOR(10,7)/VECTOR(120,7)/' tb_pwm.vhd > tb_120.vhd; an tb_120.vhd; ko tb_pwm
  echo "--- ders15/top.vhd analiz ve kurulum"; cp "$V/ders15/top.vhd" .; an top.vhd; calis ghdl -e $S top
}
s_bolum30_dosya() {
  $B 036 'entity dbl is' > dbl.vhd; $B 036 'entity tb_dbl is' > tb_dbl.vhd; printf '00000001\n0000000A\n000000FF\n12345678\n' > girdi.txt
  calis ghdl -a --std=08 dbl.vhd tb_dbl.vhd; calis ghdl -e --std=08 tb_dbl; calis ghdl -r --std=08 tb_dbl; calis cat cikti.txt
  echo "--- ikinci düşen kenardan sonra wait until rising_edge(dataready_o) eklenirse"
  python3 - <<'P'
s = open("tb_dbl.vhd").read()
s = s.replace("        hwrite    (L_WR, dataout_o);", "        wait until rising_edge(dataready_o);\n        hwrite    (L_WR, dataout_o);")
open("tb_asili.vhd", "w").write(s)
P
  rm cikti.txt; calis ghdl -a --std=08 tb_asili.vhd; calis ghdl -r --std=08 tb_dbl --stop-time=1ms; echo "yazılan satır: $(wc -l < cikti.txt)"
  echo "--- depodaki testbench'ler (tasarım depoda yok)"
  for t in tb_FIR_LP_50_TAP tb_FIR_LP_50_TAP_2; do cp "$V/ders45/$t.vhd" .; an $t.vhd; calis ghdl -e $S $t; done
  echo "sin_noisy.txt: $(grep -c . "$V/ders45/sin_noisy.txt") satır, ilk satır $(head -1 "$V/ders45/sin_noisy.txt" | tr -d '\r')"
}
s_bolum31_tx() {
  cp "$V"/ders17/*.vhd .; $Y gozle tb_uart_tx.vhd "$K/gozlemci/ders17.vhd" tb_g.vhd
  an uart_tx.vhd debounce.vhd top.vhd tb_g.vhd; ko tb_uart_tx
  echo "--- alıştırma: sola döndüren, yorumdaki satırlar"
  python3 - <<'P'
import re
s = open("uart_tx.vhd", encoding="latin-1").read()
s = re.sub(r"shreg\(7\)(\s*)<= shreg\(0\);", r"shreg(0)\1<= shreg(7);", s)
s = re.sub(r"shreg\(6 downto 0\)(\s*)<= shreg\(7 downto 1\);", r"shreg(7 downto 1)\1<= shreg(6 downto 0);", s)
open("uart_tx_sola.vhd", "w", encoding="latin-1").write(s)
P
  an uart_tx_sola.vhd; ko tb_uart_tx
}
s_bolum31_rx() {
  cp "$V"/ders18/*.vhd .; $Y gozle tb_uart_rx.vhd "$K/gozlemci/ders18.vhd" tb_g.vhd; an uart_rx.vhd tb_g.vhd; ko tb_uart_rx
}
s_bolum31_cevrim() {
  cp "$V/ders17/uart_tx.vhd" "$V/ders18/uart_rx.vhd" .; an uart_tx.vhd uart_rx.vhd "$K/tb_bolum31_cevrim.vhd"
  ko tb_bolum31_cevrim; ko tb_bolum31_cevrim -gstopbit=2 | sed -n '1,/256 bayt/p'
}
s_bolum33_bram() {
  cp "$V"/ders20/{block_ram,tb_block_ram}.vhd .
  echo "--- olduğu gibi"; calis ghdl -a --std=08 block_ram.vhd tb_block_ram.vhd
  echo "--- -frelaxed ile"; calis ghdl -a --std=08 -frelaxed block_ram.vhd tb_block_ram.vhd
  rm -f *.cf; echo "--- gövdeye in eklenmiş"; $Y clogb2 block_ram.vhd br.vhd; $Y gozle tb_block_ram.vhd "$K/gozlemci/ders20.vhd" tb_g.vhd
  calis ghdl -a --std=08 br.vhd tb_g.vhd; calis ghdl -e --std=08 tb_block_ram
  calis ghdl -r --std=08 tb_block_ram; calis ghdl -r --std=08 tb_block_ram -gRAM_PERFORMANCE=HIGH_PERFORMANCE
}
s_bolum33_sistem() {
  cp "$V"/ders22/*.vhd .; $Y clogb2 block_ram.vhd br.vhd; $Y clogb2 top.vhd top_iki.vhd
  echo "--- ram_pkg hem block_ram.vhd'de hem top.vhd'de tanımlı; ikincisi analiz edilince block_ram geçersizleşir"
  an br.vhd uart_rx.vhd uart_tx.vhd top_iki.vhd; calis ghdl -e $S top; rm -f *.cf
  echo "--- depodaki tasarım (clogb2 düzeltmesi, top.vhd'deki paket kopyası silinmiş)"
  sed '1,/^end package body ram_pkg;/d' top_iki.vhd > top_d.vhd
  an br.vhd uart_rx.vhd uart_tx.vhd top_d.vhd "$K/tb_bolum33_sistem.vhd"; ko tb_bolum33_sistem --ieee-asserts=disable
  echo "--- S_OKU'da bir çevrim daha beklenirse (cntr = 2)"
  $Y degis top_d.vhd top_2.vhd "if (cntr = 1) then" "if (cntr = 2) then"; an top_2.vhd "$K/tb_bolum33_sistem.vhd"; ko tb_bolum33_sistem --ieee-asserts=disable
  echo "--- tampon temizlenmezse (Ders 21'deki hata)"
  sed 's/databuffer	<= (others => .0.);/null;/' top_2.vhd > top_3.vhd; an top_3.vhd "$K/tb_bolum33_sistem.vhd"; ko tb_bolum33_sistem --ieee-asserts=disable
}
s_bolum34_lfsr() {
  cp "$V"/ders24/*.vhd .
  echo "--- olduğu gibi"; an lfsr.vhd; an tb_lfsr.vhd; rm -f *.cf
  echo "--- f_seed düzeltmesiyle"; $Y lfsr lfsr.vhd l.vhd; $Y lfsr tb_lfsr.vhd t.vhd; $Y gozle t.vhd "$K/gozlemci/ders24.vhd" tb_g.vhd
  an l.vhd tb_g.vhd; ko tb_lfsr --stop-time=3ms
  echo "--- alıştırma: 1001100001"; sed 's/^\(\s*\)poly_i	<= "1001000000"/\1poly_i	<= "1001100001"/' tb_g.vhd > tb_31.vhd; an tb_31.vhd; ko tb_lfsr --stop-time=3ms
}
s_bolum35_spi() { cp "$V"/ders25/*.vhd .; $Y gozle tb_spi_master.vhd "$K/gozlemci/ders25.vhd" tb_g.vhd; an spi_master.vhd tb_g.vhd; ko tb_spi_master; }
s_bolum35_adxl() { cp "$V"/ders26/*.vhd .; $Y gozle tb_ADXL362.vhd "$K/gozlemci/ders26.vhd" tb_g.vhd; an spi_master.vhd ADXL362.vhd tb_g.vhd; ko tb_adxl362; an top.vhd; }
s_bolum35_i2c() {
  cp "$V"/ders27/*.vhd .; echo "--- olduğu gibi"; an i2c_master.vhd
  echo "--- kitaptaki if/elsif düzeltmesiyle"; $Y i2c i2c_master.vhd i.vhd; $Y gozle tb_ADT7420.vhd "$K/gozlemci/ders27.vhd" tb_g.vhd
  an i.vhd ADT7420.vhd tb_g.vhd; time ko tb_ADT7420
}
s_bolum35_sicaklik() {
  cp "$V"/ders28/*.vhd .; $Y i2c i2c_master.vhd i.vhd; an i.vhd ADT7420.vhd UART_TX.vhd top.vhd "$K/tb_bolum35_sicaklik.vhd"; ko tb_bolum35_sicaklik
}
s_bolum37_senkron() { cp "$V"/ders32/*.vhd .; an synchonizer.vhd uart_rx.vhd top.vhd "$K/tb_bolum37_senkron.vhd"; ko tb_bolum37_senkron; }
s_bolum37_toplayici() {
  cp "$V"/ders34/*.vhd .
  for m in comb seq pip; do $Y gozle tb_adder_$m.vhd "$K/gozlemci/ders34.vhd" g_$m.vhd; an adder_$m.vhd g_$m.vhd; ko tb_adder_$m; done
  cp "$V"/ders35/*.vhd .; rm -f *.cf; an adder_seq.vhd adder_pip.vhd top.vhd; calis ghdl -e $S top
}
s_bolum37_odevler() {
  cp "$V"/ders36/*.vhd .; cp "$V"/ders22/{uart_rx,uart_tx}.vhd .; $Y clogb2 "$V/ders20/block_ram.vhd" br.vhd
  $Y gozle tb_1531.vhd "$K/gozlemci/ders36.vhd" tb_g.vhd; an br.vhd uart_rx.vhd uart_tx.vhd; an top_1531.vhd; an tb_g.vhd; ko tb_1531; an top_1818.vhd
}
cdc_say() {                                         # bayrakları sayan gözlemci, testbench bitmeden 1 ns önce rapor verir
  local t; ghdl -a $S "$1"; t=$(ghdl -r $S tb_cdc_flag 2>&1 | sed -nE 's/.*@([0-9]+)([a-z]+):.*/\1 \2/p' | head -1)
  sed "s/BITIS/$t - 1 ns/" "$K/gozlemci/ders37.vhd" > goz.vhd
  sed "s/^signal flagb_o.*/&\nsignal now_bitis : std_logic := '0';/" "$1" > ham.vhd
  $Y gozle ham.vhd goz.vhd tb_g.vhd; an tb_g.vhd; ko tb_cdc_flag
}
s_bolum37_cdc() {
  mkdir a b; cp "$V"/ders37/*.vhd a; cp "$V"/ders38/*.vhd b
  cd a; echo "--- ders37/tb_cdc_flag"; an cdc_flag.vhd; cdc_say tb_cdc_flag.vhd
  echo "--- ters yön (testbench'teki yorum satırları: clka 7,5 ns, clkb 10 ns)"
  sed -E 's/(c_clk100mperiod\s*: time := )10 ns/\17.5 ns/; s/(c_clk133mperiod\s*: time := )7.5 ns/\110 ns/' tb_cdc_flag.vhd > tb_ters.vhd; cdc_say tb_ters.vhd
  an tb_clks.vhd; ko tb_clks
  an cdc_flag.vhd "$K/tb_bolum37_kayip.vhd"; ko tb_bolum37_kayip
  cd ../b; echo "--- ders38/tb_cdc_flag"; an cdc_flag.vhd; cdc_say tb_cdc_flag.vhd
  echo "--- ders38/top.vhd olduğu gibi"
  an cdc_flag.vhd sys1.vhd sys2.vhd top.vhd "$K/tb_bolum37_sistem.vhd"; ko tb_bolum37_sistem
  echo "--- sys1 ve sys2'nin bayrak çıkışlarına ilk değer verilince"
  sed -i -E "s/(flag[ab]_o\s*: out std_logic)/\1 := '0'/I" sys1.vhd sys2.vhd; grep -hi 'flag[ab]_o.*out' sys1.vhd sys2.vhd
  an cdc_flag.vhd sys1.vhd sys2.vhd top.vhd "$K/tb_bolum37_sistem.vhd"; ko tb_bolum37_sistem; ko tb_bolum37_sistem -gN=2
}
sentez() {                                         # GHDL -> Verilog -> Yosys (7 serisi); hücre sayıları
  local ad=$1; shift
  ghdl --synth $S --out=verilog "$@" > $ad.v 2> $ad.log || { cat $ad.log; return; }
  [ -z "${RAMSTIL:-}" ] || sed -i -E "s/^( *)(reg \\[[0-9:]+\\] ram_name\\[)/\\1(* ram_style = \"$RAMSTIL\" *) \\2/" $ad.v
  yosys -p "read_verilog $ad.v; synth_xilinx -family xc7 -flatten; stat" > y.log; echo "$ad:"; tac y.log | sed '/Number of cells/q' | tac | grep -E '^ +[A-Z][A-Z0-9_]+ +[0-9]+$' | grep -vE ' (IBUF|OBUF|BUFG) '
}
s_sentez() {
  yosys -V
  cp "$V/ders9/mux2x1.vhd" "$K"/sentez_mux.vhd .; ghdl -a $S sentez_mux.vhd; for m in mux_kapi mux_kosullu mux_process; do sentez $m $m; done
  cp "$V/ders10/top.vhd" .; ghdl -a $S top.vhd; sentez ders10_timer top
  $Y clogb2 "$V/ders22/block_ram.vhd" br.vhd; ghdl -a $S br.vhd   # GHDL'nin Verilog çıktısı ram_style'ı taşımaz, elle eklenir
  for tur in block distributed; do RAMSTIL=$tur sentez ram_$tur block_ram; done
  $Y lfsr "$V/ders24/lfsr.vhd" l.vhd; ghdl -a $S l.vhd; sentez lfsr_her_cevrim -gc_shiftfreq=100000000 lfsr
  ghdl -a $S "$V"/ders34/adder_{comb,seq,pip}.vhd; for m in comb seq pip; do sentez adder_$m adder_$m; done
}
s_bolum32_uyari() {
  cp "$K"/latch.vhd "$K"/eksik.vhd .; an latch.vhd eksik.vhd
  calis ghdl --synth --std=08 latch; calis ghdl --synth --std=08 eksik
}

bir() { local T; T=$(mktemp -d); cd "$T" || exit 1; "s_$1" 2>&1 | sed -E "s#$T/##g; s#$K/##g; s#$V/##g; s#/tmp/[^ ]*##g" > "$O/$1.txt"; rm -rf "$T"; echo "bitti: $1"; }
export -f $(declare -F | awk '{print $3}')
if [ $# -eq 0 ]; then set -- $(declare -F | awk '{print $3}' | sed -n 's/^s_//p'); fi
printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'bir {}'
