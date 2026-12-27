#!/usr/bin/env bash
# Vitis olmadan Zynq BSP'si: derle.sh <embeddedsw klonu> <etiket> <hedef klasör>
# Xilinx'in açık kaynak embeddedsw deposundan standalone BSP'yi ve gereken sürücüleri derler: hedef/{inc,obj}
set -eu
KLON="$(cd "$1" && pwd)"; ETIKET="$2"; mkdir -p "$3"; H="$(cd "$3" && pwd)"
K="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; CPU="-mcpu=cortex-a9 -mfpu=vfpv3 -mfloat-abi=hard"
SA=lib/bsp/standalone/src; SUR=XilinxProcessorIPLib/drivers; ZED=lib/sw_apps/zynq_fsbl/misc/zed
mkdir -p "$H"/{src,inc,obj,kaynak}
git -C "$KLON" archive "$ETIKET" $SA/common $SA/arm/common $SA/arm/cortexa9 $SUR/{dmaps,scugic,uartps,axicdma,llfifo,gpio}/src $ZED lib/sw_apps/memory_tests/src | tar -x -C "$H/src"
cd "$H/src"
cp $SA/common/*.h $SA/arm/common/*.h $SA/arm/common/gcc/*.h $SA/arm/cortexa9/*.h $SUR/*/src/*.h $ZED/xparameters.h ../inc/
printf '#define FPU_HARD_FLOAT_ABI_ENABLED 1\n' > ../inc/bspconfig.h        # Vitis'in ürettiği dosya
cp "$K/platform.h" ../inc/; cp "$K/platform.c" ../kaynak/
cp $SA/common/*.c $SA/arm/common/*.c $SA/arm/common/gcc/*.c $SA/arm/cortexa9/*.c $SA/arm/cortexa9/gcc/*.S $ZED/{inbyte,outbyte}.c \
   $SUR/dmaps/src/*.c $SUR/scugic/src/*.c $SUR/uartps/src/xuartps_hw.c ../kaynak/
cd ../kaynak; rm -f _exit.c xdmaps_g.c                                    # yerlerine platform.c geçer
ls *.c *.S | xargs -P 4 -I{} sh -c "arm-none-eabi-gcc $CPU -O2 -ffunction-sections -fdata-sections -I../inc -c {} -o ../obj/{}.o 2> ../obj/{}.log || { cat ../obj/{}.log; exit 1; }"
echo "$(ls ../obj/*.o | wc -l) dosya derlendi (embeddedsw $ETIKET = $(git -C "$KLON" rev-parse --short "$ETIKET^{commit}"))"
