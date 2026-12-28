# Bölüm 94 — Açık kaynak yığının üç ayağı

## 94.1 RTL, EDA, PDK ◐

Bir çipi sıfırdan üretime hazır hale getirmek için üç ayrı parçaya
ihtiyaç var ve 2020'ye kadar, gerçek bir fabrikada üretim için
kullanılabilen bir PDK'yi de içerecek biçimde üçü birden açık kaynak olarak
mevcut değildi:

| Ayak | Ne | Açık kaynak karşılığı |
|---|---|---|
| **RTL** | Tasarımın kendisi | OpenCores, OpenHW Group ve açık RISC-V çekirdekleri |
| **EDA** | RTL'yi layout'a çeviren ve sonucu denetleyen araçlar | OpenLane (ve altındaki Yosys, OpenROAD, Magic…) |
| **PDK** (Process Design Kit) | Fabrikanın süreç kuralları, aygıt modelleri ve hücre kütüphaneleri | SkyWater SKY130 |

Eksik olan ayak uzun süre PDK'ydi: açık kaynak araçlar bulunsa da,
üretilebilir süreçlerin PDK'leri genellikle yalnızca gizlilik sözleşmesiyle
(NDA) paylaşılıyordu; akademik/tahmine dayalı (predictive) PDK'ler (ör.
FreePDK45, ASAP7) vardı, ama üretim için değildi. Google'ın SkyWater ile
birlikte SKY130'u açması 2020'de duyuruldu ve bu boşluğu 130 nm'lik bir
süreç için doldurdu. Ders 2 bütünüyle bu ayağa ayrılmış, kitapta Bölüm
95'te işlenecek.

## 94.2 OpenLane tek bir program değil ✔

Bu nokta kolayca gözden kaçabilir ve ilerideki hata ayıklama bölümlerinin
temelidir: **OpenLane tek bir EDA aracı değil, EDA araçlarını sırayla
çalıştıran bir akıştır (sarmalayıcı).** Her aşamada o işi yapan programı
çağırır; bazı programlar (ör. OpenROAD) birden çok aşamada kullanılır. Akış
hatayla durduğunda hatayı bildiren, OpenLane'in kendi betikleri ve
denetimleri olabileceği gibi o adımda çağrılan araç da olabilir; asıl neden
ise tasarımda ya da yapılandırmada bulunabilir. Hatayı
hangi aracın verdiği, akışın durduğu adımdan ve o adımın log dosyasının
içeriğinden anlaşılır. Log dosyaları akışın aşamasına göre
klasörlenir, adıma göre adlandırılır ve adım numarası öneki alır; ör.
`2022.06.11_01.51.35` etiketinde sentezin log dosyası, tasarım klasöründeki
çalıştırma dizininin (`runs/<çalıştırma adı>/`) altında
`logs/synthesis/1-synthesis.log` yolundadır.

Ders 1 videosunun yayın tarihine (14 Haziran 2022) en yakın OpenLane sürüm
etiketi `2022.06.11_01.51.35`; derste kurulan sürüm biraz daha eskidir
(94.3). Bu etikette `dependencies/tool_metadata.yml`
dosyasının sabitlediği başlıca araçlar ve PDK depoları şunlar (dosyada
ayrıca `git` de listelidir):

