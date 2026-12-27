# Doğrulama

Kitaptaki kodların çalıştırıldığı betikler ve alınan çıktılar. Neyin neden
yapılamadığı kitabın "Bu kitabın bilinen boşlukları" sayfasındadır.

| Klasör | İçerik | Kitapta |
|---|---|---|
| `araclar/` | Bölüm dosyalarından kod bloklarını çıkaran betik; sınanan kod, basılan kodun kendisidir | |
| `kisim-1/` … `kisim-5/`, `ekler/` | Testbench'ler ve her klasörde bir `calistir.sh` | Kısım I–V, Ek D–F |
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

```bash
git clone https://github.com/mbaykenar/apis_anatolia
dogrulama/kisim-2/calistir.sh apis_anatolia /tmp/cikti            # bütün sınamalar
dogrulama/kisim-2/calistir.sh apis_anatolia /tmp/cikti bolum31_tx # tek sınama
```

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

## Sınırlar

- Vivado, Vitis ve kart kullanılmadı. Zynq programları QEMU'da çalıştı; bu
  işlevi sınar, hızı sınamaz.
- Yosys'in hücre sayıları Vivado'nun sayılarının yerine geçmez.
- Bir sınamanın hatasız geçmesi, denenen girişler dışında kodun doğru
  olduğunu göstermez.
- Hocanın depolarındaki dosyalar burada çoğaltılmaz; betikler onları klondan
  okur.
