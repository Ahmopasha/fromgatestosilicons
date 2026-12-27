#!/usr/bin/env bash
# Kısım IV doğrulaması. Kullanım: calistir.sh <zynq-soc-hw-sw-design> <apis_anatolia> <UVVM> <embeddedsw> <çıktı klasörü> [sınama adı ...]
# İlk dört argüman depo klonlarıdır. Her sınama kendi geçici klasöründe, dördü aynı anda çalışır. Komutlar "$ " ile başlar.
set -u; [ $# -ge 5 ] || { sed -n 2,3p "$0"; exit 1; }; for d in "${@:1:4}"; do [ -d "$d" ] || { echo "klasör yok: $d"; exit 1; }; done
Z="$(cd "$1" && pwd)"; A="$(cd "$2" && pwd)"; U="$(cd "$3" && pwd)"; X="$(cd "$4" && pwd)"; mkdir -p "$5"; O="$(cd "$5" && pwd)"; shift 5
K="$(cd "$(dirname "$0")" && pwd)"; B="python3 $K/../araclar/blok_cikar.py"; ETIKET=xilinx_v2021.1
export Z A U X O K B ETIKET

calis() { echo "\$ $*"; "$@" 2>&1; local k=$?; [ $k -eq 0 ] || echo "(çıkış kodu $k)"; }
gh() {                                             # gh <varlık> <süre> <seçenekler> -- <dosyalar>: derle, bağla, çalıştır
  local v=$1 t=$2 o=(); shift 2; while [ "$1" != -- ]; do o+=("$1"); shift; done; shift
  ghdl -a -Wno-hide "${o[@]}" "$@" && ghdl -e "${o[@]}" "$v" && ghdl -r "${o[@]}" "$v" --stop-time="$t" --ieee-asserts=disable
}
yordamli() { $B 137 "$1" > y.vhd; sed -e '/@YORDAMLAR@ *$/r y.vhd' "$2" > "$(basename "$2")"; }   # Ek I'daki yordamları testbench'e koy
sentez() {                                         # VHDL → GHDL → Yosys, 7 serisi hücreleri (Vivado değildir)
  local v=$1 o=$2; shift 2; ghdl --synth $o --out=verilog "$@" -e "$v" > s.v 2> s.log || { grep error s.log; return 1; }
  yosys -q -p "read_verilog s.v; synth_xilinx -family xc7 -flatten -top $v; tee -o l.txt stat" > /dev/null
  echo "$v:$(awk '/LUT|CARRY|MUXF|DSP|FD|SRL|RAM|BUF/{printf " %s=%s",$1,$2}' l.txt)"
}

s_bolum77_ledsw() {
  $B 137 'entity ders3_top' > ders3_top.vhd; $B 137 'entity ders3_comb' > ders3_comb.vhd; $B 137 'entity tb_ders3' > tb_ders3.vhd
  gh tb_ders3 1us --std=08 -- ders3_top.vhd ders3_comb.vhd tb_ders3.vhd
  for v in ders3_top ders3_comb; do echo "--- $v, GHDL'in netlist'i"; ghdl --synth --std=08 ders3_top.vhd ders3_comb.vhd -e $v | sed -n '/architecture/,$p'; done
  for v in ders3_top ders3_comb; do sentez $v --std=08 ders3_top.vhd ders3_comb.vhd; done
}
s_bolum79_gpio() {
  local r F f
  $B 137 'uintptr_t UINTPTR' > xil_types.h; $B 137 'define Xil_AssertVoid' > xil_assert.h; $B 137 'define XST_SUCCESS' > xstatus.h
  $B 137 'extern u32 mock_regs[64];' > xil_io.h; $B 137 'XGpio Gpio = {0};' > main.c
  for r in xilinx-v2020.1 xilinx_v2021.1 HEAD; do
    mkdir -p $r; for f in xgpio.c xgpio.h xgpio_l.h xgpio_i.h xgpio_sinit.c; do git -C "$X" show $r:XilinxProcessorIPLib/drivers/gpio/src/$f > $r/$f; done
    echo "--- xgpio.c, embeddedsw $r ($(git -C "$X" log -1 --format='%h, %cs' $r))"; gcc -I. -I$r -w main.c $r/xgpio.c -o m && ./m
  done
  for F in "" -DSDT; do echo "--- XGpio_Initialize, HEAD ${F:-(klasik akış)}"; echo "#define XPAR_XGPIO_NUM_INSTANCES 1" > xparameters.h; gcc $F -w -DXST_DEVICE_NOT_FOUND=2L -I. -IHEAD "$K/gpio_baslat.c" HEAD/xgpio.c HEAD/xgpio_sinit.c -o m && ./m; done
}
s_bolum80_axilite() {
  yordamli 'procedure axi_yaz' "$K/tb_bolum80.vhd"; local f=("$Z"/ders6/mba_ledsw_v1_0{_S00_AXI,}.vhd)
  gh tb_bolum80 5us --std=08 -- "${f[@]}" tb_bolum80.vhd
}
s_bolum82_cevrim() { gh tb_bolum82 5us --std=08 -- "$Z"/ders6/mba_ledsw_v1_0{_S00_AXI,}.vhd "$K/tb_bolum82.vhd"; }
s_bolum82_duzeltme() {                             # 82.8: okuma kanalının tek satırlık düzeltmesi, aynı iki sınamayla
  local g="$Z/ders6/mba_ledsw_v1_0_S00_AXI.vhd" f; python3 -I "$K/duzeltme/lite_okuma.py" "$g" S00.vhd; diff "$g" S00.vhd
  for f in "$g" S00.vhd; do echo; echo "=== $(basename "$f")"; mkdir -p w; rm -f w/*
    gh tb_bolum82 5us --std=08 --workdir=w -- "$f" "$Z/ders6/mba_ledsw_v1_0.vhd" "$K/tb_bolum82.vhd"
    echo "--- rastgele beklemeler"; gh tb_lite_rastgele 5ms --std=08 --workdir=w -- "$f" "$Z/ders6/mba_ledsw_v1_0.vhd" "$K/tb_lite_rastgele.vhd"; done
  sentez mba_ledsw_v1_0 --std=08 "$g" "$Z/ders6/mba_ledsw_v1_0.vhd"; sentez mba_ledsw_v1_0 --std=08 S00.vhd "$Z/ders6/mba_ledsw_v1_0.vhd"
}
s_bolum81_sentez() {
  local g="$Z/ders6/mba_ledsw_v1_0_S00_AXI.vhd" u="$Z/ders6/mba_ledsw_v1_0.vhd" n
  sentez mba_ledsw_v1_0 --std=08 "$g" "$u"
  echo "--- eniyilemeden önceki flip-flop'lar (adet x genişlik)"; 
  yosys -p "read_verilog s.v; hierarchy -top mba_ledsw_v1_0; proc; flatten; clean; stat -width" | awk '/^ *\$[a-z]*dff[a-z]*_[0-9]+ /{split($1,a,"_"); t+=a[2]*$2; printf " %sx%s",$2,a[2]} END{print ", toplam " t}'
  yordamli 'procedure axi_yaz' "$K/tb_bolum80.vhd"
  for n in $(grep -nE '^[[:space:]]*-- *slv_reg0' "$g" | cut -d: -f1); do
    sed -e "${n}s/-- *//" "$g" > S00.vhd; echo "--- $n. satırdaki yorum açılınca: $(sed -n ${n}p S00.vhd | tr -s ' \t' ' ')"
    mkdir -p w$n; gh tb_bolum80 5us --std=08 --workdir=w$n -- S00.vhd "$u" tb_bolum80.vhd | grep -m1 'Xil_In32'
    ghdl --synth --std=08 S00.vhd "$u" -e mba_ledsw_v1_0 2>&1 >/dev/null | grep error | sed 's/.*error/error/' | head -1; done
}
s_bolum81_derleyici() {                            # 81.2: volatile; 81.4 ve 85: printf boyutu; 88.4: bekleme döngüsü
  local CF="-mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -Ibsp/inc" p; bash "$K/zynq/derle.sh" "$X" $ETIKET bsp; arm-none-eabi-gcc --version | head -1
  for p in 0 2; do echo "--- kucuk.c, -O$p"; arm-none-eabi-gcc $CF -O$p -c "$K/zynq/kucuk.c" -o k.o; arm-none-eabi-objdump -d --no-show-raw-insn k.o | sed -n '/kitaptaki>:/,$p' | grep -v '^$'; done
  for p in xil_printf printf; do arm-none-eabi-gcc $CF -O2 -DYAZ=$p -c "$K/zynq/kucuk.c" -o k.o; bagla "$Z/ders14/lscript.ld" k.elf k.o; echo "--- $p ile küçük program: .text $(arm-none-eabi-size -A k.elf | awk '$1==".text"{print $2}') bayt"; done
}
bagla() {                                          # bagla <bağlayıcı betiği> <çıktı> <nesneler>
  local s=$1 e=$2; shift 2; arm-none-eabi-gcc -mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -nostartfiles -Wl,--gc-sections -Wl,-T,"$s" -o "$e" "$@" bsp/obj/*.o 2>&1 | grep -vE 'RWX|not implemented|in function'
  return 0
}
kart() { timeout 60 qemu-system-arm -M xilinx-zynq-a9 -m 512 -nographic -serial null -serial mon:stdio -semihosting -kernel "$1"; }
s_bolum86_bellek_sinamasi() {                      # Vitis'in memory_tests örneği, kendi C koduyla, QEMU'da
  bash "$K/zynq/derle.sh" "$X" $ETIKET bsp; echo "" > bsp/inc/platform_config.h
  local T=bsp/src/lib/sw_apps/memory_tests/src f; sed 's/> ps7_ddr_0/> ps7_ram_0/' "$Z/ders14/lscript.ld" > ocm.ld      # kod OCM'e
  mkdir -p t; cp $T/{memorytest.c,memory_config.h} t/; cp "$K/zynq/bellek_haritasi.c" t/
  for f in memorytest bellek_haritasi; do arm-none-eabi-gcc -mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -w -O2 -Ibsp/inc -It -c t/$f.c -o t/$f.o; done
  bagla ocm.ld m.elf t/*.o; kart m.elf; echo; arm-none-eabi-nm -n m.elf | grep -E ' _vector_table$| main$'
}
s_bolum88_dma() {                                  # ders14'ün C kodu, hiç değiştirilmeden, QEMU'nun Zynq'inde
  bash "$K/zynq/derle.sh" "$X" $ETIKET bsp; qemu-system-arm --version | head -1; local CF="-mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -w -Ibsp/inc" p c="$(ls "$Z"/ders14/*.c)"
  # QEMU'da PL yok: "BRAM" bölgesi DDR'nin sonuna alınıyor
  sed -e 's/ORIGIN = 0x40000000/ORIGIN = 0x1F000000/' -e 's/0x1FF00000/0x1EF00000/' "$Z/ders14/lscript.ld" > l.ld
  for p in 0 2; do echo "--- ders14, -O$p"; arm-none-eabi-gcc $CF -O$p -c "$c" -o d.o; bagla l.ld d$p.elf d.o; kart d$p.elf; done
  arm-none-eabi-nm d2.elf | grep Dst_; echo "--- -O2: Done bekleyen döngüler"; arm-none-eabi-objdump -d --no-show-raw-insn d2.elf | awk '/<main>:/{p=1} /^$/{p=0} p' | grep -B9 -P '^ *([0-9a-f]+):\tb\t\1 ' | sed 's/^ *//'
  echo "--- kendine dallanan buyruk sayısı"; for p in ders14 ders15 ders16; do for c in "$Z/$p"/*.c; do for o in 0 2; do
    arm-none-eabi-gcc $CF -include "$K/zynq/pl.h" -O$o -c "$c" -o d.o && echo "$p/$(basename "$c") -O$o: $(arm-none-eabi-objdump -d d.o | grep -c eafffffe)"; done; done; done
  echo "--- bağlayıcı betikleri: Dst_OCM ve Dst_BRAM'in yeri"; arm-none-eabi-gcc $CF -DYERLESIM -c "$K/zynq/kucuk.c" -o y.o
  for p in ders14 ders15; do echo "$p:"; arm-none-eabi-gcc -mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -nostartfiles -Wl,-T,"$Z/$p/lscript.ld" -o y.elf y.o bsp/obj/*.o 2>&1 | grep region | sed 's/.*warning/warning/'; arm-none-eabi-nm y.elf | grep Dst_; done
}
pl_derle() {                                       # pl_derle <C dosyası> <sürücü> <elf> <gcc seçenekleri>: program + sürücü + PL modeli
  local c=$1 s=$2 e=$3 f; shift 3; local CF="-mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard -w -Ibsp/inc"
  rm -rf pl; mkdir pl; for f in bsp/src/XilinxProcessorIPLib/drivers/$s/src/*.c; do arm-none-eabi-gcc $CF -O2 -DPL_MODELI -include "$K/zynq/pl.h" -c "$f" -o pl/$(basename "$f").o; done
  arm-none-eabi-gcc $CF "$@" -DPL_MODELI -include "$K/zynq/pl.h" -c "$c" -o pl/program.o; arm-none-eabi-gcc $CF -O2 "$@" -c "$K/zynq/pl_modeli.c" -o pl/model.o
  bagla l.ld "$e" pl/*.o
}
# -icount: QEMU'nun saati buyruk sayısına bağlanır (buyruk başına 2 ns); sonuç bilgisayarın hızına göre değişmez
pl_kos() { timeout 10 qemu-system-arm -M xilinx-zynq-a9 -m 512 -icount shift=1 -nographic -serial null -serial mon:stdio -semihosting -kernel "$1" 2>&1 | tr -d '\r' | grep -v 'terminating on signal'; [ ${PIPESTATUS[0]} = 124 ] && echo "(10 saniyede bitmedi, durduruldu)"; return 0; }
s_bolum89_pl_modeli() {                            # ders15 ve ders16'nın C kodu, PL'deki IP'lerin yazılım modeliyle
  bash "$K/zynq/derle.sh" "$X" $ETIKET bsp; qemu-system-arm --version | head -1; local c="$Z/ders15/znyq_axi_cdma_tutorial.c" h="$Z/ders16/helloworld.c" p
  # ders15'in betiği ".mba_bram_section" için tanımsız bir bölge adı kullanıyor (Bölüm 86.4); QEMU'da PL yok, bölge DDR'nin sonuna alınıyor
  sed -e 's/axi_bram_ctrl_1_Mem0/axi_bram_ctrl_0_Mem0/' -e 's/ORIGIN = 0x40000000/ORIGIN = 0x1F000000/' -e 's/0x1FF00000/0x1EF00000/' "$Z/ders15/lscript.ld" > l.ld
  for p in 0 2; do echo; echo "--- ders15 (AXI CDMA), -O$p"; pl_derle "$c" axicdma m.elf -O$p; pl_kos m.elf; done
  sed 's/^int Done = 0;/volatile int Done = 0;/; s/^int Error = 0;/volatile int Error = 0;/' "$c" > v.c
  echo; echo "--- ders15, -O2, Done ve Error volatile yapılınca"; pl_derle v.c axicdma m.elf -O2; pl_kos m.elf
  sed 's/^#define CDMA_OCM_MEMORY_0 0x00000000/#define CDMA_OCM_MEMORY_0 0xFFFF0000/' "$c" > v.c
  echo; echo "--- ders15, -O0, OCM hedefi yüksek adreste (0xFFFF0000)"; pl_derle v.c axicdma m.elf -O0; pl_kos m.elf
  for p in 0 2; do echo; echo "--- ders16 (AXI4-Stream FIFO), -O$p"; pl_derle "$h" llfifo m.elf -O$p; pl_kos m.elf; done
  echo; echo "--- ders16, -O2, alım gönderimden 1 ms sonra tamamlanınca"; pl_derle "$h" llfifo m.elf -O2 -DALIM_GECIKMESI=100000; pl_kos m.elf
  sed 's/^#define NO_OF_PACKETS 64/#define NO_OF_PACKETS 128/' "$h" > v.c
  echo; echo "--- ders16, -O2, 512 word gönderilince (FIFO'da 508 word'lük yer var)"; pl_derle v.c llfifo m.elf -O2; pl_kos m.elf
}
s_bolum83_tampon() {
  echo "--- depodaki S01_AXI, değiştirilmeden"; local d=("$Z"/ders9/uart_tx.vhd "$Z"/ders9/uart_axifull_v1_0_S00_AXI.vhd)
  mkdir -p w1; gh tb_bolum83 5ms --std=08 --workdir=w1 -- "${d[@]}" "$Z/ders9/uart_axifull_v1_0_S01_AXI.vhd" "$Z/ders9/uart_axifull_v1_0.vhd" "$K/tb_bolum83.vhd" 2>&1 | head -5
  echo "--- iki sinyale başlangıç değeri verilince"; baslangic > S01.vhd; diff "$Z/ders9/uart_axifull_v1_0_S01_AXI.vhd" S01.vhd
  gh tb_bolum83 5ms --std=08 -- "${d[@]}" S01.vhd "$Z/ders9/uart_axifull_v1_0.vhd" "$K/tb_bolum83.vhd"
}
baslangic() { sed -E 's/(signal +a[wr]_wrap_size +: +integer);/\1 := 0;/' "$Z/ders9/uart_axifull_v1_0_S01_AXI.vhd"; }
ayrinti() { sed 's/^\( *\)disable_log_msg/\1--disable_log_msg/' "$1"; }      # testbench'in susturduğu iletileri aç
uvvm_derle() {
  local OPTS="--std=08 -frelaxed" f; mkdir -p libs/uvvm_util
  sed -n 's#^\.\./src/##p' "$U/uvvm_util/script/compile_order.txt" | while read -r f; do ghdl -a $OPTS -Wno-hide --work=uvvm_util --workdir=libs/uvvm_util "$U/uvvm_util/src/$f"; done > derleme.log 2>&1
  for f in axilite/src/axilite axi/src/axi uart/src/uart axistream/src/axistream; do ghdl -a $OPTS -Wno-hide --work=uvvm_util --workdir=libs/uvvm_util "$U/bitvis_vip_${f}_bfm_pkg.vhd"; done >> derleme.log 2>&1
  echo "UVVM $(git -C "$U" log -1 --format='%h, %cs'): $(ls libs/uvvm_util) derlendi, $(grep -c error: derleme.log) hata"
}
s_uvvm() {                                         # hocanın üç UVVM testbench'i (Ek H.2'deki derleme sırasıyla)
  local OPTS="--std=08 -frelaxed -Plibs/uvvm_util" f; uvvm_derle; u() { local v=$1 t=$2 w=$3; shift 3; mkdir -p $w; ghdl -a $OPTS -Wno-hide --workdir=$w "$@" && ghdl -e $OPTS --workdir=$w $v > /dev/null 2>&1 && ghdl -r $OPTS --workdir=$w $v --stop-time=$t > $w.log 2>&1
    sed -n '/log file name set/,$p' $w.log | grep -vE '^(UVVM:)? *=*$|metavalue' | sed 's/^UVVM: *//; s/  *TB seq\.  */  /' > $w.kisa; echo "axi_write $(grep -c 'axi_write(.*completed' $w.log), axilite_write $(grep -c 'axilite_write(.*completed' $w.log), axilite_check $(grep -c 'axilite_check(.*OK' $w.log), uart_expect OK $(grep -c 'uart_expect(.*OK' $w.log)"; }
  echo; echo "--- Bölüm 82.9: tb_axilite"; f=lite.vhd; ayrinti "$A/website/axilite_uvvm/tb_axilite.vhd" > $f; u tb_axilite 10us w8 "$Z"/ders6/mba_ledsw_v1_0{_S00_AXI,}.vhd "$f"; cat w8.kisa
  echo; echo "--- Bölüm 83.6: tb_axifull, depodaki hâliyle"; f=full.vhd; ayrinti "$A/website/axifull_uvvm/tb_axifull.vhd" > $f
  local d=("$Z"/ders9/uart_tx.vhd "$Z"/ders9/uart_axifull_v1_0_S00_AXI.vhd); u tb_axifull 30ms w9a "${d[@]}" "$Z/ders9/uart_axifull_v1_0_S01_AXI.vhd" "$Z/ders9/uart_axifull_v1_0.vhd" "$f"; grep -E 'error' w9a.log
  echo; echo "--- tb_axifull, iki sinyale başlangıç değeri verilince (:= 0)"; baslangic > S01.vhd; u tb_axifull 30ms w9b "${d[@]}" S01.vhd "$Z/ders9/uart_axifull_v1_0.vhd" "$f"
  grep -m2 'axi_write(' w9b.kisa; grep -m2 'uart_expect(.*OK' w9b.kisa; sed -n '/FINAL SUMMARY/,$p' w9b.kisa
  echo; echo "--- Bölüm 91.9: ders18 testbench'i"; mkdir -p w18; for f in "$Z"/ders17/axis_coprocessor_v1_0{_S00_AXI,}.vhd; do ghdl -a -Wno-hide $OPTS -fsynopsys --workdir=w18 "$f"; done; ghdl -a $OPTS -fsynopsys --workdir=w18 "$Z/ders18/tb_coprocessor_axistream_v1_0.vhd" 2>&1 | grep -E 'error'
}
s_bolum91_yardimci_islemci() {
  yordamli 'procedure lite_yaz' "$K/tb_bolum91.vhd"; local f=("$Z"/ders17/axis_coprocessor_v1_0{_S00_AXI,}.vhd) o
  gh tb_bolum91 5ms --std=08 -fsynopsys -- "${f[@]}" tb_bolum91.vhd
  echo "--- derleme seçenekleri"; for o in "--std=08" "--std=93" "--std=93 -fsynopsys" "--std=93 -fsynopsys -fexplicit" "--std=08 -fsynopsys"; do rm -rf w; mkdir w; echo "ghdl -a $o: $(ghdl -a --workdir=w $o "${f[@]}" 2>&1 | grep -m1 'error' | sed 's/.*error: //' | grep . || echo hatasız)"; done
  sentez axis_coprocessor_v1_0 "--std=08 -fsynopsys" "${f[@]}"
}
s_bolum91_duzeltme() {                             # 91.10: aynı testbench, düzeltilmiş mimariyle
  yordamli 'procedure lite_yaz' "$K/tb_bolum91.vhd"; local f=("$Z"/ders17/axis_coprocessor_v1_0{_S00_AXI,}.vhd "$K/duzeltme/axis_coprocessor_duzeltilmis.vhd")
  gh tb_bolum91 5ms --std=08 -fsynopsys -- "${f[@]}" tb_bolum91.vhd; sentez axis_coprocessor_v1_0 "--std=08 -fsynopsys" "${f[@]}"
}
s_bolum91_ders18() {                               # 91.9: ders18'deki testbench'in tamamlanmış hâli, iki IP'yle
  uvvm_derle; local OPTS="--std=08 -frelaxed -fsynopsys -Plibs/uvvm_util" v g d; python3 -I "$K/duzeltme/ders18_tamamla.py" "$Z/ders18/tb_coprocessor_axistream_v1_0.vhd" tb18.vhd || return
  echo "tamamlanırken değişen ve eklenen satırlar: $(diff <(tr -d '\r' < "$Z/ders18/tb_coprocessor_axistream_v1_0.vhd") tb18.vhd | grep -c '^>')"
  for v in hocanın düzeltilmiş; do mkdir -p w; rm -f w/*; d=("$Z"/ders17/axis_coprocessor_v1_0{_S00_AXI,}.vhd); [ $v = hocanın ] || d+=("$K/duzeltme/axis_coprocessor_duzeltilmis.vhd")
    ghdl -a -Wno-hide $OPTS --workdir=w "${d[@]}" tb18.vhd && ghdl -e $OPTS --workdir=w tb_coprocessor_axistream_v1_0 > /dev/null 2>&1
    for g in "0 false" "0 true" "4 true" "4 false"; do set -- $g
      echo; echo "=== $v IP; alıcı $([ $2 = true ] && echo "baştan hazır" || echo "tvalid'i görünce hazır")$([ $1 = 0 ] || echo ", 3. sözcükte $1 çevrim duruyor")"
      ghdl -r $OPTS --workdir=w tb_coprocessor_axistream_v1_0 -gDURMA_SOZCUGU=3 -gDURMA_SURESI=$1 -gHAZIR_BASTA=$2 --stop-time=100us --ieee-asserts=disable 2>&1 |
        grep -vE 'ID_PACKET_DATA|^UVVM: +[0-9]+\)\. |^UVVM: *[-=]*$' | grep -E 'ID_PACKET|ERROR #|=>|ns   TB|Simulation|bytes\)|^UVVM: {60,}' | sed 's/^UVVM: //; s/  *TB seq\.  */  /; s/ {60,}/      /' | head -20; done; done
}
s_betikler() { python3 -I "$K/betikler.py" "$Z"; }
s_bolum82_iki_depo() { local f; for f in mba_ledsw_v1_0_S00_AXI.vhd mba_ledsw_v1_0.vhd; do find "$A" "$Z" -name "$f" -exec md5sum {} + | sed -e "s#$A#apis_anatolia#; s#$Z#zynq-soc-hw-sw-design#"; done; }

tek() { local t; t="$(mktemp -d)"; (cd "$t" && "s_$1") > "$t/cikti" 2>&1; sed -e "s#$t/\?##g; s#$K/##g; s#$Z/##g; s#$A/#apis_anatolia/#g; s#$U/#UVVM/#g; s#$X/#embeddedsw/#g" "$t/cikti" | tr -d '\r' > "$O/$1.txt"; rm -rf "$t"; echo "bitti: $1"; }
for f in $(declare -F | awk '{print $3}'); do export -f "$f"; done
if [ $# -gt 0 ]; then ADLAR=("$@"); else mapfile -t ADLAR < <(declare -F | awk '$3 ~ /^s_/ {print substr($3,3)}'); fi
printf '%s\n' "${ADLAR[@]}" | xargs -P 4 -I{} bash -c 'tek {}'
