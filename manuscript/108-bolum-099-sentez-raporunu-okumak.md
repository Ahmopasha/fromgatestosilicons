# Bölüm 99 — Sentez raporunu okumak

Ders 3'te hoca arka planda çalışan bir akışın
`runs/<tag>/reports/synthesis/` dizinine girip raporu açıyor ve toplam
hücre sayısını okuyor. Çalışan tasarım, OpenLane ile gelen örneklerden AES
şifreleme çekirdeğidir (`aes`) ◐. Okunan tam sayı altyazıda bozuk çıkıyor;
ardından gelen "20 bin" ise OpenLane'in kendi ölçümüyle uyuşuyor:
`2022.07.14_01.36.48` etiketindeki
`regression_results/benchmark_results/SW_HD.csv` dosyasında `aes` için
20.699 hücre yazar ✔. Raporun biçimi ve nasıl okunacağı, bu bölümde hocanın
deposundaki iki tasarım için üretilen raporlarla gösteriliyor.

## 99.1 Sentez hangi dosyaları üretir ✔

İlk dört dosya adı, OpenLane 2022.07.14_01.36.48 sürümündeki
`scripts/yosys/synth.tcl` dosyasının `tee -o` çağrılarından alındı; son
iki dosyayı akışın başka adımları üretir. Strateji adı bu sürümde dosya
adına boşluğuyla yazılır (`1-synthesis.AREA 0.stat.rpt`); terminalde açarken
ad tırnak içine alınmalıdır. `2023.09.21` sürümünde boşluğun yerini alt çizgi
almıştır (`1-synthesis.AREA_0.stat.rpt`) ✔.

Dosya adlarının ortak öneki `synth_report_prefix` değişkeninden gelir:
`reports/synthesis/<n>-synthesis`. Buradaki `<n>`, adımın akıştaki sıra
numarasıdır.

| Dosya | İçeriği |
|---|---|
| `<n>-synthesis_pre.stat` | Teknoloji eşlemesi **öncesi** genel hücre sayımı |
| `<n>-synthesis_dff.stat` | Flip-flop eşlemesinden sonraki sayım |
| `<n>-synthesis.<strateji>.stat.rpt` | **Nihai rapor** — sky130 hücreleriyle, alan bilgisiyle |
| `<n>-synthesis.<strateji>.chk.rpt` | Yosys `check` çıktısı (kombinasyonel döngü, çoklu sürücü, sürücüsüz sinyal uyarıları) |
| `<n+1>-syn_sta...` | Sentez sonrası OpenSTA zamanlama raporu (Bölüm 103) |
| `<n>-exploration_analysis.html` | Strateji karşılaştırma tablosu (`-synth_explore`) |

Latch çıkarımı `.chk.rpt` dosyasında bildirilmez; sentez günlüğünde görünür.

Hocanın okuduğu "cell sayıları" büyük olasılıkla nihai `.stat.rpt` dosyasından geliyor ◐.
Ayrıca dikkat: bu dosya `-liberty` ile üretildiği için **alan bilgisi de
içerir**; ilerideki bölümlerin en çok kullanacağı sayı odur.

## 99.2 Gerçek bir rapor: hocanın kendi `counter.v`'si ✔

Okumayı öğrenmek için küçük bir tasarım daha elverişlidir. Hocanın
deposundaki `counter.v`, OpenLane'in kendisiyle sentezlendi. Aşağıdaki rapor
2022.07.14_01.36.48 imajından alınmıştır (Bölüm 97.6; Yosys 0.12+45,
strateji `AREA 0`) ve kısaltılmıştır; `public wires`, `memories` ve
`processes` satırları gösterilmemiştir.

`counter.v`, varsayılan `N = 4`, asenkron reset, load ve enable girişli:

```
=== counter ===

   Number of wires:                 21
   Number of wire bits:             27
   Number of cells:                 19
     sky130_fd_sc_hd__a21o_2         1
     sky130_fd_sc_hd__a21oi_2        1
     sky130_fd_sc_hd__a22o_2         3
     sky130_fd_sc_hd__and3_2         2
     sky130_fd_sc_hd__buf_1          1
     sky130_fd_sc_hd__dfrtp_2        4
     sky130_fd_sc_hd__nand2_2        3
     sky130_fd_sc_hd__nor2_2         1
     sky130_fd_sc_hd__o21ba_2        2
     sky130_fd_sc_hd__o31ai_2        1

   Chip area for module '\counter': 228.969600
```

