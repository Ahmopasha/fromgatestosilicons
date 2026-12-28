# Bölüm 107 — Routing

Hücreler yerinde, saat ağacı kuruldu. Routing bu parçaları metal
yollarla birbirine bağlıyor; derste akışın en uzun süren aşaması olarak
anlatılır.

## 107.1 `run_routing` sekiz adım ✔

Hoca önce bu adımın altında çalışan işleri sayıyor (diyot ekleme, dolgu, anten
denetimi gibi), sonra iki ana aşamayı anlatıyor: global ve detaylı yönlendirme.
`run_routing` yordamının tamamı şöyledir
(OpenLane 2023.09.21, `scripts/tcl_commands/routing.tcl`, satır 394):

```tcl
proc run_routing {args} {
    run_resizer_design_routing      ;# 1. global öncesi tasarım eniyilemesi (GLB_RESIZER_* değişkenlerine bağlı)
    run_resizer_timing_routing      ;# 2. global öncesi zamanlama eniyilemesi (GLB_RESIZER_* değişkenlerine bağlı)
    io_diode_insertion              ;# 3. anten diyotları (DIODE_ON_PORTS), varsayılanda kapalı
    heuristic_diode_insertion       ;#    (RUN_HEURISTIC_DIODE_INSERTION), varsayılanda kapalı
    add_route_obs                   ;# 4. yönlendirme engelleri
    global_routing                  ;# 5. FastRoute
    ins_fill_cells                  ;# 6. dolgu hücreleri (RUN_FILL_INSERTION)
    detailed_routing                ;# 7. TritonRoute (RUN_DRT)
    check_wire_lengths              ;# 8. kablo uzunluğu kontrolü
    scrot_klayout ...
}
```

İki nokta dikkat çekici:

- **Anten önlemleri sign-off'a (üretim öncesi son denetimler, Bölüm 108)
  bırakılmaz, routing sırasında alınır.** Anten ihlali, bir transistör kapısına bağlı metal alanının kapı alanına oranının PDK'deki sınırı aşmasıdır; üretim sırasında bu metalde biriken yük kapıya zarar verebilir.
  Ayrıntısı Bölüm 108.6'dadır.
  `io_diode_insertion` ve `heuristic_diode_insertion` varsayılanda
  çalışmaz (`DIODE_ON_PORTS` "none", `RUN_HEURISTIC_DIODE_INSERTION` 0).
  Varsayılanda etkin olan, global yönlendirmedeki anten onarımıdır (`GRT_REPAIR_ANTENNAS`, 1); bu adım diyotu baştan her yere değil, yalnızca ihlal saptanan ağlara ekler.
  İhlaller routing sırasında böylece onarılmaya çalışılır; kalanlar sign-off'taki anten denetiminde raporlanır.
- **Dolgu hücreleri global ile detaylı yönlendirme arasına giriyor.**
  Bölüm 105.8'de LEF tanımı incelenen `fill_1` gibi dolgu hücreleri
  (`FILL_CELL`) ve decap hücreleri (`DECAP_CELL`) bu adımda
  yerleştirilir.

## 107.2 İki router: FastRoute ve TritonRoute ✔

Videoda söylenen araç adları doğrulandı
(OpenLane 2023.09.21, `configuration/routing.tcl`):

```tcl
set ::env(GLOBAL_ROUTER)   fastroute
set ::env(DETAILED_ROUTER) tritonroute
```

İşbölümü de hocanın anlattığı gibi: global router kabaca hangi yolun
hangi bölgeden geçeceğini planlıyor, detaylı router o planı gerçek metal
geometrisine çeviriyor ve DRC kurallarına uyduruyor.

İlgili varsayılanlar (OpenLane 2023.09.21):

| Değişken | Varsayılan | Hocanın değeri (picorv32) | İşlevi |
|---|---|---|---|
| `GRT_ADJUSTMENT` | 0,3 | — | Genel kapasite azaltması (%30); katman bazlı değer verilmişse o geçerlidir (107.3) |
| `GRT_OVERFLOW_ITERS` | 50 | — | Global router'ın taşma (yönlendirme tıkanıklığı, Bölüm 105.4) giderme turu üst sınırı |
| `GRT_ALLOW_CONGESTION` | **0** | **1** | Tıkanıklığa rağmen devam et |
| `DRT_OPT_ITERS` | **64** | **20** | Detaylı router'ın eniyileme turu üst sınırı |
| `ROUTING_CORES` | 2 | 4 | Detaylı yönlendirmede iş parçacığı sayısı |
| `GRT_ANT_ITERS` | 15 | — | Anten onarım turu üst sınırı |

