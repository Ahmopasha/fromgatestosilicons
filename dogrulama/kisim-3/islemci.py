#!/usr/bin/env python3
"""islemci.v'deki üç işlemciyi (tek çevrimli, çok çevrimli, boru hatlı) sınar.

Her program Ek G.2'deki yorumlayıcıyla da yürütülür; yazmaçlar ve bellek karşılaştırılır. Çevrim sayısı,
kitabın kurallarıyla (Bölüm 65.3, 67.2–67.4) elle hesaplanan sayıyla karşılaştırılır. Dosyalar çalışılan klasöre yazılır.
"""
import importlib.util
import os
import random
import subprocess
import sys

K = os.path.dirname(os.path.abspath(__file__))
T = "riscv64-unknown-elf-"
KOD, BOY = 1024, 4096
SON = 0x00000063

open("rv32i.py", "w").write(subprocess.run(
    [sys.executable, f"{K}/../araclar/blok_cikar.py", "135", "Minimal RV32I interpreter"], capture_output=True, text=True, check=True).stdout)
_s = importlib.util.spec_from_file_location("rv32i", "rv32i.py")
rv = importlib.util.module_from_spec(_s)
_s.loader.exec_module(rv)


def cevir(programlar):
    """Programları tek seferde GNU as ile çevirir; her biri 1024 baytlık kendi bölümünde durur."""
    with open("p.s", "w") as f:
        for i, p in enumerate(programlar):
            f.write(f".org {i * KOD}\n{p.replace('SON', f'son{i}: beq x0, x0, son{i}').replace('@', f'p{i}_')}\n")
        f.write(f".org {len(programlar) * KOD}\n")
    subprocess.run([T + "as", "-march=rv32i", "-mabi=ilp32", "-o", "p.o", "p.s"], check=True)
    subprocess.run([T + "objcopy", "-O", "binary", "--only-section=.text", "p.o", "p.bin"], check=True)
    b = open("p.bin", "rb").read()
    return [b[i * KOD:(i + 1) * KOD] for i in range(len(programlar))]


def yorumla(kod, veri):
    """(yürütülen buyruklar, yazmaçlar, veri) — buyruk: (sözcük, dallandı mı)."""
    c = rv.CPU(kod, BOY)
    c.mem[KOD:BOY] = b"".join(v.to_bytes(4, "little") for v in veri)
    iz = []
    while True:
        pc, b = c.pc, c.ld(c.pc, 4)
        dal = b & 127 == 0x63 and c.x[b >> 15 & 31] == c.x[b >> 20 & 31]     # yalnızca beq var
        c.step()
        iz.append((b, dal))
        if b == SON:
            return iz, c.x[:], [c.ld(a, 4) for a in range(KOD, BOY, 4)]


def cevrim(iz, iletim, tahmin):
    """Boru hattında beklenen toplam çevrim: e = buyruğun EXE çevrimi; ilk buyruk 3. çevrimde EXE'de."""
    son, e, onceki = {}, 2, None
    for b, dal in iz:
        op, rs1, rs2, rd = b & 127, b >> 15 & 31, b >> 20 & 31, b >> 7 & 31
        e += 1
        if onceki and onceki[0] & 127 == 0x63 and (onceki[1] or not tahmin):
            e += 2
        for r in {rs1} | ({rs2} if op != 3 else set()):
            if r and r in son:
                j, yukleme = son[r]
                e = max(e, j + (3 if not iletim else 2 if yukleme else 1))
        if op in (0x33, 3) and rd:
            son[rd] = (e, op == 3)
        onceki = (b, dal)
    return e + 2


