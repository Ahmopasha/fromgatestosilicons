#!/usr/bin/env python3
"""Bir HTML dosyasındaki tabloları düz metne çevirir. Kullanım: tablo.py <dosya.html>"""
import re
import sys

metin = open(sys.argv[1], encoding="utf-8").read()
for satir in re.findall(r"<tr.*?</tr>", metin, re.S):
    hucreler = re.findall(r"<t[dh].*?</t[dh]>", satir, re.S)
    print(" | ".join(re.sub(r"<[^>]+>", "", h).strip() for h in hucreler))
