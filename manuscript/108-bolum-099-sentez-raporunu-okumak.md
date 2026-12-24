# Bölüm 99 — Sentez raporunu okumak

Ders 3'te hoca arka planda çalışan bir akışın
`runs/<tag>/reports/synthesis/` dizinine girip raporu açıyor ve
içindeki hücre sayılarını yüksek sesle okuyor ("1.233 tane cell
kullanmış", "20 bin" gibi). Hangi tasarım olduğu videoda vurgulanmıyor,
dolayısıyla o sayılar bu kitapta doğrulanamaz ○. Ama raporun biçimi ve
nasıl okunacağı gösterilebilir; bu bölümde hocanın deposundaki iki
tasarım için aynı biçimde bir rapor üretilip okunuyor.

## 99.1 Sentez hangi dosyaları üretir ✔

İlk dört dosya adı, OpenLane 2022.07.14_01.36.48 sürümündeki
`scripts/yosys/synth.tcl` dosyasının `tee -o` çağrılarından alındı; son
iki dosyayı akışın başka adımları üretir. Strateji adı dosya adında
boşluksuz yazılır (ör. `AREA_0`).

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
| `exploration_analysis.html` | Strateji karşılaştırma tablosu (`-synth_explore`) |

Latch çıkarımı `.chk.rpt` dosyasında bildirilmez; sentez günlüğünde görünür.

Hocanın okuduğu "cell sayıları" büyük olasılıkla nihai `.stat.rpt` dosyasından geliyor ◐.
Ayrıca dikkat: bu dosya `-liberty` ile üretildiği için **alan bilgisi de
içerir**; videoda o satır atlanmış görünüyor ama ilerideki bölümlerin en
çok kullanacağı sayı odur.

## 99.2 Gerçek bir rapor: hocanın kendi `counter.v`'si ✔

Videodaki tasarım bilinmiyor; bunun yerine hocanın deposundaki
`counter.v` gerçek sky130 kütüphanesiyle sentezlenip aynı biçimde bir
rapor üretildi. Aşağıdaki çıktı kitap hazırlanırken Yosys 0.33 ve
`sky130_fd_sc_hd__tt_025C_1v80.lib` ile alındı. OpenLane'in tam sentez
zinciri değil, sadeleştirilmiş bir adım dizisi kullanıldı:
`synth -flatten` → `dfflibmap -liberty` → `abc -liberty` → `stat -liberty`
(üç adımda da yukarıdaki `.lib` dosyası verilir). Raporun
biçimi aynıdır; sayılar OpenLane'in kendi çıktısından farklı olabilir.
Aşağıdaki çıktı kısaltılmıştır; `public wires`, `memories` ve `processes`
satırları gösterilmemiştir.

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
  birebir tutuyor; bu, beklenen sayıda yazmaç çıkarıldığını gösterir,
  işlevin doğruluğunu göstermez.
- **Geri kalan 14 hücre** artırma, yükleme ve enable mantığı.
- **`_1`, `_0` sonekleri** sürücü gücü (Bölüm 95.5). `_0` ve `_1` en
  küçük sürücü güçleridir; bu küçük devrede hücrelerin sürdüğü yük
  düşüktür.
- **193,936 µm²** yalnızca hücrelerin toplam alanı; yönlendirme ve
  boşluklar dahil değil. Çekirdek ve die alanı bundan büyüktür; ne kadar
  büyük olacağı doluluk hedefine ve kenar boşluklarına bağlıdır (örneğin
  %45 dolulukta çekirdek alanı hücre alanının yaklaşık 2,2 katıdır).
  Floorplan Bölüm 104'te işlenir.

## 99.3 Ölçek duygusu: picorv32 ✔

18 hücre ile "1.233 hücre" arasındaki mesafeyi görmek için hocanın
deposundaki asıl tasarım da sentezlendi:

| Tasarım | Hücre | Flip-flop | Hücre alanı |
|---|---|---|---|
| `counter` (N=4) | 18 | 4 | 194 µm² |
| `picorv32` | **9.056** | 1.841 | **87.285 µm²** |

`picorv32`'de en çok kullanılan beş hücre:

```
sky130_fd_sc_hd__dfxtp_1     1841     (flip-flop)
sky130_fd_sc_hd__o21ai_0     1754     (OR-AND-invert)
sky130_fd_sc_hd__nand2_1     1684
sky130_fd_sc_hd__mux4_2       672     (4 girişli çoklayıcı)
sky130_fd_sc_hd__nor2_1       487
```

Bu tablo videoda okunan sayılar için bir ölçek verir: 1.233 hücrelik
tasarım, hücre sayısı bakımından `counter` ile `picorv32` arasındadır
(`counter`'ın yaklaşık 70 katı, `picorv32`'nin yaklaşık yedide biri).
Hangi tasarım olduğu bilinmediği için türü hakkında bir şey söylenemez ○.
"20 bin" ise `picorv32`'nin yaklaşık iki katıdır.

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
| picorv32 hücre alanı (ölçülen) | 87.285 µm² |
| `%45` doluluk için gereken çekirdek alanı | 193.967 µm² |
| `DIE_AREA` (600 × 600) | 360.000 µm² |
| Gereken çekirdek alanı / die alanı | **%53,9** |
| Yaklaşık çekirdek alanı (kenar boşlukları düşülünce, 588,96 × 578,24) | 340.560 µm² |
| Hücre doluluğu (hücre alanı / çekirdek alanı) | yaklaşık %25,6 |

Hocanın seçtiği 600 × 600 µm die picorv32 için rahattır: %45 doluluk
hedeflenseydi aynı çekirdeğe, hücre alanı picorv32'nin yaklaşık 1,75 katı
olan bir tasarım sığardı. Bu bir alan tahminidir; yerleştirme ve
yönlendirmeyle doğrulanmamıştır. Bu karşılaştırma, Bölüm 104'te floorplan
parametreleri tartışılırken somut bir referans noktası sağlar.

> **Uyarı** ◐
> Bölüm 99.2–99.4'teki hücre sayıları ve hücre alanları kitap
> hazırlanırken Yosys 0.33 ile, sadeleştirilmiş bir sentez adım dizisiyle
> alındı. OpenLane 2022.07.14_01.36.48 kapsayıcısındaki Yosys (Git commit
> `cfe940a98b08`) ve tam strateji zinciri farklı olduğu için
> hücre sayısı ve alan OpenLane çıktısından sapabilir; sapmanın büyüklüğü
> ölçülmedi. Amaç birebir sayı değil, **büyüklük mertebesi ve rapor okuma
> yöntemi.**

## 99.5 Başkalarının `config.tcl`'ini okumak ○

Ders 3'ün en pratik tavsiyesi: `config.tcl`'deki değerleri deneme
yanılma ile bulmak yerine, daha önce MPW-5 ve MPW-6 turlarına gönderilmiş projelerin
GitHub'daki `config.tcl` dosyalarını açıp `FP_CORE_UTIL`,
`PL_TARGET_DENSITY` gibi parametrelere ne verdiklerine bakmak.

Bölüm 99.4'teki karşılaştırma bunun tamamlayıcısıdır: bir
`config.tcl`'deki değerin, tasarımın ölçülen büyüklüğüne uyup uymadığı
denetlenir; başka projelerle karşılaştırma içermez. Başka bir projenin
`FP_CORE_UTIL` değeri örnek alınmadan önce o dosyadaki `FP_SIZING`
ayarına bakılmalıdır; `absolute` ise alanı `DIE_AREA` belirler (Bölüm 99.4).

## 99.6 Ön koşullar: Git ve Docker ○

Hocanın uyarısı: ASIC akışına girmeden önce Git ve Docker'a hâkim olmak
gerekiyor. Bu kitap açısından bunun somut karşılığı Bölüm 97.3'teki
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
