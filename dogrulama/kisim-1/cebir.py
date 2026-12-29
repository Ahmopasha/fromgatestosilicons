#!/usr/bin/env python3
"""Bölüm 1-5'teki dönüşüm, tümleyen, Bool özdeşliği ve K-Map örneklerini hesapla doğrular. Bu kitap için yazıldı."""
from fractions import Fraction as F
from itertools import product

n = 0


def bak(ad, kosul):
    global n
    n += 1
    print(("tamam " if kosul else "HATA  ") + ad)


def acilim(x, taban, basamak):
    r = []
    for _ in range(basamak):
        x *= taban
        r.append(int(x))
        x -= int(x)
    return r, x


def tum(f, g, k):
    return all(bool(f(*v)) == bool(g(*v)) for v in product((0, 1), repeat=k))


# Bölüm 1
bak("1.1 11001 (2) = 25", int("11001", 2) == 25)
bak("1.3 0,6875 = 0,1011 (2), tam", acilim(F("0.6875"), 2, 4) == ([1, 0, 1, 1], 0))
b, k = acilim(F("0.513"), 8, 6)
bak("1.3 0,513 = 0,406517... (8), sonlanmaz", b == [4, 0, 6, 5, 1, 7] and all(acilim(F("0.513"), 8, i)[1] != 0 for i in range(1, 400)))
bak("1.4 0,1011 (2) x 16 = 11", F("0.6875") * 16 == 11)
bak("1.4 -3 >>> 1 = -2", -3 >> 1 == -2)
# Bölüm 2
bak("2.1 1101'in 1'e/2'ye tümleyeni 0010/0011", (~13 & 15, -13 & 15) == (2, 3))
bak("2.1 M + ~N + 1 kuralı, 4 bitte 256 çift",
    all(((m + (~x & 15) + 1) >> 4 == (m >= x)) and (((m + (~x & 15) + 1) & 15) == (m - x) % 16) for m in range(16) for x in range(16)))
v = 0b11001
bak("2.2 11001: 25, -9, -6, -7", (v, -(v & 15), -(~v & 15), v - 32) == (25, -9, -6, -7))
bak("2.4 0111 + 0101 = 1100 (-4); işaret kuralı 256 çiftte taşmayı bulur",
    (7 + 5) & 15 == 12 and all(((a + c) not in range(-8, 8)) == ((a < 0) == (c < 0) and (((a + c) & 8) != 0) != (a < 0)) for a in range(-8, 8) for c in range(-8, 8)))
bak("2.4 n+1 bitin üst iki biti farklıysa taşma", all(((a + c) not in range(-8, 8)) == ((((a + c) & 31) >> 4) != (((a + c) & 31) >> 3 & 1)) for a in range(-8, 8) for c in range(-8, 8)))
# Bölüm 3
bak("3.1 F1, F2 tabloları", [x | (~y & z & 1) for x, y, z in product((0, 1), repeat=3)] == [0, 1, 0, 0, 1, 1, 1, 1]
    and [int((not x and not y and z) or (not x and y and z) or (x and not y)) for x, y, z in product((0, 1), repeat=3)] == [0, 1, 0, 1, 1, 1, 0, 0])
bak("3.3 G' = (x+y'+z)(x+y+z')", tum(lambda x, y, z: not ((not x and y and not z) or (not x and not y and z)), lambda x, y, z: (x or not y or z) and (x or y or not z), 3))
bak("3.4 F2 sade hâli x'z+xy'", tum(lambda x, y, z: (not x and not y and z) or (not x and y and z) or (x and not y), lambda x, y, z: (not x and z) or (x and not y), 3))
bak("3.4 konsensüs ve ikilisi", tum(lambda x, y, z: x and y or (not x and z) or (y and z), lambda x, y, z: x and y or (not x and z), 3)
    and tum(lambda x, y, z: (x or y) and (not x or z) and (y or z), lambda x, y, z: (x or y) and (not x or z), 3))
