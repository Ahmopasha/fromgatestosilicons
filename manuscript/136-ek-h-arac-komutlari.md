# Ek H — Araç Komutları

Bu kitaptaki VHDL doğrulamaları GHDL 4.1.0 (Ubuntu 24.04) ile yapıldı.

```bash
# Kurulum
sudo apt-get install -y ghdl

# Analiz (derleme)
ghdl -a --std=08 dosya.vhd

# Elaborate (bağlama)
ghdl -e --std=08 tepe_birim_adi

# Koşturma; kendiliğinden bitmeyen testbench'ler için süre sınırı şart
ghdl -r --std=08 tb_adi --stop-time=100ns

# Sentez kipi: RTL'den çıkarsanan donanımı gösterir
ghdl synth --std=08 birim_adi
```

**Notlar.**

- Varlık (entity) adları GHDL'de küçük harfe çevrilir; `ghdl -e tb_Ders3`
  değil `ghdl -e tb_ders3` yazılmalı.
- `--std=08` bu kitapta `to_string` gibi VHDL-2008 işlevleri için gerekli.
- `ghdl synth` gerçek bir FPGA sentezi değildir: LUT/flip-flop eşlemesi
  yapmaz, Vivado'nun utilization raporunun yerini tutmaz. Ama **hangi
  yazmaçların çıkarsandığını** gösterir; bu kitapta o amaçla kullanıldı.
- Xilinx'e özgü ilkelleri (BUFG, MMCM, block RAM) içeren kaynaklar GHDL
  ile sentezlenemez; o dosyalar yalnızca analiz edilebilir.

**UVVM'in GHDL ile derlenmesi.** Bölüm 82.9'daki testbench için gerekli.
Üç tuzağı var, üçü de burada:

```bash
git clone --depth 1 https://github.com/UVVM/UVVM.git
mkdir -p libs/uvvm_util libs/work
OPTS="--std=08 -frelaxed"

# 1) uvvm_util, kendi derleme sirasi dosyasindaki sirayla
grep -oP '(?<=^\.\./src/).*\.vhd' UVVM/uvvm_util/script/compile_order.txt |
while read f; do
  ghdl -a $OPTS --work=uvvm_util --workdir=libs/uvvm_util \
       -Plibs/uvvm_util "UVVM/uvvm_util/src/$f"
done

# 2) BFM paketini de uvvm_util kutuphanesine derle (asagidaki nota bak)
ghdl -a $OPTS --work=uvvm_util --workdir=libs/uvvm_util -Plibs/uvvm_util \
     UVVM/bitvis_vip_axilite/src/axilite_bfm_pkg.vhd

# 3) tasarim ve testbench
ghdl -a $OPTS --workdir=libs/work -Plibs/uvvm_util mba_ledsw_v1_0_S00_AXI.vhd
ghdl -a $OPTS --workdir=libs/work -Plibs/uvvm_util mba_ledsw_v1_0.vhd
ghdl -a $OPTS --workdir=libs/work -Plibs/uvvm_util tb_axilite.vhd
ghdl -r $OPTS --workdir=libs/work -Plibs/uvvm_util tb_axilite --stop-time=10us
```

- **`-frelaxed` zorunlu.** Onsuz `string_methods_pkg.vhd`'de
  "type of a shared variable must be a protected type" hatası alınır.
  GHDL bunu kendi hata mesajında öneriyor ama kolay gözden kaçıyor.
  Bayrak her aşamada (`-a`, `-e`, `-r`) verilmeli.
- **BFM paketi `uvvm_util` kütüphanesine derlenmeli.** UVVM'in kendi
  düzeninde `axilite_bfm_pkg` `bitvis_vip_axilite` kütüphanesine girer,
  ama hocanın testbench'i `use uvvm_util.axilite_bfm_pkg.all;` diyor.
  BFM'i tam VVC çerçevesi olmadan kullanırken yaygın bir kısayol.
- **Tam VVC çerçevesi gerekmiyor.** `axilite_vvc.vhd` ve türevleri
  `uvvm_vvc_framework` ile `bitvis_vip_scoreboard` kütüphanelerini ister
  ve bu testbench için derlenmelerine gerek yok; yalnızca
  `axilite_bfm_pkg` yeterli.
- AXI-Stream için aynı yöntem, `bitvis_vip_axistream/src/axistream_bfm_pkg.vhd`
  ile (Ders 18 testbench'i bunu kullanıyor).

**`.xsa` dosyasının incelenmesi.** Vivado kurulu olmadan da donanım
teslim paketinin içi okunabilir; dosya aslında bir ZIP arşividir:

```bash
unzip -l system_wrapper.xsa          # icerik listesi
unzip system_wrapper.xsa

python3 -c "import json;print(json.load(open('xsa.json')))"   # ustveri
od -c system_wrapper.bit | head -6                            # bitstream basligi
grep -c EMIT_MASKWRITE ps7_init.c                             # PS yazmac yazma sayisi
```

`ps7_init.c` içindeki başlatma dizilerini ayrı ayrı saymak için:

```python
import re
src = open('ps7_init.c', encoding='utf-8', errors='replace').read()
for m in re.finditer(r'unsigned long (ps7_\w+_data_\w+)\[\].*?\n(.*?)\n\};', src, re.S):
    n = m.group(2).count('EMIT_MASKWRITE') + m.group(2).count('EMIT_WRITE')
    if n:
        print(f'{m.group(1):<34} {n:>4}')
```

**Xilinx sürücü kaynağının indirilmesi.** Vitis kurulu olmadan da BSP
sürücülerinin kaynağı okunabilir ve derlenebilir:

```bash
B=https://raw.githubusercontent.com/Xilinx/embeddedsw/master/XilinxProcessorIPLib/drivers
curl -O $B/gpio/src/xgpio.c
curl -O $B/gpio/src/xgpio.h
curl -O $B/gpio/src/xgpio_l.h
```

Derlemek için Xilinx BSP başlıklarının yerine asgari saplamalar gerekir
(`xil_types.h`, `xil_io.h`, `xstatus.h`, `xil_assert.h`,
`xparameters.h`). Bu kitapta kullanılan saplamalar Ek I.2'de.

---
