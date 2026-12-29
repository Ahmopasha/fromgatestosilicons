#!/usr/bin/env python3
"""Kısım III'teki elle yapılmış hesapların yeniden hesabı. Her satır: ne, kitaptaki değer, bulunan değer."""
import cmath
import math
import re
import struct
import sys

KOTU = 0


def bak(ad, kitap, bulunan, tol=0):
    global KOTU
    esit = abs(kitap - bulunan) <= tol if isinstance(kitap, (int, float)) and not isinstance(kitap, bool) else kitap == bulunan
    KOTU += not esit
    print(f"{'  ' if esit else '!!'} {ad}: kitap {kitap}, hesap {bulunan if not isinstance(bulunan, float) else round(bulunan, 6)}")


def tum(x, n):
    return (-x) & ((1 << n) - 1)


def kesir(x, n):
    b = ""
    for _ in range(n):
        x *= 2
        b += str(int(x))
        x -= int(x)
    return b


def isaretli(x, n):
    return x - (1 << n) if x >> (n - 1) & 1 else x


def f32(x):
    return struct.unpack(">I", struct.pack(">f", x))[0]


# Bölüm 43
bak("43 (25) ikilik", "11001", f"{25:b}")
bak("43 (0,6875) ikilik", "1011", kesir(0.6875, 4))
bak("43 (0,513) 8 bit", "10000011", kesir(0.513, 8))
bak("43 0,10000011", 0.51171875, 0b10000011 / 256)
bak("43 fark", 0.00128125, 0.513 - 0.51171875, 1e-12)
bak("43 326,513", "0101000110", f"{326:010b}")
bak("43 0111'in 2'ye tümleyeni", 0b1001, tum(7, 4))
bak("43 1001'in 2'ye tümleyeni", 0b0111, tum(9, 4))
# Kural 1 ve 2: bütün 4 bitlik çiftler, çıkarılan sıfırdan farklı
bak("43 Kural 1-2, 4 bit, hatalı çift", 0, sum(
    ((a + tum(b, 4)) & 15 if a + tum(b, 4) > 15 else -tum((a + tum(b, 4)) & 15, 4)) != a - b
    for a in range(16) for b in range(1, 16)))
# Bölüm 44
bak("44 11001 işaretli büyüklük / 1'e / 2'ye", (-9, -6, -7), (-(0b11001 & 15), -(~0b11001 & 31), isaretli(0b11001, 5)))
t = {(e, v): 0 for e in (0, 1) for v in (0, 1)}
for a in range(16):
    for b in range(16):
        s = isaretli(a, 4) + isaretli(b, 4)
        t[(a + b) >> 4, int(not -8 <= s <= 7)] += 1
bak("44 elde/taşma sayımı", (108, 28, 84, 36), (t[0, 0], t[0, 1], t[1, 0], t[1, 1]))
for a, b, r in ((6, 13, 0b00010011), (-6, 13, 0b00000111), (6, -13, 0b11111001), (-6, -13, 0b11101101)):
    bak(f"44 {a}+({b}) 8 bit", r, (a + b) & 255)
# Bölüm 45-46
bak("45 saat 1982-2004 (kat)", 288, 3600 / 12.5)
bak("45 güç 1982-2004 (kat)", 31, 103 / 3.3, 0.5)
bak("45.3 gerilim terimi 5 V -> 1,7 V (kat)", 8.7, round((5 / 1.7) ** 2, 1))
for r, y in ((25, 3.1), (52, 1.7), (23, 3.3), (12, 6.1), (3.5, 20.1)):
    bak(f"46 %{r} ikiye katlanma", y, math.log(2) / math.log(1 + r / 100), 0.06)
bak("46 49870->49935 (binde)", 1.3, (49935 / 49870 - 1) * 1000, 0.05)
# Bölüm 47
bak("47.3 frekans(B) GHz", 4.0, 1.2 * 20 / 6, 1e-9)
bak("47.6 oran", 1.2, 600 / 500)
for ad, f, c, bsn, cy in (("P1", 3.0, 1.5, 20.0, 30), ("P2", 2.5, 1.0, 25.0, 25), ("P3", 4.0, 2.2, 18.18, 40)):
    bak(f"47.8 {ad} buyruk/çevrim (milyar)", (bsn, cy), (round(10 * f / c, 2), round(10 * f)))
