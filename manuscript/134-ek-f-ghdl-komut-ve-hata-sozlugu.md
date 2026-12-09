# Ek F — GHDL Komut ve Hata Sözlüğü

## Üç adım

```bash
ghdl -a --std=08 -fsynopsys tasarim.vhd tb_tasarim.vhd   # analiz
ghdl -e --std=08 -fsynopsys tb_tasarim                   # elaborate
ghdl -r --std=08 -fsynopsys tb_tasarim --wave=w.ghw      # koştur
gtkwave w.ghw
```

Alt modüller üst modüllerden **önce** analiz edilmeli.

## Bayraklar

| Bayrak | Ne yapar | Ne zaman |
|---|---|---|
| `--std=08` | VHDL-2008 | Her zaman. `process(all)`, `hread` için şart |
| `-fsynopsys` | `std_logic_arith` / `std_logic_unsigned` kabul | **Üç komutta da.** Seri bu paketleri kullanıyor |
| `-frelaxed` | Bazı standart ihlallerini uyarıya çevirir | Ders 20 gibi Xilinx şablonlarında |
| `--wave=x.ghw` | Dalga dosyası üretir | GTKWave açacaksan |
| `--stop-time=2ms` | Simülasyonu zorla durdurur | Kendini sonlandırmayan testbench'lerde |

## Hata sözlüğü

**`use of synopsys package "std_logic_arith" needs the -fsynopsys option`**
Üç komutun birinde bayrağı unutmuşsun. Genelde `-r` aşamasında. Hata mesajı analiz aşamasına aitmiş gibi görünür, aldanma.

**`not static choice exclude others choice`** *(Ders 23, `lfsr.vhd`)*
Aggregate içinde generic'e bağlı bir seçim `others` ile birlikte kullanılmış. Çözüm: `f_seed` gibi bir fonksiyon yaz, ilk değeri oradan üret. Ayrıntısı Ders 23 bölümünde.

**`body of function ... does not conform with specification`** *(Ders 20, `block_ram.vhd`)*
Fonksiyon bildirimi ile gövdesi birebir uyuşmuyor — `in` kelimesi düşmüş. Çözüm: gövdeye `in` ekle, ya da `-frelaxed`.

**`choice is not locally static`** *(Ders 27, `i2c_master.vhd`)*
`case` seçimleri generic'e bağlı. VHDL `case` seçimlerinin derleme anında sabit olmasını ister. Çözüm: `case`'i `if/elsif`'e çevir.

**`cannot find entity or configuration X`**
Analiz aşaması başarısız olmuş, entity hiç oluşmamış. Yukarı kaydır, asıl hatayı orada bul. Ya da entity adını yanlış yazmışsındır — GHDL entity adlarını küçük harfe çeviriyor (`tb_ADXL362` → `tb_adxl362`).

**`entity X is obsoleted by package Y`**
`work` kütüphanesi bayat. Aynı paketi iki farklı dosyada tanımladıysan olur. Çözüm: klasörü temizle (`rm -rf work-obj*.cf *.o`) ve baştan analiz et.

**`assertion failure: SIM DONE` + `simulation failed`**
Hata değil. Testbench kendini `assert false ... severity failure` ile sonlandırıyor. Bekleniyor.

**Simülasyon asılıyor, bitmiyor**
İki olası sebep. Ya `wait until rising_edge(...)` ile gelmeyecek bir kenarı bekliyorsun (EK E'daki el sıkışma tuzağı), ya da generic'i ezmeyi unutup 100 milyon çevrim simüle ediyorsun.

**Dalga dosyası devasa (100+ MB)**
Generic ezilmemiş. `c_clkfreq`'i küçült.

**Türkçe karakterler bozuk görünüyor**
`ders27/i2c_master.vhd` UTF-8 değil Latin-1 kodlamasında. Editörünün kodlamasını değiştir.

## Repodaki üç uyumsuz dosya

Kitap boyunca çıkanların toplu listesi. Vivado hepsini kabul ediyor, GHDL etmiyor:

| Dosya | Ders | Sorun | Çözüm |
|---|---|---|---|
| `ders24/lfsr.vhd` ve `tb_lfsr.vhd` | 23 | Aggregate'te statik olmayan seçim | `f_seed` fonksiyonu |
| `ders20/block_ram.vhd` | 20 | Fonksiyon bildirimi/gövde uyumsuz | `in` ekle veya `-frelaxed` |
| `ders27/i2c_master.vhd` | 27 | `case` seçimi statik değil | `if/elsif`'e çevir |

Geri kalan ~80 dosya GHDL'de sorunsuz.

---
