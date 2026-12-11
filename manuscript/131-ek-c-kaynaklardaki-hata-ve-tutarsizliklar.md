# Ek C — Kaynaklardaki hata ve tutarsızlıklar

Bu ek, beş kısmın tamamında kaynak materyalde (video anlatımı, slayt, depo kodu,
üretici dokümanı) bulunan hata ve tutarsızlıkları tek yerde toplar. Kayıtlar
ilgili bölümlerden **olduğu gibi** aktarılmıştır; bu ekte yeniden yorumlanmamıştır.

Bulguların kaynak dağılımı:

| Kısım | Konu | Yapılı kayıt |
|---|---|---|
| III | Bilgisayar Mimarisi | 12 |
| IV | Zynq SoC | 12 |
| V | Çip Tasarımı | 38 |
| — | **Toplam** | **62** |

Bunlara ek olarak, kitabın gövdesinde bir hata veya tutarsızlığı ayrıntılı
anlatan **19 alt bölüm** var; hepsi bu ekin sonunda dizinlenmiştir.

---

## C.1 Yapılı kayıtlar

| # | Kaynak | Bulgu | Doğrusu / nasıl çözüldü | Ayrıntı |
|:----|:---------|:--------------|:------------------|:------|
| C.1 (III) | `week4/register.v` | Port `rstn`, kod `rst` — derlenmiyor | — | Bölüm 50.4 |
| C.2 (III) | `week8/lw_sw.asm` | `sw x9,48,(x22)` fazladan virgül | — | Bölüm 59.5 |
| C.3 (III) | `week8/procedure.asm` | Başlık yorumu kodun yaptığı işi yanlış tarif ediyor (45 yerine 50) | — | Bölüm 61.4 |
| C.4 (III) | `week8/procedure.asm` | `s0` ilklenmemiş, `x0` olmalıydı | — | Bölüm 61.4 |
| C.5 (III) | `lecture01` s.43, `lecture06` s.6 | "Double Precision : 32-bit" — 64 olmalı | — | Bölüm 43.5 |
| C.6 (III) | `lecture06` s.4 | Dönüşüm tablosunda "Elde" sütunu | — | Bölüm 55.1 |
| C.7 (III) | `lecture06` s.18 | Quad precision bias 16363 — 16383 olmalı | — | Bölüm 56.2 |
| C.8 (III) | `lecture08` s.11 | `sw x9,48,(x22)` (depoya da geçmiş) | — | Bölüm 59.5 |
| C.9 (III) | `lecture08` s.12 | `slri` — `srli` olmalı (depoda düzeltilmiş) | — | Bölüm 59.5 |
| C.10 (III) | `lecture12` s.12 (Mealy) | Durum diyagramı ile kod uyuşmuyor | — | Bölüm 51.3 |
| C.11 (III) | `lecture13` s.16 | Erişim izinin son iki etiketi ters | — | Bölüm 70.3 |
| C.12 (III) | Vize çözüm anahtarı | Üç dizgi hatası (sonuçlar doğru) | — | 62.1, 62.4 |
| C.13 (IV) | Video özeti ↔ depo | `slv_reg0` = LED, `slv_reg1` = anahtar | **Tam tersi**: `slv_reg0` = anahtar, `slv_reg1` = LED — AXI4-Lite testbench yazıldı, özetin iddiası sınandı ve yanlışlandı | Bölüm 80.8 |
| C.14 (IV) | Video özeti ↔ depo | DDR "1 GB" | **512 MB** — DS190, Tcl (`0x1FFFFFFF`), linker script ve `PCW_DDR_RAM_HIGHADDR` — dört bağımsız kaynak | Bölüm 76.3 |
| C.15 (IV) | Video özeti ↔ depo | "256 bayt" gönderiliyor | **256 sözcük = 1.024 bayt** — `iTxSetLen(256 × 4)` çağrısı kaynakta | Bölüm 90.3 |
| C.16 (IV) | Video özeti ↔ depo | IP adı `led_switch`, port `switch_i` | `mba_ledsw`, port `sw_i` — Depodaki dosya adları | Bölüm 80.1 |
| C.17 (IV) | Video özeti ↔ depo | IP adı `uart_axi_full` | `uart_axifull` — Depodaki dosya adları | Bölüm 83.1 |
| C.18 (IV) | Video özeti ↔ depo | Bekleme `XDmaPs_IsDone(...)` ile | Öyle bir çağrı **yok**; kesme işleyicisi bir bayrak set ediyor, `main()` bayrak üzerinde dönüyor — Kaynak okundu | Bölüm 88.4 |
| C.19 (IV) | Video özeti ↔ depo | `XLlFifo_TxSetLen`, `XLlFifo_Write` | `XLlFifo_iTxSetLen`, `XLlFifo_TxPutWord`, `XLlFifo_iTxVacancy` — Kaynak okundu | Bölüm 90.3 |
| C.20 (IV) | Video özeti ↔ depo | Boot pinleri "MIO 2–8" | ZedBoard'da yalnızca MIO[6:2] jumper'lı; **boot aygıtını sadece MIO[5:3] seçer** — ZedBoard Hardware User's Guide | Bölüm 84.6 |
| C.21 (IV) | APU frekansı | 666,67 MHz (çipin -1 sınıfı tavanı) | **650 MHz** (`PCW_APU_PERIPHERAL_FREQMHZ`) | Bölüm 78.4 |
| C.22 (IV) | Araç sürümü | 2020.1 | `.xsa` bitstream başlığı: **2094.1**, 15.01.2023 | Bölüm 85.2 |
| C.23 (IV) | Scatter-gather | Değiniliyor | Tasarımda **kapalı** (`C_INCLUDE_SG {0}`) | Bölüm 89.5 |
| C.24 (IV) | "Kesme kurulmalı" | Öneri olarak veriliyor | `XAxiCdma_IntrEnable` kodda **zaten var**; eksik olan beklemenin kaldırılması | Bölüm 89.2 |
| C.25 (V) | OpenLane README (Haz. 2022) | Nihai GDS için `results/magic/spm.gds` yolunu gösteriyor | `results/signoff/spm.gds`. Dizin Kas. 2021'de yeniden adlandırılmış, README Eyl. 2022'ye kadar güncellenmemiş. | Bölüm 98.4 |
| C.26 (V) | Gemini Ders 1 özeti | Hocanın `results/def` ve `results/gds` klasörlerini açtığını yazıyor | Bu adlarda dizin OpenLane'de hiç olmadı. Gerçek yapı `results/<aşama>/`. | Bölüm 98.1 |
| C.27 (V) | Gemini Ders 1 özeti | Önceki serilere atıf sayarken "PLC" serisinden bahsediyor | Hocanın PLC serisi yok. Muhtemelen "Mantıksal Devre" ya da "Bilgisayar Mimarisi" kastedildi. Düşük önemde, kitaba alınmadı | — |
| C.28 (V) | Ders 2 (video) / Gemini özeti | SRAM makrolarının "PDK içinde bulunduğu" söyleniyor | `google/skywater-pdk` içinde SRAM kütüphanesi yok. Bit hücresi ayrı depoda (`skywater-pdk-libs-sky130_fd_bd_sram`), hazır makrolar `efabless/sky130_sram_macros` deposunda ve `open_pdks`'e `--enable-sram-sky130` ile isteğe bağlı kuruluyor. | Bölüm 95.7 |
| C.29 (V) | Ders 2 (video) | SRAM'ın flip-flop'a göre "katbekat" az yer kapladığı, nicelik verilmeden söyleniyor | Bit hücresi düzeyinde doğru ve ölçüldü: 10,6 kat (1,896 µm² / 20,019 µm²). Ancak tam OpenRAM makrosu düzeyinde oran 1,2 kata düşüyor, çünkü makronun %89–92'si çevre devre. Nüans Bölüm 95.7'de | Bölüm 95.7 |
| C.30 (V) | Ders 2 (video) | Süreç "aslında 150nm, 130nm eşdeğeri" olarak tarif ediliyor | Yön doğru, ifade bulanık. PDK belgeleri "180nm–130nm hibrit" diyor; "130nm" adı 8. nesil SONOS nodundan geliyor; 150nm ise `poly.1a` kuralındaki minimum kapı uzunluğu. | Bölüm 95.2 |
| C.31 (V) | Ders 3 (video) / Gemini özeti | `designs/`, `pdks/`, `configuration/` üçü birlikte "OpenLane dizinleri" olarak tanıtılıyor | `pdks/` depoda yoktur, `make pdk` tarafından oluşturulur ve `PDK_ROOT` ile başka yere alınabilir. Klonlayıp `pdks/` arayan bulamaz. | Bölüm 97.1 |
| C.32 (V) | **OpenLane kaynak kodu** (Tem. 2022) | `SYNTH_CLOCK_UNCERTAINITY` değişkeni yazım hatalı (fazladan `I`). Dört dosyada bu haliyle geçiyor | OpenLane hatası. 7 Eyl. 2022'de `63b5966c` (PR #1333) ile düzeltilmiş, geriye uyumluluk eklenmiş. | Bölüm 100.6 |
| C.33 (V) | **Hocanın `config.tcl`'i** (satır 23–24) | `SYNTH_CLOCK_UNCERTAINTY` iki kez atanmış | Ders 4 dönemindeki OpenLane bu adı okumuyordu, satırlar etkisizdi; Eyl. 2022 sonrası çalışır hale geldi. Aynı değişkenin üst üste iki kez atanması her durumda gereksiz. | Bölüm 100.6 |
| C.34 (V) | Gemini Ders 4 özeti | FPU kaynağı için OpenCores'un yanında bir GitHub kopyası (Mustafa Doğru) veriliyor | Video açıklamasında OpenCores FPU bağlantısı var ◐; GitHub kopyası doğrulanamadı, kitapta ○ olarak bırakıldı | — |
| C.35 (V) | Gemini Ders 5 özeti | Linter log dosyası `0-linter.log` olarak veriliyor | Gerçek ad öneksiz `linter.log`; bu dosya `index_file`'dan geçmediği için sayı öneki almaz. Yolu `logs/synthesis/linter.log`. | Bölüm 101.4 |
| C.36 (V) | Gemini Ders 5 özeti | Verilator'a parametre için `LINTER_INCLUDE_FILE` / `LINTER_EXTRA_ARGS` deneniyor | Bu adlarda değişken yok. Gerçekleri `LINTER_DEFINES`, `LINTER_RELATIVE_INCLUDES`, `LINTER_INCLUDE_PDK_MODELS`. | Bölüm 101.3 |
| C.37 (V) | Gemini Ders 5 özeti | `QUIT_ON_LINTER_ERRORS 0` "hataları uyarıya çevirir" deniyor | Çevirmiyor. Yalnızca akışın durmasını engelliyor; log'daki `%Error` satırları aynen kalıyor. | Bölüm 101.5 |
| C.38 (V) | **OpenCores I2C çekirdeği** (SVN rev 76) | `i2c_master_byte_ctrl.v` satır 230'daki `case (c_state)` tüm durumları kapsamıyor | Verilator `CASEINCOMPLETE` veriyor; hocanın videoda gösterdiği bulgu bağımsız olarak doğrulandı. | Bölüm 101.6 |
| C.39 (V) | **OpenCores I2C çekirdeği** (SVN rev 76) | `i2c_master_bit_ctrl.v` satır 257'de 14 bitlik `filter_cnt`'e 16 bitlik ifade atanıyor | Verilator `WIDTHTRUNC`. Videoda değinilmiyor, bu kitapta bulundu. | Bölüm 101.6 |
| C.40 (V) | Ders 6 (video) | Flatten deneyi 691 / 774 hücre olarak veriliyor; hücre sayısından alan sonucu çıkarılıyor | Sonuç (flatten alan kazandırır) doğrulandı: 7.125,58 vs 7.284,49 µm². Ancak hücre sayısı bu ortamda ters yönde hareket ediyor (769 vs 748). Hücre sayısı ile alan aynı şey değil. | Bölüm 102.5–102.6 |
| C.41 (V) | Gemini Ders 6 özeti | `SYNTH_NO_FLAT` ile `SYNTH_FLAT_TOP` ayrımı yapılmıyor | İki ayrı değişken: `SYNTH_NO_FLAT` sentezdeki `flatten` adımını, `SYNTH_FLAT_TOP` elaborasyondaki üst modül düzleştirmesini kontrol eder. | Bölüm 102.8 |
| C.42 (V) | Gemini Ders 7 özeti | SDC komutları arasında `set_max_delay`, `set_min_delay`, `set_false_path` OpenLane'in ürettiği dosyada varmış gibi aktarılıyor | Bu üçü `scripts/base.sdc`'de yok. OpenLane'in ürettiği kısıtlar `create_clock`, `set_input_delay`, `set_output_delay`, `set_max_fanout`, `set_max_transition`, `set_driving_cell`, `set_load`, `set_clock_uncertainty`, `set_clock_transition`, `set_timing_derate`. | Bölüm 103.3 |
| C.43 (V) | **Hocanın `picorv32.sdc`'si** | Yalnızca `set_units` ve `create_clock` içeriyor | `BASE_SDC_FILE` ile varsayılan SDC'nin yerine geçtiği için giriş/çıkış gecikmesi, fanout, transition ve derate kısıtlarının tamamı devre dışı kalıyor. STA yalnızca register-to-yazmaç yollarını görüyor. | Bölüm 103.3 |
| C.44 (V) | Gemini Ders 8 özeti | 33 pinin "güç pinleriyle birlikte" olduğu söyleniyor | 33 tam olarak sinyal pini sayısı (3+8+8+14 bit). `vccd1`/`vssd1` eklenirse 35 olurdu; güç pinleri IO placer'ın değil PDN'nin işi. | Bölüm 104.4 |
| C.45 (V) | Gemini Ders 8 özeti | `run_floorplan` alt adımı `place_io` olarak veriliyor | `FP_PIN_ORDER_CFG` tanımlıyken çalışan yordam `place_io_ol`; `place_io` yalnızca pin dosyası yokken çağrılır. Log'da doğru satırı bulmak için önemli. | Bölüm 104.1 |
| C.46 (V) | Ders 9 (video) | Congestion çözümü için `PL_TARGET_DENSITY` 0,1–0,3 aralığına çekilmesi öneriliyor | Yön doğru, aralık aşırı. 0,55'ten 0,1'e inmek çekirdeğin büyük kısmını boşa çıkarır. 0,05–0,10'luk adımlarla denemek alan kaybını sınırlar. | Bölüm 105.5 |
| C.47 (V) | **Hocanın `config.tcl`'i** | `GRT_ALLOW_CONGESTION 1` ile tıkanıklığa rağmen devam ediliyor | Tıkanıklığı çözmüyor, erteliyor; detaylı yönlendirmede DRC ihlali olarak geri gelebilir. | Bölüm 105.5 |
| C.48 (V) | Ders 10 (video) | `wb_clk_i` netlist'te 157 satırda geçiyor, bunun "155 flip-flop + 2 wire" olduğu söyleniyor | Toplam doğru, ayrışım değil: 154 flip-flop + `input` + `wire` + modül başlığı satırı = 157. Flip-flop sayısı 154. | Bölüm 106.2 |
| C.49 (V) | Ders 10 (video) | `clkbuf_16`'nın "16 çıkışı" olduğu izlenimi veriliyor | Sonek fan-out değil sürücü gücü. Fan-out'u `CTS_SINK_CLUSTERING_SIZE` (25), `CTS_SINK_CLUSTERING_MAX_DIAMETER` (50 µm) ve `CTS_MAX_CAP` (1,53 pF) belirler. | Bölüm 106.3–106.4 |
| C.50 (V) | Ders 10 (video) | CTS sonrası netlist bulunamıyor, kod okumaktan vazgeçiliyor | `results/cts/` gerçekten `.v` içermiyor, ama tamponlu netlist `tmp/cts/` altında `<tasarım>.resized` adıyla mevcut. | Bölüm 106.5 |
| C.51 (V) | **Bu kitap, Bölüm 104.8** | `RT_MAX_LAYER met4` ayarının sebebi "PDN çakışması" diye yazılmıştı | PDK varsayılanı met5; sinyaller normalde beş katmanı da kullanabilir. met4 sınırı tasarımcı tercihi. Bölüm 104.8 düzeltildi, ayrıntısı Bölüm 107.4 | Bölüm 104.8 |
| C.52 (V) | Ders 8, 11 ve 13 | Aynı tasarım için üç farklı alan rakamı: ~140 µm (Ders 8'deki strap aralığından çıkarım), 250×250 µm (Ders 11), 300×300 µm (Ders 13) | Çelişki değil: hoca akışı dersler arasında farklı `config.tcl` ayarlarıyla defalarca çalıştırmış. Bu serideki alan rakamları tek bir çalışmaya ait değil, karşılaştırılmamalı. ve 17.5 | Bölüm 107.6 |
| C.53 (V) | Ders 12 (video) | DRC örneği "iki metal çizgi en fazla 1 mikron yaklaşabilir" | Mertebe yanlış. sky130'da `m1.2` = 0,140 µm, `m3.2` = 0,300 µm, `m5.2` = 1,600 µm. Videodaki rakam alt katmanların yedi katı. | Bölüm 108.4 |
| C.54 (V) | Ders 12 (video) | Elektro-göç sign-off kontrol listesinde sayılıyor | Sektörde doğru, ama OpenLane bu analizi yapmıyor — `2023.09.21` sürümünde "electromigration" geçen tek dosya yok. Sıcaklık ve crosstalk analizleri de yok. | Bölüm 108.7 |
| C.55 (V) | **Bu kitap, Bölüm 106.1** | `MAX_FANOUT_CONSTRAINT` değeri 10 olarak yazılmıştı | Doğrulanmamış bir sayıydı; elimdeki `open_pdks` sürümünde bu değişkenin tanımı yok. Sayı kaldırıldı. Doğrulanan tek fanout değeri `CLOCK_BUFFER_FANOUT` = 16 | — |
| C.56 (V) | **Ders 1, 2 ve 14'ün tamamı** | efabless üzerinden üretim, Open MPW ve chipIgnite güncel hizmetler olarak anlatılıyor | efabless Mart 2025'te kapandı. Varlıkları Eylül 2025'te ChipFoundry tarafından satın alındı; chipIgnite orada sürüyor ama shuttle takvimi seyrekleşti. Teknik içerik (Caravel mimarisi, 38 GPIO, 10 mm²) geçerli; hizmet sağlayıcı ve fiyatlar değil. | Bölüm 110.6 |
| C.57 (V) | Gemini Ders 14 özeti | Logic Analyzer probları sayı verilmeden geçiliyor | 128 adet (`la_data_in/out/oenb [127:0]`). | Bölüm 110.3 |
| C.58 (V) | Gemini Ders 15 özeti | Yapılandırma klasörü `openlane/user_project_example/` olarak veriliyor | Gerçek ad `openlane/user_proj_example/`. `make` hedefi klasör adından türetildiği için yanlış yazım komutu çalıştırmaz. | Bölüm 111.2 |
| C.59 (V) | Ders 14 ile Ders 15 arasında | Çip adedi Ders 14'te ~50, Ders 15'te 100 olarak veriliyor | Aynı 9.750 USD karşılığında iki farklı adet. Hangisinin doğru olduğu belirlenemedi; efabless kapandığı için teyit de edilemiyor. | Bölüm 111.7 |
| C.60 (V) | Ders 16 (video) | `user_project_wrapper` alanı KLayout cetveliyle 2900 × 3000 µm ölçülüyor | Gerçek değer 2.920 × 3.520 µm. Genişlik isabetli, yükseklik %15 düşük okunmuş. 3000 × 3000 değeri sky130'un değil `gf180mcu` varyantının. | Bölüm 112.2 |
| C.61 (V) | Ders 16 (video) | Hold onarımında eklenen tamponlar `clkbuf_8` ve `clkbuf_12` olarak anılıyor | `sky130_fd_sc_hd`'de `clkbuf_12` yok; saat tamponları yalnızca 1/2/4/8/16. `buf_12` var ve hold onarımında kullanılması beklenen de odur. | Bölüm 112.6 |
| C.62 (V) | **Bu kitap, Bölüm 109.2 (ilk hali)** | `FP_PDN_MULTILAYER`'ın OpenLane 1'de bulunmadığı, hocanın etkisiz bir ayar yazdığı iddia edilmişti | **Yanlıştı.** Değişken 25 Ara. 2023'te `dbcc8252` (PR #2066) ile OpenLane 1'e eklendi; videodan iki ay önce. Kontrol için seçtiğim `2023.12.22` etiketi commit'ten üç gün öncesine denk geliyordu, aradaki 2024.01 etiketleri gözden kaçmıştı. Bölüm 109.2 yeniden yazıldı | Bölüm 109.2 |

---

## C.2 Ayrıntılı anlatılan bulgular (dizin)

| Kısım | Bölüm |
|---|---|
| I | 9.2 `reg` Zorunluluğu ve Bir Yanlış Anlaşılma |
| I | 9.3 Hassasiyet Listesi: Canlı Bir Hata Gösterimi |
| I | 13.5 K-Map Ödev Hataları ve Bir Canlı Hata Yakalama |
| I | 15.4 Bir Canlı Hata: Zamanlama Unutulursa Filtre Anlamsızlaşır |
| III | 50.4 N-bitlik yazmaç — ve iki ayrı hata |
| III | 59.5 Slaytlarda iki assembly hatası |
| IV | 80.10 Videodaki hata: unutulan kısıt dosyası |
| IV | 83.6 Testbench'i çalıştırma: bulunan hata |
| IV | 91.6 Bulunan bir tutarsızlık: işaretli mi, işaretsiz mi? |
| IV | 92.3 Depodaki kodda bulunan sorunlar (üç bulgu + bir tamamlanmamış testbench) |
| IV | 92.4 Kart olmadan doğrulanamayanlar (yalnız videoya dayanan iddialar) |
| V | 93.2 Hatanın maliyeti asimetriktir ○ |
| V | 95.7 SRAM meselesi: hoca haklı, ama gerekçe düzeltilmeli ✔ |
| V | 98.4 Tuzak: OpenLane'in kendi README'si o tarihte yanlış yol gösteriyordu ✔ |
| V | 100.6 Bulunan hata: hocanın `config.tcl`'inde etkisiz iki satır — ama sadece bir dönem ✔ |
| V | 101.5 Hata ve uyarı nasıl sayılıyor ✔ |
| V | 107.8 Silikonda düzeltme şansı yok ○ |
| V | 111.7 Çip adedi: dersler arası tutarsızlık ○ |
| V | 112.6 Düzeltme: `clkbuf_12` diye bir hücre yok ✔ |
