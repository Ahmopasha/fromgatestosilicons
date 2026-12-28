#!/usr/bin/env python3
"""Bölüm 103.7: Ders 7'de okunan 0,234 / 0,073 ns çiftinin nor3_2 liberty tablosundaki yeri.

Kullanım: nor3_tablo.py <sky130_fd_sc_hd__nor3_2__tt_025C_1v80.lib.json>
Dosya: github.com/google/skywater-pdk-libs-sky130_fd_sc_hd, cells/nor3/
"""
import json
import sys

VIDEO = (0.234, 0.073)

arklar = {t["related_pin"]: t for t in json.load(open(sys.argv[1]))["pin,Y"]["timing"]}

for pin, t in sorted(arklar.items()):
    for ad in ("cell_rise", "cell_fall"):
        d = [x for satir in t[f"{ad},del_1_7_7"]["values"] for x in satir]
        print(f"{pin}→Y {ad}: en küçük {min(d):.4f} ns, en büyük {max(d):.4f} ns")

yuk, dus = (arklar["A"][f"{ad},del_1_7_7"] for ad in ("cell_rise", "cell_fall"))
S, L = yuk["index_1"], yuk["index_2"]
for s, r, f in zip(S, yuk["values"], dus["values"]):
    print(f"A→Y eğim {s:.4f} ns, yük {L[3]:.4f} pF: yükselme {r[3]:.4f}, düşme {f[3]:.4f}")


def ara(tablo, s, l):
    i = max(k for k in range(len(S) - 1) if S[k] <= s)
    j = max(k for k in range(len(L) - 1) if L[k] <= l)
    a, b = (s - S[i]) / (S[i + 1] - S[i]), (l - L[j]) / (L[j + 1] - L[j])
    v = tablo["values"]
    return (1 - a) * ((1 - b) * v[i][j] + b * v[i][j + 1]) + a * ((1 - b) * v[i + 1][j] + b * v[i + 1][j + 1])


_, s, l = min(
    (abs(ara(yuk, s / 1000, l / 1e4) - VIDEO[0]) + abs(ara(dus, s / 1000, l / 1e4) - VIDEO[1]), s / 1000, l / 1e4)
    for s in range(11, 600)
    for l in range(6, 300)
)
print(f"videodaki çifte en yakın nokta: eğim {s:.3f} ns, yük {l:.4f} pF → {ara(yuk, s, l):.4f} / {ara(dus, s, l):.4f} ns")
