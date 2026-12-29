#!/usr/bin/env python3
"""Kısım III'teki assembly örnekleri: GNU araç zinciriyle çevrilir, Ek G.2'deki yorumlayıcıyla yürütülür.

Kullanım: assembly.py <computer-architecture/assembly klasörü> <bölüm...>   (bölümler: 58 59 60 61 62 fark)
Kod blokları kitaptan (blok_cikar.py) ya da ders deposundan okunur; geçici dosyalar çalışılan klasöre yazılır.
"""
import glob
import importlib.util
import itertools
import os
import random
import re
import subprocess
import sys

BURASI = os.path.dirname(os.path.abspath(__file__))
KITAP = os.path.join(BURASI, "..", "..", "manuscript")
DEPO = sys.argv[1]
T = "riscv64-unknown-elf-"


def blok(onek, metin):
    return subprocess.run([sys.executable, os.path.join(BURASI, "..", "araclar", "blok_cikar.py"), onek, metin],
                          capture_output=True, text=True, check=True).stdout


def bolum(onek):
    return open(glob.glob(os.path.join(KITAP, onek + "*.md"))[0], encoding="utf-8").read()


open("rv32i.py", "w").write(blok("135", "Minimal RV32I interpreter"))
_s = importlib.util.spec_from_file_location("rv32i", "rv32i.py")
rv = importlib.util.module_from_spec(_s)
_s.loader.exec_module(rv)


def cevir(kaynak):
    """Assembly metnini .text baytlarına çevirir; hata varsa iletiyi döndürür."""
    open("p.s", "w").write(kaynak.replace("\r", "") + "\n")
    r = subprocess.run([T + "as", "-march=rv32i", "-mabi=ilp32", "-o", "p.o", "p.s"], capture_output=True, text=True)
    if r.returncode:
        return r.stderr.strip()
    subprocess.run([T + "objcopy", "-O", "binary", "--only-section=.text", "p.o", "p.bin"], check=True)
    return open("p.bin", "rb").read()


def kos(kod, x=None, bellek=None, sinir=10000):
    c = rv.CPU(kod, 1 << 22)
    for k, v in (x or {}).items():
        c.x[k] = v & rv.M32
    for a, v in (bellek or {}).items():
        c.st(a, 4, v)
    n = 0
    while not c.halted and n < sinir:
        c.step()
        n += 1
    return c, n


def soz(c, a):
    return rv.sx(c.ld(a, 4), 32)


def depo(ad):
    return open(os.path.join(DEPO, ad), encoding="utf-8").read()


def b58():
    print("Bölüm 58 kodlamaları: kitaptaki kod = assembler'ın ürettiği")
    m = bolum("065")
    ciftler = [(f"{a} x9, x20, x21", h) for a, h in re.findall(r"^\| `(\w+)` \|.*`0x([0-9A-F]{8})` \|$", m, re.M)]
    ciftler += re.findall(r"^((?:add|lw|sw)i? x9, [^→\n]*?)\s+→\s+0x([0-9A-F]{8})", m, re.M)
    for kaynak, h in ciftler:
        kod = f"{int.from_bytes(cevir(kaynak), 'little'):08X}"
        print(f"  {'ok' if kod == h else '!!'} {kaynak:20s} {h} {kod}")


