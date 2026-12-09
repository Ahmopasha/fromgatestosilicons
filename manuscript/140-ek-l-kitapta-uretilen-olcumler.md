# Ek L — Kitapta üretilen ölçümler

Bu ek, kitap yazılırken bu ortamda bağımsız olarak üretilen sayıları
tek yerde topluyor. Hepsi ✔ — Yosys 0.33, Verilator 5.020 ve gerçek
`sky130_fd_sc_hd__tt_025C_1v80.lib` ile.

| Ölçüm | Değer | Bölüm |
|---|---|---|
| `sky130_fd_sc_hd` hücre tipi sayısı | 163 | 95.4 |
| Sürücü varyantlarıyla fiziksel hücre | 437 | 95.5 |
| `hd` satır yüksekliği | 2,72 µm | 95.4 |
| `hs`/`ls`/`ms` satır yüksekliği | 3,33 µm | 95.4 |
| Zamanlama köşesi sayısı | 16 | 95.6 |
| 6T SRAM bit hücresi alanı | 1,896 µm² | 95.7 |
| D flip-flop (`dfxtp_1`) alanı | 20,019 µm² | 95.7 |
| Bit başına oran (SRAM/DFF) | 10,6× | 95.7 |
| OpenRAM 2 kbyte makro dizi verimliliği | %10,9 | 95.7 |
| `counter.v` sentezi (N=4) | 18 hücre, 193,94 µm² | 99.2 |
| `picorv32` sentezi | 9.056 hücre, 1.841 FF, 87.285 µm² | 99.3 |
| I2C `<= #1` gecikme sayısı | 234 | 101.6 |
| I2C linter uyarıları (tasarım) | 236 | 101.6 |
| I2C flip-flop sayısı | 154 | 102.5, 106.2 |
| I2C sentezi — flatten | 769 hücre, 7.125,58 µm² | 102.5 |
| I2C sentezi — hiyerarşik | 748 hücre, 7.284,49 µm² | 102.5 |
| I2C pin sayısı (bit bazında) | 33 | 104.4 |
| `nor3_1` yükselme gecikmesi aralığı | 0,1167–1,1402 ns | 103.7 |
| `nor3_1` düşme gecikmesi aralığı | 0,0224–0,1994 ns | 103.7 |
| `clkbuf_16` alanı | 25,02 µm² | 106.3 |
| Caravel çipi | 18,61 mm² | 110.2 |
| `user_project_wrapper` | 10,28 mm² | 110.2 |

---

*Son güncelleme: kitap Ders 1–16'nın tamamını kapsamaktadır.*