bak("47.8 P3 aynı iş (s)", 13.75, 25 * 2.2 / 4, 1e-9)
bak("47.8c frekans oranı", 1.714, 10 / 7 * 1.2, 5e-4)
bak("47.10 Amdahl", (95.0, 1.111), (10 / 2 + 90, round(100 / 90, 3)))
# Bölüm 49 ve 52
bak("49.6 yollar", (1.3, 0.7, 1.5, 0.9), tuple(round(x, 1) for x in (.1+.5+.1+.5+.1, .1+.5+.1, .1+.5+.1+.3+.1+.3+.1, .1+.3+.1+.3+.1)))
bak("49.6 32 bit RCA (ns, MHz)", (26.3, 38), (round(1.5 + 31 * .8, 1), round(1000 / 26.3)))
bak("52.3 f_max (MHz)", (500.0, 37.3, 2000.0), tuple(round(1000 / (c + .5), 1) for c in (1.5, 26.3, 0)))
# Bölüm 53-54: rapor değerlerinden türetilenler
bak("53.3 oranlar", (1.88, 1.91, 35.7, 67.1), (round(28.045 / 14.894, 2), round(61 / 32, 2), round(1000 / 28.045, 1), round(1000 / 14.894, 1)))
bak("53.3 toplamlar", (28.045, 14.894), (round(8.998 + 19.047, 3), round(4.662 + 10.232, 3)))
bak("54.3 oranlar", (22.7, 39.7, 47.3), (round(1069 / 47, 1), round(1000 / 25.161, 1), round(1000 / 21.154, 1)))
bak("54.3 toplamlar", (25.161, 21.154), (round(8.266 + 16.895, 3), round(11.341 + 9.813, 3)))
# Bölüm 55
bak("55 -2,375 Q4.4", 0b11011010, int(-2.375 * 16) & 255)
bak("55 0,75-0,625 Q4.4", 2, (int(.75 * 16) + (int(-.625 * 16) & 255)) & 255)
bak("55 Q1.15 en büyük", 0.999969482421875, 1 - 2 ** -15)
bak("55 0,75+0,75 Q1.15", -0.5, isaretli(2 * int(.75 * 32768) & 0xFFFF, 16) / 32768)
# Bölüm 56
for x, h in ((85.125, 0x42AA4000), (-.75, 0xBF400000), (8.0625, 0x41010000), (-.21875, 0xBE600000), (7.875, 0x40FC0000), (.1875, 0x3E400000), (7.6875, 0x40F60000)):
    bak(f"56 {x}", f"{h:08x}", f"{f32(x):08x}")
bak("56 en büyük float", "3.40282346639e+38", f"{struct.unpack('>f', bytes.fromhex('7f7fffff'))[0]:.11e}")
g = struct.unpack(">f", struct.pack(">f", 1.434213423))[0]
bak("56 1,434213423 saklanan", 1.4342133998870849609375, g)
bak("56 hata", -2.31e-8, g - 1.434213423, 1e-10)
g = struct.unpack(">f", struct.pack(">f", 3123712467129421.123412412412))[0]
bak("56 büyük sayı", 3123712534511616, int(g))
bak("56 büyük sayı hatası", 67382194.88, 3123712534511616 - 3123712467129421.123412412412, 0.2)
bak("56 bias", (127, 1023, 16383), tuple(2 ** (e - 1) - 1 for e in (8, 11, 15)))

# Bölüm 64.5: tek çevrimli yol gecikmeleri (ps)
tcq, mem, rf, alu, mux, rfs, imm, add, pcs, kapi = 40, 200, 100, 120, 30, 60, 35, 90, 50, 20
R = tcq + mem + rf + mux + alu + mux + rfs
BEQ = tcq + mem + max(rf + mux + alu + kapi, imm + add) + mux + pcs
SW = tcq + mem + rf + alu + mem
LW = tcq + mem + max(rf, imm + mux) + alu + mem + mux + rfs
bak("64 R, beq, sw, lw ps", (580, 590, 660, 750), (R, BEQ, SW, LW))
bak("64 slaytın R ve beq toplamı", (550, 645), (R - mux, tcq + mem + rf + mux + alu + imm + add + mux))
bak("64 hedef ve Zero hazır", (365, 490), (tcq + mem + imm + add, tcq + mem + rf + mux + alu))
bak("64 f_max GHz", 1.33, 1000 / LW, 0.005)
bak("64 lw bellek payı %", 53, 100 * 2 * mem / LW, 0.5)
bak("64 israf % sw, beq, R", (12, 21, 23), tuple(round(100 * (LW - t) / LW) for t in (SW, BEQ, R)))
ort = [(28 * R + 34 * BEQ + 35 * t) / 97 for t in (SW, LW)]
bak("64 ortalama ps", (612, 645), tuple(round(t) for t in ort))
bak("64 ortalama israf %", (18, 14), tuple(round(100 * (1 - t / LW)) for t in ort))
bak("64 ideal hızlanma", (1.22, 1.16), tuple(round(LW / t, 2) for t in ort))
# Bölüm 65
bak("65 CPI", 4.10, 0.20 * 5 + 0.08 * 4 + 0.10 * 3 + 0.62 * 4, 1e-9)
bak("65 CPI, 61.6 dağılımı", (3.65, 4.01), tuple(round((28 * 4 + 34 * 3 + 35 * k) / 97, 2) for k in (4, 5)))
T5 = tcq + mux + mem + pcs
bak("65 periyot, PC+4 yolu", (320, 270), (T5, tcq + mux + alu + mux + pcs))
bak("65 f_max GHz", 3.13, 1000 / T5, 0.006)
bak("65 buyruk süresi ps", 1312, T5 * 4.10, 1e-6)
bak("65 frekans oranı, süre artışı %", (2.34, 75), (round(LW / T5, 2), round(100 * (T5 * 4.1 / LW - 1))))
bak("65 lw: süre, fark, yazmaç yükü, kalan", (1600, 850, 350, 500), (5 * T5, 5 * T5 - LW, 5 * 90 - 100, 5 * (mux + mem) - (LW - tcq - rfs)))
bak("65 iyimser sınır", 3.75, LW / mem)
# Bölüm 66
A = {"lw": (200, 100, 200, 200, 100), "sw": (200, 100, 200, 200, 0), "R": (200, 100, 200, 0, 100), "beq": (200, 100, 200, 0, 0)}
bak("66 toplamlar", (800, 700, 600, 500), tuple(sum(v) for v in A.values()))
for n, k in ((1, 0.80), (3, 1.71), (10, 2.86), (100, 3.85), (1000, 3.98)):
    bak(f"66 hızlanma n={n}", k, 800 * n / ((5 + n - 1) * 200), 0.005)
