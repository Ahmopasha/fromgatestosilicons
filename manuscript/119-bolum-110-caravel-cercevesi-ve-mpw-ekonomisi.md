# Bölüm 110 — Caravel çerçevesi ve MPW ekonomisi

Bölüm 109'da GDS dosyasının üretimi anlatıldı. O dosya tek başına fabrikaya gönderilemez. Bu bölüm eksik halkayı — Caravel'i — anlatıyor
ve kitabın Bölüm 96'da bıraktığı Open MPW konusunu tamamlıyor.

## 110.1 Neden GDS tek başına yetmez ○

Derste verilen gerekçe şudur: Bölüm 109.4'te anlatılan `results/signoff/<tasarım>.gds` yalnızca çekirdeği içerir. Hoca iki eksik sayıyor:

- **I/O pad'leri** — dış dünyaya bağlantıyı sağlayan giriş/çıkış makroları
- **Besleme bağlantıları** — hem çekirdeğin hem pad'lerin gücü

Bunlara genel olarak iki şey daha eklenir: pad'lerdeki elektrostatik boşalma (ESD) koruması ve paketleme için gereken çerçeve.

Bu yapılar standart hücre kütüphanesinde bulunmaz; özel I/O hücreleri ve ayrı bir yerleşim çalışması gerektirir. Caravel bu çerçeveyi hazır veriyor.

## 110.2 Caravel'in yapısı ✔

Caravel çipi, dışta I/O halkasından ve içte `caravel_core` bloğundan oluşur; `caravel_core` içinde yönetim SoC'u ile kullanıcı tasarımına ayrılan `user_project_wrapper` alanı bulunur.

