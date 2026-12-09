# Bölüm 107 — Routing

Hücreler yerinde, saat ağacı kuruldu. Routing bu parçaları metal
yollarla birbirine bağlıyor — akışın hem en uzun süren hem de en çok
şey ters gidebilen aşaması.

## 107.1 `run_routing` sekiz adım ✔

Videoda global ve detaylı yönlendirme diye iki aşama anlatılıyor. Doğru,
ama `run_routing` bunlardan ibaret değil
(`scripts/tcl_commands/routing.tcl`, satır 394):

```tcl
proc run_routing {args} {
    run_resizer_design_routing      ;# 1. global öncesi tasarım eniyilemesi
    run_resizer_timing_routing      ;# 2. global öncesi zamanlama eniyilemesi
    io_diode_insertion              ;# 3. anten diyotları (DIODE_ON_PORTS)
    heuristic_diode_insertion       ;#    (RUN_HEURISTIC_DIODE_INSERTION)
    add_route_obs                   ;# 4. yönlendirme engelleri
    global_routing                  ;# 5. FastRoute
    ins_fill_cells                  ;# 6. dolgu hücreleri (RUN_FILL_INSERTION)
    detailed_routing                ;# 7. TritonRoute (RUN_DRT)
    check_wire_lengths              ;# 8. kablo uzunluğu kontrolü
    scrot_klayout ...
}
```

İki nokta dikkat çekici:

- **Anten diyotları burada ekleniyor,** sign-off'ta değil. Ders 12'de
  anten ihlali konusu geldiğinde bu önemli olacak: ihlallerin çoğu
  routing sırasında zaten onarılıyor (`GRT_REPAIR_ANTENNAS`, varsayılan 1).
- **Dolgu hücreleri global ile detaylı yönlendirme arasına giriyor.**
  Bölüm 105.8'de LEF'ten baktığım `fill_1` hücreleri (`CLASS CORE SPACER`)
  tam bu adımda yerleşiyor.

## 107.2 İki router: FastRoute ve TritonRoute ✔

Videoda söylenen araç adları doğrulandı
(`configuration/routing.tcl`):

```tcl
set ::env(GLOBAL_ROUTER)   fastroute
set ::env(DETAILED_ROUTER) tritonroute
```

İşbölümü de hocanın anlattığı gibi: global router kabaca hangi yolun
hangi bölgeden geçeceğini planlıyor, detaylı router o planı gerçek metal
geometrisine çeviriyor ve DRC kurallarına uyduruyor.

İlgili varsayılanlar:

| Değişken | Varsayılan | Hocanın değeri | İşlevi |
|---|---|---|---|
| `GRT_ADJUSTMENT` | 0,3 | — | Yönlendirme kapasitesini %30 azaltarak pay bırakır |
| `GRT_OVERFLOW_ITERS` | 50 | — | Global router'ın taşma giderme denemesi |
| `GRT_ALLOW_CONGESTION` | **0** | **1** | Tıkanıklığa rağmen devam et |
| `DRT_OPT_ITERS` | **64** | **20** | Detaylı router'ın eniyileme turu üst sınırı |
| `ROUTING_CORES` | 2 | 4 | Paralel iş parçacığı |
| `GRT_ANT_ITERS` | 15 | — | Anten onarım turu |

Hocanın `DRT_OPT_ITERS`'ı 64'ten 20'ye çekmesi süreyi kısaltıyor, ama
karşılığı var: TritonRoute 20 turda sıfıra inemezse ihlallerle
duruyor. Videoda dört turda sıfıra inildiği için sorun çıkmamış.

## 107.3 Metal katman yönleri — birebir doğrulandı ✔

Videoda GUI'de met2'nin dikey, met3'ün yatay yollar çektiği gösteriliyor.
Bu, PDK'nın teknoloji LEF dosyasında sabit:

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
standart bir yaklaşım: bir yolun yön değiştirmesi gerektiğinde via ile
komşu katmana atlıyor. Bu yüzden yoğun bir tasarımda via sayısı hızla
artıyor.

