#!/usr/bin/env python3
"""Bir OpenLane 1 çalıştırma klasöründen (runs/<etiket>) kitapta geçen sayıları toplar.

Kullanım: ozet.py <çalıştırma klasörü> [<çalıştırma klasörü> …]
Bulunamayan adımın satırı yazılmaz; hiçbir değer elle girilmez.
"""
import pathlib, re, sys


def oku(kok, *kalip):
    for k in kalip:
        f = sorted(kok.glob(k), key=lambda p: (len(p.name), p.name))
        if f:
            return f[-1].read_text("utf-8", "replace")
    return ""


def bul(kalip, metin, tur=str, sira=0):
    m = re.findall(kalip, metin)
    return tur(m[sira]) if m else None


def yaz(ad, *deger):
    if any(d not in (None, "", "/") for d in deger):
        print(f"  {ad:<34}" + " ".join(str(d) for d in deger if d is not None))


for k in map(pathlib.Path, sys.argv[1:]):
    print(f"== {k.parent.parent.name} / {k.name}")
    ayar = oku(k, "config.tcl")
    ay = lambda a: bul(rf'set ::env\({a}\) "?([^"\n]*)"?', ayar, sira=-1)
    yaz("sentez stratejisi, SYNTH_NO_FLAT", ay("SYNTH_STRATEGY"), "/", ay("SYNTH_NO_FLAT"))

    lint = oku(k, "logs/synthesis/linter.log")
    if lint:
        tur = {}
        for t in re.findall(r"%(?:Warning|Error)[-A-Z]*", lint):
            tur[t] = tur.get(t, 0) + 1
        yaz("linter", "; ".join(f"{a} {b}" for a, b in sorted(tur.items())))

    s = oku(k, "reports/synthesis/1-synthesis*.stat.rpt")
    yaz("sentez: hücre", bul(r"Number of cells:\s+(\d+)", s, sira=-1))
    yaz("sentez: hücre alanı (µm²)", bul(r"Chip area.*?:\s+([\d.]+)", s, sira=-1))
    ff = re.findall(r"sky130_fd_sc_hd__e?dfr?[a-z]*_\d+\s+(\d+)", s)
    yaz("sentez: flip-flop", sum(map(int, ff)) if ff else None)
    nl = oku(k, f"results/synthesis/{ay('DESIGN_NAME')}.v")
    saat = ay("CLOCK_PORT")
    if nl and saat:
        yaz(f"netlist: '{saat}' geçen satır", sum(saat in z for z in nl.splitlines()),
            "/ .CLK bağlantısı", len(re.findall(rf"\.CLK\({re.escape(saat)}\)", nl)))
    sdf = oku(k, "results/synthesis/*.sdf")
    ara = re.findall(r"\(INTERCONNECT .*?\((\S+?)\)", sdf)
    if ara:
        yaz("sentez SDF: INTERCONNECT satırı", len(ara), "/ sıfırdan farklı", sum(a != "0.000:0.000:0.000" for a in ara))

    cek = oku(k, "reports/floorplan/*core_area.rpt").split()
    die = oku(k, "reports/floorplan/*die_area.rpt").split()
    if len(cek) == 4 and len(die) == 4:
        c, d = list(map(float, cek)), list(map(float, die))
        yaz("die (µm)", f"{d[2]-d[0]:.2f} × {d[3]-d[1]:.2f}")
        yaz("çekirdek (µm)", f"{c[2]-c[0]:.2f} × {c[3]-c[1]:.2f}")
    yaz("PDN VPITCH / HPITCH", ay("FP_PDN_VPITCH"), "/", ay("FP_PDN_HPITCH"))
    yaz("pin sayısı", bul(r"Number of (?:I/O|pins)\s+(\d+)", oku(k, "logs/floorplan/*io*.log")))
    son_def = oku(k, "results/routing/*.def")
    if son_def:
        yaz("DEF: tap hücresi", len(re.findall(r"tapvpwrvgnd_1", son_def)))
        for kat, yon in (("met4", "dikey"), ("met5", "yatay")):
            ozel = son_def[son_def.find("SPECIALNETS"):son_def.find("END SPECIALNETS")]
            yaz(f"DEF: {kat} {yon} strap parçası", len(re.findall(rf"{kat} \d+ \+ SHAPE STRIPE", ozel)))

    yaz("yerleştirme sonrası doluluk (%)", bul(r"utilization\s+([\d.]+)", oku(k, "logs/placement/*detailed.log")))
    cts = oku(k, "logs/cts/*-cts.log")
    yaz("CTS: yaprak / eklenen tampon", bul(r'has (\d+) sinks', cts), "/", bul(r"Created (\d+) clock buffers", cts))
    yaz("CTS: dal başına yaprak dağılımı", bul(r"Fanout distribution.*?= (.*?)\.\.", cts))
    if son_def:
        for b in ("clkbuf_16", "clkbuf_8", "clkbuf_4", "clkbuf_2"):
            yaz(f"saat ağacında {b}", len(re.findall(rf"- clkbuf_\S+ sky130_fd_sc_hd__{b} ", son_def)) or None)

    drt = oku(k, "logs/routing/*-detailed.log")
    tur = re.findall(r"Number of violations = (\d+)", drt)
    yaz("detaylı yönlendirme ihlal dizisi", " → ".join(tur))
    yaz("toplam kablo (µm) / via", bul(r"Total wire length = (\d+) um", drt, sira=-1), "/", bul(r"Total number of vias = (\d+)", drt, sira=-1))

    asama = (("sentez", "synthesis/*syn_sta"), ("yerleştirme", "placement/*dpl_sta"),
             ("CTS", "cts/*cts_sta"), ("global yönlendirme", "routing/*grt_sta"))
    for ad, y in asama:
        o = oku(k, f"reports/{y}.summary.rpt")
        sl = re.findall(r"worst slack ([-\d.]+)", o)
        sk = re.findall(r"CLK \^\n\s+[\d.]+\n.*\n\s+[\d.]+\s+[\d.]+\s+([-\d.]+)", oku(k, f"reports/{y}.skew.rpt"))
        if sl:
            yaz(f"STA {ad}", f"setup payı {sl[0]} ns, hold payı {sl[1]} ns" + (f", skew {sk[0]} ns" if sk else ""))
    for ko in ("min", "nom", "max"):
        for y in k.glob(f"reports/signoff/*rcx_{ko}"):
            m = {}
            for r, ad in (("max", "setup"), ("min", "hold")):
                p = (y / f"multi_corner_sta.{r}.rpt").read_text()
                for par in re.split(r"=+ (\w+) Corner =+", p)[1:]:
                    if par in ("Fastest", "Slowest", "Typical"):
                        kose = par
                    else:
                        v = re.findall(r"([-\d.]+)\s+slack", par)
                        if v:
                            m.setdefault(kose, []).append(f"{ad} {min(map(float, v)):.2f}")
            yaz(f"STA sign-off ({ko})", "; ".join(f"{a}: {', '.join(b)}" for a, b in m.items()))

    yaz("Magic DRC", bul(r"Total Magic DRC violations is (\d+)", oku(k, "reports/manufacturability.rpt")))
    xor = oku(k, "reports/signoff/*xor.rpt")
    yaz("XOR farkı", bul(r"Total XOR differences\s*[:=]\s*(\d+)", xor) or bul(r"(\d+)", xor))
    lvs = oku(k, "reports/manufacturability.rpt")
    yaz("LVS", bul(r"(Design is LVS clean|.*LVS.*errors.*)", lvs))
    yaz("anten: pin / net ihlali", bul(r"Pin violations: (\d+)", lvs), "/", bul(r"Net violations: (\d+)", lvs))
    ir = oku(k, "logs/signoff/*irdrop.log")
    yaz("IR düşümü (en kötü)", bul(r"Worstcase IR drop\s*[:=]\s*(\S+ \S+)", ir))
    kd = oku(k, "reports/signoff/violations.json")
    yaz("KLayout DRC", bul(r'"total"\s*:\s*(\d+)', kd))
    z = oku(k, "runtime.yaml")
    sure = re.findall(r"- status: \d+ - (.*)\n\s+runtime_s: ([\d.]+)", z)
    if sure:
        uzun = sorted(sure, key=lambda x: -float(x[1]))[:3]
        yaz("en uzun süren adımlar (s)", "; ".join(f"{a} {float(b):.0f}" for a, b in uzun))
    m = oku(k, "reports/metrics.csv").splitlines()
    if len(m) > 1:
        d = dict(zip(m[0].split(","), m[1].split(",")))
        yaz("akış durumu / süre", d.get("flow_status"), "/", d.get("total_runtime"))