COK = {3: 5, 0x23: 4, 0x33: 4, 0x63: 3}
TURLER = {
    "tek çevrimli": (["-DISLEMCI=tek_cevrim"], lambda iz: len(iz)),
    "çok çevrimli": (["-DISLEMCI=cok_cevrim", "-DTEK_BELLEK"], lambda iz: sum(COK[b & 127] for b, _ in iz)),
    "boru hattı, iletim ve not-taken tahmini": (["-DISLEMCI=boru_hatti"], lambda iz: cevrim(iz, 1, 1)),
    "boru hattı, iletim var, tahmin yok": (["-DISLEMCI=boru_hatti #(1024,1,0)"], lambda iz: cevrim(iz, 1, 0)),
    "boru hattı, iletim yok, tahmin yok": (["-DISLEMCI=boru_hatti #(1024,0,0)"], lambda iz: cevrim(iz, 0, 0)),
}


def benzet(tanim, kodlar, veriler):
    for i, (k, v) in enumerate(zip(kodlar, veriler)):
        with open(f"p{i}.hex", "w") as f:
            f.write("\n".join("%08x" % int.from_bytes(k[a:a + 4], "little") for a in range(0, KOD, 4)) + "\n")
            f.write("\n".join("%08x" % x for x in v) + "\n")
    subprocess.run(["iverilog", "-g2005", *tanim, f"-Ptb_islemci.ADET={len(kodlar)}", "-s", "tb_islemci", "-o", "x.vvp",
                    f"{K}/islemci.v", f"{K}/tb_islemci.v"], check=True)
    subprocess.run(["vvp", "-n", "x.vvp"], check=True, stdout=subprocess.DEVNULL)
    for s in open("sonuc.txt"):
        a = s.split()
        yield int(a[0]), a[1:33], a[33:]


def dene(programlar, veriler, turler=TURLER):
    """Bütün programları bütün işlemcilerde yürütür; {tür: çevrim listesi} döndürür, uyuşmazlıkları yazar."""
    kodlar = cevir(programlar)
    bek = [yorumla(k, v) for k, v in zip(kodlar, veriler)]
    sonuc, hata = {}, 0
    for ad in turler:
        tanim, kural = TURLER[ad]
        sonuc[ad] = []
        for (c, x, m), (iz, bx, bm) in zip(benzet(tanim, kodlar, veriler), bek):
            if x != ["%08x" % v for v in bx] or m != ["%08x" % v for v in bm] or c != kural(iz):
                hata += 1
                print(f"  UYUŞMUYOR: {ad}, program {len(sonuc[ad])}: çevrim {c}, beklenen {kural(iz)}")
            sonuc[ad].append(c)
    return sonuc, [len(iz) for iz, _, _ in bek], hata


def rastgele(r):
    s = ["lw x30, 1024(x0)", "lw x31, 1028(x0)"]
    n = 60
    for i in range(n):
        s.append(f"@{i}:")
        y = lambda: f"x{r.randrange(8)}"
        adr = lambda: f"{4 * r.randrange(256, 512)}(x0)" if r.random() < .3 else f"{4 * r.randrange(-256, 256)}(x{r.choice((30, 31))})"
        t = r.random()
        if t < .25:
            s.append(f"lw {y()}, {adr()}")
        elif t < .4:
            s.append(f"sw {y()}, {adr()}")
        elif t < .85:
            s.append(f"{r.choice(('add', 'sub', 'and', 'or'))} {y()}, {y()}, {y()}")
        else:
            s.append(f"beq {y()}, {y()}, @{min(n, i + r.randrange(1, 7))}")
    return "\n".join(s) + f"\n@{n}: SON"


r = random.Random(1)
VERI = lambda: [2048, 3072] + [r.randrange(4) if r.random() < .6 else r.getrandbits(32) for _ in range(766)]
TUR = 300
s, n, h = dene([rastgele(r) for _ in range(TUR)], [VERI() for _ in range(TUR)])
print(f"{TUR} rastgele program, {sum(n)} yürütülen buyruk, {len(TURLER)} işlemci düzeni; yazmaç, bellek ve çevrim sayısı uyuşmazlığı: {h}")
for ad, c in s.items():
    print(f"  {ad:42s} CPI = {sum(c) / sum(n):.3f}")

