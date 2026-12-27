#!/usr/bin/env bash
# Bir tasarımı RTL'den GDSII'ye (ya da yalnızca sentez sonuna) kadar götürür.
# Kullanım: akis.sh [-s] <r22|r23|r24> <tasarım> <etiket> ["DEĞİŞKEN=değer" …]
#   -s: yalnızca sentez. Değişkenler tasarımın config.tcl'inden sonra atanır.
# Günlük: $ISKLASOR/gunluk/<sürüm>-<tasarım>-<etiket>.log
B=$(dirname "$(realpath "$0")"); S=; [ "$1" = -s ] && { S=1; shift; }
r=$1 d=$2 t=$3; shift 3
T=$ISKLASOR/tasarim/$d K=ek-$r-$t L=$ISKLASOR/gunluk/$r-$d-$t.log; mkdir -p "$ISKLASOR/gunluk"
{ echo 'source $::env(DESIGN_DIR)/config.tcl'
  for a in "$@"; do echo "set ::env(${a%%=*}) \"${a#*=}\""; done; } > "$T/$K.tcl"
H="-design /is/tasarim/$d -config_file /is/tasarim/$d/$K.tcl -tag $r-$t -overwrite -ignore_mismatches"
if [ -n "$S" ]; then
  printf 'package require openlane 0.9\nprep %s\nrun_synthesis\n' "$H" > "$T/$K.run"
  C="./flow.tcl -interactive -file /is/tasarim/$d/$K.run"
else C="./flow.tcl $H"; fi
"$B/kap.sh" "$r" "$C" </dev/null 2>&1 | sed -u 's/\x1b\[[0-9;]*m//g;s/\x1b(B//g' > "$L"
echo "$r $d $t: $(grep -E 'SUCCESS|ERROR' "$L" | tail -1 | cut -c1-120)"
