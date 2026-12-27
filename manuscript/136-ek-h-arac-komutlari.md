# Ek H — Araç Komutları

Bu ek, Kısım IV'teki örnekleri kart ve Vivado olmadan incelemek isteyen
okur için komutları toplar. Komutlar bu kitap için çalıştırılarak
denenmiştir (GHDL 4.1.0, UVVM Aralık 2026, GCC 13); araç sürümü
değiştikçe uyarlanmaları gerekebilir. Bütün sınamaları tek komutla
yineleyen betik kitabın deposundadır: `dogrulama/kisim-4/calistir.sh`. Kabuk komutları bash içindir; zsh, `$OPTS` gibi tırnaksız
bir değişkeni sözcüklere ayırmaz.

## H.1 GHDL

Temel adımlar, seçenekler ve hata iletileri Ek F'dedir; kurulum Bölüm
24'tedir. Kısaca:

```bash
ghdl -a --std=08 dosya.vhd                      # analiz
ghdl -e --std=08 tb_adi                         # elaborasyon
ghdl -r --std=08 tb_adi --stop-time=100ns       # çalıştırma, süre sınırıyla
ghdl --synth --std=08 birim_adi                 # RTL'den çıkarsanan netlist
```

`ghdl --synth` bir FPGA sentezi değildir: LUT eşlemesi yapmaz ve
Vivado'nun kaynak raporunun yerini tutmaz. Yazdığı netlist, koddan hangi
yazmaçların çıkarsandığını görmeye yarar (Bölüm 77.2). BUFG ve MMCM gibi
Xilinx ilkellerini örnekleyen dosyalar, bu ilkellerin simülasyon
kütüphanesi (UNISIM) ayrıca derlenmeden simülasyonda kullanılamaz;
dosyada `library unisim;` satırı varsa hata daha analiz adımında
(`ghdl -a`) çıkar.

## H.2 UVVM testbench'lerinin derlenmesi

Bölüm 82.9 ve 83.6'da anlatılan testbench'ler UVVM'nin BFM paketlerini
kullanır. Aşağıdaki sıra UVVM deposunun kendi derleme listesine dayanır:

```bash
git clone --depth 1 https://github.com/UVVM/UVVM.git
mkdir -p libs/uvvm_util libs/work
OPTS="--std=08 -frelaxed"

# 1) uvvm_util: deponun kendi listesindeki sırayla
sed -n 's#^\.\./src/##p' UVVM/uvvm_util/script/compile_order.txt |
while read -r f; do
  ghdl -a $OPTS --work=uvvm_util --workdir=libs/uvvm_util \
       "UVVM/uvvm_util/src/$f"
done

# 2) BFM paketi: testbench onu uvvm_util kütüphanesinde arar
ghdl -a $OPTS --work=uvvm_util --workdir=libs/uvvm_util \
     UVVM/bitvis_vip_axilite/src/axilite_bfm_pkg.vhd

# 3) tasarım ve testbench
for f in mba_ledsw_v1_0_S00_AXI.vhd mba_ledsw_v1_0.vhd tb_axilite.vhd; do
  ghdl -a $OPTS --workdir=libs/work -Plibs/uvvm_util "$f"
done
ghdl -e $OPTS --workdir=libs/work -Plibs/uvvm_util tb_axilite
ghdl -r $OPTS --workdir=libs/work -Plibs/uvvm_util tb_axilite --stop-time=10us
```

- **`-frelaxed` gerekir ve `--std`'den sonra yazılır.** UVVM, VHDL-2002
  ve sonrasının izin vermediği türden paylaşılan değişkenler kullanır.
  Seçenek verilmezse GHDL `type of a shared variable must be a protected
  type` hatasını verir (Ek F.3).
- **BFM paketi `uvvm_util` kütüphanesine derlenir.** UVVM'nin kendi
  düzeninde `axilite_bfm_pkg`, `bitvis_vip_axilite` kütüphanesindedir;
  hocanın testbench'i ise `use uvvm_util.axilite_bfm_pkg.all;` yazar.
- **VVC çerçevesi gerekmez.** Bu testbench yalnızca BFM paketini
  kullanır; `axilite_vvc.vhd` gibi dosyalar ve onların istediği
  `uvvm_vvc_framework` kütüphanesi derlenmez.
- **AXI4-Full testbench'i** (`tb_axifull.vhd`) ayrıca `axi_bfm_pkg` ve
  `uart_bfm_pkg` paketlerini ister (Ek I.4).
- **AXI-Stream** için aynı yöntem
  `bitvis_vip_axistream/src/axistream_bfm_pkg.vhd` ile uygulanır; `ders18`
  klasöründeki testbench bunu kullanır, ama dosya tamamlanmamıştır
  (Bölüm 91.9).

## H.3 `.xsa` dosyasının incelenmesi

Vivado kurulu olmadan da donanım teslim paketinin içi okunabilir; dosya
bir ZIP arşividir (Bölüm 85.2):

