"""nextpnr raporlarını özetler: rapor.py <ad> <aygıt> <yosys günlüğü> <rapor.json> [<rapor.json> ...]

Her rapor ayrı bir tohumla (--seed) yapılmış yerleştirmedir. Gecikme, yazmaçtan yazmaca en uzun yolun tamamıdır
(saatten Q'ya + mantık + bağlantı + setup).
"""
import json, re, statistics, sys

ad, aygit, gunluk, *raporlar = sys.argv[1:]
stat = open(gunluk).read().rsplit("Printing statistics.", 1)[1]
hucre = {k: int(n) for k, n in re.findall(r"^ +([A-Z][A-Z0-9_]+) +(\d+)$", stat, re.M)}
grup = {"LUT": sum(n for k, n in hucre.items() if re.fullmatch(r"LUT\d", k)), "CARRY4": hucre.get("CARRY4", 0),
        "MUXF": hucre.get("MUXF7", 0) + hucre.get("MUXF8", 0), "DSP48E1": hucre.get("DSP48E1", 0), "FF": sum(n for k, n in hucre.items() if k.startswith("FD"))}
sonuc = []
for r in raporlar:
    j = json.load(open(r))
    for y in j["critical_paths"]:
        if y["from"].split()[-1] == y["to"].split()[-1] and y["from"].startswith("posedge"):
            t = {"logic": 0.0, "routing": 0.0, "clk-to-q": 0.0, "setup": 0.0}
            for d in y["path"]:
                t[d["type"]] += d["delay"]
            kademe = sum(d["type"] == "logic" for d in y["path"])
            f = next(v for k, v in j["fmax"].items() if k == y["from"].split()[-1])
            sonuc.append((sum(t.values()), t["routing"], kademe, f["achieved"], f["constraint"]))
sonuc.sort()
g = [s[0] for s in sonuc]
orta = sonuc[len(sonuc) // 2]
hedef = orta[4]
print(f"{ad} ({aygit}): " + ", ".join(f"{k} {n}" for k, n in grup.items() if n))
print(f"  en uzun yol, {len(g)} yerleştirme: en iyi {g[0]:.2f} ns, ortanca {statistics.median(g):.2f} ns, en kötü {g[-1]:.2f} ns; "
      f"ortancaya yakın yolda bağlantı payı %{100 * orta[1] / orta[0]:.0f}, mantık kademesi {orta[2]}")
print(f"  hedef {hedef:.0f} MHz ({1000 / hedef:.2f} ns): slack en iyi {1000 / hedef - g[0]:+.2f}, en kötü {1000 / hedef - g[-1]:+.2f} ns; hedefi tutan {sum(x <= 1000 / hedef for x in g)}/{len(g)}")
