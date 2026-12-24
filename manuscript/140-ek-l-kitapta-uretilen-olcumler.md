# Ek L — Ölçümler ve başvuru değerleri

Bu ek, Kısım V'te geçen başlıca ölçümleri ve başvuru değerlerini tek
yerde toplar. Ayrıntılar ve koşullar ilgili bölümdedir.

## L.1 Kitap hazırlanırken alınan ölçümler ✔

Sentez sonuçları Yosys 0.33, linter sonuçları Verilator 5.020 ile
alınmıştır; hücre alanları `sky130_fd_sc_hd__tt_025C_1v80.lib`
dosyasındandır. Bunlar OpenLane akışından değil, araçların doğrudan
çalıştırılmasından alınmıştır; araç sürümü, seçenekler ya da adım sırası
değişirse sayılar da değişir.

| Ölçüm | Değer | Bölüm |
|---|---|---|
| `counter.v` sentezi (N = 4) | 18 hücre, 193,94 µm² | 99.2 |
| `picorv32` sentezi | 9.056 hücre, 1.841 flip-flop, 87.285 µm² | 99.3 |
| I2C çekirdeğindeki `<= #1` sayısı | 234 | 101.6 |
| I2C linter uyarıları (`--no-timing` ile, yalnızca tasarım dosyaları) | 236 | 101.6 |
| I2C flip-flop sayısı | 154 | 102.5, 106.2 |
| I2C sentezi, düzleştirilmiş | 769 hücre, 7.125,58 µm² | 102.5 |
| I2C sentezi, hiyerarşik (`SYNTH_NO_FLAT = 1`, yalnızca ilk geçiş; ikinci düzleştirme geçişi ölçülmedi) | 748 hücre, 7.284,49 µm² | 102.5 |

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
| `nor3_1` yükselme gecikmesi aralığı (A→Y, `sky130_fd_sc_hd__tt_025C_1v80`, 7×7 `cell_rise` tablosunun en küçük ve en büyük değeri) | 0,1167–1,5922 ns | 103.7 |
| `nor3_1` düşme gecikmesi aralığı (A→Y, `sky130_fd_sc_hd__tt_025C_1v80`, 7×7 `cell_fall` tablosunun en küçük ve en büyük değeri) | 0,0224–0,6226 ns | 103.7 |
| I2C çekirdeğinin sinyal pini (bit bit sayılınca) | 33 | 104.4 |
| `clkbuf_16` alanı | 25,02 µm² | 106.3 |
| Caravel çipi | 18,61 mm² | 110.2 |
| `user_project_wrapper` | 10,28 mm² | 110.2 |
| I2C makrosunun die boyutu (`mbaykenar/openlane-designs` ve `mbaykenar/caravel-test` yapılandırmaları) | 300 × 300 µm | 109.5, 112.3 |
