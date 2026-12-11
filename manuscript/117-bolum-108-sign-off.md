# Bölüm 108 — Sign-off

Ders 11 çipin inşasını bitirdi. Sign-off o inşayı denetliyor: üretilebilir
mi, kod ile layout aynı devre mi, fabrikanın kuralları çiğnenmiş mi.

Video baştan sona teorik — ekranda terminal, log ya da GUI yok. Bu
bölüm o teoriyi OpenLane'in gerçekte çalıştırdığı adımlarla eşleştiriyor.

## 108.1 Sign-off aşamaları ✔

`flow.tcl`, satır 189–195. Akışın son yedi adımı:

| # | Adım adı | Yaptığı iş | Araç |
|---|---|---|---|
| 1 | `parasitics_sta` | Parazitik çıkarımı + çok köşeli STA | OpenRCX + OpenSTA |
| 2 | `irdrop` | Gerilim düşümü analizi | OpenROAD (PDN) |
| 3 | `gds_magic` | GDSII üretimi | Magic |
| 4 | `gds_klayout` | İkinci GDSII + XOR karşılaştırması | KLayout |
| 5 | `lvs` | Layout ile şematik karşılaştırması | Magic (çıkarım) + Netgen |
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

Dikkat: **KLayout DRC varsayılan olarak kapalı.** DRC'yi yapan Magic.
KLayout ikinci bir GDS üretip Magic'inkiyle XOR karşılaştırması yapıyor —
iki bağımsız aracın aynı layout'u aynı şekilde yorumlayıp yorumlamadığını
sınayan bir çapraz kontrol.

## 108.2 "İmza atmak" kod tarafında ne demek ✔

Hocanın anlattığı tarihsel anekdot — mühendisin kâğıda kalemle imza
atması — bugün `configuration/checkers.tcl` dosyasındaki bayraklar
kümesine dönüşmüş durumda:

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

Dokuzu açık, biri kapalı. Bu liste kitabın önceki bölümlerindeki
`QUIT_ON_LINTER_ERRORS` (Bölüm 101.3) ile aynı ailedendir: her biri "bu
kontrolü geçemezsen akışı durdur" demek. Yani imza artık insanın değil,
akışın kendisinin attığı bir şey.

Hocanın deposundaki `config.tcl` bu on bayraktan yalnızca dördünü
tanımlıyor ve hepsini varsayılan yönde bırakıyor:

```tcl
set ::env(QUIT_ON_LINTER_WARNINGS)   0
set ::env(QUIT_ON_LINTER_ERRORS)     1
set ::env(QUIT_ON_TIMING_VIOLATIONS) 1
set ::env(QUIT_ON_SETUP_VIOLATIONS)  1
set ::env(QUIT_ON_HOLD_VIOLATIONS)   1
```

`QUIT_ON_MAGIC_DRC`, `QUIT_ON_LVS_ERROR` ve `QUIT_ON_XOR_ERROR` hiç
geçmiyor; yani varsayılan 1 değerinde kalıyorlar. Sign-off tarafında
gevşetme yok — Ders 5'te linter için yapılan `QUIT_ON_LINTER_ERRORS 0`
esnekliği (Bölüm 101.8) buraya taşınmamış. Bu doğru bir tercih:
linting'i atlamak üretilebilirliği etkilemez, DRC veya LVS'yi atlamak
etkiler.

Dosyanın kendi SIGNOFF başlığı altında yalnızca iki satır var:

```tcl
set ::env(RUN_CVC) 1
set ::env(RUN_IRDROP_REPORT) 1
```

İkisi de zaten varsayılan. Yani sign-off davranışının tamamı OpenLane'in
kendi varsayılanlarına bırakılmış.

## 108.3 Parazitik çıkarımı: zamanlama tablosunun son satırı ✔

Bölüm 103.6, 105.1 ve 106.6'da kurduğum tablo burada tamamlanıyor:

| Aşama | Saat gecikmesi | Veri yolu kablo gecikmesi |
|---|---|---|
| Sentez sonrası | İdeal | **Sıfır** |
| Yerleştirme sonrası | İdeal | Tahmini |
| CTS sonrası | Gerçek ağaç | Tahmini |
| **Sign-off (`parasitics_sta`)** | **Gerçek** | **Gerçek — SPEF'ten** |

