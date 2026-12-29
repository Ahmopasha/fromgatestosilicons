#!/usr/bin/env python3
"""Bölüm 3.6 ve 10.4: SKY130 hücrelerinin transistör sayısı (SPICE) ve alanı (Liberty). Bu kitap için yazıldı.

Kullanım: hucreler.py <klasör>; dosyalar yoksa github.com/google/skywater-pdk-libs-sky130_fd_sc_hd
deposundan (cells/<hücre>/) o klasöre indirilir.
"""
import json
import pathlib
import re
import sys
import urllib.request

KOK = "https://raw.githubusercontent.com/google/skywater-pdk-libs-sky130_fd_sc_hd/main/cells/"
KITAP = {"inv_1": (2, 3.75), "nand2_1": (4, 3.75), "nor2_1": (4, 3.75), "and2_1": (6, 6.26), "or2_1": (6, 6.26),
         "xor2_1": (10, 8.76), "dfxtp_1": (24, 20.02)}
d = pathlib.Path(sys.argv[1])
d.mkdir(parents=True, exist_ok=True)
hata, alan = 0, {}
for h, (kt, ka) in KITAP.items():
    ad = "sky130_fd_sc_hd__" + h
    for son in (".spice", "__tt_025C_1v80.lib.json"):
        if not (d / (ad + son)).exists():
            urllib.request.urlretrieve(f"{KOK}{h.rsplit('_', 1)[0]}/{ad}{son}", d / (ad + son))
    t = len(re.findall(r"^X\d+ .*sky130_fd_pr__[np]fet", (d / (ad + ".spice")).read_text(), re.M))
    alan[h] = json.loads((d / (ad + "__tt_025C_1v80.lib.json")).read_text())["area"]
    tamam = (t, round(alan[h] + 1e-9, 2)) == (kt, ka)
    hata += not tamam
    print(f"{'tamam' if tamam else 'HATA '} {h}: {t} transistör, {alan[h]} µm², {alan[h] / 2.72 / 0.46:.2f} adım")
print(f"and2_1 / nand2_1 alan oranı {alan['and2_1'] / alan['nand2_1']:.2f}")
print("uyuşmayan:", hata)
sys.exit(hata > 0)