def b59():
    print("Bölüm 59: deponun week8 dosyaları")
    for ad in ("add", "lw_sw", "shift", "logical", "branch", "compare", "test1"):
        kaynak = depo(f"week8/{ad}.asm")
        kod = cevir(kaynak)
        if isinstance(kod, str):
            print(f"  {ad}: {kod.splitlines()[-1]}")
            kod = cevir(kaynak.replace("48,(x22)", "48(x22)"))
        if ad == "test1":     # 0x1000000 adresi: 32 MB'lık belleğe sığar
            c = rv.CPU(kod)
            while not c.halted:
                c.step()
        else:
            c, _ = kos(kod)
        print(f"  {ad}: {rv.dump(c)}" + (f"  mem[0x120]={soz(c, 0x120)} mem[0x130]={soz(c, 0x130)}" if ad == "lw_sw" else ""))
    print("  slayttaki slri:", cevir("slri x20,x20,3").splitlines()[-1])
    for ad, metin in (("while", "addi t0, zero, 128"), ("for", "bge  s0, t0, done")):
        c, n = kos(cevir(blok("066", metin) + "\nnop"))
        print(f"  {ad} döngüsü: s0={c.x[8]} s1={c.x[9]} ({n} buyruk)")
    k = blok("066", "lbu  x7, 0(x22)")
    c, _ = kos(cevir("li x22, 0x100\n" + k + "\necall"))
    beklenen = [(int(r), int(h, 16), int(v)) for r, h, v in re.findall(r"# x(\d+)\s*= 0x([0-9A-F]{8}) = (-?\d+)", k)]
    print("  bayt sırası: 0x100-0x103 =", " ".join(f"{b:02X}" for b in c.mem[0x100:0x104]),
          "|", "  ".join(f"x{r}={c.x[r]:#010x} ({rv.sx(c.x[r], 32)})" for r, _, _ in beklenen),
          "| kitaptaki yorumlarla aynı:", len(beklenen) == 5 and all(c.x[r] == h and rv.sx(h, 32) == v for r, h, v in beklenen))
    m = bolum("066")
    s = re.findall(r"^\| ([A-Z]) — [^|]*\| (\d+) \| (.*) \|$", m, re.M)
    print("  buyruk sayımı:", {t: sum(int(n) for h, n, _ in s if h == t) for t in "IRBSUJ"}, "toplam", sum(int(n) for _, n, _ in s),
          "| listedeki ad sayısı tutuyor:", all(int(n) == len(re.findall(r"`[\w.]+`", b)) for _, n, b in s))


def b60():
    print("Bölüm 60: sözde-buyruk ile kitaptaki karşılığı aynı makine kodunu veriyor mu?")
    m = bolum("067")
    say = kotu = 0
    for sozde, gercek in re.findall(r"^\| `([^`]+)` \| (`[^|]+) \|", m, re.M):
        if "…" in gercek or sozde.startswith("objdump") or " + " in sozde or sozde in ("ret", "j 60", "not s0, t0", "li t0, 42") and "`jalr zero" in gercek + "`jalr zero" * (sozde != "ret"):
            continue
        def yaz(s):
            s = s.replace("`", "").replace(" + ", "\n")
            s = re.sub(r"\brd\b", "x5", s); s = re.sub(r"\brs\b", "x6", s); s = re.sub(r"\brt\b", "x7", s)
            return "nop\nL:\n" + s.replace("offset", "L")
        a, b = cevir(yaz(sozde)), cevir(yaz(gercek))
        say += 1
        kotu += a != b or isinstance(a, str)
        if a != b or isinstance(a, str):
            print("  !!", sozde, "|", gercek, a, b)
    print(f"  {say} satır karşılaştırıldı, farklı: {kotu}")
    cevir("li t0, 42\nli t1, 100000\nli t2, 4096\nli t3, 4095\nnot s0, t0\nj L\nbgt x5, x6, L\nnop\nL: ret\ncall uzak\ntail uzak")
    for b in ([], ["-M", "no-aliases"]):
        print("$ objdump -d", *b)
        print(re.sub(r"(?s).*<.text>:\n", "", subprocess.run([T + "objdump", "-d", *b, "p.o"], capture_output=True, text=True).stdout).rstrip())


