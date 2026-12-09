#!/usr/bin/env python3
"""Kapıdan Silikona: manuscript/Book.txt sırasıyla bölümleri tek dosyada birleştirir.

Kullanım (depo kökünden):
    python3 araclar/birlestir.py         cikti/KAPIDAN_SILIKONA.md
    python3 araclar/birlestir.py --pdf   ayrıca cikti/KAPIDAN_SILIKONA.pdf (pandoc + xelatex)
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

KOK = Path(__file__).resolve().parent.parent
MANUSCRIPT = KOK / "manuscript"
CIKTI = KOK / "cikti"
BASLIK_TEX = KOK / "araclar" / "pdf" / "baslik.tex"

# Leanpub'ın kısım sözdizimi "-# BAŞLIK"; tek dosyada düz "# " başlığa çevrilir.
KISIM = re.compile(r"^-# ", re.MULTILINE)


def bolum_listesi():
    book = MANUSCRIPT / "Book.txt"
    adlar = [s.strip() for s in book.read_text(encoding="utf-8").splitlines() if s.strip()]
    eksik = [a for a in adlar if not (MANUSCRIPT / a).is_file()]
    if eksik:
        for a in eksik:
            print(f"HATA: Book.txt'te geçen dosya yok: {a}", file=sys.stderr)
        sys.exit(1)
    disarida = sorted(p.name for p in MANUSCRIPT.glob("*.md") if p.name not in adlar)
    for a in disarida:
        print(f"UYARI: Book.txt'te geçmeyen dosya kitaba girmedi: {a}")
    return adlar


def birlestir(adlar):
    parcalar = []
    for a in adlar:
        metin = (MANUSCRIPT / a).read_text(encoding="utf-8")
        parcalar.append(KISIM.sub("# ", metin).rstrip() + "\n")
    CIKTI.mkdir(exist_ok=True)
    hedef = CIKTI / "KAPIDAN_SILIKONA.md"
    hedef.write_text("\n\n".join(parcalar), encoding="utf-8")
    print(f"{len(adlar)} dosya birleştirildi: {hedef.relative_to(KOK)}")
    return hedef


def pdf(kaynak):
    for arac in ("pandoc", "xelatex"):
        if shutil.which(arac) is None:
            print(f"HATA: PDF için {arac} gerekli, bulunamadı.", file=sys.stderr)
            sys.exit(1)
    hedef = CIKTI / "KAPIDAN_SILIKONA.pdf"
    komut = [
        "pandoc", str(kaynak), "-o", str(hedef),
        "--from", "markdown-yaml_metadata_block",
        "--pdf-engine=xelatex",
        "--top-level-division=part",
        "--toc", "--toc-depth=2",
        "-H", str(BASLIK_TEX),
        "-V", "documentclass=book",
        "-V", "lang=tr",
        "-V", "fontsize=10pt",
        "-V", "geometry:a4paper,margin=2.2cm,bottom=2.5cm",
        "-V", "mainfont=DejaVu Serif",
        "-V", "sansfont=DejaVu Sans",
        "-V", "monofont=DejaVu Sans Mono",
        "-V", "colorlinks=true",
        "-V", "linkcolor=RoyalBlue",
        "-M", "title=Kapıdan Silikona",
    ]
    subprocess.run(komut, check=True)
    print(f"PDF: {hedef.relative_to(KOK)}")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--pdf", action="store_true", help="PDF de üret (pandoc + xelatex)")
    args = ap.parse_args()
    kaynak = birlestir(bolum_listesi())
    if args.pdf:
        pdf(kaynak)


if __name__ == "__main__":
    main()
