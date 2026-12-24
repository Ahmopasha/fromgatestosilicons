# Bölüm 107 — Routing

Hücreler yerinde, saat ağacı kuruldu. Routing bu parçaları metal
yollarla birbirine bağlıyor; derste akışın en uzun süren aşaması olarak
anlatılır.

## 107.1 `run_routing` sekiz adım ✔

Videoda global ve detaylı yönlendirme diye iki aşama anlatılıyor. Doğru,
ama `run_routing` bunlardan ibaret değil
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
Videoda dört turda sıfıra inildiği için ne picorv32 yapılandırmasındaki 20 ne de I2C yapılandırmasındaki 10 sınırına ulaşılmıştır.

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

`RT_MAX_LAYER met4` ayarı PDK'den gelmez; hocanın picorv32 ve I2C yapılandırmalarındaki (107.2) tercihidir. PDK'nin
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

Videoda okunan ihlal dizisi ○: 25 → 45 → 18 → 0, dört turda temizlenmiş.
Bu sayılar videoya özgü, doğrulanamadı. Ama **sayının turlar
arasında geçici olarak artması mümkündür** ve açıklaması vardır:
OpenLane 2023.09.21'in sabitlediği OpenROAD sürümünde (`0a6d0fd`, `src/drt/src/dr/FlexDR.cpp`) TritonRoute ilk turlarda (0–2) tasarımın genelini yönlendirir; sonraki turlarda ağırlıklı olarak ihlalli bölgeleri söküp yeniden yönlendirir.
İlk turlarda yolların geneli yeniden çizildiği için yeni ihlaller oluşabilir; sonraki turlarda da bir ihlali çözmek için açılan yol komşu bölgede yeni ihlal doğurabilir.
Bu yüzden sayı geçici olarak artabilir. Önemli olan tek tek turlar değil, dizinin sıfıra
yakınsaması.

`DRT_OPT_ITERS` bu turların üst sınırı. Yakınsama olmazsa router sınıra
dayanıp ihlallerle durur; `QUIT_ON_TR_DRC` açıkken (varsayılan) akış da
burada kesilir ve sign-off'a (Bölüm 108) geçilmez.

## 107.6 "Alan israfı" gözlemi — sayılarla kontrol ✔ ◐

Videoda dikkat çeken bir gözlem: hoca GUI'yi açınca metal yolların alanın
küçücük bir kısmını kapladığını görüp "aslında 250×250 mikron değil de
120×120 mikrona da rahat sığarmış" diyor.

Bölüm 102.5'te I2C tasarımının sentez sonrası hücre alanı **7.126 µm²**
olarak ölçülmüştü.
Bu değer kitap hazırlanırken Yosys 0.33 ile alınan çıktıdır; videodaki OpenLane çalışmasının kendi sentezi farklı bir alan vermiş olabilir.
Doluluk, bu hücre alanının çekirdek alanına oranıdır; resizer'ın ve saat ağacının eklediği tamponlar ile tap hücreleri hesaba dahil değildir.
Tablodaki 140 × 140 µm, Bölüm 104.7'de strap aralığından çıkarılan tahmindir; aşağıda ele alınır.

| Çekirdek | Alan | Doluluk |
|---|---|---|
| 120 × 120 µm | 14.400 µm² | **%49,5** |
| 140 × 140 µm | 19.600 µm² | %36,4 |
| 250 × 250 µm | 62.500 µm² | %11,4 |

Hocanın kendi belirlediği hedef `FP_CORE_UTIL` = 45.
Bu hedef, 7.126 µm²'lik hücre alanı için yaklaşık 126 × 126 µm'lik bir çekirdeğe karşılık gelir.
120 × 120 µm, %49,5 dolulukla %45 hedefine yakındır, ama onun biraz üstündedir; hesaba katılmayan tampon ve tap hücreleri eklenince doluluk daha da artar.
Hocanın 120 × 120 µm sezgisi yine de makul görünür; ancak bu boyutta bir akış çalıştırılarak sınanmamıştır.