def b61():
    print("Bölüm 61: procedure.asm ve leaf_example")
    k = depo("week8/procedure.asm")
    c, n = kos(cevir(k))
    print(f"  olduğu gibi: {n} buyruk, {rv.dump(c)}")
    c, _ = kos(cevir(k), {8: 1000})
    print(f"  s0 = 1000 ile başlarsa: a0={c.x[10]}")
    d = k.replace("addi s1, s0, 0", "addi s1, x0, 0").replace("addi s2, s0, 0", "addi s2, x0, 0")
    print(f"  s0 yerine x0: a0={kos(cevir(d), {8: 1000})[0].x[10]}")
    e = d.replace("addi s1, x0, 0", "addi s1, a0, 0").replace("add s2, s2, a0", "add s2, s2, s1")
    print(f"  üç değişiklikle: a0={kos(cevir(e.replace('blt s1, a1, loop', 'bge a1, s1, loop')))[0].x[10]}; blt kalırsa: {kos(cevir(e))[0].x[10]}")
    c, n = kos(cevir("li sp, 0x10000\nli x5, 111\nli x6, 222\nli x20, 333\nli a0, 36\nli a1, 64\nli a2, -23\nli a3, 24\njal ra, leaf_example\necall\n"
                     + blok("068", "addi sp, sp, -12")))
    print(f"  leaf_example(36, 64, -23, 24): a0={c.x[10]} sp={c.x[2]:#x} x5={c.x[5]} x6={c.x[6]} x20={c.x[20]}")


def b62():
    print("Bölüm 62: vize")
    print("  1:", format(0b101000111010101011110001, "o"), format(0b101000111010101011110001, "X"),
          1 * 36 + 3 * 6 + 5 + 1 / 6 + 3 / 36, 0b1100101011 - 1024)
    k = depo("midterm/midterm_q_2.asm")
    print("  2:", rv.dump(kos(cevir(k))[0]))
    kotu = 0
    for a, b, c_, d in itertools.product(range(-6, 7, 3), repeat=4):
        kod = k
        for y, v in zip(("a0, x0, 7", "a1, x0, 4", "a2, x0, 6", "a3, x0, 3"), (a, b, c_, d)):
            kod = kod.replace("addi " + y, "addi " + y.rsplit(" ", 1)[0] + f" {v}")
        e = (a - b) + (c_ - d) if a - b == c_ - d else (a + b) - (c_ + d)
        kotu += rv.sx(kos(cevir(kod))[0].x[14], 32) != e if (a + b + c_ + d) % 2 == 0 else 0
    print("     başka girişlerle hata:", kotu)
    cpi = [sum(w * c for w, c in zip((.1, .2, .5, .2), s)) for s in ((1, 2, 3, 3), (2, 2, 2, 2))]
    print(f"  4: CPI {cpi[0]:.2f} {cpi[1]:.2f}; süre {cpi[0] / 2.5:.3f} ms {cpi[1] / 3:.3f} ms; oran {cpi[0] / 2.5 / (cpi[1] / 3):.3f}; 1.04/0.66 = {1.04 / .66:.4f}")
    g = {"a": 1, "b": 1, "c": 1}                          # 3c: varış süreleri (giriş kablosu 1 ns)
    na, nb, nc = g["a"] + 1 + 1, g["b"] + 1 + 1, g["c"] + 1 + 1
    o = max(na, nc) + 2 + 1
    print(f"  3c: d = {max(o, g['c']) + 4 + 1} ns, c-XOR-d = {1 + 4 + 1} ns, e = {max(nb, nc) + 2 + 1 + 1 + 1} ns")
    k = depo("midterm/midterm_q_5.asm")
    c, _ = kos(cevir(k))
    print(f"  5: {rv.dump(c)} mem[0x110]={soz(c, 0x110)}")
    ana = cevir("li x10, 0x1000\nli x11, 0x1010\n" + k[k.index("main:"):])
    duz = cevir("li x10, 0x1000\nli x11, 0x1010\n" + blok("069", "bge  t0, t1, L1"))
    say = [0, 0, 0]
    for u in itertools.product((-9, -5, -1, 0, 1, 4, 7, 10), repeat=3):
        b = {0x1000 + 4 * i: v & rv.M32 for i, v in enumerate(u)}
        r, s = soz(kos(ana, bellek=b)[0], 0x1010), soz(kos(duz, bellek=b)[0], 0x1010)
        if r != max(u):
            say[0 if max(u) > 0 else 1] += 1
            if max(u) <= 0 and u[2] == max(u):
                say[0] += 1
        say[2] += s != max(u)
        if u == (-1, -5, -9):
            print("     {-1,-5,-9} için anahtar", r, ", önerilen düzeltme", s)
    print(f"     512 üçlü: anahtar, en az biri pozitifken ya da t3 en büyükken hata {say[0]}, öteki hatalar {say[1]}; önerilen düzeltme hata {say[2]}")