Depodan doğrulanan boyutlar (`efabless/caravel`,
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

**Videodaki "10 mm² kullanıcı alanı" depoyla uyumlu** ✔ — yuvarlanmış bir değer; hesaplanan alan 10,28 mm².

Ölçek duygusu için: Bölüm 102.5'teki I2C tasarımının sentez sonrası hücre alanı 9.298 µm², yani **0,009 mm².** Kullanıcı alanının yaklaşık on binde dokuzu (≈ %0,09). Caravel'in sunduğu yer, bu hücre alanının yaklaşık 1.105 katı.

Çipin tamamı ile kullanıcı alanı arasındaki fark 18,61 − 10,28 = 8,33 mm²'dir; yönetim SoC'u, I/O halkası, çevresel yapılar ve aradaki boşluklar bu farkın içindedir.

## 110.3 Kullanıcı alanının dış dünyayla arayüzü ✔

`efabless/caravel` deposundaki `verilog/rtl/__user_project_wrapper.v` port listesindeki başlıca sinyaller (besleme uçları dışında):

| Arayüz | Sinyaller | Ne için |
|---|---|---|
| Saat ve sıfırlama | `wb_clk_i`, `wb_rst_i`, `user_clock2` | Wishbone saati ve sıfırlaması; bağımsız kullanıcı saati |
| Wishbone slave | `wbs_adr_i[31:0]`, `wbs_dat_i[31:0]`, `wbs_dat_o[31:0]`, `wbs_sel_i[3:0]`, `wbs_stb_i`, `wbs_cyc_i`, `wbs_we_i`, `wbs_ack_o` | Yönetim işlemcisinin kullanıcı tasarımına yazmaç erişimi |
| Logic Analyzer (LA) | `la_data_in[127:0]`, `la_data_out[127:0]`, `la_oenb[127:0]` | **128 prob** — çip içi hata ayıklama |
| GPIO | `io_in`, `io_out`, `io_oeb`, her biri `[37:0]` | **38 pin** — dış dünya |
| Analog | `analog_io[28:0]` | 29 analog hat; ek pin değil, GPIO pad'lerinin bir bölümüne (GPIO 7–35) doğrudan bağlantı |
| Kesme | `user_irq[2:0]` | 3 kullanıcı kesmesi |

Adlardaki in/out kullanıcı tasarımına göredir; `io_oeb` etkin-düşük çıkış iznidir (0 iken pad çıkış olarak sürülür), `la_oenb` da etkin-düşüktür: bit 0 iken yönetim SoC'u ilgili `la_data_in` hattını sürer (bkz. Bölüm 111.3).

**"38 GPIO" doğrulandı** ✔ — aynı depodaki `verilog/rtl/defines.v`:

```verilog
`define MPRJ_IO_PADS_1 19   /* user1 tarafındaki GPIO sayısı */
`define MPRJ_IO_PADS_2 19   /* user2 tarafındaki GPIO sayısı */
`define MPRJ_IO_PADS (`MPRJ_IO_PADS_1 + `MPRJ_IO_PADS_2)
```

19 + 19 = 38; GPIO'lar iki gruba (user1 ve user2) eşit bölünmüş.

Logic Analyzer probları, hocanın da söylediği gibi, **128 adet** — tasarımcının RTL'de LA hatlarına (`la_data_in` / `la_data_out`) bağladığı sinyalleri yönetim işlemcisinin yazılımından okumaya veya sürmeye yarıyor; hangi sinyallerin bağlanacağı üretimden önce belirlenir. Üretilmiş çipte iç düğümlere osiloskopla doğrudan erişilemediği için, GPIO ve Wishbone üzerinden yapılan gözlemin yanında LA hatları da önemli bir hata ayıklama aracıdır.

## 110.4 Management SoC ✔ ○

Yönetim SoC'unun gerçeklemesi ayrı bir depodadır (`efabless/caravel_mgmt_soc_litex`). Aşağıdaki tablo, videoda anlatılan özellikleri ve bunların bu depo ile `caravel` deposundaki dayanaklarını gösterir:

| İddia | Durum |
|---|---|
| RISC-V tabanlı yönetim işlemcisi | ✔ README: "RISC-V based SoC ... timers, uart, gpio"; çekirdek VexRiscv (`caravel_mgmt_soc_litex`) |
| 1–2 KB RAM | ✔ `mgmt_core.v`: 1 KB + 512 bayt DFFRAM, toplam 1,5 KB; hoca Ders 14'te "1 KB ya da 2 KB", Ders 15'te dosyaya bakarak 1 KB + 512 bayt diyor ○ |
| ROM yok, SPI Flash'tan boot | ○ videoda anlatılıyor |
| UART, SPI, Wishbone | ◐ UART: yukarıdaki README alıntısı; Wishbone: 110.3'teki `wbs_*` portları; SPI: videoya göre |

`defines.v`'de dikkat çeken bir satır daha var:

```verilog
// `define USE_OPENRAM
`define USE_CUSTOM_DFFRAM
```

`caravel` deposundaki `defines.v`, OpenRAM seçeneğini yorum satırına alıp **DFFRAM** seçeneğini, yani SRAM bit hücresi yerine standart hücrelerden (flip-flop ya da latch) kurulan belleği etkinleştiriyor. Tek portlu 6T SRAM bit hücresi, yalnızca saklama hücreleri karşılaştırıldığında bir flip-flop hücresinden yaklaşık on kat küçük olduğu halde (Bölüm 95.7) `defines.v` standart hücre tabanlı belleği seçiyor. Hoca Ders 15'te önceden OpenRAM kullanıldığını, sorun çıktığı için bırakıldığını söylüyor ○. Depoda bu seçimin gerekçesi belirtilmiyor; olası bir neden de küçük kapasitede OpenRAM makrosunun çevre devre payının yüksek olmasıdır (bkz. Bölüm 95.7'deki %89–92'lik pay).

## 110.5 MPW ekonomisi ◐ ○

chipIgnite, efabless'in ücretli MPW programıydı; Open MPW ise Bölüm 96'da anlatılan ücretsiz programdı. Videodaki rakamlar:

| Değer | Video |
|---|---|
| chipIgnite maliyeti | 9.750 USD ○ |
| Teslim edilen çip | "sanırım 50 adet" (Ders 14), 100 adet (Ders 15, 16) + geliştirme kartı ○ (Bölüm 111.7) |
| Ücretsiz bir Open MPW turundaki proje yeri | ~40 (Ders 6) ○ |
| Açık kaynak Open MPW | 0 USD ○ |

Tablodaki bütün değerler videoya ve videonun çekildiği döneme aittir (○); efabless'in kapanması nedeniyle (bkz. 110.6) güncel fiyat ya da seçenek olarak okunmamalıdır. ChipFoundry sitesine göre Aralık 2026 itibarıyla ücret tapeout başına 14.950 USD'dir; karşılığında 100 QFN (bir çip paketi türü) örnek ve bir değerlendirme kartı verilir. Güncel bilgi için chipfoundry.io'ya bakılmalıdır.

Bölüm 96'da başlanan MPW mantığı burada tamamlanıyor. Maske seti ve wafer üretiminin sabit maliyeti, az sayıda çip isteyen tek bir tasarım için çok yüksektir; MPW'de çok sayıda küçük tasarım aynı maske setini ve wafer'ı paylaşarak bu maliyeti bölüşür. Caravel bu paylaşımı standartlaştıran şey — Caravel çerçevesini kullanan projelerde çip boyutu ve pad yerleşimi aynıdır; projeden projeye esas olarak kullanıcı alanının içeriği değişir.

## 110.6 Önemli güncelleme: efabless kapandı ✔

Efabless, finansman sorunu nedeniyle faaliyetlerini durdurduğunu Mart 2025'in başında duyurdu. O sırada, küçük tasarımları ortak bir çipte toplayan ve üretimini o dönemde efabless üzerinden yürüten Tiny Tapeout projesinin TT08 üretim turu paketlenmeyi bekliyordu, TT09 ise SkyWater'daydı. ChipFoundry adıyla faaliyet gösteren Umbralogic Technologies LLC, Eylül 2025'te efabless'in varlıklarını 15 patent ve 3 patent başvurusuyla birlikte satın aldı.

Aralık 2026 itibarıyla durum (bilgi değişebilir; güncel durum için chipfoundry.io):

| Konu | Durum |
|---|---|
| Hizmet sağlayıcı | ChipFoundry (Umbralogic Technologies LLC) |
| Ücret | Tapeout başına 14.950 USD |
| Teslim | 100 QFN örnek ve değerlendirme kartı |
| Duyurulan tapeout tarihleri | 7 Aralık 2026 (dolu), 19 Mayıs 2027, 22 Eylül 2027 |

**Kitabın okuyucusuna tavsiyesi:** Bu bölümdeki mimari değerler incelenen `efabless/caravel` ve `efabless/caravel_user_project` depolarına aittir. Bu değerler ve Bölüm 111–112'deki teknik içerik, Caravel'i öğrenmek için geçerliliğini korur. Başvurudan önce güncel arayüz, alan, fiyat ve takvim koşulları chipfoundry.io'dan kontrol edilmelidir. Bu bölümde değiştiği belirtilen kalemler: **hizmet sağlayıcı, fiyat, teslim kapsamı ve takvim.** Videolardaki efabless bağlantıları ve fiyatlar güncel değil.

Bir de daha genel bir ders var. Bölüm 94.1'de açık kaynak yığının üç ayağı sayılmıştı: RTL, EDA, PDK. Üçü de açık kaynak olduğu için erişilebilir kaldı: Caravel, OpenLane ve SKY130. **Kırılgan olan dördüncü ayaktı: üretim hizmeti.** O ticari bir şirkete bağlıydı; şirket kapanınca hizmet kesintiye uğradı ve daha sonra başka bir şirket (ChipFoundry) altında yeniden sunulmaya başladı. Bu olay, açık kaynak RTL, EDA ve PDK erişilebilir kalsa bile üretim hizmetinin ticari bir sağlayıcıya bağlı olduğunu gösteriyor.

## 110.7 Bu bölümün sınırları ◐

Sarmalayıcı akışı ve ön kontrol kitap için çalıştırıldı (Bölüm 112.8); bu bölümdeki bilgiler ona değil, kaynak dosyalara dayanır. Boyut, arayüz, işlemci ve bellek bilgileri `efabless/caravel`, `efabless/caravel_user_project` ve `efabless/caravel_mgmt_soc_litex` depolarının kaynak dosyalarına (`main` dalı, Aralık 2026) dayanır. Fiyat ve adet bilgileri ile yönetim SoC'una ilişkin bazı ayrıntılar videoya özgüdür. Efabless'in kapanışına ve varlık devrine ilişkin bilgiler Tiny Tapeout'un "Efabless shuts down" duyurusuna (tinytapeout.com, Mart 2025) ve ChipFoundry'nin 3 Eylül 2025 tarihli basın duyurusuna (GlobeNewswire) dayanır. Güncel hizmet bilgileri ChipFoundry sitesinden (Aralık 2026) alınmıştır ve değişebilir.
