# Bölüm 105 — Placement

Floorplan, sınırları ve güç ağını kurdu; placement o boşluğa asıl mantık hücrelerini diziyor.
Videonun (Ders 9) ilk on dakikası çoğunlukla slayt, kalanı OpenROAD GUI ve dosya incelemesi, sonunda kısa bir slayt bölümü.
Bu bölümde videodan aktarılan ifadeler dersin transkriptiyle karşılaştırılmıştır.

## 105.1 `run_placement` adımları ✔

Bu bölümdeki satır numaraları ve varsayılan değerler OpenLane 2023.09.21 içindir.

`scripts/tcl_commands/placement.tcl`, satır 161 (sadeleştirilmiş; Türkçe yorumlar eklenmiştir):

```tcl
proc run_placement {args} {
    if { $::env(PL_RANDOM_GLB_PLACEMENT) } {
        random_global_placement          ;# çok küçük tasarımlar için
    } else {
        global_placement_or              ;# 1. global yerleştirme (OpenROAD), sonunda STA
    }
    run_resizer_design                   ;# 2. optimizasyon (resizer)
    detailed_placement_or                ;# 3. detaylı yerleştirme
    scrot_klayout ...
    run_sta -pre_cts -estimate_placement ;# 4. yerleşim sonrası STA
}
```

Global yerleştirme hücrelere, kablo uzunluğunu ve yoğunluğu gözeterek yaklaşık konumlar verir; hücreler henüz satırlara tam oturmaz, çakışmalar kalabilir.
Resizer tampon ekler ve hücre boyutlarını değiştirir.
Detaylı yerleştirme hücreleri satır ve site ızgarasına oturtup çakışmaları giderir.

Videoda sıra şöyle anlatılıyor: global yerleştirme, STA, resizer, detaylı yerleştirme, yine STA.
Kaynak kod bu sırayı doğruluyor ✔: `run_sta` hem `global_placement_or` yordamının sonunda (satır 35) hem de `run_placement`'ın sonunda (satır 182) çağrılır.
İkisi de Bölüm 103'e doğrudan bağlanıyor, çünkü STA burada **tahmini kablo gecikmeleriyle** çalışıyor (`-estimate_placement`).

Bölüm 103.6'da sentez sonrası SDF'de bütün `(INTERCONNECT ...)`
satırlarının sıfır olduğu görülmüştü — sebebi hücrelerin koordinatı
olmamasıydı.
Burada koordinatlar belirlendi; OpenROAD hücreler arasındaki mesafeden kablo direncini ve kapasitansını **kestirebiliyor**, içindeki OpenSTA da kablo gecikmesini bu kestirimle hesaplıyor.
Henüz yönlendirilmiş kablo geometrisine dayanmıyor (o, yönlendirme sonrasında SPEF ile gelecek), ama sıfır da değil.
Akış boyunca zamanlama tahmininin üç ana kademesi:

| Aşama | Kablo gecikmesi |
|---|---|
| Sentez sonrası | Sıfır |
| Yerleştirme sonrası | Tahmini (`PL_ESTIMATE_PARASITICS`, varsayılan 1) |
| Detaylı yönlendirme sonrası | Yönlendirilmiş geometriden çıkarılan parazitiklerle (SPEF) hesaplanan |

## 105.2 Resizer ne yapıyor ✔

`run_resizer_design`, `PL_RESIZER_DESIGN_OPTIMIZATIONS` açıkken (varsayılan
1) çalışıyor ve tasarıma **hücre ekliyor.**
İlgili varsayılanlar aşağıdadır; zamanlama satırları yerleştirmede değil, CTS sonrasında çalışan `run_resizer_timing` adımında kullanılır (Bölüm 106):