ORNEK = {
    "67.3 veri tehlikesi": "add x19, x0, x1\nsub x2, x19, x3\nand x4, x19, x3\nor x5, x19, x3",
    "67.3 load-use": "lw x19, 1024(x1)\nsub x2, x19, x3",
    "67.3 derleyici, özgün sıra": "lw x1, 1024(x31)\nlw x2, 1028(x31)\nadd x3, x1, x2\nsw x3, 1036(x31)\nlw x4, 1032(x31)\nadd x5, x1, x4\nsw x5, 1040(x31)",
    "67.3 derleyici, yeniden sıralı": "lw x1, 1024(x31)\nlw x2, 1028(x31)\nlw x4, 1032(x31)\nadd x3, x1, x2\nsw x3, 1036(x31)\nadd x5, x1, x4\nsw x5, 1040(x31)",
    "67.4 alınmayan beq": "lw x1, 1028(x0)\nadd x9, x0, x0\nadd x9, x0, x0\nadd x4, x5, x6\nbeq x1, x0, @d\nor x7, x8, x9\n@d: add x9, x0, x0",
    "67.4 alınan beq": "add x9, x0, x0\nadd x9, x0, x0\nadd x9, x0, x0\nadd x4, x5, x6\nbeq x1, x0, @d\nor x7, x8, x9\n@d: add x9, x0, x0",
    "66.1 bağımsız 5 buyruk": "\n".join(f"add x{i}, x0, x0" for i in range(1, 6)),
}
# Aşağıdaki karışımlarda buyruklar arasında veri bağımlılığı yoktur.
ORNEK["67.4 100 buyrukta 34 alınan beq"] = "\n".join(
    [f"beq x0, x0, @k{i}\n@k{i}: add x2, x0, x0" if i < 34 else "add x2, x0, x0" for i in range(66)])
ORNEK["65.4 karışımı (20 lw, 8 sw, 10 beq, 62 R)"] = "\n".join(
    ["add x2, x0, x0"] * 62 + [f"beq x0, x0, @b{i}\n@b{i}:" for i in range(10)] + ["lw x1, 1024(x0)"] * 20 + ["sw x0, 1100(x0)"] * 8)
v = VERI()
s, n, h = dene([p + "\nSON" for p in ORNEK.values()], [v] * len(ORNEK))
print(f"\nKitaptaki örnekler (uyuşmazlık: {h}); çevrim sayıları sondaki durma buyruğu çıkarılarak verilmiştir")
for i, ad in enumerate(ORNEK):
    b = n[i] - 1
    c = {k: s[k][i] - (3 if k.startswith("çok") else 1) for k in s}
    print(f"  {ad}: {b} buyruk")
    print("    " + ", ".join(f"{k}: {x}" for k, x in c.items()))
    if i >= len(ORNEK) - 2 or "karışımı" in ad:
        print(f"    çok çevrimli CPI = {c['çok çevrimli'] / b:.2f}; boru hattı (tahmin yok) CPI, dolma süresi hariç = {(c['boru hattı, iletim var, tahmin yok'] - 4) / b:.2f}")

print("\n65.3 notu: slayttaki 'ALUOut <= PC + immediate' yazıldığı gibi uygulanırsa")
TURLER["slayt"] = (["-DISLEMCI=cok_cevrim #(1024,1)", "-DTEK_BELLEK"], TURLER["çok çevrimli"][1])
kod = cevir(["beq x0, x0, @h\nlw x1, 1024(x0)\n@h: lw x2, 1024(x0)\nlw x3, 1024(x0)\nSON"])
for ad in ("çok çevrimli", "slayt"):
    c, x, _ = next(iter(benzet(TURLER[ad][0], kod, [v])))
    print(f"  {'OldPC ile' if ad != 'slayt' else 'slayttaki gibi'}: x1={int(x[1], 16)} x2={int(x[2], 16)} x3={int(x[3], 16)} (doğrusu x1=0, x2=x3=2048), {c} çevrim")
