# Bölüm 108 — Sign-off

Bölüm 107'de çipin inşası tamamlandı. Sign-off o inşayı denetliyor:
zamanlama tutuyor mu, netlist ile layout aynı devre mi, fabrikanın üretim
kuralları çiğnenmiş mi.

Video baştan sona teorik — ekranda terminal, log ya da GUI yok. Bu
bölüm o teoriyi OpenLane'in gerçekte çalıştırdığı adımlarla eşleştiriyor.
Videodan (Ders 12) aktarılan ifadeler dersin transkriptiyle karşılaştırılmıştır.

## 108.1 Sign-off aşamaları ✔

OpenLane 2023.09.21, `flow.tcl`, satır 189–195. Bu bölümdeki bütün satır
numaraları ve varsayılan değerler bu sürüme aittir. Akışın son yedi adımı:

| # | Adım adı | Yaptığı iş | Araç |
|---|---|---|---|
| 1 | `parasitics_sta` | Parazitik çıkarımı + çok köşeli STA | OpenRCX + OpenSTA |
| 2 | `irdrop` | Gerilim düşümü analizi | OpenROAD (PDNSim) |
| 3 | `gds_magic` | GDSII üretimi | Magic |
| 4 | `gds_klayout` | İkinci GDSII + XOR karşılaştırması | KLayout |
| 5 | `lvs` | Layout ile netlist karşılaştırması (LVS: Layout Versus Schematic) | Magic (çıkarım) + Netgen |
| 6 | `drc` | Tasarım kuralı kontrolü | Magic (ve isteğe bağlı KLayout) |
| 7 | `antenna_check` | Anten ihlali kontrolü | Magic / OpenROAD |

Bunları açıp kapatan bayraklar (`configuration/general.tcl`):

| Değişken | Varsayılan |
|---|---|
| `RUN_SPEF_EXTRACTION` | 1 |
| `RUN_IRDROP_REPORT` | 1 |
| `RUN_MAGIC` | 1 |
| `RUN_MAGIC_DRC` | 1 |
| `RUN_KLAYOUT` | 1 |
| `RUN_KLAYOUT_DRC` | **0** |
| `RUN_KLAYOUT_XOR` | 1 |
| `RUN_LVS` | 1 |
| `RUN_CVC` | 1 |

`RUN_CVC`, CVC ile devre geçerliliği (elektriksel kural) denetimini yapan
`run_erc_step` yordamına aittir. Yordam tanımlıdır, ancak 2023.09.21
sürümünün `flow.tcl` adım listesinde yer almaz; başka bir yerden çağrılıp
çağrılmadığı denetlenmedi. Bayrağın 1 olması, bu denetimin yukarıdaki yedi
adım içinde çalıştığı anlamına gelmez.

Dikkat: bu sürümde **KLayout DRC varsayılan olarak kapalı**; DRC'yi yapan Magic.
(`2024.01.12` sürümünde `RUN_KLAYOUT_DRC` varsayılanı 1'dir; orada iki araç da çalışır ✔.)
KLayout ikinci bir GDS üretip Magic'inkiyle XOR karşılaştırması yapıyor —
iki bağımsız aracın aynı layout'u aynı şekilde yorumlayıp yorumlamadığını
sınayan bir çapraz kontrol.

## 108.2 "İmza atmak" kod tarafında ne demek ✔

Hocanın aktardığına göre ad, tasarım araçlarının olmadığı ilk yıllardan
kalmadır: layout'u son kez denetleyen tasarımcı onu imzalardı (örneği Intel
4004) ○. OpenLane'de bu imzadan önceki denetimlerin bir bölümü
`configuration/checkers.tcl` (OpenLane 2023.09.21) dosyasındaki
bayraklarla otomatik uygulanır:

```tcl
set ::env(QUIT_ON_TIMING_VIOLATIONS)  1
set ::env(QUIT_ON_HOLD_VIOLATIONS)    1
set ::env(QUIT_ON_SETUP_VIOLATIONS)   1
set ::env(QUIT_ON_TR_DRC)             1    ;# TritonRoute DRC
set ::env(QUIT_ON_MAGIC_DRC)          1
set ::env(QUIT_ON_ILLEGAL_OVERLAPS)   1
set ::env(QUIT_ON_LVS_ERROR)          1
set ::env(QUIT_ON_XOR_ERROR)          1
set ::env(QUIT_ON_UNMAPPED_CELLS)     1
set ::env(QUIT_ON_LONG_WIRE)          0
```

