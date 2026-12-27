#!/usr/bin/env python3
"""Icarus Verilog'un zamanlama denetimi yapmamasını telafi eder.

Kullanım: sdf_denetim.py <tasarım.sdf> <çıktı.v>

SDF'deki SETUP, HOLD, RECOVERY ve REMOVAL sınırlarını her flip-flop için
denetleyen bir modül yazar. Denetim, ihlal yakalanan flip-flop'un değerini
bozmaz; yalnızca sayar ve ilk on ihlali yazar.
"""
import re, sys

girdi, cikti = sys.argv[1:3]
m = open(girdi).read()
SAYI = r"\(([-\d.]*):([-\d.]*):([-\d.]*)\)"
parca = []
for h in re.split(r"\n \(CELL\n", m)[1:]:
    ad = re.search(r"\(INSTANCE ?(\S*?)\)", h)[1]
    if "TIMINGCHECK" not in h or not ad:
        continue
    saat = re.search(r"\(SETUP \(\w+ \w+\) \(\w+ (\w+)\)", h)[1]
    ken = re.search(r"\(SETUP \(\w+ \w+\) \((\w+) \w+\)", h)[1]
    s = {}
    for tur, k, pin, a, b, c in re.findall(r"\((SETUP|HOLD|RECOVERY|REMOVAL) \((\w+) (\w+)\) \(\w+ \w+\) " + SAYI, h):
        s[tur, k, pin] = max(float(x) for x in (a, b, c) if x)
    i = len(parca)
    y = [f"  // {ad}", f"  real c{i} = -1e9;"]
    pinler = sorted({(p, "SETUP" if t in ("SETUP", "HOLD") else "RECOVERY") for t, _, p in s})
    basla, kenar = [], []
    for p, t in pinler:
        t2 = "HOLD" if t == "SETUP" else "REMOVAL"
        y.append(f"  real t{i}_{p} = -1e9; reg k{i}_{p};")
        for k, deger in (("posedge", "1"), ("negedge", "0")):
            if (t, k, p) not in s:
                continue
            kenar.append(f"    if (k{i}_{p} == {deger} && $realtime - t{i}_{p} < {s[t, k, p]}) "
                         f"ihlal(0, \"{ad} {p}\", $realtime - t{i}_{p} - ({s[t, k, p]}));")
            y.append(f"  always @({k} `DUT.{ad}.{p}) begin t{i}_{p} = $realtime; k{i}_{p} = {deger}; "
                     f"if ($realtime - c{i} < {s.get((t2, k, p), -1e9)}) ihlal(1, \"{ad} {p}\", $realtime - c{i} - ({s.get((t2, k, p), -1e9)})); end")
    y.append(f"  always @({ken} `DUT.{ad}.{saat}) begin c{i} = $realtime;\n" + "\n".join(kenar) + "\n  end")
    parca.append("\n".join(y))
open(cikti, "w").write(f"""// sdf_denetim.py üretti: {len(parca)} flip-flop
`timescale 1ns/1ps
module sdf_denetim;
  integer setup_say = 0, hold_say = 0;
  real basla; initial if (!$value$plusargs("denetim_basla=%f", basla)) basla = 0;
  task ihlal(input integer tur, input [8*40-1:0] yer, input real fark); if ($realtime > basla) begin
    if (tur) hold_say = hold_say + 1; else setup_say = setup_say + 1;
    if (setup_say + hold_say <= 10) $display("  %s ihlali: %0s, t=%.3f ns, %.3f ns", tur ? "hold" : "setup", yer, $realtime, -fark);
  end endtask
  final $display("zamanlama ihlali: setup/recovery %0d, hold/removal %0d", setup_say, hold_say);
""" + "\n".join(parca) + "\nendmodule\n")
print(len(parca), "flip-flop denetleniyor")
