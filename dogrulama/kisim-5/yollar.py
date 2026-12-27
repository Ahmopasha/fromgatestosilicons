#!/usr/bin/env python3
"""Kısım V'te (Bölüm 93-112 ve Ek J-K) adı geçen çalışma dizini yollarını gerçek çalışmalarda arar.

Kullanım: yollar.py <çalışma dizini…>   (ör. r22 spm, r23 hoca, r24 hoca)
"""
import glob, os, re, sys

kok = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "manuscript")
bul = {}
for no in [*range(102, 122), 138, 139]:
    for f in glob.glob(os.path.join(kok, f"{no}-*.md")):
        for y in re.findall(r"`(?:runs/<[^>]+>/|\$::env\(RUN_DIR\)/)?((?:logs|reports|results|tmp)/[^`\s]+)`", open(f, encoding="utf-8").read()):
            bul.setdefault(y, set()).add(no)
eksik = 0
for y in sorted(bul):
    d = re.sub(r"<[^>]+>|N(?=-)|…|\.\.\.", "*", y)
    d = re.sub(r"\{[^}]*\}", "*", d).rstrip("/")
    var = [os.path.basename(k.rstrip("/")) + "@" + k.rstrip("/").split("/")[-3] for k in sys.argv[1:] if glob.glob(os.path.join(k, d))]
    eksik += not var
    print(f"{'✔' if var else '✘'} {y}  (dosya {', '.join(map(str, sorted(bul[y])))}): {', '.join(var) or 'hiçbirinde yok'}")
print(f"{len(bul)} yol, {eksik} tanesi hiçbir çalışmada yok")
