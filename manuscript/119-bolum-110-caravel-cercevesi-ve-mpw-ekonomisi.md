# Bölüm 110 — Caravel çerçevesi ve MPW ekonomisi

Ders 13 GDS dosyasını üretti. Ders 14 şunu söylüyor: o dosya tek başına
fabrikaya gönderilemez. Bu bölüm eksik halkayı — Caravel'i — anlatıyor
ve kitabın Bölüm 96'da bıraktığı Open MPW konusunu tamamlıyor.

## 110.1 Neden GDS tek başına yetmez ○

Hocanın gerekçesi doğru. Bölüm 109.4'te ürettiğimiz
`results/signoff/<tasarım>.gds` yalnızca çekirdek. Fabrikaya gidebilmesi
için etrafında olması gerekenler:

- **I/O pad'leri** — dış dünyaya bağlantı, tel bağlama (bonding) alanları
- **ESD koruma devreleri** — elektrostatik boşalmaya karşı
- **Güç pad'leri ve besleme yapıları**
- **Paketleme için gereken çerçeve**

Bunlar analog tasarım bilgisi isteyen, standart hücre kütüphanesiyle
yapılamayan yapılar. Caravel bu çerçeveyi hazır veriyor.

## 110.2 Caravel'in yapısı ✔

Depodan doğruladığım boyutlar (`efabless/caravel`,
`openlane/chip_dimensions.txt` ve `openlane/caravel_core/config.tcl`):

| Blok | Boyut | Alan |
|---|---|---|
| Caravel çipi (tam) | 3.588 × 5.188 µm | **18,61 mm²** |
| `caravel_core` | 3.165 × 4.767 µm | 15,09 mm² |
| **`user_project_wrapper`** | **2.920 × 3.520 µm** | **10,28 mm²** |

Kaynak: `caravel_user_project/openlane/user_project_wrapper/config.json`:

```json
"FP_SIZING": "absolute",
"DIE_AREA": "0 0 2920 3520"
```

**Videodaki "10 mm² kullanıcı alanı" birebir doğrulandı** ✔ — gerçek
değer 10,28 mm².

Ölçek duygusu için: Bölüm 102.5'te ölçtüğüm I2C tasarımı 7.126 µm²,
yani **0,007 mm².** Kullanıcı alanının yaklaşık binde yedisi. Caravel'in
sunduğu yer, bu seride tasarlanan devrenin bin katından fazlası.

Çipin geri kalanı (18,61 − 10,28 = 8,33 mm²) yönetim SoC'si, I/O
halkası ve çevresel yapılara ait.

## 110.3 Kullanıcı alanının dış dünyayla arayüzü ✔

`verilog/rtl/__user_project_wrapper.v` port listesinden birebir:

| Arayüz | Genişlik | Ne için |
|---|---|---|
| Wishbone slave | `wbs_adr_i[31:0]`, `wbs_dat_i[31:0]`, `wbs_dat_o[31:0]`, `wbs_sel_i[3:0]`, `wbs_stb_i`, `wbs_cyc_i`, `wbs_we_i`, `wbs_ack_o` | Yönetim işlemcisinin kullanıcı tasarımına yazmaç erişimi |
| Logic Analyzer | `la_data_in[127:0]`, `la_data_out[127:0]`, `la_oenb[127:0]` | **128 prob** — çip içi hata ayıklama |
| GPIO | `io_in`, `io_out`, `io_oeb`, her biri `[37:0]` | **38 pin** — dış dünya |
| Analog | `analog_io[28:0]` | 29 analog hat |
| Kesme | `user_irq[2:0]` | 3 kullanıcı kesmesi |

**"38 GPIO" doğrulandı** ✔ — `verilog/rtl/defines.v`:

```verilog
`define MPRJ_IO_PADS_1 19   /* user1 tarafındaki GPIO sayısı */
`define MPRJ_IO_PADS_2 19   /* user2 tarafındaki GPIO sayısı */
`define MPRJ_IO_PADS (`MPRJ_IO_PADS_1 + `MPRJ_IO_PADS_2)
```

19 + 19 = 38, çipin iki yanına eşit dağıtılmış.

Videoda sayı verilmeden geçilen Logic Analyzer probları **128 adet** —
kullanıcı tasarımının içindeki herhangi bir sinyali yazılımdan okumaya
veya sürmeye yarıyor. Fiziksel bir çipte oscilloscope tutulamayacağı
düşünülürse bu, hata ayıklamanın tek yolu.

## 110.4 Management SoC ✔ ○

Videoda anlatılan yapı depodan kısmen doğrulanıyor:

| İddia | Durum |
|---|---|
| RISC-V tabanlı yönetim işlemcisi | ✔ README: "RISC-V based SoC ... timers, uart, gpio" |
| ~2 KB RAM | ◐ `defines.v`: `RAM_BLOCKS 1`, `DFFRAM_WSIZE 4` — tek DFFRAM bloğu |
| ROM yok, SPI Flash'tan boot | ○ Depoda `spi/` dizini ve `buff_flash_clkrst.v` var, tutarlı |
| UART, SPI, Wishbone | ✔ |

`defines.v`'de dikkat çeken bir satır daha var:

```verilog
// `define USE_OPENRAM
`define USE_CUSTOM_DFFRAM
```

