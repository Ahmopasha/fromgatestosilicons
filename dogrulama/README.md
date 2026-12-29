# Doğrulama

Kitaptaki kodların çalıştırıldığı betikler ve alınan çıktılar. Neyin neden
yapılamadığı kitabın "Bu kitabın bilinen boşlukları" sayfasındadır.

| Klasör | İçerik | Kitapta |
|---|---|---|
| `araclar/` | Bölüm dosyalarından kod bloklarını çıkaran betik; sınanan kod, basılan kodun kendisidir | |
| `kisim-1/` … `kisim-5/`, `ekler/` | Testbench'ler ve her klasörde bir `calistir.sh` | Kısım I–V, Ek D–F |
| `fpga/` | Açık kaynak FPGA akışı (Yosys, nextpnr): Artix-7'de yerleştirme, yönlendirme, zamanlama | Bölüm 17.5, 20, 21, 37, 53, 54, 67.7 |
| `kisim-3/rv32i/` | Tam RV32I işlemci ve önbellek, `riscv-tests` | Bölüm 67.7, 71.5 |
| `kisim-4/duzeltme/` | Düzeltilen AXI IP'leri ve tamamlanan `ders18` testbench'i | Bölüm 82.8, 91.9, 91.10 |
| `ciktilar/` | Son çalıştırmanın çıktıları (Aralık 2026); dosya adı bölüm numarasını taşır | |

## Yineleme

Ubuntu 24.04'te denendi:

```bash
sudo apt install iverilog verilator yosys ghdl gcc-riscv64-unknown-elf \
  gcc-arm-none-eabi libnewlib-arm-none-eabi qemu-system-arm
```

Betikler hocanın depolarının klonlarını argüman olarak alır. Kitapta şu
sürümler kullanıldı:

| Depo | Commit |
|---|---|
| `mbaykenar/digital-logic-design` | `9631b0c` |
| `mbaykenar/apis_anatolia` | `d6a1c55` |
| `mbaykenar/computer-architecture` | `eb559de` |
| `mbaykenar/zynq-soc-hw-sw-design` | `fa780bf` |
| `mbaykenar/openlane-designs` | `1e5ec43` |
| `mbaykenar/caravel-test` | `4905356` |
| `UVVM/UVVM` ve `Xilinx/embeddedsw` (Kısım IV) | betiğin başındaki etiketler |
| `riscv-software-src/riscv-tests` (`kisim-3/rv32i`) | `d11abcf` |

```bash
git clone https://github.com/mbaykenar/apis_anatolia
dogrulama/kisim-2/calistir.sh apis_anatolia /tmp/cikti            # bütün sınamalar
dogrulama/kisim-2/calistir.sh apis_anatolia /tmp/cikti bolum31_tx # tek sınama
```

`kisim-1/hucreler.py`, Bölüm 3.6 ile 10.4'teki SKY130 hücre sayılarını PDK'nin
açık deposundan indirip denetler; `calistir.sh`'ten ayrı çalıştırılır.

Her betiğin aldığı argümanlar ilk satırlarında yazar. Çıktılarda komutlar
`$ ` ile başlar. Süre satırları ve geçici klasör adları dışında, aynı araç
sürümleri aynı çıktıyı vermelidir.

## Kısım V (OpenLane)

Docker gerekmez; imajın dosyaları indirilip `chroot` ile çalıştırılır. Bunun
için Linux ve root yetkisi gerekir. Her OpenLane sürümü yaklaşık 2 GB indirir
ve 6 GB disk ister.

```bash
cd dogrulama/kisim-5
for s in r22 r23 r24; do ./openlane_kur.sh $s ~/ol; done
./calistir.sh hazirla ~/ol ~/is <openlane-designs klonu> <apis_anatolia klonu>
./calistir.sh akis    ~/ol ~/is hoca        # süzgeç verilmezse calismalar.txt'in tamamı
./calistir.sh topla   ~/ol ~/is ../ciktilar/kisim-5
```

Tek akış 5–10 dakika sürer; `picorv32` çok daha uzundur. `calismalar.txt`
hangi denemenin hangi ayarla yapıldığını yazar. `alinti_tara.py`,
`sayilar.py`, `degiskenler.py` ve `yollar.py` kitaptaki alıntıları, sayıları,
varsayılan ayarları ve dosya yollarını kaynak depolarla karşılaştırır.

Aşağıdakiler yukarıdaki akışların üzerine kurulur; her betik, ne istediğini
ilk satırlarında yazar.

| Betik | Ne yapar | Kitapta |
|---|---|---|
| `kisim-5/caravel/caravel.sh` | I2C makrosunu sertleştirir, Caravel sarmalayıcısına yerleştirir, `mpw_precheck`'i çalıştırır. Önce `openlane_kur.sh r23c` (Caravel'in sabitlediği sürüm) | Bölüm 112.8 |
| `kisim-5/netlist/netlist.sh` | Yönlendirilmiş I2C netlist'ini SDF gecikmeleriyle simüle eder. Kaynak koddan derlenmiş Icarus Verilog 13.0 ister | Bölüm 103.8 |
| `kisim-5/netlist/sta_saat.tcl` | STA'yı ideal ve yayılmış saatle karşılaştırır | Bölüm 106.6 |
| `kisim-5/vhdl/uart.sh` | Bölüm 31'deki UART'ı GDSII'ye götürür ve netlist'ini sınar | Bölüm 109.7 |
| `kisim-5/resim/resimler.sh` | Kitaptaki çip resimlerini KLayout ile üretir | Bölüm 109.4, 109.7, 112.8 |

## Açık kaynak FPGA akışı

```bash
dogrulama/fpga/fpga.sh kur  ~/xc7                                    # yaklaşık 40 dakika, bir kez
dogrulama/fpga/fpga.sh dene ~/xc7 <hocanın depolarının klasörü> /tmp/cikti
```

Her tasarım sekiz tohumla yerleştirilir; kitapta en küçük, ortanca ve en
büyük değer verilir.

## Sınırlar

- Vivado, Vitis ve kart kullanılmadı. Zynq programları QEMU'da çalıştı; bu
  işlevi sınar, hızı sınamaz. PL'deki CDMA ve FIFO'nun yerini kitap için
  yazılan bir model tutar; model IP'nin kendisi değildir.
- Yosys'in hücre sayıları ve nextpnr'ın gecikmeleri Vivado'nun sayılarının
  yerine geçmez.
- Bir sınamanın hatasız geçmesi, denenen girişler dışında kodun doğru
  olduğunu göstermez.
- Hocanın depolarındaki dosyalar burada çoğaltılmaz; betikler onları klondan
  okur.