Raporun nasıl okunacağı:

- **`dfrtp_2` × 4** — dört bit, dört flip-flop. `dfrtp` = D flip-flop,
  **r**eset, **t**rue output, **p**ositive edge. Kodda `negedge arst_n`
  yazdığı için asenkron resetli varyant seçilmiş. Sayı bit genişliğiyle
  birebir tutuyor; bu, beklenen sayıda yazmaç çıkarıldığını gösterir,
  işlevin doğruluğunu göstermez.
- **Geri kalan 15 hücre** artırma, yükleme ve enable mantığı.
- **`_2` sonekleri** sürücü gücü (Bölüm 95.5). Kütüphanede bu hücrelerin
  çoğunun daha küçük `_1` (bazılarının `_0`) hali de vardır; ama PDK'nin
  `no_synth.cells` listesi bunları sentezden çıkarır (Bölüm 102.6). Bu
  yüzden OpenLane raporlarında en küçük sürücü olarak genellikle `_2`
  görülür. `buf_1` gibi birkaç hücre bu listede değildir.
- **228,970 µm²** yalnızca hücrelerin toplam alanı; yönlendirme ve
  boşluklar dahil değil. Çekirdek ve die alanı bundan büyüktür; ne kadar
  büyük olacağı doluluk hedefine ve kenar boşluklarına bağlıdır (örneğin
  %45 dolulukta çekirdek alanı hücre alanının yaklaşık 2,2 katıdır).
  Floorplan Bölüm 104'te işlenir.

## 99.3 Ölçek duygusu: picorv32 ✔

19 hücrenin yanında gerçek bir çekirdeğin büyüklüğünü görmek için hocanın
deposundaki asıl tasarım da aynı yolla, hocanın kendi `config.tcl`'iyle
sentezlendi:

| Tasarım | OpenLane sürümü | Hücre | Flip-flop | Hücre alanı |
|---|---|---|---|---|
| `counter` (N=4) | 2022.07.14_01.36.48 | 19 | 4 | 229 µm² |
| `counter` (N=4) | 2023.09.21 | 17 | 4 | 220 µm² |
| `picorv32` | 2022.07.14_01.36.48 | **11.481** | 1.841 | **116.617 µm²** |
| `picorv32` | 2023.09.21 | **10.519** | 1.841 | **113.765 µm²** |

`picorv32`'de en çok kullanılan beş hücre (`2023.09.21`):

```
sky130_fd_sc_hd__buf_1       2226     (tampon)
sky130_fd_sc_hd__mux2_2      1928     (2 girişli çoklayıcı)
sky130_fd_sc_hd__dfxtp_2     1841     (flip-flop)
sky130_fd_sc_hd__mux4_2       409     (4 girişli çoklayıcı)
sky130_fd_sc_hd__nand2_2      377
```

İki sürüm aynı koddan aynı sayıda flip-flop, ama farklı sayıda mantık
hücresi üretiyor: flip-flop'lar koddan gelir, kalan mantığın hücrelere
nasıl bölüneceğine sentez aracı karar verir.

Bu tablo Ders 3'te okunan sayı için de bir ölçek verir: yaklaşık 20 bin
hücrelik `aes`, `picorv32`'nin iki katına yakındır.

## 99.4 Hocanın `DIE_AREA` seçimi tutarlı mı? ◐

Depodaki `picorv32` tasarımının `config.tcl` dosyası şunları söylüyor:

```tcl
set ::env(FP_SIZING) "absolute"
set ::env(DIE_AREA)  "0 0 600 600"
set ::env(FP_CORE_UTIL) 45
```

`FP_SIZING` `absolute` olduğunda alanı `DIE_AREA` belirler;
`FP_CORE_UTIL` bu durumda alan hesabına girmez. Aşağıdaki %45 yalnızca
karşılaştırma ölçütüdür. Çekirdek alanı, die'dan varsayılan kenar
boşlukları (yanlarda 5,52 µm, altta ve üstte 10,88 µm; OpenLane
2022.07.14_01.36.48) düşülerek hesaplandı.