```bash
unzip -l system_wrapper.xsa          # içerik listesi
mkdir -p xsa && unzip system_wrapper.xsa -d xsa && cd xsa

python3 -m json.tool xsa.json                  # üstveri
od -c system_wrapper.bit | head -6             # bitstream başlığı
grep -c EMIT_MASKWRITE ps7_init.c              # EMIT_MASKWRITE geçen satır sayısı
```

Bölüm 85.3'teki gibi `ps7_init.c` içindeki başlatma dizilerinin her
birindeki EMIT_MASKWRITE ve EMIT_WRITE çağrılarını saymak için (betik
yalnızca `ps7_*_init_data_*` dizilerini sayar; `ps7_post_config_*` ve
`ps7_debug_*` dizileri sayıma girmez):

```python
import re
src = open('ps7_init.c', encoding='utf-8', errors='replace').read()
for m in re.finditer(r'unsigned long (ps7_\w+_data_\w+)\[\].*?\n(.*?)\n\};', src, re.S):
    n = m.group(2).count('EMIT_MASKWRITE') + m.group(2).count('EMIT_WRITE')
    if n:
        print(f'{m.group(1):<34} {n:>4}')
```

## H.4 Xilinx sürücü kaynağının indirilmesi

Vitis kurulu olmadan da BSP sürücülerinin kaynağı okunabilir ve
masaüstünde derlenebilir:

```bash
B=https://raw.githubusercontent.com/Xilinx/embeddedsw/master/XilinxProcessorIPLib/drivers
curl -fO $B/gpio/src/xgpio.c
curl -fO $B/gpio/src/xgpio.h
curl -fO $B/gpio/src/xgpio_l.h
```

`master` dalı güncel sürümü verir; videolardaki 2020.1 sürümü için adreste
`master` yerine o sürümün etiketi (`xilinx-v2020.1`) yazılabilir.
Masaüstünde derlemek için Xilinx başlıklarının yerine küçük taklit
dosyalar gerekir: `xil_types.h`, `xil_assert.h`, `xstatus.h` ve
`xil_io.h`. Dördü de Ek I.2'de verilir. `xil_io.h`, sürücünün donanım erişimini bir
diziye yönlendirir; öbür üçü yalnızca sürücünün kullandığı türleri (`u32`, `UINTPTR`), sabitleri (`TRUE`,
`XIL_COMPONENT_IS_READY`, durum kodları) ve `Xil_Assert…` makrolarını
tanımlar.

## H.5 Zynq programını kartsız çalıştırma: QEMU

`ders14`'ün C kodu ile Xilinx'in Memory Tests şablonu, Vitis ve kart
olmadan çalıştırılabilir. Gereken her şey açık kaynaktır: ARM GCC
(`gcc-arm-none-eabi`), QEMU'nun Zynq modeli (`qemu-system-arm -M
xilinx-zynq-a9`) ve BSP'nin kaynağı olan Xilinx `embeddedsw` deposu. Adımlar:

1. `embeddedsw` deposunun `xilinx_v2021.1` etiketinden `standalone` BSP'si
   ile gereken sürücüler (`dmaps`, `scugic`, `uartps`) derlenir. Vitis'in
   `.xsa`'dan ürettiği `xparameters.h` yerine, FSBL kaynağında ZedBoard
   için hazır duran dosya kullanılır
   (`lib/sw_apps/zynq_fsbl/misc/zed/`).
2. Vitis'in ürettiği `platform.c` ve DMA yapılandırma tablosu yerine kısa
   bir karşılığı yazılır. UART1'i açan yazmaç yazması da buradadır; kartta
   bunu `ps7_init` yapar.
3. Program, deponun kendi linker script'iyle bağlanır. QEMU'da PL yoktur;
   bu yüzden yalnızca BRAM bölgesinin adresi sıradan belleğe alınır.

```bash
qemu-system-arm -M xilinx-zynq-a9 -m 512 -nographic \
    -serial null -serial mon:stdio -semihosting -kernel ders14.elf
```

Bu yöntemle C kodunun **işlevi** sınanır: DMA programı, kesme kurulumu,
bellek yerleşimi. **Hızı** sınanamaz: QEMU gerçek çipin bellek ve veri
yolu gecikmelerini taklit etmez.

PL'deki IP'leri kullanan `ders15` (AXI CDMA) ve `ders16` (AXI-Stream FIFO)
kodları için bir adım daha gerekir. Sürücüler IP'ye `Xil_In32` ve `Xil_Out32`
ile eriştiğinden, bu iki işlev PL adreslerinde bir C modeline yönlendirilir;
model yazmaçları tutar, veriyi kopyalar ve GIC'e kesme gönderir
(`pl_modeli.c`). Zamana bağlı hataların her çalıştırmada aynı yerde görülmesi
için QEMU'ya `-icount shift=1` verilir. Sonuçlar Bölüm 89.2 ve 90.3'tedir.
Derleme betiği ve yardımcı dosyalar `dogrulama/kisim-4/zynq` klasöründedir.