| Değişken | Varsayılan | İşlevi | Kullanıldığı adım |
|---|---|---|---|
| `PL_RESIZER_DESIGN_OPTIMIZATIONS` | 1 | Tasarım kuralı düzeltmeleri (slew, kapasitans) | Yerleştirme (`run_resizer_design`) |
| `PL_RESIZER_TIMING_OPTIMIZATIONS` | 1 | Setup/hold onarımı (tampon ekleme ve yeniden boyutlandırma) | CTS sonrası (`run_resizer_timing`, `cts.tcl`) |
| `PL_RESIZER_BUFFER_INPUT_PORTS` | 1 | Giriş portlarına tampon | Yerleştirme (`run_resizer_design`) |
| `PL_RESIZER_BUFFER_OUTPUT_PORTS` | 1 | Çıkış portlarına tampon | Yerleştirme (`run_resizer_design`) |
| `PL_RESIZER_MAX_SLEW_MARGIN` | 20 | Slew sınırında %20 pay | Yerleştirme (`run_resizer_design`) |
| `PL_RESIZER_MAX_CAP_MARGIN` | 20 | Kapasitans sınırında %20 pay | Yerleştirme (`run_resizer_design`) |
| `PL_RESIZER_HOLD_SLACK_MARGIN` | 0,1 ns | Hold payı | CTS sonrası (`run_resizer_timing`, `cts.tcl`) |
| `PL_RESIZER_SETUP_SLACK_MARGIN` | 0,05 ns | Setup payı | CTS sonrası (`run_resizer_timing`, `cts.tcl`) |
| `PL_RESIZER_SETUP_MAX_BUFFER_PERCENT` | 50 | Setup onarımında eklenebilecek tampon üst sınırı (tasarımdaki hücre örneği sayısının yüzdesi) | CTS sonrası (`run_resizer_timing`, `cts.tcl`) |

Bunun hücre sayısına yansıyan bir sonucu var. Kitap için çalıştırılan akışta (B çalıştırması, Bölüm 97.6) DEF dosyalarındaki bileşen sayıları adım adım şöyle değişti ✔:

| Adım sonrası | Mantık hücresi | Tap | Decap (endcap dahil) | Fill | Toplam bileşen |
|---|---|---|---|---|---|
| Floorplan | 739 | 297 | 104 | 0 | 1.140 |
| Yerleştirme | 769 | 297 | 104 | 0 | 1.170 |
| CTS | 786 | 297 | 104 | 0 | 1.187 |
| Yönlendirme | 788 | 297 | 1.018 | 413 | 2.516 |

Yerleştirmede eklenen 30 hücre, resizer'ın giriş portlarına koyduğu 18 ve çıkış portlarına koyduğu 12 tampondur.
Aynı adımda 669 hücrenin sürücü gücü de değiştirilmiştir; bu, alanı değiştirir, hücre sayısını değiştirmez.
CTS'nin eklediği 17 hücre saat ağacının tamponlarıdır (Bölüm 106), yönlendirmedeki iki hücre anten diyotudur (Bölüm 107.1).

Videoda hoca hücre sayısını tam anımsamadığını belli ederek "1.000'e yakındı sanki" diyor ○.
Bu, 769 mantık hücresinden fazla, 1.170 bileşenden azdır; kesin bir sayı olarak okunmamalıdır.

## 105.3 `PL_TARGET_DENSITY 0.55` varsayılan formülün verdiği değerle aynı ◐

Çekirdek doluluğu, hücrelerin toplam alanının çekirdek alanına oranıdır.
Hedef yoğunluk (`PL_TARGET_DENSITY`) ise global yerleştirmenin çekirdeğin her yerel bölgesinde izin verdiği doluluk düzeyidir: büyüdükçe hücreler sıkışır, küçüldükçe çekirdeğe yayılır.
Videoda hedef yoğunluk 0,55 olarak
veriliyor; hoca `FP_CORE_UTIL`'in 45 olduğunu, yoğunluğu da kendisinin 0,55 seçtiğini söylüyor ○. Hocanın picorv32 ve I2C `config.tcl` dosyaları da aynı değeri taşıyor:

```tcl
set ::env(FP_CORE_UTIL) 45
set ::env(PL_TARGET_DENSITY) 0.55
```

OpenLane bu değişken tanımlanmadığında onu **kendisi hesaplıyor**
(`scripts/tcl_commands/all.tcl`, 731–732. satırlar):

