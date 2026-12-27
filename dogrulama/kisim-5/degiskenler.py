#!/usr/bin/env python3
"""Ek J'deki varsayılanları OpenLane'in kendi çözümlediği yapılandırmayla karşılaştırır.

Kullanım: degiskenler.py <r23 'counter varsayilan' çalışmasının config.tcl dosyası>
counter tasarımının config.tcl'i dört satırdır (ad, kaynak, saat portu, periyot); öteki bütün değerler varsayılandır.
"""
import glob, os, re, sys

kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "manuscript", "138-*.md")
ek = open(glob.glob(kok)[0], encoding="utf-8").read()
ek = ek[ek.index("## J.2"):ek.index("## J.10")]
deger = {m[1]: m[2].strip().strip('"{}') for m in re.finditer(r"^set ::env\((\w+)\) (.*)$", open(sys.argv[1]).read(), re.M)}


def duz(x):
    x = re.sub(r"\(.*", "", x).replace("**", "").replace("`", "").replace('"', "").replace("%", "").strip()
    x = re.sub(r"\s*(µm|ns|pF)$", "", x)
    return x.replace(",", ".") if re.fullmatch(r"-?\d+,\d+", x) else x


def ayni(a, b):
    try:
        return float(a) == float(b)
    except ValueError:
        return a == b


uy = yok = fark = 0
for ad, de in re.findall(r"^\| (`[A-Z][^|]*) \| ([^|]+) \|$", ek, re.M):
    adlar = re.findall(r"`(\w+)`", ad)
    dl = [duz(x) for x in de.split(" / ")] if " / " in de else [duz(de)]
    for i, a in enumerate(adlar):
        bek = dl[min(i, len(dl) - 1)]
        if a not in deger:
            yok += 1; print(f"? {a}: kitapta '{bek}', çözümlenmiş yapılandırmada yok")
        elif ayni(bek, deger[a]):
            uy += 1
        else:
            fark += 1; print(f"✘ {a}: kitapta '{bek}', yapılandırmada '{deger[a]}'")
print(f"uyan {uy}, farklı {fark}, yapılandırmada bulunmayan {yok}")