Hocanın değerleri `mbaykenar/apis_anatolia` deposundaki picorv32 yapılandırmasından (`OPEN_SOURCE_ASIC_DESIGN/rtl/config.tcl`) alınmıştır; `mbaykenar/openlane-designs` deposundaki I2C yapılandırmasında bunlardan yalnızca `DRT_OPT_ITERS` farklıdır (10). Tablodaki "—" işareti, değişkenin picorv32 yapılandırmasında ayarlanmadığını, yani varsayılanın geçerli olduğunu gösterir.

`ROUTING_CORES`, ortamda daha önce tanımlanmamışsa 2 olarak atanır.

`DRT_OPT_ITERS` sınırının 64'ten 20'ye çekilmesi yalnızca en kötü
durumdaki süreyi sınırlar; karşılığında, ihlaller 20 turda bitmezse
TritonRoute ihlallerle durur.
Hocanın düşük değer seçme gerekçesi de budur ○: ilk çalıştırmada sınır birkaç tura indirilir ve log'a bakılır. İhlaller belirgin biçimde azalıyorsa sınır 10'a ya da 20'ye çıkarılır; ilk birkaç turda azalmıyorsa beklemek yararsızdır, alan büyütülmeli ya da doluluk düşürülmelidir.
Videodaki akış dört optimizasyon turunda sıfıra indi (107.5); ne picorv32 yapılandırmasındaki 20 ne de I2C yapılandırmasındaki 10 sınırına ulaşıldı.

## 107.3 Metal katman yönleri — birebir doğrulandı ✔

Videoda GUI'de met2'nin dikey, met3'ün yatay yollar çektiği gösteriliyor.
Bu yön tercihi PDK'nin teknoloji LEF dosyasında tanımlıdır:

| Katman | Tercih edilen yön |
|---|---|
| `li1` | dikey |
| `met1` | **yatay** |
| `met2` | **dikey** |
| `met3` | **yatay** |
| `met4` | dikey |
| `met5` | yatay |

Kaynak: `sky130_fd_sc_hd/tech/sky130_fd_sc_hd.tlef`, `DIRECTION`
alanları.

Videodaki gözlem birebir tutuyor ✔. Katmanların dönüşümlü yön alması
standart bir yaklaşım: bir yolun yön değiştirmesi gerektiğinde genellikle
via ile komşu katmana geçilir. Bu yüzden yön değiştiren her yol ek via gerektirebilir.

Bir de sky130'da dikkat edilmesi gereken bir ayrıntı var: **`li1` (local interconnect)** de
bir yönlendirme katmanı, met1'in altında. Ama PDK'nin iki ayarı onu
sinyal yönlendirmesine pratikte kapatıyor. İlki kapasite azaltmasıdır
(`sky130/openlane/config.tcl`, OpenLane 2023.09.21'in sabitlediği
open_pdks `dd7771c`):

```tcl
set ::env(GRT_LAYER_ADJUSTMENTS) "0.99,0,0,0,0,0"
```

Altı değer sırasıyla li1, met1…met5 için kapasite azaltması; li1'in global yönlendirme kapasitesi %99 azaltılmıştır.
İkincisi `RT_MIN_LAYER` değerinin `met1` olmasıdır (107.4): sinyal yönlendirmesi met1'den başlar.
İki ayar birlikte li1'i hücre içi bağlantılara bırakır.
Bu katman bazlı değerler genel `GRT_ADJUSTMENT` değerinin yerine geçer; sky130'da listede altı katmanın hepsi bulunduğundan genel %30'luk değer bu PDK'de etkisiz kalır.

## 107.4 met5 kısıtı hocanın tercihi, PDK'nin değil ✔

Hoca son metal katmanın sinyal yönlendirmesinde kullanılmadığını, güce ayrıldığını söylüyor ○. Bunu sağlayan `RT_MAX_LAYER met4` ayarı PDK'den gelmez; hocanın picorv32 ve I2C yapılandırmalarındaki (107.2) tercihidir. PDK'nin
varsayılanı şöyledir:

