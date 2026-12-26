#!/usr/bin/env python3
"""Kısım V'teki kod bloklarını kaynak depolarda satır satır arar.

Kullanım: alinti_tara.py <manuscript klasörü> <kaynak klasörü> [<kaynak klasörü> …]

Her kod bloğunun her satırı (Türkçe yorumlar ve "..." ile kısaltılan yerler
çıkarıldıktan sonra) kaynak dosyaların içinde boşluklar yok sayılarak aranır.
Bulunamayan satırlar listelenir; bunlar elle incelenir: komut satırı, şema
ya da çıktı örneği olabilirler.
"""
import pathlib, re, sys

metin, kaynaklar = pathlib.Path(sys.argv[1]), [pathlib.Path(k) for k in sys.argv[2:]]
sade = lambda s: re.sub(r"\s+", "", s)
yigin = []
for k in kaynaklar:
    for f in sorted(k.rglob("*")):
        if f.is_file() and not f.is_symlink() and f.stat().st_size < 3_000_000 and ".git" not in f.parts:
            yigin.append(sade(f.read_text("utf-8", "replace")).replace("\\", ""))
yigin = "\0".join(yigin)

toplam = yok = 0
for md in sorted(metin.glob("*.md")):
    n = int(md.name[:3])
    if not 102 <= n <= 121:
        continue
    blok, eksik, sayi = None, [], 0
    for no, s in enumerate(md.read_text("utf-8").splitlines(), 1):
        if re.match(r"^\s*(> *)?```", s):
            blok = None if blok is not None else s.strip("> `")
            continue
        if blok is None:
            continue
        s = re.sub(r"^> ?", "", s)
        s = re.split(r"\s;?#\s|\s//\s|^#\s|^//\s|←|\s/\*", s)[0]
        for p in re.split(r"\.\.\.|…", s):
            p2 = sade(p).replace("\\", "").strip(";")
            if len(p2) < 6 or not re.search(r"[A-Za-z]{3}", p2):
                continue
            sayi += 1
            if p2 not in yigin:
                eksik.append((no, blok, p.strip()))
    toplam += sayi
    yok += len(eksik)
    print(f"== {md.name}: {sayi} parça, {len(eksik)} bulunamadı")
    for e in eksik:
        print(f"   {e[0]:4} [{e[1]}] {e[2][:140]}")
print(f"TOPLAM {toplam} parça, {yok} bulunamadı")