def fark():
    """Yorumlayıcının kendisi: rastgele programlarda qemu-riscv32 ile aynı yazmaçları vermeli."""
    rnd = random.Random(1)
    r3 = "add sub sll slt sltu xor srl sra or and".split()
    i3 = "addi slti sltiu xori ori andi".split()
    s = ["li x31, 0x200000"] + [f"li x{i}, {rnd.randrange(-2**31, 2**31)}" for i in range(1, 31)]
    for k in range(4000):
        d, a, b = (rnd.randrange(1, 31) for _ in range(3))
        t = rnd.randrange(6)
        if t < 2:
            s.append(f"{rnd.choice(r3)} x{d}, x{a}, x{b}")
        elif t == 2:
            s.append(f"{rnd.choice(i3)} x{d}, x{a}, {rnd.randrange(-2048, 2048)}")
        elif t == 3:
            s.append(f"{rnd.choice(('slli', 'srli', 'srai'))} x{d}, x{a}, {rnd.randrange(32)}")
        elif t == 4:
            g = rnd.choice(("sb x{0}, {1}(x31)", "sh x{0}, {2}(x31)", "sw x{0}, {3}(x31)", "lb x{0}, {1}(x31)", "lbu x{0}, {1}(x31)", "lh x{0}, {2}(x31)", "lhu x{0}, {2}(x31)", "lw x{0}, {3}(x31)"))
            o = rnd.randrange(1024)
            s.append(g.format(d, o, o & ~1, o & ~3))
        else:
            s += [f"{rnd.choice(('beq', 'bne', 'blt', 'bge', 'bltu', 'bgeu'))} x{a}, x{b}, L{k}", f"addi x{d}, x{d}, 1", f"lui x{b}, {rnd.randrange(1 << 20)}", f"L{k}:"]
    kod = "\n".join(s)
    c, n = kos(cevir(kod + "\nebreak"), sinir=10**6)
    open("q.s", "w").write(".globl _start\n_start:\n" + kod + "\nSON: li a7, 93\necall\n.bss\n.space 4096\n")
    subprocess.run([T + "gcc", "-march=rv32i", "-mabi=ilp32", "-nostdlib", "-Wl,-Tbss=0x200000", "-o", "q", "q.s"], check=True)
    son = subprocess.run([T + "nm", "q"], capture_output=True, text=True).stdout
    son = int(re.search(r"([0-9a-f]+) t SON", son).group(1), 16)
    g = subprocess.run(["qemu-riscv32", "-singlestep", "-d", "cpu", "-dfilter", f"{son:#x}+4", "-D", "q.log", "./q"], capture_output=True, text=True)
    log = open("q.log").read()
    i = log.index(f"pc       {son:08x}")
    q = [int(v, 16) for v in re.findall(r"x\d+/\S+\s+([0-9a-f]{8})", log[i:])[:32]]
    print(f"Ek G.2 yorumlayıcısı ile qemu-riscv32: {n} buyruk, farklı yazmaç: {sum(a != b for a, b in zip(q, c.x))} / {len(q)}")


for ad in sys.argv[2:]:
    {"58": b58, "59": b59, "60": b60, "61": b61, "62": b62, "fark": fark}[ad]()