```tcl
# sky130/openlane/config.tcl (open_pdks dd7771c)
set ::env(RT_MIN_LAYER) "met1"
set ::env(RT_MAX_LAYER) "met5"
```

**PDK'nin varsayılanı met5'tir** — yani sinyaller varsayılan olarak beş
katmanın hepsini kullanabilir.

Katmanların kullanımı (değişken adları open_pdks `dd7771c`; eski sürümlerde `FP_PDN_RAILS_LAYER`, `FP_PDN_LOWER_LAYER`, `FP_PDN_UPPER_LAYER`):

| Katman | Kim kullanıyor |
|---|---|
| `met1` | Sinyal + güç rayları (`FP_PDN_RAIL_LAYER`) |
| `met2`, `met3` | Sinyal (güç ağı yalnızca via geçişleriyle) |
| `met4` | Sinyal + dikey PDN strap'leri (`FP_PDN_VERTICAL_LAYER`) |
| `met5` | Sinyal (PDK varsayılanı) + yatay PDN (`FP_PDN_HORIZONTAL_LAYER`); hocanın ayarında sinyale kapalı |

PDK varsayılanında met1, met4 ve met5 sinyalle güç arasında
**paylaşılır**; hocanın `RT_MAX_LAYER met4` ayarında met5 yalnızca güce
kalır. Bu seçimin bedeli, sinyal için yönlendirme kaynağının azalmasıdır.
PDN şekilleri tasarımda sabit metal olarak durur; router bunların
etrafından dolaşır. PDN met5'i kullanır, ama bu katmanın sinyale
kapatılmasını zorunlu kılmaz; tek başına ele alınan bir tasarımda kapatma bir tasarımcı tercihidir.
Üst düzey güç ağı met5'ten geçen bir tasarıma makro olarak yerleştirilen bloklarda durum farklıdır (Bölüm 104.8).

## 107.5 `detailed.log` ve iterasyonlar ✔ ○

Videoda okunan dosya doğrulandı (OpenLane 2023.09.21,
`scripts/tcl_commands/routing.tcl`, satır 128):

```tcl
set log [index_file $::env(routing_logs)/detailed.log]
```

Yani `runs/<tag>/logs/routing/<n>-detailed.log` — Bölüm 98.6'daki sayı
önekiyle.

Videoda okunan ihlal dizisi ○: ilk turda 300 dolayında, ardından dört optimizasyon
turunda 25 → 45 → 18 → 0. İlk sayı otomatik altyazıda bozuk geçtiği için
yaklaşıktır.
Videodaki sayılar o çalıştırmaya özgüdür, ama **sayının turlar arasında geçici
olarak artması** kitap için çalıştırılan akışlarda da görüldü ✔ (Bölüm 97.6):

| Çalıştırma | Her turun sonundaki ihlal sayısı |
|---|---|
| I2C, `2023.09.21`, A çalıştırması | 843 → 349 → 307 → 23 → 0 |
| I2C, `2023.09.21`, B çalıştırması | 755 → 382 → 305 → 102 → 27 → 17 → 4 → 0 |
| I2C, `2024.01.12`, A ayarlarıyla | 704 → 252 → **283** → 76 → 0 |
| I2C, `2024.01.12`, B ayarlarıyla | 709 → 336 → **344** → 46 → 1 → 0 |
| 4 bitlik `counter`, `2023.09.21` | 6 → **14** → 7 → 0 |

Hepsi sıfıra indi ve hiçbiri hocanın I2C dosyasındaki 10 turluk sınıra
dayanmadı. I2C tasarımı kitabın akışlarında da videodaki gibi ilk turda yüzlerce
ihlalle başlıyor. Videoda daha hızlı azalmasının nedeni bilinmiyor; araç sürümü
ve sentez ayarı farklı olabilir ◐.

