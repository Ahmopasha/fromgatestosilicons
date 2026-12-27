#!/usr/bin/env python3
"""Sarmalayıcının sign-off STA raporundan (rcx_nom_sta.min.rpt) hold sonuçlarını özetler.

Kullanım: hold_ozet.py <rapor> [<rapor> …]
Her köşe için: yolun başladığı porta göre denetim türü, ihlal sayısı ve en kötü pay.
"""
import re, sys

for ad in sys.argv[1:]:
    print("##", "/".join(ad.split("/")[-9:-7] + ad.split("/")[-1:]))
    for kose, govde in re.findall(r"=+ (\w+) Corner =+\n(.*?)(?=\n=+ \w+ Corner =|\Z)", open(ad).read(), re.S):
        say = {}
        for y in re.split(r"\nStartpoint: ", "\n" + govde)[1:]:
            pay = re.search(r"([-\d.]+)\s+slack", y)
            if not pay:
                continue
            port = re.sub(r"\[\d+\]", "[*]", y.split()[0]) if "(input port" in y.split("\n")[0] else "yazmaç"
            tur = "removal" if "removal check" in y else "hold"
            say.setdefault((port, tur), []).append(float(pay[1]))
        print(f"  {kose}")
        for (port, tur), p in sorted(say.items(), key=lambda x: min(x[1])):
            print(f"    {port:<16}{tur:<8} yol {len(p):>4}, ihlal {sum(x < 0 for x in p):>4}, en kötü pay {min(p):6.2f} ns")