Ölçülen hücre alanıyla çapraz kontrol:

| Büyüklük | Değer |
|---|---|
| picorv32 hücre alanı (ölçülen, 2023.09.21) | 113.765 µm² |
| `%45` doluluk için gereken çekirdek alanı | 252.812 µm² |
| `DIE_AREA` (600 × 600) | 360.000 µm² |
| Gereken çekirdek alanı / die alanı | **%70,2** |
| Çekirdek alanı (kenar boşlukları düşülünce, yaklaşık 589 × 578) | 340.560 µm² |
| Hücre doluluğu (hücre alanı / çekirdek alanı) | yaklaşık %33,4 |

Hocanın seçtiği 600 × 600 µm die picorv32 için rahattır: %45 doluluk
hedeflenseydi aynı çekirdeğe, hücre alanı picorv32'nin yaklaşık 1,35 katı
olan bir tasarım sığardı.
Bu, akışın kendisiyle de sınandı ✔: hocanın dosyasıyla `2023.09.21`
sürümünde çalıştırılan picorv32 GDSII'ye kadar geldi, DRC ve LVS temiz çıktı, zamanlama ihlali kalmadı; yalnızca 64 pinde anten kuralı aşıldı (Bölüm 108.6).
Bu karşılaştırma, Bölüm 104'te floorplan
parametreleri tartışılırken somut bir referans noktası sağlar.

> **Uyarı** ◐
> Bu sayılar yukarıda adı verilen iki OpenLane sürümüne ve hocanın
> dosyasındaki ayarlara aittir; başka bir sürüm ya da strateji farklı sayı
> verir (Bölüm 102.6). Kitabın önceki sürümünde burada, ayrı kurulmuş bir
> Yosys 0.33 ile alınan 18 hücre (194 µm²) ve 9.056 hücre (87.285 µm²)
> yazıyordu; o ölçümde kütüphane kırpılmadığı için alan gerçekte olduğundan
> küçük çıkmıştı.

## 99.5 Başkalarının `config.tcl`'ini okumak ○

Ders 3'ün en pratik tavsiyesi: `config.tcl`'deki değerleri yalnızca deneme
yanılma ile aramak yerine, önceki MPW turlarına gönderilmiş projelerin
GitHub'daki `config.tcl` dosyalarını açıp `FP_CORE_UTIL` gibi parametrelere
ne verdiklerine bakmak, anlaşılmayan yerde proje sahibine sormak. Hoca, turlar arasında
araç ve yapılandırma değiştiği için yeni turdaki projelere bakmanın daha
mantıklı olduğunu ekliyor.

Bölüm 99.4'teki karşılaştırma bunun tamamlayıcısıdır: bir
`config.tcl`'deki değerin, tasarımın ölçülen büyüklüğüne uyup uymadığı
denetlenir; başka projelerle karşılaştırma içermez. Başka bir projenin
`FP_CORE_UTIL` değeri örnek alınmadan önce o dosyadaki `FP_SIZING`
ayarına bakılmalıdır; `absolute` ise alanı `DIE_AREA` belirler (Bölüm 99.4).

## 99.6 Ön koşullar: Git ve Docker ○

Hoca, özellikle öğrencilere, bu akışa girmeden önce Git üzerine birkaç video
izleyip çalışmalarını ve Docker'ın ne işe yaradığını öğrenmelerini öneriyor.
Bu kitap açısından bunun somut karşılığı Bölüm 97.3'teki
tablodur: oradaki Makefile hedefleri akışı Docker kapsayıcısında
çalıştırır; tasarımlar da çoğunlukla Git depolarıyla paylaşılır.

## 99.7 Caravel deposu ile karışmasın ○

Teknofest bağlamında verilen uyarı: `efabless/caravel_user_project`
deposunun `Makefile` yapısı ve script'leri, `The-OpenROAD-Project/OpenLane`
akışından farklı. Şartname `The-OpenROAD-Project/OpenLane` akışını
istiyorsa o depo klonlanmalıdır. `caravel_user_project` ise tasarımı
Caravel çerçevesine yerleştiren bir proje şablonudur; sertleştirme için
kendi Makefile'ı üzerinden yine OpenLane'i kullanır.

Bu ayrım ve Caravel tarafı Bölüm 110–112'de ayrıca işlenir.