Artışın açıklaması şudur:
OpenLane 2023.09.21'in sabitlediği OpenROAD sürümünde (`0a6d0fd`, `src/drt/src/dr/FlexDR.cpp`) TritonRoute ilk turlarda (0–2) tasarımın genelini yönlendirir; sonraki turlarda ağırlıklı olarak ihlalli bölgeleri söküp yeniden yönlendirir.
İlk turlarda yolların geneli yeniden çizildiği için yeni ihlaller oluşabilir; sonraki turlarda da bir ihlali çözmek için açılan yol komşu bölgede yeni ihlal doğurabilir.
Bu yüzden sayı geçici olarak artabilir. Önemli olan tek tek turlar değil, dizinin sıfıra
yakınsaması.

`DRT_OPT_ITERS` bu turların üst sınırı. Yakınsama olmazsa router sınıra
dayanıp ihlallerle durur; `QUIT_ON_TR_DRC` açıkken (varsayılan) akış da
burada kesilir ve sign-off'a (Bölüm 108) geçilmez.

## 107.6 "Alan israfı" gözlemi — sayılarla kontrol ✔

Videoda dikkat çeken bir gözlem: hoca GUI'yi açınca metal yolların alanın
küçücük bir kısmını kapladığını görüp tasarımın 250'ye 250 mikron yerine
120'ye 120 mikrona da sığabileceğini söylüyor. 250 × 250 µm die boyutudur ○:
hoca bu çalıştırmada `FP_SIZING`'i `absolute` yapıp değeri elle vermiş,
çekirdeğin bunun 15–20 µm içinde kaldığını da söylüyor.

Bu gözlem, hocanın I2C dosyasında yalnızca die boyutu değiştirilerek sınandı ✔
(OpenLane `2023.09.21`, `PL_TARGET_DENSITY` 0,55; Bölüm 97.6).
Doluluk, sentez sonrası hücre alanının (9.298 µm², Bölüm 102.5) çekirdek alanına oranıdır; resizer'ın, saat ağacının ve tap hücrelerinin eklediği alan hesaba dahil değildir.

| Die | Çekirdek | Doluluk | Sonuç |
|---|---|---|---|
| 300 × 300 µm (depodaki değer) | 288,88 × 277,44 µm | %11,6 | Akış tamamlandı |
| 250 × 250 µm (derste söylenen) | 238,74 × 225,76 µm | %17,3 | Akış tamamlandı |
| 154,78 × 165,50 µm (`relative`, %45 hedefi) | 143,52 × 141,44 µm | %45,8 | Akış tamamlandı |
| 120 × 120 µm | 108,56 × 97,92 µm | %87,5 | Yoğunluk 0,55 ile akış yerleştirmede durdu, araç en az 0,92 istedi; `PL_TARGET_DENSITY` 0,95 yapılınca tamamlandı |
| 131,1 × 141,8 µm | 120,06 × 119,68 µm | %64,7 | Yoğunluk 0,55 ile durdu, araç en az 0,68 istedi; 0,70 yapılınca tamamlandı |

Hocanın ana gözlemi doğrudur: 250 × 250 µm bu tasarım için fazlasıyla büyüktür, alanın beşte dördünden fazlası boştur.
Hocanın 120 × 120 µm'nin yeteceği yönündeki sezgisi de doğru çıktı ✔, ama tek bir ayarla değil: die ya da çekirdek 120 µm'ye inince hedef yoğunluğun da yükseltilmesi gerekti.
Daha sıkışık çalışmanın bedeli yönlendirmede görüldü: 120 × 120 µm die'da ihlaller ancak on turda sıfırlandı (1501 → 789 → 645 → 141 → 74 → 34 → 5 → 1 → 1 → 0) ve detaylı yönlendirme A çalıştırmasındaki 99 saniye yerine 356 saniye sürdü.
Bu, `DRT_OPT_ITERS` sınırına (10) çok yakındır; daha küçük bir die'da yönlendirmenin tamamlanacağı varsayılmamalıdır.
OpenLane'in %45 hedefiyle kendi hesapladığı çekirdek ise 143,52 × 141,44 µm'dir.

Hocanın `mbaykenar/openlane-designs` deposundaki I2C yapılandırmasında `FP_SIZING` absolute ve `DIE_AREA` 300 × 300 µm'dir; `FP_SIZING relative` satırı ise yoruma alınmıştır, yani etkin değildir.
Boyut mutlak verildiğinde `FP_CORE_UTIL` çekirdek boyutunu belirlemez; bu yüzden aynı dosyadaki 45 değeri orada etkisizdir.

