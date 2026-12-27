#!/usr/bin/env bash
# OpenLane 1 imajını ve SKY130 PDK'sini Docker kurmadan hazırlar.
# Kullanım: openlane_kur.sh <r22|r23|r23c|r24> <klasör>
#   r22: 2022.07.14_01.36.48   r23: 2023.09.21   r24: 2024.01.12
#   r23c: 2023.07.19-1, Caravel şablonunun sabitlediği sürüm ve PDK (Bölüm 111.5)
# Yaklaşık 2 GB indirir, 6 GB disk ister. root yetkisi gerekmez; çalıştırmak (kap.sh) için gerekir.
set -euo pipefail
S=$1 K=$(realpath -m "$2") B=$(dirname "$(realpath "$0")")
case $S in
  r22) OL=c38101ea8add2c08746741bb6c71a7d320660e37 PDK=41c0908b47130d5675ff8484255b43f66463a7d6 ;;
  r23) OL=5215ea7cc01e5311086e995905492f0e8fe1ceb6 PDK=dd7771c384ed36b91a25e9f8b314355fc26561be ;;
  r23c) OL=30ee1388932eb55a89ad84ee43997bfe3a386421 PDK=78b7bc32ddb4b6f14f76883c2e2dc5b5de9d1cbc ;;
  r24) OL=9dbd8b5ea2bd891bed4dcc97df5c7439083f0368 PDK=cd1748bb197f9b7af62a54507de6624e30363943 ;;
  *) echo "sürüm: r22, r23, r23c ya da r24" >&2; exit 2 ;;
esac
mkdir -p "$K" "$K/pdk-$S"
python3 "$B/imaj_indir.py" efabless/openlane $OL "$K/$S"
mkdir -p "$K/$S/pdk"
for p in common sky130_fd_sc_hd sky130_fd_io sky130_fd_pr; do (
  f=$K/pdk-$S/$p.tar.zst
  [ -s "$f" ] || curl -sSL --fail --retry 3 -o "$f" \
    "https://github.com/efabless/volare/releases/download/sky130-$PDK/$p.tar.zst"
  tar --zstd --no-same-owner -xf "$f" -C "$K/$S/pdk" ) & done
wait
# 2024.01.12 imajında KLayout DRC raporunu okuyan 'klayout' Python modülü yoktur.
# Modül kurulmazsa akış son adımda durur; PyPI'daki 0.27.13 sürümü yeterlidir:
if [ $S = r24 ]; then
  python3 -m pip download -q --no-deps --python-version 3.6 --only-binary=:all: \
    --platform manylinux2014_x86_64 -d "$K/pdk-$S" klayout==0.27.13
  python3 -m zipfile -e "$K/pdk-$S"/klayout-*.whl "$K/$S/usr/local/lib/python3.6/site-packages"
fi
ls "$K/$S/pdk/sky130A/libs.ref"
