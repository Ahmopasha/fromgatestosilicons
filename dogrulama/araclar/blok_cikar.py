#!/usr/bin/env python3
"""Kitaptaki bir kod bloğunu dosyaya çıkarır; böylece sınanan kod, basılan kodun kendisidir.

Kullanım: blok_cikar.py <bölüm dosyası öneki> <blokta geçen metin> [kaçıncı eşleşme, 1'den]
Blok standart çıktıya yazılır. Eşleşme yoksa hata verir (kitap değişmişse sınama sessizce geçmesin).
"""
import glob
import os
import re
import sys

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "manuscript")


def bloklar(metin):
    satirlar = metin.split("\n")
    i = 0
    while i < len(satirlar):
        m = re.match(r"^(\s*)```", satirlar[i])
        if m:
            girinti = len(m.group(1))
            j = i + 1
            while not re.match(r"^\s*```\s*$", satirlar[j]):
                j += 1
            yield "\n".join(s[girinti:] if s[:girinti].strip() == "" else s for s in satirlar[i + 1:j]) + "\n"
            i = j
        i += 1


def main():
    onek, aranan = sys.argv[1], sys.argv[2]
    sira = int(sys.argv[3]) if len(sys.argv) > 3 else 1
    dosyalar = glob.glob(os.path.join(KOK, onek + "*.md"))
    if len(dosyalar) != 1:
        sys.exit(f"'{onek}' ile başlayan {len(dosyalar)} dosya var, 1 olmalı")
    with open(dosyalar[0], encoding="utf-8") as f:
        uyan = [b for b in bloklar(f.read()) if aranan in b]
    if len(uyan) < sira:
        sys.exit(f"{os.path.basename(dosyalar[0])}: '{aranan}' geçen {sira}. blok yok")
    sys.stdout.write(uyan[sira - 1])


if __name__ == "__main__":
    main()