Derslerde geçen üç boyut farklı çalıştırmalara aittir: Ders 8 ve 9'da `relative` kipte çıkan yaklaşık 140 µm'lik çekirdek, bu derste elle verilen 250 µm'lik die, Ders 13'te ve depoda 300 µm'lik die.
Strap aralığı da buna göre değişir ✔: küçük çekirdekte 35 µm'ye iner, 250 ve 300 µm'lik die'larda varsayılan 153,6 µm'de kalır (Bölüm 104.7).
Hoca doluluk ve yoğunluğu da deniyor ○: 65/75 ile ilk turda yaklaşık 15.000 ihlal çıkmış ve azalmamış, 25/35 ile yönlendirme rahatlamış.

## 107.7 Routing neden uzun sürer ○ ◐

Hocaya göre routing akışın en uzun süren aşamasıdır. Yapılandırma bununla
uyumludur: routing tek bir geçiş değildir; global ve detaylı yönlendirme
kendi yinelemeli döngülerini art arda çalıştırır.

İlgili tur sınırlarının varsayılanları (OpenLane 2023.09.21; hocanın yapılandırmalarında `DRT_OPT_ITERS` picorv32 için 20, I2C için 10'dur, 107.2):

```
GRT_OVERFLOW_ITERS  = 50    global taşma giderme
GRT_ANT_ITERS       = 15    anten onarımı
DRT_OPT_ITERS       = 64    detaylı yönlendirme eniyilemesi
```

Bu sayılar tur üst sınırlarıdır; ihlal ya da taşma kalmayınca durulur.
Detaylı yönlendirmede ilk turlardan sonra ağırlıklı olarak ihlalli bölgeler sökülüp yeniden yönlendirilir (107.5).
Kitap için çalıştırılan akışlarda da en uzun adım detaylı yönlendirmeydi ✔: A çalıştırmasının 216 saniyesinin 99'u, B çalıştırmasının 251 saniyesinin 149'u bu adımda geçti (dört çekirdekli bir bulut makinesinde, dört akış aynı anda).
10.519 hücrelik picorv32'de fark daha belirgindir: ihlaller on turda sıfırlandı (12.294 → 7.217 → 7.021 → 1.246 → 240 → 96 → 20 → 14 → 5 → 0) ve detaylı yönlendirme, 22 dakikalık akışın yaklaşık 12 dakikasını aldı.
`ROUTING_CORES` detaylı yönlendirmeyi (TritonRoute) birden çok iş parçacığına böler; hoca bu değeri 4 yapmıştır.

Bölüm 93.3'teki "enter'a basıp kahve içmeye gidin" uyarısı bu aşama için
de geçerlidir.

## 107.8 Silikonda düzeltme neredeyse olanaksız ○

Hocanın PCB karşılaştırması: kartta kopan yol bıçakla kazınıp tel
atlanarak onarılabilir; silikonda buna denk, pratik ve ucuz bir onarım
yolu yoktur. Bölüm 93.2'de kurulan asimetrinin en somut ifadesi bu.
Laboratuvarda tek tek örneklere uygulanan sınırlı ve pahalı yöntemler vardır, ama bunlar seri üretime çözüm olmaz.

Kitap açısından bağlantısı: Bölüm 108'deki sign-off adımlarının sayısı ve titizliği, büyük ölçüde düzeltmenin bu denli zor olmasından kaynaklanır.

## 107.9 Bu bölümün sınırları ◐

İhlal dizileri, süreler ve 107.6'daki sonuçlar kitap için çalıştırılan OpenLane akışlarından alınmıştır (Bölüm 97.6).
Öteki bilgiler OpenLane ve OpenROAD kaynağına, PDK yapılandırmasına, teknoloji LEF dosyasına ve hocanın depolarındaki tasarım yapılandırmalarına dayanır.
Videodaki ihlal dizisi (yaklaşık 300 → 25 → 45 → 18 → 0) ve derste söylenen boyutlar (250 × 250 ve 120 × 120 µm) dersin transkriptinden, cetvelle ölçülen strap aralığı Ders 8'den aktarılmıştır; videodaki çalışmanın kendi çıktısı görülemediği için bunlar o çalışma için doğrulanmış sayılmaz.
