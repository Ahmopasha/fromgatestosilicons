#!/usr/bin/env python3
"""Kısım IV'ün Vivado betiklerine (Tcl) ve .xsa dosyasına dayanan sayılarını yeniden çıkarır (Bölüm 76, 78, 85, 87–90).

Kullanım: betikler.py <zynq-soc-hw-sw-design klonu>
"""
import json
import re
import sys
import zipfile
from pathlib import Path

DEPO = Path(sys.argv[1])
AYARLAR = """CRYSTAL_PERIPHERAL_FREQMHZ IO_IO_PLL_FREQMHZ FCLK0_PERIPHERAL_DIVISOR0 FCLK0_PERIPHERAL_DIVISOR1
FPGA0_PERIPHERAL_FREQMHZ UART_PERIPHERAL_FREQMHZ UART1_UART1_IO APU_PERIPHERAL_FREQMHZ ACT_APU_PERIPHERAL_FREQMHZ
UIPARAM_DDR_FREQ_MHZ UIPARAM_DDR_PARTNO USE_S_AXI_HP0 S_AXI_HP0_DATA_WIDTH USE_FABRIC_INTERRUPT IRQ_F2P_INTR""".split()


def tcl(yol):
    metin = yol.read_text(errors="replace")
    print(f"\n=== {yol.relative_to(DEPO)}: {len(metin.splitlines())} satır")
    for kalip in (r"create_project project_1 .*-part \S+", r"set_property BOARD_PART .*"):
        print("  " + re.search(kalip, metin).group(0))
    print(f"  CONFIG.PCW_* satırı: {metin.count('CONFIG.PCW_')}, bunların PCW_MIO_* olanı: {metin.count('CONFIG.PCW_MIO_')}")
    pcw = dict(re.findall(r"CONFIG\.PCW_(\S+) \{([^}]*)\}", metin))
    print("  açık çevre birimleri: " + ", ".join(sorted(k.split("_")[0] for k, v in pcw.items() if re.fullmatch(r"[A-Z0-9]+_PERIPHERAL_ENABLE", k) and v == "1")))
    print("  " + "; ".join(f"{a}={pcw[a]}" for a in AYARLAR if a in pcw))
    grup, once = [], None
    for i in range(54):
        t = pcw.get(f"MIO_{i}_IOTYPE")
        if t != once:
            grup.append([i, i, t])
        grup[-1][1], once = i, t
    print("  MIO gerilim grupları: " + ", ".join(f"{a}-{b} {t}" for a, b, t in grup))
    hucre = re.findall(r"set (\S+) \[ create_bd_cell -type ip -vlnv xilinx.com:ip:(\S+)", metin)
    print("  IP'ler: " + ", ".join(f"{ad} ({ip})" for ad, ip in hucre))
    for blok in re.findall(r"set_property -dict \[ list \\\n(.*?)\] \$(\S+)", metin, re.S):
        if blok[1] != "processing_system7_0":
            print(f"  {blok[1]}: " + ", ".join(f"{a}={b}" for a, b in re.findall(r"CONFIG\.(\S+) \{([^}]*)\}", blok[0])))
    for ofs, uz, uzay, hedef in re.findall(r"assign_bd_address -offset (\S+) -range (\S+) .*?get_bd_addr_spaces (\S+)\] \[get_bd_addr_segs (\S+)\]", metin):
        print(f"  adres: {uzay:28} {ofs} + {uz}  {hedef}")
    for tur, a, b in re.findall(r"connect_bd_(intf_net|net) -(?:intf_)?net \S+ \[get_bd_(?:intf_)?pins (\S+)\] \[get_bd_(?:intf_)?pins ([^\]]*irq[^\]]*|[^\]]*IRQ[^\]]*|\S+/S\S*)\]", metin):
        print(f"  bağlantı: {a} -> {b}")


def xsa(yol):
    z = zipfile.ZipFile(yol)
    print(f"\n=== {yol.relative_to(DEPO)}: {yol.stat().st_size} bayt, {len(z.infolist())} dosya")
    for i in sorted(z.infolist(), key=lambda i: -i.file_size):
        print(f"  {i.file_size:>9}  {i.filename}")
    bit = z.read("system_wrapper.bit")[:120]
    print("  bitstream başlığı: " + " | ".join(re.findall(rb"[\x20-\x7e]{6,}", bit)[k].decode() for k in range(4)))
    print("  xsa.json: " + json.dumps({k: v for k, v in duz(json.loads(z.read("xsa.json"))) if k in ("boardId", "fpgaDevice", "description", "lut", "reg", "bram", "dsp")}))
    c = z.read("ps7_init.c").decode(errors="replace")
    print(f"  ps7_init.c: {len(c.splitlines())} satır")
    genel = 0
    for sur in ("3_0", "2_0", "1_0"):
        say = {}
        for ad, govde in re.findall(rf"unsigned long (ps7_\w+?)_{sur}\[\] = \{{(.*?)\n\}};", c, re.S):
            say[ad] = len(re.findall(r"^\s*EMIT_(?:MASK)?WRITE\(", govde, re.M))
        ana = sum(v for k, v in say.items() if not re.search("post|debug", k))
        genel += sum(say.values())
        print(f"  silikon {sur}: " + ", ".join(f"{k[4:]} {v}" for k, v in say.items()) + f"; beş ana dizi {ana}")
        if sur == "3_0":
            mio = re.search(r"ps7_mio_init_data_3_0\[\] = \{(.*?)\n\};", c, re.S).group(1)
            print("  MIO_PIN yazmaçlarına yazma: " + str(len(re.findall(r"EMIT_MASKWRITE\(0XF80007[0-9A-F]{2}", mio))))
    print(f"  üç silikon sürümünün bütün dizileri: {genel}")
    print("  ps7_init içindeki sıra: " + ", ".join(re.findall(r"ret = ps7_config \((ps7_\w+)\)", c[c.rindex("ps7_init()"):])))


def duz(d):
    for k, v in d.items() if isinstance(d, dict) else ((None, x) for x in d) if isinstance(d, list) else ():
        if isinstance(v, (dict, list)):
            yield from duz(v)
        else:
            yield k, v


for d in ("ders14", "ders15", "ders16"):
    tcl(DEPO / d / "system.tcl")
xsa(DEPO / "ders14" / "system_wrapper.xsa")
