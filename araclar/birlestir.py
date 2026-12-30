#!/usr/bin/env python3
"""Kapıdan Silikona: manuscript/Book.txt sırasıyla bölümleri tek dosyada birleştirir.

Kullanım (depo kökünden):
    python3 araclar/birlestir.py         cikti/KAPIDAN_SILIKONA.md
    python3 araclar/birlestir.py --pdf   ayrıca cikti/KAPIDAN_SILIKONA.pdf (pandoc + xelatex)
"""
import argparse
import datetime
import re
import shutil
import subprocess
import sys
from pathlib import Path

KOK = Path(__file__).resolve().parent.parent
MANUSCRIPT = KOK / "manuscript"
CIKTI = KOK / "cikti"
BASLIK_TEX = KOK / "araclar" / "pdf" / "baslik.tex"
DUZEN_LUA = KOK / "araclar" / "pdf" / "duzen.lua"

# PDF'in kapak sayfası
SURUM = "1.2"
KUNYE = {
    "title": "Kapıdan Silikona",
    "subtitle": "Mantıksal devre tasarımından çip üretimine, beş derslik bir yol",
    "author": "Mehmet Burak Aykenar’ın ders serilerinden, kendisinin izniyle derlenmiştir",
}
AYLAR = ("Ocak Şubat Mart Nisan Mayıs Haziran Temmuz Ağustos Eylül Ekim Kasım Aralık").split()

# Leanpub düzeninde kısım "-# ", bölüm "# ", alt bölüm "## " ile yazılır. Tek dosyada
# kısım en üst düzeydir; bu yüzden kısım "# " olur, öteki başlıklar bir düzey aşağı iner.
KISIM = re.compile(r"^-# ")
BASLIK = re.compile(r"^#{1,5} ")
KOD_CITI = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")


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


def basliklari_kaydir(metin):
    """Başlıkları tek dosya düzenine çevirir; kod bloklarındaki "# " satırlarına dokunmaz."""
    satirlar = []
    cit = None
    for satir in metin.split("\n"):
        m = KOD_CITI.match(satir)
        if cit is None and m:
            cit = m.group(1)
        elif cit is not None:
            if m and m.group(1).startswith(cit) and not m.group(2).strip():
                cit = None
        elif KISIM.match(satir):
            satir = satir[1:]
        elif BASLIK.match(satir):
            satir = "#" + satir
        satirlar.append(satir)
    return "\n".join(satirlar)


def birlestir(adlar):
    parcalar = []
    for a in adlar:
        metin = (MANUSCRIPT / a).read_text(encoding="utf-8")
        parcalar.append(basliklari_kaydir(metin).rstrip() + "\n")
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
        "--from", "markdown-yaml_metadata_block+autolink_bare_uris",
        "--pdf-engine=xelatex",
        "--resource-path", str(MANUSCRIPT),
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
        "--lua-filter", str(DUZEN_LUA),
    ]
    bugun = datetime.date.today()
    for alan, deger in {**KUNYE, "date": f"Sürüm {SURUM}, {AYLAR[bugun.month - 1]} {bugun.year}"}.items():
        komut += ["-M", f"{alan}={deger}"]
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