Bir de sky130'a özgü bir ayrıntı var: **`li1` (local interconnect)** de
bir yönlendirme katmanı, met1'in altında. Ama PDK onu pratikte kapatıyor:

```tcl
set ::env(GLB_RT_LAYER_ADJUSTMENTS) "0.99,0,0,0,0,0"
```

Altı değer sırasıyla li1, met1…met5 için kapasite azaltması. li1'in
kapasitesi %99 kısılmış — yani genel yönlendirmeye açık değil, yalnızca
hücre içi bağlantılar için kullanılıyor.

## 107.4 met5 kısıtı hocanın tercihi, PDK'nın değil ✔

Bölüm 104.8'de `RT_MAX_LAYER met4` ayarını PDN ile çakışmayı önlemeye
bağlamıştım. Buradaki araştırma bunu düzeltmemi gerektiriyor:

```tcl
# open_pdks/sky130/openlane/config.tcl
set ::env(RT_MIN_LAYER) "met1"
set ::env(RT_MAX_LAYER) "met5"
```

**PDK'nın varsayılanı met5'tir** — yani sinyaller varsayılan olarak beş
katmanın hepsini kullanabilir. `met4` sınırı hocanın kendi tercihi.

Doğru resim şu:

| Katman | Kim kullanıyor |
|---|---|
| `met1` | Sinyal + güç rayları (`FP_PDN_RAILS_LAYER`) |
| `met2`, `met3` | Yalnızca sinyal |
| `met4` | Sinyal + dikey PDN strap'leri (`FP_PDN_LOWER_LAYER`) |
| `met5` | Yatay PDN (`FP_PDN_UPPER_LAYER`); hocanın ayarında sinyale kapalı |

Yani met4 ve met5 sinyalle güç arasında **paylaşılan** katmanlar; PDN
kendi geometrisini engel (obstruction) olarak bildiriyor ve router
etrafından dolaşıyor. `RT_MAX_LAYER met4` yapmak met5'i tamamen güce
bırakmak demek — daha temiz ama yönlendirme kaynağını azaltıyor.

> **Düzeltme** ✔
> Bölüm 104.8'de "met5'i kapatmanın sebebi PDN" demiştim. Daha doğrusu:
> PDN met5'i kullanıyor ama kapatmayı zorunlu kılmıyor; kapatma
> tasarımcı tercihi.

## 107.5 `detailed.log` ve iterasyonlar ✔ ○

Videoda okunan dosya doğrulandı (`routing.tcl` satır 128):

```tcl
set log [index_file $::env(routing_logs)/detailed.log]
```

Yani `runs/<tag>/logs/routing/<n>-detailed.log` — Bölüm 98.6'daki sayı
önekiyle.

Videoda okunan ihlal dizisi ○: 25 → 45 → 18 → 0, dört turda temizlenmiş.
Bu sayılar videoya özgü, doğrulanamadı. Ama **dalgalanmanın kendisi
beklenen bir davranış** ve açıklaması var: TritonRoute her turda
ihlalli bölgeleri söküp yeniden yönlendiriyor. Bir ihlali çözmek için
açılan yol komşu bölgede yeni ihlal doğurabiliyor, bu yüzden sayı geçici
olarak artabiliyor. Önemli olan tek tek turlar değil, dizinin sıfıra
yakınsaması.

`DRT_OPT_ITERS` bu turların üst sınırı. Yakınsama olmazsa router sınıra
dayanıp ihlallerle duruyor — Ders 12'deki sign-off bu durumda başarısız
olur.

## 107.6 "Alan israfı" itirafı — sayılarla kontrol ettim ✔ ◐

Videonun en dürüst anı: hoca GUI'yi açınca metal yolların alanın
küçücük bir kısmını kapladığını görüp "aslında 250×250 mikron değil de
120×120 mikrona da rahat sığarmış" diyor.

