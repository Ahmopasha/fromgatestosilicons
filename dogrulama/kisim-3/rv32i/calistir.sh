#!/usr/bin/env bash
# Tam RV32I işlemci ve önbellek sınamaları. Kullanım: calistir.sh <riscv-tests klonu> <çıktı klasörü> [sınama adı ...]
# riscv-tests: github.com/riscv-software-src/riscv-tests, d11abcf. Gerekenler: iverilog, gcc-riscv64-unknown-elf, gcc
set -euo pipefail; [ $# -ge 2 ] || { sed -n 2,3p "$0"; exit 1; }
R="$(cd "$1" && pwd)/isa"; mkdir -p "$2"; O="$(cd "$2" && pwd)"; K="$(cd "$(dirname "$0")" && pwd)"; shift 2; export R O K
T="$(mktemp -d)"; export T; trap 'rm -rf "$T"' EXIT

hex() { riscv64-unknown-elf-objcopy -O binary $1.elf $1.bin && od -An -v -tx4 -w4 $1.bin > $1.hex; }
donanim() { local v=$1 p=() x; shift; for x in "$@"; do p+=("-Ptb.$x"); done; iverilog -g2012 "${p[@]}" -o $v "$K"/{tb,sistem,cekirdek,onbellek}.v; }
calistir() { vvp -n "$@" 2>&1 | grep -v readmem | tr -s ' '; }
AYARLAR=("" "YOL=2 SATIR=2 KELIME=1" "POLITIKA=0 GECIKME=3" "POLITIKA=1 SATIR=4 GECIKME=20" "SATIR=1 YOL=4 GECIKME=1" "SATIR=1 YOL=1" "POLITIKA=1 SATIR=2 YOL=4 KELIME=8")

s_bolum67_riscv_tests() {
  local t n a i=0; echo "riscv-tests $(git -C "$R" log -1 --format='%cs' ) , rv32ui: $(ls "$R"/rv32ui/*.S | wc -l) program; ek olarak fence_i_bitisik"
  for t in "$R"/rv32ui/*.S "$K"/fence_i_bitisik.S; do n=$(basename $t .S)
    riscv64-unknown-elf-gcc -march=rv32i_zifencei -mabi=ilp32 -nostdlib -nostartfiles -I"$K" -I"$R/macros/scalar" -T"$K/bagla.ld" -o $n.elf $t && hex $n; done
  for a in "${AYARLAR[@]}"; do donanim t$i.vvp $a; sonuc="$(for n in *.hex; do echo "${n%.hex} $(calistir t$i.vvp +prog=$n +kisa)"; done)"
    echo "[${a:-SATIR=64 YOL=1 KELIME=4 POLITIKA=2 GECIKME=100}] geçen $(grep -c ' gecti$' <<< "$sonuc"); geçmeyen: $(grep -v ' gecti$' <<< "$sonuc" | cut -d' ' -f1 | paste -sd' ')"; i=$((i+1)); done
}
AD=(- "satır satır toplama" "sütun sütun toplama" "hızlı sıralama" "CRC, bayt erişimi" "bölme (yazılımla)" "aynı satıra düşen iki dizi")
programlar() { local p; for p in 1 2 3 4 5 6; do gcc -O2 -w -DBILGISAYAR -DPROGRAM=$p -o h$p "$K/programlar.c"
  riscv64-unknown-elf-gcc -O1 -march=rv32i -mabi=ilp32 -ffreestanding -nostdlib -DPROGRAM=$p -T"$K/bagla.ld" -o p$p.elf "$K/programlar.c" -lgcc; hex p$p; done; }
s_bolum71_programlar() {
  local p; programlar; donanim t.vvp; echo "1 kB'lik iki önbellek: 64 satır, direct-mapped, 4 word'lük blok, write-back; bellek 100 çevrim"
  for p in 1 2 3 4 5 6; do echo "${AD[$p]}: bilgisayarda $(./h$p)"; echo "   işlemcide $(calistir t.vvp +prog=p$p.hex +azami=9000000)"; done
}
s_bolum71_onbellek() {
  local a i=0; programlar; echo "Veri önbelleği ayarlarıyla CPI (bellek 100 çevrim). Sütunlar: ${AD[1]} | ${AD[2]} | ${AD[3]} | ${AD[6]}"
  for a in "SATIR=64" "SATIR=32 YOL=2" "SATIR=16 YOL=4" "SATIR=1 YOL=64" "SATIR=32 KELIME=8" "SATIR=256 KELIME=1" "SATIR=256" "SATIR=1024" "SATIR=2048" "POLITIKA=1" "POLITIKA=0"; do
    donanim o$i.vvp $a; (echo "$a: $(for p in 1 2 3 6; do calistir o$i.vvp +prog=p$p.hex +azami=99000000 | grep -oE 'CPI=[0-9.]+|SURE.*' ; done | paste -sd' ')" > o$i.txt) & i=$((i+1)); [ $((i % 4)) = 0 ] && wait; done; wait
  for ((a = 0; a < i; a++)); do cat o$a.txt; done
}
s_bolum70_iz() { iverilog -g2012 -o iz.vvp "$K/tb_iz.v" "$K/onbellek.v" && vvp -n iz.vvp; }

ADLAR=("$@"); [ $# -gt 0 ] || mapfile -t ADLAR < <(declare -F | awk '$3 ~ /^s_/ {print substr($3,3)}')
for ad in "${ADLAR[@]}"; do mkdir "$T/$ad"; (cd "$T/$ad"; "s_$ad" > "$O/$ad.txt" 2>&1 || true); echo "bitti: $ad"; done
