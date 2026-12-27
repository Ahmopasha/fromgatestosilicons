"""Vivado şablonundan gelen AXI4-Lite dosyasındaki okuma kanalını düzeltir (Bölüm 82.8): lite_okuma.py <giriş> <çıkış>

Değişen tek satır, axi_arready'yi 1 yapan koşuldur: bekleyen bir okuma yanıtı varken yeni adres kabul edilmez.
"""
import pathlib, sys

ESKI = "if (axi_arready = '0' and S_AXI_ARVALID = '1') then"
YENI = "if (axi_arready = '0' and S_AXI_ARVALID = '1' and (axi_rvalid = '0' or S_AXI_RREADY = '1')) then"

m = pathlib.Path(sys.argv[1]).read_bytes().decode("latin-1")
if m.count(ESKI) != 1:
    sys.exit(f"koşul {m.count(ESKI)} kez bulundu, 1 kez bekleniyordu")
pathlib.Path(sys.argv[2]).write_bytes(m.replace(ESKI, YENI).encode("latin-1"))