bak("66 eşit bölünme, boş süre", (160, 200), (800 // 5, 5 * 200 - 800))
# Bölüm 67
bak("67 iki bubble, CPI ve tavan", (1.2, 1.4, 1.6, 2.86), tuple(round(v, 2) for v in (1 + .1 * 2, 1 + .2 * 2, 1 + .3 * 2, 4 / 1.4)))
bak("67 dallanma CPI, tavan", (1.68, 2.38), (round(1 + .34 * 2, 2), round(4 / 1.68, 2)))
bak("67 isabete göre CPI", (1.68, 1.34, 1.07, 1.03), tuple(round(1 + .34 * (1 - i) * 2, 2) for i in (0, .5, .9, .95)))
c = [1 + .34 * (1 - i) * 2 + .21 * .5 for i in (.5, .9, .95)]
bak("67.6 CPI (1,445 yukarı)", (1.45, 1.17, 1.14), tuple(math.floor(v * 100 + .5 + 1e-9) / 100 for v in c))
bak("67.6 hızlanma", (2.77, 3.41, 3.51), tuple(round(4 / v, 2) for v in c))
bak("67.4 dallanma CPI, tavan (%17)", (1.34, 2.99), (round(1 + .17 * 2, 2), round(4 / 1.34, 2)))
bak("67.4 isabete göre CPI (%17)", (1.34, 1.17, 1.03, 1.02), tuple(round(1 + .17 * (1 - i) * 2, 2) for i in (0, .5, .9, .95)))
c = [1 + .17 * (1 - i) * 2 + .21 * .5 for i in (.5, .9, .95)]
bak("67.6 CPI (%17; 1,275 yukarı)", (1.28, 1.14, 1.12), tuple(math.floor(v * 100 + .5 + 1e-9) / 100 for v in c))
bak("67.6 hızlanma (%17)", (3.14, 3.51, 3.57), tuple(round(4 / v, 2) for v in c))
x86 = (20.96, 15.97, 21.96, 21.17, 19.51, 7.08, 21.38, 14.80, 7.24, 20.33, 15.57, 25.84)   # Phansalkar ve ark., ISCA 2007, Tablo 1
bak("61.6 x86 dallanma ortalaması %", 18, sum(x86) / 12, 0.5)


def donguler(ilk, gecis, alinan, sonuclar):
    """Tahminci benzetimi: hata sayısını döndürür."""
    d, hata = ilk, 0
    for t in sonuclar:
        hata += (d >= alinan) != t
        d = gecis(d, t)
    return hata


iz = ([True] * 9 + [False]) * 20                  # 10 turluk döngü, 20 kez çalıştırılıyor; dallanma döngü sonunda
bir = donguler(1, lambda d, t: int(t), 1, iz)
iki = donguler(3, lambda d, t: min(d + 1, 3) if t else max(d - 1, 0), 2, iz)
bak("67.4 döngü başına yanılma: 1 bit, 2 bit", (2, 1), (round(bir / 20), iki // 20))
print(f"   67.4 20 çalıştırmada toplam yanılma: 1 bit {bir}, 2 bit {iki}")
# Bölüm 68
bak("68 DRAM çevrim", 100, 50 / 0.5)
bak("68 CPI", (36, 136), (round(1 + .35 * 100), round(1 + 100 + .35 * 100)))
bak("68 fiyat oranları", (33, 30, 3.3, 3333), (round(100 / 3), round(3 / .1), round(.1 / .03, 1), round(100 / .03)))
bak("68 gecikme oranları (yaklaşık)", (19, 670, 250, 3e6), (round(30 / 1.6), round(20000 / 30, -1), 5e6 / 2e4, round(5e6 / 1.6, -6)))
bak("68 çevrim karşılıkları", (3, 60, 40000, 10000000), tuple(round(v / .5) for v in (1.6, 30, 20000, 5e6)))
# Bölüm 70.3: erişim izi
satir, izs, sonuc = {}, "10110 11010 10110 11010 10000 00011 10000 10010 10000".split(), []
for a in izs:
    sonuc.append("hit" if satir.get(a[2:]) == a[:2] else "miss")
    satir[a[2:]] = a[:2]
bak("70.3 iz", "miss miss hit hit miss miss hit miss hit", " ".join(sonuc))
bak("70.3 hit oranı %", 44, 100 * sonuc.count("hit") / 9, 0.5)
bak("70.3 zorunlu ıskalama", 5, len(set(izs)))
bak("71.1 ortalama erişim: tek seviye, L1 cezası, iki seviye", (6, 30, 2.5), tuple(round(v, 6) for v in (1 + .05 * 100, 10 + .2 * 100, 1 + .05 * (10 + .2 * 100))))


def boyut(veri_bayt, blok_bayt, yol, adres):
    """(set, index, tag, toplam bit): veri + tag + valid"""
    n = veri_bayt // blok_bayt
    ix = int(math.log2(n // yol))
    tag = adres - ix - int(math.log2(blok_bayt))
    return n // yol, ix, tag, n * (8 * blok_bayt + tag + 1)


bak("70.4 örnek 1", (1024, 10, 20, 54272), boyut(4096, 4, 1, 32))
bak("70.4 örnek 1 kB, pay %, ek yük %", (6.625, 39.6, 65.6), (54272 / 8192, round(100 * (1 - 32768 / 54272), 1), round(100 * (54272 / 32768 - 1), 1)))
bak("70.4 örnek 2", (1024, 10, 50, 183296), boyut(16384, 16, 1, 64))
bak("70.4 örnek 2 kB, pay %, ek yük %", (22.375, 28.5, 39.8), (183296 / 8192, round(100 * (1 - 131072 / 183296), 1), round(100 * (183296 / 131072 - 1), 1)))
bak("71.3 8-way", (128, 7, 53, 186368), boyut(16384, 16, 8, 64))
bak("71.3 fully", (1, 0, 60, 193536), boyut(16384, 16, 1024, 64))
bak("71.3 ek maliyet %", (1.68, 5.59), (round(100 * (186368 / 183296 - 1), 2), round(100 * (193536 / 183296 - 1), 2)))
bak("71.4 adres 1200", (75, 11, "010010110000"), (1200 // 16, 1200 // 16 % 64, format(1200, "012b")))
# Bölüm 55.4: kuantalanmış filtrenin tasarım hedefleri (1 dB, 60 dB) - katsayılar depodaki Verilog'dan
if len(sys.argv) > 1:
    v = open(sys.argv[1], encoding="utf-8", errors="replace").read()
    c = [isaretli(int(b, 2), 16) for b in re.findall(r"parameter signed \[15:0\] coeff\d+ = 16'b([01]+)", v)]
    bak("55 katsayı sayısı", 17, len(c))
    bak("55 simetrik", True, c == c[::-1])
    bak("55 katsayı 1, 2, 9", (72, -81, 10537), (c[0], c[1], c[8]))
    bak("55 katsayı toplamı", 0.9007, sum(c) / 32768, 5e-5)
    bak("55 DC kazancı dB", -0.91, 20 * math.log10(sum(c) / 32768), 0.005)
    H = lambda f: abs(sum(k / 32768 * cmath.exp(-2j * math.pi * f / 20000 * n) for n, k in enumerate(c)))
    gec = [H(f) for f in range(0, 2401, 2)]
    dur = [H(f) for f in range(4800, 10001, 2)]
    print(f"   55 geçirme bandı: en az {20*math.log10(min(gec)):.3f} dB, en çok {20*math.log10(max(gec)):.3f} dB, dalgalanma {20*math.log10(max(gec)/min(gec)):.3f} dB (hedef 1 dB)")
    print(f"   55 durdurma bandı: en çok {20*math.log10(max(dur)):.2f} dB; geçirme bandı tepesine göre {20*math.log10(max(dur)/max(gec)):.2f} dB (hedef -60 dB)")
print("UYUŞMAYAN:", KOTU)
