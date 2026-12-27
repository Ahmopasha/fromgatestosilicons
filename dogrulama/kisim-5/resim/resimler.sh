#!/usr/bin/env bash
# Kitaptaki üç çip resmini üretir ve manuscript/resim/ altına yazar (Bölüm 109.4, 109.7, 112.8).
# Kullanım: resimler.sh <OpenLane klasörü> <iş klasörü>
# Önce: ../vhdl/uart.sh hazirla, akis; ../caravel/caravel.sh makro ve sarmala (kisitli projesi). Python Pillow gerekir.
set -eu; [ $# -eq 2 ] || { sed -n 2,4p "$0"; exit 1; }
B=$(dirname "$(realpath "$0")"); export OLKLASOR=$(realpath "$1") ISKLASOR=$(realpath "$2")
mkdir -p "$ISKLASOR/resim"; cp "$B/cip_resmi.py" "$ISKLASOR/"
UART=/is/tasarim/uart_resetli/runs/r23-son/results/signoff/uart_ust.gds
ciz() { "$B/../kap.sh" r23 "QT_QPA_PLATFORM=offscreen klayout -zz -r /is/cip_resmi.py -rd cikti=/is/resim/$1.png $2" < /dev/null; }
ciz uart "-rd gds=$UART -rd genislik=2400"
ciz hucre "-rd gds=$UART -rd genislik=1800 -rd kutu=30,40,50,52 -rd katmanlar=nwell,diff,poly,li1,licon1,mcon,met1"
ciz sarmalayici "-rd gds=/is/caravel/kisitli/gds/user_project_wrapper.gds -rd genislik=1600 -rd katmanlar=met1,met2,met3,met4,met5"
python3 - "$ISKLASOR/resim" "$B/../../../manuscript/resim" <<'PY'
import sys
from PIL import Image
for ad, en in ("uart", 1400), ("hucre", 1500), ("sarmalayici", 1200):
    r = Image.open(f"{sys.argv[1]}/{ad}.png").convert("RGB")
    r = r.resize((en, round(r.height * en / r.width)), Image.LANCZOS)
    r.quantize(96, dither=Image.Dither.NONE).save(f"{sys.argv[2]}/{ad}.png")
PY
