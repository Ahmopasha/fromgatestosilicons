"""Ders deposundaki VHDL dosyalarına, kitapta anlatılan düzeltmeleri ya da bir gözlemci süreç ekler.

yamala.py clogb2 <giriş> <çıkış>            Bölüm 33.1: gövdedeki parametreye "in" ekler
yamala.py lfsr <giriş> <çıkış>              Bölüm 34.1: başlangıç değerlerini f_seed ile verir
yamala.py i2c <giriş> <çıkış>               Bölüm 35.3: case yerine if/elsif
yamala.py gozle <giriş> <gözlemci> <çıkış>  son "end" satırından önce gözlemciyi ekler
yamala.py degis <giriş> <çıkış> <eski> <yeni> [<eski> <yeni> ...]
"""
import pathlib, re, subprocess, sys

ARAC = pathlib.Path(__file__).resolve().parent.parent / "araclar" / "blok_cikar.py"


def blok(dosya, metin):
    return subprocess.run([sys.executable, str(ARAC), dosya, metin], check=True, capture_output=True, text=True).stdout


def bir_kez(metin, eski, yeni):
    if metin.count(eski) != 1:
        sys.exit(f"{eski!r} {metin.count(eski)} kez bulundu, 1 kez bekleniyordu")
    return metin.replace(eski, yeni)


is_, giris, *kalan = sys.argv[1:]
m = pathlib.Path(giris).read_bytes().decode("latin-1").replace("\r\n", "\n")

if is_ == "clogb2":
    m = bir_kez(m, "function clogb2( depth : natural)", "function clogb2( depth : in natural)")
elif is_ == "lfsr":
    kalip = "(c_datawidth-1 => '1', others => '0')"
    if "signal datareg" in m:
        m = bir_kez(m, "architecture Behavioral of lfsr is", "architecture Behavioral of lfsr is\n" + blok("040", "function f_seed"))
        m = m.replace(kalip, "f_seed(c_datawidth)")
    else:
        m = bir_kez(m, kalip, "(others => '0')")
elif is_ == "i2c":
    b, s = m.index("      CASE count IS"), m.index("      END CASE;")
    m = m[:b] + blok("041", "IF (count <= divider-1) THEN") + m[s + len("      END CASE;"):]
elif is_ == "gozle":
    ek = pathlib.Path(kalan.pop(0)).read_text()
    yer = [x.start() for x in re.finditer(r"(?im)^end\b[^\n]*;", m)][-1]
    m = m[:yer] + ek + "\n" + m[yer:]
elif is_ == "degis":
    cikis, *ciftler = kalan
    for eski, yeni in zip(ciftler[::2], ciftler[1::2]):
        m = bir_kez(m, eski, yeni)
    kalan = [cikis]
pathlib.Path(kalan[0]).write_bytes(m.encode("latin-1", "replace"))