Dosyadaki on dört `QUIT_ON_*` bayrağından onu burada gösteriliyor; bir
bölümü (ör. `UNMAPPED_CELLS`, `TR_DRC`) sign-off'tan önceki aşamalara
(sentez, routing) aittir. Bu on bayrağın dokuzu açık, biri kapalı. Listeye
alınmayanlar: `ASSIGN_STATEMENTS` (0), `SYNTH_CHECKS` (1),
`LINTER_WARNINGS` (0), `LINTER_ERRORS` (1). Buradaki bayraklar, Bölüm
101.3'teki `QUIT_ON_LINTER_ERRORS` ile aynı ailedendir: her biri, değeri 1
iken ilgili kontrol geçilemezse akışı durdurur. Yani imzadan önce
geçilmesi gereken denetimlerin bir bölümü otomatik geç/kal ölçütüne
dönüşmüştür. Sonuçları değerlendirmek ve üretime gönderme kararını vermek
yine mühendisin işidir.

Hocanın deposundaki picorv32 `config.tcl` dosyası bu on bayraktan yalnızca
üçünü (TIMING, SETUP, HOLD) tanımlıyor; alıntıdaki öteki iki satır
yukarıdaki listede yer almayan linter bayraklarıdır. Beşi de varsayılan
değerindedir:

```tcl
set ::env(QUIT_ON_LINTER_WARNINGS)   0
set ::env(QUIT_ON_LINTER_ERRORS)     1
set ::env(QUIT_ON_TIMING_VIOLATIONS) 1
set ::env(QUIT_ON_SETUP_VIOLATIONS)  1
set ::env(QUIT_ON_HOLD_VIOLATIONS)   1
```

`QUIT_ON_MAGIC_DRC`, `QUIT_ON_LVS_ERROR` ve `QUIT_ON_XOR_ERROR` hiç
geçmiyor; yani varsayılan 1 değerinde kalıyorlar. Sign-off tarafında
gevşetme yok. Bölüm 101'de linter için yapılan `QUIT_ON_LINTER_ERRORS 0`
esnekliği, videodaki I2C tasarımı için geçici olarak kullanılıyor (Bölüm
101.8; `mbaykenar/caravel-test` deposundaki `config.json`); picorv32
`config.tcl` dosyasında (Bölüm 101.3) ve `mbaykenar/openlane-designs`
deposundaki I2C `config.tcl` dosyasında değer 1'dir. DRC ve LVS
denetimlerini açık tutmak yerinde bir tercihtir: DRC ihlali
üretilebilirliği, LVS hatası ise üretilen devrenin tasarlanan devre
olmasını riske atar. I2C örneğindeki gibi linter hatasında akışı
durdurmamak fiziksel denetimleri devre dışı bırakmaz; yine de linter
uyarıları işlevsel hatalara işaret edebilir ve DRC ile LVS bu tür hataları
yakalamaz.

Dosyanın kendi SIGNOFF başlığı altında yalnızca iki satır var:

```tcl
set ::env(RUN_CVC) 1
set ::env(RUN_IRDROP_REPORT) 1
```

İkisi de zaten varsayılan (`RUN_CVC` için Bölüm 108.1'deki nota
bakınız). Yani bu dosyada görülen sign-off ayarları (SIGNOFF başlığındaki
iki satır ve `QUIT_ON_*` bayrakları) OpenLane varsayılanlarından sapmıyor.
I2C tasarımının `mbaykenar/openlane-designs` deposundaki `config.tcl`
dosyasında ise IR düşümü raporu kapatılmıştır (`RUN_IRDROP_REPORT` 0).

## 108.3 Parazitik çıkarımı: zamanlama tablosunun son satırı ✔

Bölüm 103.6, 105.1 ve 106.6'da kurulan tablo burada tamamlanıyor:

| Aşama | Saat ağacının gecikmesi | Veri yolu kablo gecikmesi |
|---|---|---|
| Sentez sonrası | Ağaç yok | **Sıfır** |
| Yerleştirme sonrası | Ağaç yok | Tahmini |
| CTS sonrası | Gerçek ağaç, tahmini tel | Tahmini |
| **Sign-off (`parasitics_sta`)** | **Gerçek ağaç; kablo gecikmesi SPEF'ten** | **Çıkarılmış — SPEF'ten** |

Saat sütunu, ağacın o aşamada bilinen gecikmesidir. Setup ve hold raporlarının
bunu kullanması için SDC'de `set_propagated_clock` bulunmalıdır; bu akışta
yoktur ve etkisi en çok 0,04 ns'dir (Bölüm 106.6).

`RUN_SPEF_EXTRACTION` açıkken yönlendirilmiş layout'un geometrisinden
direnç ve kapasitans değerleri hesaplanıp `.spef` dosyalarına yazılıyor,
STA bunlarla yeniden çalışıyor. Bölüm 103'te sorulan soru — sentez sonrası
bol görünen slack routing sonrasında da korunur mu — bu adımın
raporlarından yanıtlanır. I2C tasarımı için yanıt evettir ✔: tipik köşede
setup payı sentez sonrasında 7,50 ns, sign-off'ta 7,42 ns'dir (saat periyodu 10 ns;
aşama aşama tablo Bölüm 103.6'da).

Bir de bu adım **çok köşeli** çalışıyor (Bölüm 103.4). `sta.tcl`
içindeki `-multi_corner` bayrağı devreye giriyor. Bölüm 95.6'daki 16
köşenin tamamı kullanılmaz: `multi_corner.tcl` üç kitaplığı okur
(tt_025C_1v80, ff_n40C_1v95, ss_100C_1v60) ve `run_parasitics_sta`
çözümlemeyi üç ara bağlantı köşesi (min, nom, max) için yineler; toplam
3 × 3 = 9 bileşim incelenir (OpenLane 2023.09.21). A çalıştırmasında
(Bölüm 97.6) bu dokuz bileşimin en kötü setup payları şöyle çıktı ✔:

| Ara bağlantı | Hızlı kitaplık (ff) | Tipik (tt) | Yavaş (ss) |
|---|---|---|---|
| min | 8,43 ns | 7,46 ns | 4,94 ns |
| nom | 8,39 ns | 7,42 ns | 4,88 ns |
| max | 8,36 ns | 7,37 ns | **4,82 ns** |

Hold payı her üç ara bağlantı köşesinde de hızlı kitaplıkta en küçüktür (0,28 ns). Zamanlama bayrakları
(`QUIT_ON_TIMING_VIOLATIONS`, `QUIT_ON_SETUP_VIOLATIONS`,
`QUIT_ON_HOLD_VIOLATIONS`) akışı yalnızca nominal ara bağlantı + tipik
kitaplık bileşimindeki ihlalde durdurur; öteki sekiz bileşimdeki ihlaller
raporlardan ayrıca denetlenmelidir (OpenLane 2023.09.21).

## 108.4 DRC: SKY130'da metaller ne kadar yaklaşabilir ✔

Videoda DRC, aynı katmandaki iki metalin birbirine ne kadar
yaklaşabileceğini ve kalınlıkları sınırlayan kurallarla, baskılı devre
kartlarındaki karşılığına benzetilerek anlatılıyor; sayı verilmiyor ○.
SKY130 için değerler PDK kural kitabındadır
(`docs/rules/periphery-rules.rst`):

| Kural | Açıklama | En küçük değer |
|---|---|---|
| `m1.1` | met1 en küçük genişliği | 0,140 µm |
| `m1.2` | met1–met1 en küçük aralığı | **0,140 µm** |
| `m2.1` / `m2.2` | met2 en küçük genişliği / aralığı | 0,140 µm |
| `m3.1` / `m3.2` | met3 en küçük genişliği / aralığı | 0,300 µm |
| `m4.1` / `m4.2` | met4 en küçük genişliği / aralığı | 0,300 µm |
| `m5.1` / `m5.2` | met5 en küçük genişliği / aralığı | **1,600 µm** |

Yani met1 ve met2'de kural 0,14 µm'dir. Üst katmanlarda en küçük genişlik
ve aralık büyüyor: met5'te 1,6 µm.

Bu tablo Bölüm 104.7'deki PDN sayılarının bir kısmını da açıklıyor. Yatay
şeritler met5'tedir; `FP_PDN_HWIDTH` ve `FP_PDN_CORE_RING_HWIDTH`
değerlerinin 1,6 µm olması met5'in izin verdiği en küçük genişliğe denk
gelir. Dikey şeritler (`FP_PDN_VWIDTH`, `FP_PDN_CORE_RING_VWIDTH`)
met4'tedir; met4'ün en küçük genişliği 0,30 µm olduğundan oradaki 1,6 µm
kuralın zorladığı bir alt sınır değildir.

Katman yükseldikçe metalin kalınlaşması ve en küçük boyutların büyümesi
standart bir yaklaşım — üst katmanlar uzun mesafeli güç ve saat
dağıtımı için, alt katmanlar yoğun yerel bağlantılar için.

## 108.5 LVS neyi neyle karşılaştırıyor ✔

Videoda LVS iki adımda anlatılıyor: önce layout'tan bir netlist çıkarılır
(extraction), sonra bu netlist tasarımın kendi netlist'iyle karşılaştırılır ○.
Kaynak kod da tam olarak bunu yapıyor (`flow.tcl` satır 75–87, kısaltılmış):

```tcl
proc run_lvs_step {{ lvs_enabled 1 }} {
    if { $lvs_enabled && $::env(RUN_LVS) } {
        run_magic_spice_export     ;# 1. layout'tan SPICE çıkar (Magic)
        run_lvs                    ;# 2. çıkarılanı netlist'le karşılaştır (Netgen)
    }
}
```

Ayrıntılar şöyle:

1. **Magic**, layout'tan devreyi tersine çıkarıp bir SPICE netlist'i
   üretiyor (`run_magic_spice_export`; varsayılan ayarda çıkarım GDS
   dosyasından değil, DEF/LEF görünümünden yapılır: `MAGIC_EXT_USE_GDS` 0,
   OpenLane 2023.09.21).
2. **Netgen**, bu SPICE'ı tasarımın kendi netlist'iyle karşılaştırıyor.
   Bu, Yosys'in ham çıktısı değil, fiziksel adımlardan sonraki netlist'tir.

A çalıştırmasında Netgen iki tarafta da 797 eleman ve 809 net buldu ve
raporu şu satırla bitirdi ✔: `Circuits match uniquely.`

İkinci adımda kullanılan netlist **güç bağlantılı (powered) olandır** —
Bölüm 105.7'de anlatılan `.pnl.v`. Sebebi şu: layout'tan çıkarılan devrede
güç bağlantıları vardır, bu yüzden karşılaştırılacak netlist'te de
bulunmaları gerekir (hocanın bu konudaki tecrübesi Bölüm 108.8'dedir). Güç
bağlantısı unutulmuş bir makro sentezden ve yönlendirmeden hata vermeden
geçebilir; bağlantı iki taraftan yalnızca birinde eksikse LVS bunu
uyuşmazlık olarak bildirir. Eksiklik iki tarafta da aynıysa karşılaştırma
bunu göstermeyebilir.

## 108.6 Anten kontrolü: onarım daha önce yapılıyor ✔

Sign-off listesinin son adımı `antenna_check`, ama Bölüm 107.1'de
görüldüğü gibi **anten onarımı routing sırasında yapılıyor**:

| Aşama | Ne oluyor |
|---|---|
| Routing (Bölüm 107) | `io_diode_insertion`, `heuristic_diode_insertion`, `GRT_REPAIR_ANTENNAS` |
| Sign-off (bu bölüm) | `run_antenna_check` — kalan ihlal var mı diye bakar |

Routing satırındaki üç mekanizmadan varsayılan ayarlarda (OpenLane
2023.09.21) yalnızca `GRT_REPAIR_ANTENNAS` etkindir (1).
`io_diode_insertion` adımını yöneten `DIODE_ON_PORTS` none,
`heuristic_diode_insertion` adımını yöneten
`RUN_HEURISTIC_DIODE_INSERTION` ise 0'dır (Bölüm 107).

Yani sign-off'taki anten kontrolü bir onarım değil, bir teftiş.
`checkers.tcl` dosyasındaki on dört `QUIT_ON_*` bayrağı arasında anten
ihlaline ait olan yoktur (Bölüm 108.2); sonuç için bu adımın raporuna
bakılmalıdır. Kitap için çalıştırılan A akışında tam da bu oldu ✔: akış
`[SUCCESS]: Flow complete.` iletisiyle bitti, ama `reports/signoff/` altındaki anten
raporunda iki ihlal vardı (`output27` ve `output28` tamponlarının
girişlerinde, met1'de; oran sınırın 1,32 ve 1,19 katı). Aynı tasarımın küçük
çekirdekli B çalıştırmasında ihlal çıkmadı. Bu ayrım önemlidir, çünkü anten ihlali sign-off'ta çıkarsa çözüm
sign-off ayarlarında değil, routing parametrelerinde (`GRT_ANT_ITERS`,
`DIODE_ON_PORTS`, `RUN_HEURISTIC_DIODE_INSERTION`) aranır.

Videoda anten etkisi, ucu boşta kalan bir telin anten gibi etrafa yayın
yapması ve sinyal bütünlüğünü bozması olarak anlatılıyor ○. Bu denetimin
baktığı etki başkadır ve çip çalışırken değil, üretilirken ortaya çıkar ✔.
SKY130 kural kitabı da kuralı böyle tanımlar: aşındırma sırasında plazmaya
açık kalan bağlantı alanının, elektriksel olarak bağlı olduğu kapı alanına
oranı sınırlanır (`docs/rules/antenna.rst`). Plazma
işlemleri uzun metal parçalarda yük biriktirir; bir transistör kapısına
bağlı metal henüz bir diyota veya difüzyona bağlı değilse biriken yük kapı
oksidine zarar verebilir. Risk, metal alanının kapı alanına oranıyla
artar. Diyot eklemek bu yükün kapı oksidi yerine diyot üzerinden alttaşa
boşalmasını sağlar. sky130'da kullanılan hücre `sky130_fd_sc_hd__diode_2`
(PDK yapılandırmasındaki `DIODE_CELL` değişkeni).

## 108.7 OpenLane'de electromigration analizi yok ✔

Videoda sign-off denetimleri anlatılırken elektro-göç (electromigration) de
sayılıyor ○; hoca bunu OpenLane'in yaptığını söylemiyor, konuyu genel olarak
tanıtıyor. Elektro-göç, yüksek akım yoğunluğunun metal atomlarını zamanla sürükleyerek hatlarda
kopmaya ya da kısa devreye yol açabilmesidir. Sektörde bu analiz gerçekten
sign-off'un parçasıdır, ama **OpenLane bu analizi yapmıyor.**

`2023.09.21` sürümünün tamamında "electromigration" geçen tek bir dosya
yok. Sign-off adımları arasında da böyle bir kontrol bulunmuyor
(Bölüm 108.1'deki yedi adım).

Buradan şu uyarı çıkar: **temiz bir
OpenLane sign-off'u, ticari akışlardaki sign-off ile aynı kapsamda
değildir.** Yapılmayanlardan bazıları:

- Elektro-göç (akım yoğunluğu) analizi
- Termal analiz (çip üzerindeki ısı dağılımı; STA'nın sıcaklık
  köşelerinden ayrıdır)
- Gürültü / crosstalk analizi (`ccsnoise` kütüphaneleri var ama akışta
  kullanılmıyor)
- Formal eşdeğerlik kontrolü (`LEC_ENABLE` var ama varsayılan kapalı)

Gerilim düşümü (IR drop) tarafında yalnızca statik bir rapor var:
`RUN_IRDROP_REPORT` (2023.09.21 sürümünde varsayılan 1). Bu rapor gerilim
düşümünü gösterir; akım yoğunluğuna bağlı ömür analizi değildir. Daha
erken aşamadaki `FP_PDN_IRDROP` değişkeni bu sürümün belgesinde
kaldırılmış olarak işaretlidir.

## 108.8 Hocanın LVS tecrübesi ◐

Hoca OpenLane'de LVS hatasını en çok güç bağlantılarında aldığını
anlatıyor ○: bazen standart hücreler güce bağlanmamış oluyor, bazen
makronun güç pinlerini Verilog'da bağlamayı unutuyor ya da makroyu yanlış
örnekliyor, bazen de bir yapılandırma parametresi yanlış giriliyor. Önerisi,
LVS raporlarını okumak.

Unutulmuş bir güç bağlantısı sentez ve routing'de görünmeyebilir. Nedeni şu: sentez
çıktısı olan mantık netlist'i güç bağlantısı taşımaz (Bölüm 105.7'deki `.nl.v`
"unpowered" dosyası) ve sentez güç bağlantılarının doğruluğunu denetlemez,
routing de sinyalleri bağlar. Makronun güç bağlantısının netlist ile
layout arasında karşılaştırılarak sınandığı başlıca adım LVS'dir; daha
erken aşamada yalnızca kısmi bir denetim vardır.

`FP_PDN_CHECK_NODES` (OpenLane 2023.09.21'de varsayılan 1) kısmi bir erken
uyarı sağlıyor — PDN'nin tüm düğümlere ulaşıp ulaşmadığını floorplan'da
kontrol ediyor. Ancak bu denetim, makro pin bağlantılarının LVS'de
sınanmasının yerini tutmaz.

Hocanın `mbaykenar/openlane-designs` deposunun README dosyası da LVS
hatasında önce unutulmuş bir güç bağlantısından kuşkulanılmasını önerir ✔:
makrolar için `FP_PDN_MACRO_HOOKS` ve makronun kara kutu Verilog
dosyasındaki güç pinleri, standart hücreler için `FP_PDN_ENABLE_RAILS`
denetlenir.

## 108.9 Gerçek bir sign-off'un sonuçları ✔

Hocanın I2C tasarımı kitap için baştan sona çalıştırıldı (Bölüm 97.6).
`2023.09.21` sürümünün yedi sign-off adımının verdiği sonuçlar:

| Denetim | A çalıştırması (300 × 300 µm) | B çalıştırması (`relative`, %45) |
|---|---|---|
| En kötü setup payı (max, yavaş köşe) | 4,82 ns | 4,71 ns |
| En kötü hold payı (hızlı köşe) | 0,28 ns | 0,28 ns |
| IR düşümü | dosyada kapalı | 0,24 mV |
| Magic ile KLayout GDS'leri arasında XOR farkı | 0 | 0 |
| LVS | temiz | temiz |
| Magic DRC ihlali | 0 | 0 |
| Anten ihlali | **2** | 0 |

Aynı tasarım `2024.01.12` sürümünde de iki ayarla çalıştırıldı; orada
varsayılan olarak açık olan KLayout DRC dahil bütün denetimler temiz çıktı,
300 × 300 µm'lik çalışmada anten ihlali yine kaldı (5).

Bu tabloyu okurken iki şey unutulmamalıdır. Birincisi, "temiz" sonuç
OpenLane'in yaptığı denetimler için geçerlidir; 108.7'deki eksikler
yerinde durur. İkincisi, bu sonuçlar tasarımın **üretilebilir** olduğunu
gösterir, **doğru çalıştığını** göstermez: bu denetimlerin hiçbiri I2C
protokolüne bakmaz.

## 108.10 Bu bölümün sınırları ◐

108.3, 108.5, 108.6 ve 108.9'daki sayılar kitap için çalıştırılan OpenLane
akışlarından alınmıştır (Bölüm 97.6). Öteki bilgiler videoya (Çip Tasarımı,
Ders 12), hocanın depolarındaki yapılandırma dosyalarına, OpenLane
2023.09.21 kaynak koduna, SKY130 PDK yapılandırmasına ve kural kitabına
dayanır. Hocanın 108.8'deki LVS hatası yeniden üretilmemiştir ○.