Bölüm 102.5'te bu tasarımın hücre alanını **7.126 µm²** ölçmüştüm. Farklı
çekirdek boyutlarında bunun ne kadar doluluk yapacağı:

| Çekirdek | Alan | Doluluk |
|---|---|---|
| 120 × 120 µm | 14.400 µm² | **%49** |
| 140 × 140 µm | 19.600 µm² | %36 |
| 250 × 250 µm | 62.500 µm² | %11 |

Hocanın kendi belirlediği hedef `FP_CORE_UTIL` = 45. **"120×120 rahat
sığar" sezgisi %49'a denk geliyor — kendi hedefiyle neredeyse birebir.**
Sezgi doğru.

Ama burada kitabın kendi içinde bir gerilim var ve açıkça yazmam
gerekiyor. Bölüm 104.7'de, videoda cetvelle ölçülen 35,07 µm'lik strap
aralığından geriye doğru çekirdek genişliğini **~140 µm** olarak
çıkarmıştım. Bu, 250 µm ile bağdaşmıyor: 250 µm'lik bir çekirdekte
otomatik ayarlanan strap aralığı ~60 µm olurdu, 35 değil.

Üç olasılık var ve hangisi olduğunu belirleyemiyorum ◐:

1. Ders 11'deki "250×250" ezberden söylenmiş yuvarlak bir rakam olabilir.
2. Ders 10'da hoca akışı baştan çalıştırmıştı; parametreler Ders 8'den
   bu yana değişmiş olabilir.
3. Ders 8'deki cetvel ölçümü strap aralığı değil başka bir mesafe
   olabilir.

Elimdeki iki sayı (35,07 µm ve %49 sezgisi) birbiriyle tutarlı ve
~140 µm'lik çekirdeği işaret ediyor; "250×250" ise ikisiyle de
tutmuyor. Kitap bu yüzden 140 µm tahminini koruyor ama kesin
saymıyor.

## 107.7 Neden en uzun süren aşama ○ ✔

Hocanın vurgusu doğru ve nedeni yapılandırmada görünüyor: routing tek
bir geçiş değil, iç içe geçmiş eniyileme döngüleri.

```
GRT_OVERFLOW_ITERS  = 50    global taşma giderme
GRT_ANT_ITERS       = 15    anten onarımı
DRT_OPT_ITERS       = 64    detaylı yönlendirme eniyilemesi
```

Her tur tüm tasarımı yeniden ele alıyor. Milyonlarca hücreli bir
tasarımda bu iş saatler değil günler alabiliyor. `ROUTING_CORES` bu
yüzden var — hocanın 4'e çekmesi de bu yüzden.

Ders 1'deki "enter'a basıp kahve içmeye gidin" uyarısı (Bölüm 93.3) asıl
bu aşama için geçerli.

## 107.8 Silikonda düzeltme şansı yok ○

Hocanın PCB karşılaştırması: kartta kopan yol bıçakla kazınıp tel
atlanarak onarılabilir, silikonda böyle bir imkân yok. Bölüm 93.2'de
kurulan asimetrinin en somut ifadesi bu.

Kitap açısından bağlantısı: Ders 12'deki sign-off adımlarının sayısı ve
titizliği bir tercih değil, bu geri dönüşsüzlüğün doğrudan sonucu.

## 107.9 Bu bölümde neyi üretemedim ◐

Routing OpenROAD ve TritonRoute gerektiriyor; ikisi de bu ortamda yok
(Bölüm 103.8, 104.10, 106.8). Doğrulamalar OpenLane kaynağı, PDK
yapılandırması ve teknoloji LEF üzerinden yapıldı.

Üretilemeyen: gerçek `detailed.log`, ihlal iterasyon dizisi, via
sayıları ve toplam kablo uzunluğu (`check_wire_lengths` çıktısı).