`RUN_SPEF_EXTRACTION` açıkken layout'tan gerçek direnç ve kapasitans
değerleri çıkarılıp `.spef` dosyalarına yazılıyor, STA bunlarla
yeniden çalışıyor. Ders 7'de sorduğum soru — "sentez sonrası bol slack
routing sonrası da durur mu" — cevabını burada buluyor.

Bir de bu adım **çok köşeli** çalışıyor (Bölüm 103.4). `sta.tcl`
içindeki `-multi_corner` bayrağı devreye giriyor; Bölüm 95.6'daki 16
zamanlama köşesi ilk kez burada tam olarak kullanılıyor.

## 108.4 DRC: "1 mikron" değil, 0,14 mikron ✔

Videoda DRC örneği olarak "iki metal çizgi birbirine en fazla 1 mikron
yaklaşabilir" deniyor. Örnek olarak verilmiş bir rakam ama mertebe
yanlış; gerçek değerler PDK kural kitabında duruyor
(`docs/rules/periphery-rules.rst`):

| Kural | Açıklama | Değer |
|---|---|---|
| `m1.1` | metal1 genişliği | 0,140 µm |
| `m1.2` | metal1–metal1 aralığı | **0,140 µm** |
| `m2.1` / `m2.2` | metal2 genişlik / aralık | 0,140 µm |
| `m3.1` / `m3.2` | metal3 genişlik / aralık | 0,300 µm |
| `m4.1` / `m4.2` | met4 genişlik / aralık | 0,300 µm |
| `m5.1` / `m5.2` | met5 genişlik / aralık | **1,600 µm** |

Yani alt katmanlarda kural 0,14 µm — videodaki rakamın yedide biri.
Üst katmanlarda ise kural gevşiyor: met5'te 1,6 µm.

Bu tablo Bölüm 104.7'deki PDN sayılarını da açıklıyor. PDK'nin
`FP_PDN_VWIDTH` ve `FP_PDN_CORE_RING_VWIDTH` değerlerinin **tam 1,6 µm**
olması tesadüf değil: met5'in izin verdiği en küçük genişlik bu.

Katman yükseldikçe metalin kalınlaşması ve kuralların gevşemesi
standart bir yaklaşım — üst katmanlar uzun mesafeli güç ve saat
dağıtımı için, alt katmanlar yoğun yerel bağlantılar için.

## 108.5 LVS neyi neyle karşılaştırıyor ✔

Videoda LVS "Yosys'in ürettiği netlist ile OpenROAD'un çizdiği GDS"in
karşılaştırılması olarak anlatılıyor. Doğru fikir, ama zincir bir adım
daha uzun (`flow.tcl` satır 75–87):

```tcl
proc run_lvs_step {{ lvs_enabled 1 }} {
    if { $lvs_enabled && $::env(RUN_LVS) } {
        run_magic_spice_export     ;# 1. layout'tan SPICE çıkar (Magic)
        run_lvs                    ;# 2. çıkarılanı netlist'le karşılaştır (Netgen)
    }
}
```

Yani karşılaştırma doğrudan GDS ile değil:

1. **Magic**, layout'tan devreyi tersine çıkarıp bir SPICE netlist'i
   üretiyor (`run_magic_spice_export`).
2. **Netgen**, bu SPICE'ı tasarımın kendi netlist'iyle karşılaştırıyor.

İkinci adımda kullanılan netlist **güçlü (powered) olan** — Bölüm 105.7'de anlattığım `.pnl.v`. Sebebi tam da hocanın anlattığı LVS
tecrübesi: layout'tan çıkarılan devrede güç bağlantıları vardır, bu
yüzden karşılaştırılacak netlist'te de bulunmaları gerekir. Güç
bağlantısı unutulmuş bir makro, sentezi ve yönlendirmeyi sorunsuz
geçer ama LVS'de yakalanır — çünkü LVS ilk kez iki tarafta da güç
görmeyi bekleyen kontroldür.

## 108.6 Anten kontrolü: onarım daha önce yapılıyor ✔

Sign-off listesinin son adımı `antenna_check`, ama Bölüm 107.1'de
gördüğümüz gibi **anten diyotları routing sırasında ekleniyor**:

| Aşama | Ne oluyor |
|---|---|
| Routing (Ders 11) | `io_diode_insertion`, `heuristic_diode_insertion`, `GRT_REPAIR_ANTENNAS` |
| Sign-off (Ders 12) | `run_antenna_check` — kalan ihlal var mı diye bakar |

Yani sign-off'taki anten kontrolü bir onarım değil, bir teftiş. Bu
ayrım kitapta önemli çünkü anten ihlali sign-off'ta çıkarsa çözüm
sign-off ayarlarında değil, routing parametrelerinde (`GRT_ANT_ITERS`,
`DIODE_ON_PORTS`, `RUN_HEURISTIC_DIODE_INSERTION`) aranır.

Anten etkisinin fiziği hocanın anlattığı gibi: üretim sırasında plazma
işlemleri uzun metal parçalarda yük biriktirir; o metal henüz bir
diyota veya difüzyona bağlı değilse yük kapı oksidini deler. Diyot
eklemek bu yükün toprağa akmasını sağlıyor. sky130'da kullanılan hücre
`sky130_fd_sc_hd__diode_2` (Bölüm 104.6'daki `DIODE_CELL`).

## 108.7 OpenLane'de electromigration analizi yok ✔

Videodaki sign-off listesinde elektro-göç de sayılıyor. Sektörde doğru,
ama **OpenLane bu analizi yapmıyor.**

`2023.09.21` sürümünün tamamında "electromigration" geçen tek bir dosya
yok. Sign-off adımları arasında da böyle bir kontrol bulunmuyor
(Bölüm 108.1'deki yedi adım).

Bu, kitabın okuyucusuna verilmesi gereken bir uyarı: **temiz bir
OpenLane sign-off'u, ticari akışlardaki sign-off ile aynı kapsamda
değildir.** Yapılmayanlardan bazıları:

- Elektro-göç (akım yoğunluğu) analizi
- Sıcaklık analizi
- Gürültü / crosstalk analizi (`ccsnoise` kütüphaneleri var ama akışta
  kullanılmıyor)
- Formal eşdeğerlik kontrolü (`LEC_ENABLE` var ama varsayılan kapalı)

IR drop tarafında bir şey var ama sınırlı: `FP_PDN_IRDROP` (varsayılan
1, Bölüm 104.3'teki floorplan listesinde) ve `RUN_IRDROP_REPORT`
(varsayılan 1). Bu statik bir gerilim düşümü raporu; akım yoğunluğuna
bağlı ömür analizi değil.

## 108.8 Hocanın LVS tecrübesi ○

Videodaki en öğretici anekdot: makro eklerken Verilog'da güç pinlerini
bağlamayı unutması, tasarımın sentez ve routing'i sorunsuz geçmesi, LVS'nin
yakalaması.

Bunun neden böyle olduğu Bölüm 108.5'ten çıkıyor: sentez güç pinlerini
hiç görmez (Bölüm 105.7'deki `.nl.v` "unpowered" dosyası), routing de
sinyalleri bağlar. Güç bağlantısı ilk kez LVS'de iki taraftan
karşılaştırılır. Akışta güç bağlantısını denetleyen başka bir adım yok.

`FP_PDN_CHECK_NODES` (varsayılan 1, Bölüm 104.3) kısmi bir erken uyarı
sağlıyor — PDN'nin tüm düğümlere ulaşıp ulaşmadığını floorplan'da
kontrol ediyor. Ama makronun kendi pin bağlantısını denetlemiyor.

## 108.9 Bu bölümde neyi üretemedim ◐

Sign-off Magic, Netgen, KLayout ve OpenROAD gerektiriyor; hiçbiri bu
ortamda yok. Doğrulamalar OpenLane kaynağı ve SKY130 kural kitabı
üzerinden yapıldı.

Üretilemeyen: gerçek DRC/LVS raporları, `.spef` dosyası, IR drop
raporu ve XOR sonucu. Video zaten sayısal sonuç içermediği için bu
bölümde ○ ile işaretlenecek pek bir şey yok — asıl kayıp, kitabın
ilerideki bölümlerinde bu raporların örneğini gösterememek.
