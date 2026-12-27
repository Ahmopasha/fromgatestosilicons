#!/usr/bin/env python3
"""Kısım V'te kaynak dosyalardan okunduğu söylenen sayıları kaynaklarından yeniden hesaplar.

Kullanım: sayilar.py <PDK klasörü (…/sky130A)> <depolar klasörü> <OpenLane 2022.07.14 klasörü> <openlane-designs klonu>
Depolar klasöründe hd, sc_*, bd_sram, sram_macros, caravel adlı git klonları bulunur.
"""
import pathlib, re, subprocess, sys

pdk, dep, ol22, hoca = map(pathlib.Path, sys.argv[1:5])
git = lambda d, *a: subprocess.run(["git", "-C", str(dep / d), *a], capture_output=True, text=True).stdout
hata = 0


def bak(ad, kitap, olculen):
    global hata
    tamam = kitap == olculen
    hata += not tamam
    print(f"{'✔' if tamam else '✘'} {ad}: kitapta {kitap}, kaynakta {olculen}")


ref = pdk / "libs.ref/sky130_fd_sc_hd"
lef = (ref / "lef/sky130_fd_sc_hd.lef").read_text()
boy = {m[1]: (float(m[2]), float(m[3])) for m in
       re.finditer(r"MACRO sky130_fd_sc_hd__(\S+)\n.*?SIZE\s+([\d.]+)\s+BY\s+([\d.]+)", lef, re.S)}
tlef = (ref / "techlef/sky130_fd_sc_hd__nom.tlef").read_text()

for l, n, y, g in (("sc_lp", 186, 3.33, .48), ("hd", 163, 2.72, .46), ("sc_ls", 154, 3.33, .48), ("sc_ms", 151, 3.33, .48),
                   ("sc_hs", 150, 3.33, .48), ("sc_hdll", 112, 2.72, .46), ("sc_hvl", 56, 4.07, .48)):
    bak(f"95.4 {l} hücre tipi", n, git(l, "ls-tree", "HEAD:cells").count(" tree "))
    t = next(x for x in git(l, "ls-tree", "--name-only", "HEAD", "tech/").split() if x.endswith(".tlef"))
    s = re.search(r"\nSITE unit\w*\s.*?SIZE\s+([\d.]+)\s+BY\s+([\d.]+)", git(l, "show", "HEAD:" + t), re.S)
    bak(f"95.4 {l} site (µm)", (g, y), tuple(map(float, s.groups())))
bak("95.5 hd fiziksel hücre (LEF)", 437,
    sum(1 for x in git("hd", "ls-tree", "-r", "--name-only", "HEAD", "cells").split() if x.endswith(".lef") and ".magic" not in x))
kose = {m[1] for m in re.finditer(r"__([fst][fst]_n?\d+C_\dv\d\d(?:_ccsnoise)?)", git("hd", "ls-tree", "-r", "--name-only", "HEAD", "cells/inv"))}
bak("95.6 hd zamanlama köşesi", 16, len(kose))
sp = git("bd_sram", "show", "HEAD:cells/sram_sp_cell/sky130_fd_bd_sram__sram_sp_cell.magic.lef")
w, h = map(float, re.search(r"SIZE\s+([\d.]+)\s+BY\s+([\d.]+)", sp).groups())
bak("95.7 6T bit hücresi (µm)", (1.2, 1.58), (w, h))
ff = boy["dfxtp_1"]
bak("95.7 dfxtp_1 (µm)", (7.36, 2.72), ff)
bak("95.7 alan oranı", 10.6, round(ff[0] * ff[1] / (w * h), 1))
for m, a, bit, bb, ver in (("sky130_sram_1kbyte_1rw1r_32x256_8", 190713, 8192, 23.28, 8.1),
                           ("sky130_sram_2kbyte_1rw1r_32x512_8", 284538, 16384, 17.37, 10.9)):
    x, y = map(float, re.search(r"SIZE\s+([\d.]+)\s+BY\s+([\d.]+)", git("sram_macros", "show", f"HEAD:{m}/{m}.lef")).groups())
    bak(f"95.7 {m} alanı, bit başına, verimlilik", (a, bb, ver), (round(x * y), round(x * y / bit, 2), round(w * h * bit / (x * y) * 100, 1)))

ata = {}
for f in (ol22 / "configuration").glob("*.tcl"):
    ata[f.name] = re.findall(r"^\s*set (?:::env\((\w+)\))", f.read_text(), re.M)
bak("97.2 varsayılan atama", 171, sum(map(len, ata.values())))
bak("97.2 ayrı değişken", 170, len({x for v in ata.values() for x in v}))
bak("97.2 dosya dosya", dict(general=46, floorplan=33, placement=26, routing=22, synthesis=19, checkers=9, cts=9, extraction=4, lvs=3),
    {k: len(ata[k + ".tcl"]) for k in "general floorplan placement routing synthesis checkers cts extraction lvs".split()})

i2c = hoca / "designs/i2c_master_top/src"
bak("101.6 '<= #1' sayısı", (132, 62, 40), tuple((i2c / f"i2c_master_{x}.v").read_text().count("<= #1") for x in ("bit_ctrl", "byte_ctrl", "top")))
yon = dict(re.findall(r"LAYER (li1|met\d)\n.*?DIRECTION (\w+)", tlef, re.S))
bak("107.3 metal yönleri", dict(li1="VERTICAL", met1="HORIZONTAL", met2="VERTICAL", met3="HORIZONTAL", met4="VERTICAL", met5="HORIZONTAL"), yon)
bak("106.3 clkbuf genişlikleri (µm)", (1.38, 1.84, 2.76, 5.06, 9.2), tuple(boy[f"clkbuf_{n}"][0] for n in (1, 2, 4, 8, 16)))
bak("112.6 clkbuf_12 var mı", False, "clkbuf_12" in boy)
bak("112.6 buf_12 var mı", True, "buf_12" in boy)
bak("105.8 tap, decap_3, fill_1 genişliği", (.46, 1.38, .46), tuple(boy[x][0] for x in ("tapvpwrvgnd_1", "decap_3", "fill_1")))

lib = (ref / "lib/sky130_fd_sc_hd__tt_025C_1v80.lib").read_text()
i = lib.index('cell ("sky130_fd_sc_hd__nor3_1")')
h3 = lib[i:lib.index("\n    cell (", i + 10)]
ark = next(t for t in re.split(r"timing \(\)", h3)[1:] if re.search(r'related_pin : "A"', t))
for ad, bek in (("cell_rise", (.1167, 1.5922)), ("cell_fall", (.0224, .6226))):
    d = [float(x) for x in re.findall(r"[-\d.]+", re.search(ad + r" \(.*?values\((.*?)\);", ark, re.S)[1])]
    bak(f"103.7 nor3_1 A→Y {ad} en küçük/en büyük (ns)", bek, (round(min(d), 4), round(max(d), 4)))

cip = git("caravel", "show", "HEAD:openlane/chip_dimensions.txt")
print("  110.2 chip_dimensions.txt:", " ".join(cip.split())[:120])
print("uyuşmayan:", hata)
sys.exit(hata > 0)