250 × 250 µm (%11,4) ise bu hedefle uyuşmaz.
Hocanın `mbaykenar/openlane-designs` deposundaki I2C yapılandırmasında `FP_SIZING` absolute ve `DIE_AREA` 300 × 300 µm'dir; `FP_SIZING relative` satırı ise yoruma alınmıştır, yani etkin değildir ✔.
Boyut mutlak verildiğinde `FP_CORE_UTIL` çekirdek boyutunu belirlemez; bu yüzden aynı dosyadaki 45 değeri burada boyutu belirleyen bir ayar değil, yalnızca bir karşılaştırma ölçütüdür.
Depodaki 300 × 300 µm derste söylenen 250 × 250 µm ile aynı değildir; dosya videodaki çalışmanın birebir yapılandırması olmayabilir.
Videodaki çalışmada da boyut mutlak verildiyse düşük doluluk bununla açıklanır ◐.
Derste 250 × 250 µm'nin çekirdek mi die mı olduğu belirtilmez; tablodaki %11,4 bu ölçü çekirdek kabul edilerek hesaplanmıştır.
Die ölçüsüyse çekirdek biraz daha küçük, doluluk da biraz daha yüksek olur, ama %45 hedefinin yine çok altında kalır.
Aynı belirsizlik 120 × 120 µm için de geçerlidir ve orada etkisi daha büyüktür: die ölçüsüyse OpenLane 2023.09.21'in varsayılan kenar paylarıyla çekirdek yaklaşık 109 × 98 µm'ye iner, doluluk yaklaşık %67 olur ve %45 hedefine yakınlık değerlendirmesi geçerli olmaz.

Derste söylenen 250 × 250 µm değeri Bölüm 104.7'deki tahminle doğrudan
uyuşmaz. Orada, videoda cetvelle ölçülen 35,07 µm'lik strap aralığından
çekirdek genişliği yaklaşık 140 µm olarak çıkarılmıştı.
OpenLane (2023.09.21), `FP_PDN_AUTO_ADJUST` açıkken (varsayılan), çekirdek genişliği `FP_PDN_VOFFSET` + `FP_PDN_VPITCH` toplamını ya da yüksekliği `FP_PDN_HOFFSET` + `FP_PDN_HPITCH` toplamını (sky130 varsayılanlarıyla ikisi de yaklaşık 170 µm) aşmadığında strap aralıklarını genişliğin ve yüksekliğin dörtte birine indirir; 140 × 140 µm'lik bir çekirdek için bu yaklaşık 35 µm eder.
250 × 250 µm'lik bir çekirdekte varsayılan ayarlarla küçültme devreye girmez ve 35 µm'lik bir aralık beklenmez; depodaki 300 × 300 µm'lik die'ın çekirdeğinde de koşul sağlanmaz.
Derste söylenen 250 µm ile yaklaşık 140 µm'lik tahmin arasındaki fark, değerlerin farklı çalışmalara ait olmasından kaynaklanıyor olabilir: depodaki dosyada yoruma alınmış `FP_SIZING relative` satırı, önceki bir çalışmada alanın %45 hedefinden hesaplandığını düşündürüyor (Bölüm 109.5).
Bu açıklama sayılarla tam örtüşmez: 7.126 µm² ve %45 hedefi, kare bir çekirdek varsayıldığında yaklaşık 126 µm'lik bir genişlik ve yaklaşık 31,5 µm'lik bir aralık verir; 140 µm, o çalışmada hücre alanının, hedefin ya da en-boy oranının farklı olmasıyla açıklanabilir, ama bu belirlenemiyor ◐.
120 × 120 µm yalnızca bir sığma hesabıdır; kullanılan çekirdek boyutunu göstermez.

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
Büyük tasarımlarda süre belirgin biçimde uzar.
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

Routing akışı (OpenROAD içindeki FastRoute ve TritonRoute)
çalıştırılmadı.
Bilgiler OpenLane ve OpenROAD kaynağına, PDK yapılandırmasına, teknoloji LEF dosyasına ve hocanın depolarındaki tasarım yapılandırmalarına dayanır; hücre alanı Bölüm 102.5'teki sentez ölçümünden alınmıştır.
İhlal dizisi, derste söylenen boyutlar (250 × 250 ve 120 × 120 µm) ve cetvelle ölçülen strap aralığı videodan alınmıştır; `detailed.log` içeriği, via sayıları ve kablo uzunlukları doğrulanmamıştır.