| Araç | Depo | Sabitlenmiş commit | Akıştaki görevi |
|---|---|---|---|
| `yosys` | YosysHQ/yosys | `cfe940a98b08` | RTL sentezi (Bölüm 102) |
| `openroad_app` | The-OpenROAD-Project/OpenROAD | `0b8b7ae255f8` | Floorplan, placement, CTS, routing, STA (Bölüm 103–107) |
| `magic` | rtimothyedwards/magic | `a205a0e9419f` | DRC, layout'tan netlist çıkarımı (extraction), GDS üretimi (Bölüm 108–109) |
| `netgen` | rtimothyedwards/netgen | `bfb01e032f66` | LVS (Bölüm 108) |
| `klayout` | KLayout/klayout | `428d0fe8c941` | Yönlendirilmiş tasarımdan ikinci bir GDS üretimi ve bunun Magic'in GDS'siyle XOR karşılaştırması; ayrıca GDS görüntüleme (Bölüm 109) |
| `cvc` | d-m-bailey/cvc | `d172016a791a` | Netlist üzerinde elektriksel kural denetimi (ERC); `RUN_CVC` yapılandırma değişkeniyle açılıp kapatılır |
| `padring` | donn/padring | `b2a64abcc856` | Pad halkası üretimi (yalnızca çip düzeyi bütünleştirmede; olağan akışta çağrılmaz) |
| `vlogtoverilog` | RTimothyEdwards/qflow | `a550469b63e9` | Netlist biçim dönüşümü |
| `open_pdks` | efabless/open_pdks | `41c0908b4713` | PDK'yi araçların beklediği dizin düzenine ve biçimlere dönüştürüp kuran katman |
| `sky130` | google/skywater-pdk | `f70d8ca46961` | PDK'nin ham kaynağı |

Kaynak (araç, depo ve commit sütunları): `dependencies/tool_metadata.yml`, etiket `2022.06.11_01.51.35`.

CTS: saat ağacı sentezi (Clock Tree Synthesis); STA: statik zamanlama analizi (Static Timing Analysis); DRC: tasarım kuralı denetimi (Design Rule Check); LVS: layout ile şematiğin karşılaştırılması (Layout Versus Schematic); bu akışta şematiğin yerini kapı düzeyi netlist tutar.

SKY130'un ham hali açık araçların beklediği düzende değildir. `open_pdks`,
ham PDK dosyalarını Magic, Netgen, KLayout ve OpenLane'in beklediği dizin
düzenine ve biçimlere dönüştürüp kurar; `.lib` (hücrelerin zamanlama ve güç
bilgisi) ve `.lef` (hücrelerin soyut fiziksel görünümü) dosyalarının bir
bölümü ham kaynaktan üretilir, `.mag` (Magic layout) dosyaları ise
dönüştürmeyle oluşur. Bölüm 95'te PDK konusu işlenirken ham PDK ile onun
`open_pdks` tarafından kurulmuş hali arasındaki ayrım önemli olacak.

## 94.3 Videoda söylenmeyen ama çıkarılabilen: PDK sürümü ◐

Hoca Ders 1'de PDK sürümünü ayrıca söylemiyor, ama kurulumu
`caravel_user_project` deposunun `mpw-6c` etiketiyle yapıyor ○. Sürümler bu
etiketin Makefile'ından okunabiliyor ✔: OpenLane `2022.02.23_02.50.41`'e,
`open_pdks` `7519dfb04400` commit'ine, `skywater-pdk` ise `c094b6e83a4f`
commit'ine sabitlenmiştir; `make setup` hazır PDK paketini Volare ile
indirir. Yani derste kurulan OpenLane, 94.2 tablosundaki etiketten yaklaşık
üç buçuk ay eskidir. İki etikette Yosys, Netgen ve KLayout aynı
commit'lerdedir; OpenROAD, Magic ve PDK farklıdır.

OpenLane tek başına kurulduğunda da mantık aynıdır. Tablodaki etikette
`make pdk` hedefi, önceden derlenmiş PDK sürümlerini indirip etkinleştiren
Volare aracını kurup `volare enable` çalıştırır; Volare gereken sürümü
`tool_metadata.yml` dosyasındaki `open_pdks` commit'inden bulur (Bölüm
97.4). `google/skywater-pdk` için sabitlenen
commit ise kaynaktan derleme yolunda kullanılır; bu yolun adımları ayrı
bir dosyada, `dependencies/pdk.mk` içinde tanımlıdır ve iki commit orada
`SKYWATER_COMMIT` ve `OPEN_PDKS_COMMIT` adlarıyla geçer.
