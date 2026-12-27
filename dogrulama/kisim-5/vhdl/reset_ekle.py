"""Hocanın uart_tx.vhd ve uart_rx.vhd dosyalarına senkron reset ekler: reset_ekle.py <giriş> <çıkış>

FPGA'da yazmaçların açılış değeri bitstream ile verilir (":= S_IDLE"); çipte böyle bir değer yoktur. Reset geldiğinde
yazmaçlar, hocanın bildirimlerde yazdığı açılış değerlerini alır.
"""
import pathlib, re, sys

m = pathlib.Path(sys.argv[1]).read_bytes().decode("latin-1").replace("\r\n", "\n")


def bir_kez(eski, yeni):
    global m
    if m.count(eski) != 1:
        sys.exit(f"{eski!r} {m.count(eski)} kez bulundu")
    m = m.replace(eski, yeni)


acilis = re.findall(r"^signal\s+(\w+)\s*:.*:=\s*(.+?);", m, re.M)
if "tx_o" in m:
    acilis += [("tx_o", "'1'"), ("tx_done_tick_o", "'0'")]
else:
    acilis += [("rx_done_tick_o", "'0'")]
bir_kez("in std_logic;\n" + re.search(r"clk\s*:\s*in std_logic;\n(.*)\n", m)[1], "in std_logic;\nrst_i\t\t\t: in std_logic;\n" + re.search(r"clk\s*:\s*in std_logic;\n(.*)\n", m)[1])
bir_kez("if (rising_edge(clk)) then\n", "if (rising_edge(clk)) then\n if (rst_i = '1') then\n" + "".join(f"\t{a} <= {d};\n" for a, d in acilis) + " else\n")
bir_kez("\tend case;\n", "\tend case;\n end if;\n")
pathlib.Path(sys.argv[2]).write_bytes(m.encode("latin-1"))