bak("3.3 x+x'y = x+y ve ikilisi", tum(lambda x, y: x or (not x and y), lambda x, y: x or y, 2) and tum(lambda x, y: x and (not x or y), lambda x, y: x and y, 2))
nand = lambda p, q: not (p and q)
bak("3.6 NOT, AND, OR ve ab+cd yalnız NAND ile", tum(lambda x, y: nand(x, x), lambda x, y: not x, 2)
    and tum(lambda x, y: nand(nand(x, y), nand(x, y)), lambda x, y: x and y, 2) and tum(lambda x, y: nand(nand(x, x), nand(y, y)), lambda x, y: x or y, 2)
    and tum(lambda p, q, r, s: nand(nand(p, q), nand(r, s)), lambda p, q, r, s: (p and q) or (r and s), 4))
bak("3.5 H = A+BC+AC = m3..m7", [i for i, (a, b_, c) in enumerate(product((0, 1), repeat=3)) if a or (b_ and c) or (a and c)] == [3, 4, 5, 6, 7])
# Bölüm 4
bak("4.2 F4 = y'z'+yz' = z'", tum(lambda x, y, z: (not y and not z) or (y and not z), lambda x, y, z: not z, 3))
bak("4.3 xy'+yz+yz' = x+y", tum(lambda x, y, z: (x and not y) or (y and z) or (y and not z), lambda x, y, z: x or y, 3))
once = lambda w, x, y, z: (not w and not x) or (x and y and not z) or (w and not y and not z)
sonra = lambda w, x, y, z: (not w and not x) or (x and not z) or (not y and not z)
fark = [v for v in product((0, 1), repeat=4) if bool(once(*v)) != bool(sonra(*v))]
bak("4.4 iki yazım yalnızca (0,1,0,0) girişinde ayrılır", fark == [(0, 1, 0, 0)])
harita = {(0, 0): "1111", (0, 1): "X001", (1, 1): "1001", (1, 0): "1000"}
bak("4.4 basılan harita ifadeyle aynı", all(h == "X" or int(h) == bool(once(*wx, *yz)) for wx, s in harita.items() for yz, h in zip([(0, 0), (0, 1), (1, 1), (1, 0)], s)))
# Bölüm 5
bak("5.1 m0+m1+m6 = a'b'+abc', m3+m7 = bc", tum(lambda a, b_, c: 4 * a + 2 * b_ + c in (0, 1, 6), lambda a, b_, c: (not a and not b_) or (a and b_ and not c), 3)
    and tum(lambda a, b_, c: 4 * a + 2 * b_ + c in (3, 7), lambda a, b_, c: b_ and c, 3))
# Bölüm 18.2: depodaki ara sınav (15 Kasım 2022), 1., 2. ve 6. sorular
bak("18.2 soru 1", (int("10011", 3), bin(0xA38D)[2:], bin(203)[2:], hex(0b1010010011000111)) == (85, "1010001110001101", "11001011", "0xa4c7"))
b, k = acilim(F("0.623"), 2, 8)
d = sum(F(x, 2 ** (i + 1)) for i, x in enumerate(b))
bak(f"18.2 soru 2: 0,{''.join(map(str, b))} (2) = {float(d)}, kayıp {float(F('0.623') - d)}", d == F("0.62109375") and F("0.623") - d == F("0.00190625"))
p = 5 * F(1, 2) + 4 * 1 + F(3, 10) + F(2, 10)
bak(f"18.2 soru 6: en küçük periyot {float(p)} ns, en yüksek frekans {float(1000 / p):.3f} MHz", p == 7)
# Bölüm 16.4 (gecikmeler 0,01 ns biriminde) ve 27.2
kmin, kmax, cmin, cmax, su, ho = 10, 20, 20, 30, 20, 35
bak("16.4 1,30 ns 769 MHz; hold -0,05 -> +0,05; kısa yol 0,90; ortak tamponla 1,50 ns 667 MHz",
    (cmax + 4 * kmax + su, round(1e5 / 130), cmin + kmin - ho, cmin + 2 * kmin - ho, cmax + 2 * kmax + su, cmax + 5 * kmax + su, round(1e5 / 150)) == (130, 769, -5, 5, 90, 150, 667))
bak(f"27.2 2^65 birleşim, saniyede 10^9: {2 ** 65 / 1e9 / 86400 / 365.25:.0f} yıl", round(2 ** 65 / 1e9 / 86400 / 365.25, -1) == 1170)
print(n, "denetim")