```tcl
if { ![info exists ::env(PL_TARGET_DENSITY)] } {
    set ::env(PL_TARGET_DENSITY) \
        [expr ($::env(FP_CORE_UTIL) + 10.0 + (5 * $::env(GPL_CELL_PADDING))) / 100.0]
}
```

Hücre dolgusunun (`GPL_CELL_PADDING`, PDK yapılandırmasından gelir; open_pdks'in OpenLane 2023.09.21'de sabitlenen `dd7771c384ed` sürümündeki `sky130_fd_sc_hd/config.tcl` dosyasında 0'dır) derste kullanılan PDK sürümünde de sıfır olduğu varsayılırsa `FP_CORE_UTIL = 45` için:

```
(45 + 10 + 0) / 100 = 0,55
```

0,55 bu varsayımla formülün verdiği değerle aynıdır ✔.
Hoca bu değeri seçtiğini söylerken ekrandaki OpenLane belgesinin kuralını okuyor: çok küçük olmayan tasarımlarda hedef yoğunluk `FP_CORE_UTIL`'in yüzde bir ile beş üzerinde seçilir (`hardening_macros.md`, "`FP_CORE_UTIL` + 1~5%") ✔.
Kaynak koddaki varsayılan on puan eklediği için belgedeki öneriden daha geniş bir pay bırakır; 0,55 de bu varsayılana denk gelir.
Hocanın bu iki dosyasında `FP_SIZING` absolute olduğundan çekirdek 45'e göre
değil, `DIE_AREA`'ya göre boyutlanır (Bölüm 104.3); videodaki çalıştırmalarda ise çekirdek `FP_CORE_UTIL` ile değişiyor (105.10).

Dolgu sıfırken formül, hedef yoğunluğu `FP_CORE_UTIL` değerinden on puan fazla seçiyor (her dolgu birimi beş puan daha ekler).
`FP_SIZING` absolute iken bu değer çekirdeğin gerçek doluluğunu göstermeyebilir.
Kaynak kod bu on puanın gerekçesini açıklamıyor.
Olası bir neden, yerleştiriciye doluluğun üzerinde hareket payı bırakmak ve resizer'ın ekleyeceği tamponlara yer açmaktır ◐.

> **Pratik sonuç** ◐
> `FP_SIZING` relative iken `FP_CORE_UTIL` değiştirilirse `PL_TARGET_DENSITY` de formüle göre güncellenmeli ya da hiç tanımlanmayıp OpenLane'e bırakılmalıdır.
> `FP_SIZING` absolute iken gerçek doluluğu `DIE_AREA` belirler; hedef
> yoğunluk bu doluluğun altında olmamalıdır.

## 105.4 Yoğunluk neden 1,0 olamaz ◐

Videoda %100 yoğunluğun neredeyse olanaksız olduğu söyleniyor; hoca kendisinin 0,70–0,75'e kadar denediğini ekliyor ○.
Ulaşılabilecek doluluk tasarıma bağlıdır.
Kitap için aynı tasarım, `FP_SIZING` relative iken artan `FP_CORE_UTIL` değerleriyle akıştan geçirildi (2023.09.21 sürümü; hedef yoğunluk `FP_CORE_UTIL` + 10 puan) ✔:

| `FP_CORE_UTIL` | `PL_TARGET_DENSITY` | Çekirdek (µm) | Detaylı yönlendirmede ihlal sayısı, tur tur | Sonuç |
|---|---|---|---|---|
| 60 | 0,70 | 124,20 × 122,40 | 984 → 422 → 384 → 103 → 15 → 0 | DRC ve LVS temiz |
| 70 | 0,80 | 115,00 × 114,24 | 1.007 → 505 → 460 → 249 → 57 → 26 → 0 | DRC ve LVS temiz |
| 80 | 0,90 | 107,64 × 106,08 | 1.283 → 633 → 724 → 382 → 119 → 23 → 15 → 7 → 0 | DRC ve LVS temiz |
| 90 | 1,00 | 101,20 × 100,64 | 2.666 → 1.804 → 1.580 → 1.147 → 990 → 812 → 588 → 428 → 376 → 360 → 211 | Hocanın 10 turluk `DRT_OPT_ITERS` sınırına gelindi, 211 ihlal kaldı; akış durdu |

Yani bu küçük tasarım, hocanın denediği 0,70–0,75'in üzerinde de yönlendirilebildi, ama bir sınırla: %80'e kadar her deneme temiz bitti, %90'da yönlendirici ihlalleri temizleyemedi.
Sıkışmanın bedeli tur sayısında ve kablo boyunda da görülüyor: toplam kablo %80'de 23,1 mm iken %90'da 36,2 mm'ye çıktı, çünkü yollar dolanmak zorunda kaldı.
Aşağıdaki etkenler, yerleştirme sonunda ulaşılan doluluğun neden pratikte 1,0'a yaklaştırılamadığını açıklar:

- Satırlara düzenli aralıklarla **tap hücreleri** giriyor (`FP_TAPCELL_DIST` 13; dama düzeni nedeniyle iç satırlarda 26 µm'de bir, Bölüm 104.6) — bu alan mantığa kapalı.
- Floorplan'da satır uçlarına konan **endcap** hücreleri yer kaplıyor (`sky130_fd_sc_hd`'de bu iş için `decap_3` kullanılır, `FP_ENDCAP_CELL`).
- **Resizer** tampon ekliyor (Bölüm 105.2).
- `GPL_CELL_PADDING` sıfırdan büyükse global yerleştirme her hücrenin yanında o kadar site genişliğinde dolgu bırakıyor.
- Hücreler sıkıştıkça birim alana düşen pin ve bağlantı sayısı artar; pinlere erişim zorlaşır ve hücrelerin üzerindeki metal katmanlarda yönlendirme izleri yetmeyebilir.

Son madde, hocanın congestion (yönlendirme tıkanıklığı: bir bölgede gereken yönlendirme izlerinin eldeki izleri aşması) tavsiyesinin temelidir (Bölüm 105.5).
Bunların dışındaki decap hücreleri ve fill hücreleri sonradan, yönlendirme aşamasında kalan boşluklara eklenir; bu sınırın nedeni değildir.

## 105.5 Congestion tavsiyesi ✔ ○

Videodaki hata ayıklama tüyosu: routing aşamasında congestion hatası alınıyorsa sık görülen bir neden yerleşimin fazla sıkışık olmasıdır.
Hocanın önerisi alanı biraz büyütüp `PL_TARGET_DENSITY`'yi küçültmek: tasarım daha çok yer kaplar, ama yönlendirme kolaylaşır ○.
Alan iki yoldan büyütülür.
`FP_SIZING` relative iken `FP_CORE_UTIL` küçültülür; düşük doluluk daha büyük çekirdek, yani
yönlendirmeye daha çok yer demektir. `FP_SIZING` absolute iken (hocanın
dosyalarındaki durum) `DIE_AREA` büyütülür. Hocanın
`mbaykenar/openlane-designs` deposunun README dosyası da yönlendirme
ihlalleri için aynı iki yolu önerir ✔.

Bu iki ayar birlikte değiştirilmelidir.
Videoda `PL_TARGET_DENSITY` için 0,1–0,3 gibi değerler örnek veriliyor ○; bunlar ancak alan gerçekten büyütüldüğünde kullanılabilir, çünkü hedef yoğunluk çekirdeğin gerçek doluluğunun altına indirilemez.
Hoca bunu derste canlı gösteriyor ○: `FP_CORE_UTIL` 45 iken yoğunluğu 0,35 yapınca yerleştirici durup daha yüksek yoğunluk ya da floorplan'da daha geniş alan istiyor; `FP_CORE_UTIL` 25'e indirilince aynı 0,35 ile yerleştirme tamamlanıyor.
Kitap için 45 ve 0,20 ile denendiğinde de sonuç aynıydı: akış global yerleştirmede `GPL-0302` hatasıyla durdu ve yerleştirici 0,48 önerdi ✔.
Tıkanıklığı gidermek için önce `FP_CORE_UTIL` düşürülür (`FP_SIZING` relative iken, ör. 45 → 40) ya da `DIE_AREA` büyütülür (absolute iken); `PL_TARGET_DENSITY` sonra yeni doluluğun üzerinde kalacak biçimde seçilir (40 için formül, hücre dolgusu sıfır varsayılırsa 0,50 verir) ◐.
Bu çözümün bedeli alandır: çekirdek büyür.

Hocanın `config.tcl` dosyalarında tıkanıklıkla ilgili bir ayar daha var:

```tcl
set ::env(GRT_ALLOW_CONGESTION) 1
```

Yani global yönlendiricinin tıkanıklığa rağmen devam etmesine izin
veriliyor. Bu bir çözüm değil, hatayı ertelemek — detaylı yönlendirmede
DRC ihlali olarak geri gelebilir. Bölüm 107'de yeniden ele alınıyor.

## 105.6 Çizgili defter: satır yapısı ✔

Videoda hücre satırları çizgili deftere benzetiliyor: yazı çizgilere oturduğu gibi hücreler de satırlara oturur.
Benzetme fiziksel olarak yerinde.
Bir kitaplığın olağan standart hücreleri **aynı yükseklikte** (Bölüm 95.4: `sky130_fd_sc_hd` için 2,72 µm)
ve genişlikleri site adımının (0,46 µm) katları. Bu yüzden satırlara
hizalanabiliyorlar.

Satırlar floorplan'da site ölçüsüne göre kurulur; met1 güç rayları (`FP_PDN_RAIL_LAYER`, Bölüm 104.7) bu satırların üst ve alt kenarlarını izler.
Her hücrenin `VPWR` ve
`VGND` pinleri satırın üst ve alt kenarına denk geliyor; hücre satıra
oturduğu anda beslemeye bağlanmış oluyor.
Ardışık satırların yönelimi (N: normal; FS: yatay eksene göre aynalanmış, yani üst ve alt kenarı yer değiştirmiş) floorplan'da satırlar kurulurken dönüşümlü atanır; böylece komşu iki satırın `VPWR` ya da `VGND` kenarları yan yana gelir ve aynı rayı paylaşır.
`PL_OPTIMIZE_MIRRORING` (varsayılan 1) bundan ayrıdır: detaylı
yerleştirmede kablo uzunluğunu azaltmak için hücreleri aynalar.

## 105.7 `.nl.v` ile `.pnl.v` farkı ✔

Videoda iki netlist dosyası karşılaştırılıyor. Fark tek bir OpenROAD
bayrağı (`scripts/openroad/common/io.tcl`, satır 232–241; yorumlar eklenmiştir):

```tcl
if { [info exists ::env(SAVE_NETLIST)] } {
    write_verilog $::env(SAVE_NETLIST)                    ;# .nl.v
}
if { [info exists ::env(SAVE_POWERED_NETLIST)] } {
    write_verilog -include_pwr_gnd $::env(SAVE_POWERED_NETLIST)   ;# .pnl.v
}
```

Akış sonunda `save_views` yordamının dışa aktardığı `verilog/gl/<tasarım>.nl.v` dosyasının başında şu satır bulunur (ara aşamaların `.nl.v` dosyalarında yoktur):

```verilog
// This is the unpowered netlist.
```

`.pnl.v` ise her hücre örneğinde hücrenin besleme ve gövde pinlerini de listeliyor (mantık hücrelerinde `VPWR`, `VGND`, `VPB`, `VNB`).
LVS (Bölüm 108) `.pnl.v` dosyasının akış sonundaki güncel sürümünü kullanır, çünkü layout'tan çıkarılan devrede güç bağlantıları da vardır; karşılaştırmanın anlamlı olması için netlist tarafında da bulunmaları gerekir.

## 105.8 Tap ve decap hücrelerinin sinyal pini yok — doğrulandı ✔

Videoda bu hücrelerin mantıksal bir işlevi olmadığı, dolayısıyla
netlist'te giriş/çıkış pini taşımadıkları gösteriliyor. Bu,
google/skywater-pdk-libs-sky130_fd_sc_hd deposundaki `.magic.lef`
dosyalarında doğrulandı (düz `.lef` dosyaları `VNB` ve `VPB`'yi
listelemez):

| Hücre | `CLASS` | Boyut | Pinleri |
|---|---|---|---|
| `sky130_fd_sc_hd__tapvpwrvgnd_1` | `CORE WELLTAP` | 0,46 × 2,72 µm | yalnızca `VGND`, `VPWR` |
| `sky130_fd_sc_hd__decap_3` | `CORE` | 1,38 × 2,72 µm | yalnızca besleme ve gövde pinleri: `VGND`, `VNB`, `VPB`, `VPWR` |
| `sky130_fd_sc_hd__fill_1` | `CORE SPACER` | 0,46 × 2,72 µm | yalnızca besleme ve gövde pinleri: `VGND`, `VNB`, `VPB`, `VPWR` |

Üçünde de tek bir sinyal pini yok ✔.
`CLASS` alanındaki `WELLTAP` ve `SPACER` nitelemeleri tap ve fill hücrelerinin mantıksal olmadığını araçlara da bildiriyor.
`decap_3` ise yalnızca `CORE` sınıfındadır; mantıksal olmadığı sinyal pini taşımamasından anlaşılır.

Dikkat çekici bir ayrıntı: tap hücresi bir site genişliğinde
(0,46 µm), yani mümkün olan en dar hücre.
İç satırlarda 26 µm'de bir yerleştirildiği için satır alanının yaklaşık %1,8'ini kaplar (13 µm aralıklı satırlarda yaklaşık %3,5).

## 105.9 Soft ve hard makro ✔

Videodaki ayrım standart ve doğru:

| | Soft macro | Hard macro |
|---|---|---|
| Ne | RTL kodu ya da gate-level netlist | Tamamlanmış layout (GDS + LEF) |
| İç yerleşimi | Akış içinde belirlenir | Dondurulmuş (çip üzerindeki konumu akışta seçilir) |
| Örnek | Tasarımcının yazdığı modül | OpenRAM SRAM makrosu (Bölüm 95.7) |

OpenLane tarafındaki karşılığı `EXTRA_LEFS` ve `EXTRA_GDS_FILES` değişkenleri: hard makronun fiziksel görünümleri bunlarla tanıtılıyor (sentez için ayrıca `VERILOG_FILES_BLACKBOX` ile kara kutu tanımı verilir) ve `run_floorplan` içindeki makro yerleştirme dalı (Bölüm 104.1) devreye giriyor.
Bu bölümde incelenen I2C tasarımında hard makro kullanılmıyor.

## 105.10 Derste denenen çekirdek boyutları ○

Videoda aynı I2C tasarımı üç ayarla çalıştırılıyor ve hoca floorplan'ın verdiği çekirdek boyutunu ekrandan okuyor:

| `FP_CORE_UTIL` | `PL_TARGET_DENSITY` | Okunan çekirdek boyutu |
|---|---|---|
| 45 | 0,35 (yerleştirme bu yoğunlukla hata veriyor, 105.5) | "140'a 138" µm |
| 25 | 0,35 | "188'lik" µm |
| 55 | 0,70 | "126, 125" µm |

Sayılar birbiriyle tutarlıdır ✔: çekirdek alanı ile doluluğun çarpımı, yani hücrelerin kapladığı alan üç satırda da 8.700 ile 8.900 µm² arasındadır.
Kitabın sentezinde aynı tasarımın hücre alanı 9.298 µm²'dir (Bölüm 102.5); yüzde beş dolayındaki fark başka bir sürüm ve sentez ayarından gelebilir ◐.
Boyutun `FP_CORE_UTIL` ile değişmesi, derste `FP_SIZING`'in relative olduğunu gösterir; hocanın sonradan yayımladığı I2C yapılandırmasında ise kalıp 300 × 300 µm olarak sabittir (Bölüm 104.3) ✔.

Derste geçen 300 × 400 ve 250 × 300 µm değerleri ölçüm değildir; hoca alanı küçültmeyi anlatırken bunları varsayımsal örnek olarak veriyor ○.
