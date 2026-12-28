# Ek L — Ölçümler ve başvuru değerleri

Bu ek, Kısım V'te geçen başlıca ölçümleri ve başvuru değerlerini tek
yerde toplar. Ayrıntılar ve koşullar ilgili bölümdedir.

## L.1 Kitap hazırlanırken alınan ölçümler ✔

Aksi belirtilmedikçe OpenLane `2023.09.21` ile, `sky130_fd_sc_hd`
kütüphanesi ve hocanın depolarındaki yapılandırma dosyalarıyla alınmıştır.
A ve B çalıştırmaları Bölüm 97.6'da tanımlanır. Araç sürümü, seçenekler ya
da adım sırası değişirse sayılar da değişir. Kitabın 1.1 sürümünde buradaki
sentez ölçümleri OpenLane dışında, tek başına çalıştırılan Yosys 0.33 ile
alınmıştı; onların yerini bu tablo aldı.

| Ölçüm | Değer | Bölüm |
|---|---|---|
| `counter.v` sentezi (N = 4) | 17 hücre, 220 µm² (`2022.07.14_01.36.48`: 19 hücre, 229 µm²) | 99.2–99.3 |
| `picorv32` sentezi | 10.519 hücre, 1.841 flip-flop, 113.765 µm² | 99.3 |
| `picorv32`, RTL'den GDSII'ye (600 × 600 µm die) | 22 dakika; yönlendirme on turda temizlendi; DRC ve LVS temiz, anten ihlali 64 pin | 99.4, 107.7 |
| I2C çekirdeğindeki `<= #1` sayısı | 234 | 101.6 |
| I2C linter uyarıları (`--no-timing` ile) | 673; bunların 236'sı tasarım dosyalarından, 437'si PDK'nin kara kutu modellerinden | 101.6–101.7 |
| I2C flip-flop sayısı | 154 | 102.5, 106.2 |
| I2C sentezi, düzleştirilmiş (`DELAY 3`) | 739 hücre, 9.298 µm² | 102.5 |
| I2C sentezi, hiyerarşik (`SYNTH_NO_FLAT = 1`, `DELAY 3`) | 790 hücre, 9.976 µm² | 102.5 |
| I2C çekirdeği, 300 × 300 µm die (A) | 288,88 × 277,44 µm | 97.6, 107.6 |
| I2C die ve çekirdeği, `FP_SIZING relative` (B) | die 154,78 × 165,50 µm, çekirdek 143,52 × 141,44 µm | 97.6, 104.7 |
| CTS'nin eklediği tampon | 17 (1 adet `clkbuf_16`, 16 adet `clkbuf_8`) | 106 |
| Yönlendirme ihlalleri (A, tur tur) | 843 → 349 → 307 → 23 → 0 | 107.5 |
| Toplam kablo uzunluğu ve via sayısı (A / B) | 27.600 µm, 6.666 / 24.884 µm, 6.723 | 97.6 |
| En kötü setup ve hold payı (A, bütün köşeler) | 4,82 ns ve 0,28 ns | 108 |
| En kötü IR düşümü (B) | 0,24 mV | 108 |
| RTL'den GDSII'ye süre (A / B) | 3 dk 36 sn / 4 dk 11 sn (4 çekirdekli makinede) | 97.6 |
| A'nın netlist'i SDF ile, yavaş köşe | 4,8 ns'ye kadar ihlal yok; STA'nın verdiği en kısa periyot 5,12 ns | 103.8 |
| İdeal ve gerçek saat ağacıyla STA farkı (A, üç köşe) | en çok 0,04 ns | 106.6 |
| Kısım II'nin UART'ı, reset'siz / reset'li | 230 / 254 hücre; 8.304 / 8.882 µm² die; netlist'te 24 baytın 0'ı / 24'ü doğru | 109.7 |
| I2C makrosu Caravel sarmalayıcısında, şablonun bayrakları (`2023.07.19-1`) | tipik köşede en kötü hold payı −0,40 ns, removal payı −1,60 ns | 112.8 |
| Aynı makro, dış gecikmeler verilerek | üç köşede ihlal yok; en küçük pay tipik köşede 0,12 ns | 112.8 |

## L.2 Kaynak dosyalardan okunan ya da hesaplanan değerler ✔

Hücre adları `sky130_fd_sc_hd` kütüphanesindendir.

| Değer | Sayı | Bölüm |
|---|---|---|
| `sky130_fd_sc_hd` hücre tipi | 163 | 95.4 |
| Sürücü gücü varyantlarıyla hücre | 437 | 95.5 |
| `hd` satır yüksekliği | 2,72 µm | 95.4 |
| `hs`, `ls`, `ms` satır yüksekliği | 3,33 µm | 95.4 |
| `sky130_fd_sc_hd` zamanlama köşesi | 16 | 95.6 |
| Tek portlu 6T SRAM bit hücresinin alanı | 1,896 µm² | 95.7 |
| D flip-flop (`dfxtp_1`) alanı | 20,019 µm² | 95.7 |
| İki hücrenin alan oranı | 10,6 | 95.7 |
| OpenRAM 2 kbyte makrosunda dizi verimliliği | en az %10,9 | 95.7 |
| `nor3_2` yükselme gecikmesi aralığı (A→Y, `sky130_fd_sc_hd__tt_025C_1v80`, 7×7 `cell_rise` tablosunun en küçük ve en büyük değeri) | 0,1193–1,6080 ns | 103.7 |
| `nor3_2` düşme gecikmesi aralığı (A→Y, `sky130_fd_sc_hd__tt_025C_1v80`, 7×7 `cell_fall` tablosunun en küçük ve en büyük değeri) | 0,0180–0,5634 ns | 103.7 |
| I2C çekirdeğinin sinyal pini (bit bit sayılınca) | 33 | 104.4 |
| `clkbuf_16` alanı | 25,02 µm² | 106.3 |
| Caravel çipi | 18,61 mm² | 110.2 |
| `user_project_wrapper` | 10,28 mm² | 110.2 |
| I2C makrosunun die boyutu (`mbaykenar/openlane-designs` ve `mbaykenar/caravel-test` yapılandırmaları) | 300 × 300 µm | 109.5, 112.3 |