OpenRAM seçeneği yorum satırına alınmış; kullanılan bellek **DFFRAM**,
yani flip-flop'lardan kurulu bellek. Bölüm 95.7'deki tartışma tam olarak
buraya bağlanıyor: 6T SRAM bit hücresi on kat daha verimli olduğu halde
Caravel yönetim SoC'sinde flip-flop tabanlı bellek kullanılıyor. Sebebi
büyük olasılıkla küçük kapasitede (2 KB) OpenRAM makrosunun sabit çevre
devre maliyetinin kazancı yemesi — Bölüm 95.7'de ölçtüğüm %89–92'lik
çevre devre payı.

## 110.5 MPW ekonomisi ○

Videodaki rakamlar:

| Değer | Video |
|---|---|
| chipIgnite maliyeti | 9.750 USD ○ |
| Teslim edilen çip | ~50 adet + geliştirme kartı ○ |
| Wafer başına proje | ~40 ○ |
| Açık kaynak Open MPW | 0 USD ○ |

Bu rakamları bağımsız doğrulayamadım; ama ChipFoundry'nin bugünkü
chipIgnite SSS sayfası da benzer bir yapı tarif ediyor (bir Caravel
değerlendirme kartı, gönderimden teslime yaklaşık beş ay).

Bölüm 96'da bıraktığım MPW mantığı burada tamamlanıyor: bir wafer'ın
maliyeti tek tasarım için karşılanamaz, çok sayıda küçük tasarım aynı
wafer'a yerleştirilerek maliyet paylaşılır. Caravel bu paylaşımı
standartlaştıran şey — herkes aynı çerçeveyi kullandığı için
fabrikasyon tarafı tek bir tasarımla uğraşıyor.

## 110.6 Önemli güncelleme: efabless kapandı ✔

**Bu kitabın okuyucusuna verilmesi gereken en kritik bilgi.** Ders 14'ün
çekilmesinden yaklaşık bir yıl sonra:

Efabless, Series B turunu kapatamadığını duyurarak faaliyetlerini durdurdu ve ekibini işten çıkardı. Şirketin CEO'su Mike Wishart, fon turunu tamamlayamadıklarını ve bu nedenle operasyonların ikinci bir duyuruya kadar durdurulduğunu belirtti. Kapanma **Mart 2025**'te gerçekleşti.

Kapanmanın anında etkisi büyük oldu: Tiny Tapeout gibi efabless altyapısına dayanan projeler belirsizliğe düştü. TT08 paketleme aşamasında, TT09 ise hâlâ SkyWater fabrikasında bekliyordu; bu iki koşuda sırasıyla 135 ve 369 proje bulunuyordu.

Ancak hikâye burada bitmiyor. Eylül 2025'te ChipFoundry adıyla faaliyet gösteren Umbralogic Technologies LLC, efabless'in fikri mülkiyet ve teknoloji varlıklarını — 15 tescilli patent ve 3 başvuru dahil — satın aldığını duyurdu.

Bugünkü durum:

| Konu | Durum |
|---|---|
| Caravel deposu | Yaşıyor. `chipfoundry/caravel` olarak sürdürülüyor; `efabless/caravel` de erişilebilir |
| chipIgnite programı | ChipFoundry altında devam ediyor |
| Shuttle takvimi | Seyrekleşti: 2025'te iki, 2026'da üç shuttle — efabless dönemindeki üç aylık düzenin yerine |
| Yeni seçenekler | Caravel Mini (36 GPIO, ~2 mm² kullanıcı alanı) ve Frigate (Hazard3 RISC-V çekirdekli yeni nesil platform) |
| Kullanıcı alanı | Değişmedi — ChipFoundry da tasarımların 10 mm²'lik Caravel kullanıcı alanına sığmasını şart koşuyor |
| Tiny Tapeout | ChipFoundry shuttle'larıyla devam ediyor |

**Kitabın okuyucusuna tavsiyesi:** Ders 14–16'daki teknik içerik
geçerliliğini koruyor — Caravel mimarisi, `user_project_wrapper`
arayüzü, 38 GPIO, 128 LA probu, 10 mm² alan hiçbiri değişmedi. Değişen
şey **hizmet sağlayıcı ve takvim.** Videolardaki efabless bağlantıları
ve fiyatlar güncel değil; başvuru yapacak biri ChipFoundry tarafına
bakmalı.

Bir de daha genel bir ders var. Bölüm 94.1'de açık kaynak yığının üç
ayağını saymıştım: RTL, EDA, PDK. Üçü de açık kaynak olduğu için
yaşamaya devam ediyor — Caravel, OpenLane ve SKY130 bugün de erişilebilir.
**Kırılgan olan dördüncü ayaktı: üretim hizmeti.** O ticari bir şirkete
bağlıydı ve şirket düşünce hizmet de durdu. Açık kaynak donanım
ekosisteminin en zayıf halkasının nerede olduğunu bundan iyi gösteren
bir örnek yok.

## 110.7 Bu bölümde neyi üretemedim ◐

Caravel akışı OpenLane, Docker ve tam PDK gerektiriyor; bu ortamda
çalıştıramadım. Doğrulamalar `efabless/caravel` ve
`efabless/caravel_user_project` depolarının kaynak dosyaları ile
web araştırması üzerinden yapıldı.

Video zaten terminal veya kod içermiyor; bu bölümde asıl kazanç,
videoda söylenen mimari rakamların depodan birebir doğrulanabilmesi
oldu.
