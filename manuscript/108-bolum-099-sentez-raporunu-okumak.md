# Bölüm 99 — Sentez raporunu okumak

Ders 3'te hoca arka planda çalışan bir akışın
`runs/<tag>/reports/synthesis/` dizinine girip raporu açıyor ve
içindeki hücre sayılarını yüksek sesle okuyor ("1233 tane cell
kullanmış", "20 bin" gibi). Hangi tasarım olduğu videoda vurgulanmıyor,
dolayısıyla o sayılar bu kitapta doğrulanamaz ○. Ama raporun **kendisi**
tamamen doğrulanabilir — ve bu bölümde üreteceğim.

## 99.1 Sentez hangi dosyaları üretir ✔

`scripts/yosys/synth.tcl` içindeki `tee -o` çağrılarından çıkarıldı.
`synth_report_prefix` = `reports/synthesis/<indeks>-synthesis`:

| Dosya | İçeriği |
|---|---|
| `<n>-synthesis_pre.stat` | Teknoloji eşlemesi **öncesi** genel hücre sayımı |
| `<n>-synthesis_dff.stat` | Flip-flop eşlemesinden sonraki sayım |
| `<n>-synthesis.<strateji>.stat.rpt` | **Nihai rapor** — sky130 hücreleriyle, alan bilgisiyle |
| `<n>-synthesis.<strateji>.chk.rpt` | Yosys `check` çıktısı (latch, sürücüsüz sinyal uyarıları) |
| `<n+1>-syn_sta...` | Sentez sonrası OpenSTA zamanlama raporu (Ders 7) |
| `exploration_analysis.html` | Strateji karşılaştırma tablosu (`-synth_explore`) |

Hocanın okuduğu "cell sayıları" nihai `.stat.rpt` dosyasından geliyor.
Ayrıca dikkat: bu dosya `-liberty` ile üretildiği için **alan bilgisi de
içerir**; videoda o satır atlanmış görünüyor ama ilerideki bölümlerin en
çok kullanacağı sayı odur.

## 99.2 Gerçek bir rapor: hocanın kendi `counter.v`'si ✔

Videodaki tasarımı bilmiyorum, ama hocanın deposundaki `counter.v`
dosyasını gerçek sky130 kütüphanesiyle sentezleyip aynı raporu
üretebilirim. Aşağıdaki çıktı bu ortamda üretildi: Yosys 0.33,
`sky130_fd_sc_hd__tt_025C_1v80.lib`, OpenLane'in `synth.tcl`'indeki
adımlar (`synth -flatten` → `dfflibmap` → `abc -liberty` → `stat`).

`counter.v`, varsayılan `N = 4`, asenkron reset, load ve enable girişli:

```
=== counter ===

   Number of wires:                 20
   Number of wire bits:             26
   Number of cells:                 18
     sky130_fd_sc_hd__a21o_1         1
     sky130_fd_sc_hd__a21oi_1        1
     sky130_fd_sc_hd__a2bb2oi_1      2
     sky130_fd_sc_hd__a31o_1         1
     sky130_fd_sc_hd__a41o_1         1
     sky130_fd_sc_hd__a41oi_1        1
     sky130_fd_sc_hd__and2_0         1
     sky130_fd_sc_hd__dfrtp_1        4
     sky130_fd_sc_hd__nand2_1        3
     sky130_fd_sc_hd__nor2_1         1
     sky130_fd_sc_hd__nor3_1         1
     sky130_fd_sc_hd__o32a_1         1

   Chip area for module '\counter': 193.936000
```

Raporun nasıl okunacağı:

- **`dfrtp_1` × 4** — dört bit, dört flip-flop. `dfrtp` = D flip-flop,
  **r**eset, **t**rue output, **p**ositive edge. Kodda `negedge arst_n`
  yazdığı için asenkron resetli varyant seçilmiş. Sayı bit genişliğiyle
  birebir tutuyor, tasarımın doğru anlaşıldığının ilk göstergesi bu.
- **Geri kalan 14 hücre** artırma, yükleme ve enable mantığı.
- **`_1`, `_0` sonekleri** sürücü gücü (Bölüm 95.5). Hepsi en küçük
  sürücüde — 4 bitlik bir sayaçta yük yok.
- **193,936 µm²** yalnızca hücrelerin toplam alanı; yönlendirme ve
  boşluklar dahil değil. Gerçek çip alanı bunun 1,5–2 katı olacak
  (Bölüm 100'de floorplan).

## 99.3 Ölçek duygusu: picorv32 ✔

18 hücre ile "1233 hücre" arasındaki mesafeyi görmek için hocanın
deposundaki asıl tasarımı da sentezledim:

| Tasarım | Hücre | Flip-flop | Hücre alanı |
|---|---|---|---|
| `counter` (N=4) | 18 | 4 | 194 µm² |
| `picorv32` | **101.056** | 1.841 | **87.285 µm²** |

`picorv32`'de en çok kullanılan beş hücre:

```
sky130_fd_sc_hd__dfxtp_1     1841     (flip-flop)
sky130_fd_sc_hd__o21ai_0     1754     (OR-AND-invert)
sky130_fd_sc_hd__nand2_1     1684
sky130_fd_sc_hd__mux4_2       672     (yazmaç dosyası çoklayıcıları)
sky130_fd_sc_hd__nor2_1       487
```

Bu tablo videodaki sayıları bağlama oturtuyor: 1233 hücrelik bir tasarım
`counter` ile `picorv32` arasında, ölçek olarak küçük bir çevre birimi
veya basit bir durum makinesi büyüklüğünde.

## 99.4 Hocanın `DIE_AREA` seçimi tutarlı mı? ✔

Depodaki `config.tcl` şunları söylüyor:

```tcl
set ::env(FP_SIZING) "absolute"
set ::env(DIE_AREA)  "0 0 600 600"
set ::env(FP_CORE_UTIL) 45
```

Ölçtüğüm hücre alanıyla çapraz kontrol:

| Büyüklük | Değer |
|---|---|
| picorv32 hücre alanı (ölçülen) | 87.285 µm² |
| `%45` doluluk için gereken çekirdek alanı | 193.967 µm² |
| `DIE_AREA` (600 × 600) | 360.000 µm² |
| Kullanım oranı | die alanının **%53,9**'u |

Yani hocanın seçtiği 600 × 600 µm die, picorv32 için rahat — hatta
yaklaşık iki katı tasarım daha sığardı. Bu, Ders 8'de floorplan
parametrelerini tartışırken elimizdeki tek somut referans noktası
olacak.

> **Uyarı** ◐
> Bu sayılar Yosys 0.33 ve OpenLane'in sentez adımlarının bu ortamda
> yeniden kurulmuş haliyle üretildi; OpenLane'in kendi kapsayıcısındaki
> Yosys sürümü (`cfe940a98b08`) ve tam strateji zinciri farklı olduğu
> için birkaç yüz hücrelik sapma normaldir. Amaç birebir sayı değil,
> **büyüklük mertebesi ve rapor okuma yöntemi.**

## 99.5 Başkalarının `config.tcl`'ini okumak ○

Ders 3'ün en pratik tavsiyesi: `config.tcl`'deki değerleri deneme
yanılma ile bulmak yerine, daha önce üretilmiş (MPW-5, MPW-6) projelerin
GitHub'daki `config.tcl` dosyalarını açıp `FP_CORE_UTIL`,
`PL_TARGET_DENSITY` gibi parametrelere ne verdiklerine bakmak.

Bu tavsiyeyi kitap boyunca uygulayacağım — nitekim Bölüm 99.4'te yapılan
tam olarak budur: hocanın kendi `config.tcl`'indeki değerleri ölçülen
tasarım büyüklüğüyle karşılaştırmak.

## 99.6 Ön koşullar: Git ve Docker ○

Hocanın uyarısı: ASIC akışına girmeden önce Git ve Docker'a hâkim olmak
gerekiyor. Bu kitap açısından bunun somut karşılığı Bölüm 97.3'teki
tablo — OpenLane'in her çalıştırma hedefi Docker üzerinden geçiyor,
tasarım paylaşımı ise tamamen Git üzerine kurulu.

## 99.7 Caravel deposu ile karışmasın ○

Teknofest bağlamında verilen uyarı: `efabless/caravel_user_project`
deposunun `Makefile` yapısı ve script'leri, `The-OpenROAD-Project/OpenLane`
akışından farklı. Şartnamede OpenROAD altındaki akış isteniyorsa doğru
depoyu klonlamak gerekiyor.

Bu ayrım Ders 15–16'da tekrar karşımıza çıkacak; Caravel tarafı Bölüm 110–112'de ayrıca işlenecek.

---
