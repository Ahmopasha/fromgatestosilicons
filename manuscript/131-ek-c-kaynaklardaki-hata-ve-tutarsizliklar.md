# Ek C — Kaynaklardaki hata ve tutarsızlıklar

Bu ek, kaynak materyalde (video anlatımı, slayt, depo kodu, vize çözüm anahtarı) ve başvurulan
üçüncü taraf kaynaklarda (OpenLane, OpenCores) bulunan hataları,
tutarsızlıkları, güncelliğini yitirmiş bilgileri ve ek açıklama gerektiren
ifadeleri tek yerde toplar. Her kaydın gerekçesi, "Ayrıntı"
sütununda gösterilen bölümdedir. Amaç eleştiri değil, aynı materyali
kullanacak bir sonraki kişiye zaman kazandırmaktır.

Kayıtlar yalnızca bu kitapta karşılaştırılan kaynaklara dayanır; bir
hatanın burada bulunmaması, kaynağın o noktada denetlendiği anlamına
gelmez.

| Kısım | Konu | Kayıt |
|---|---|---|
| III | Bilgisayar Mimarisi | 10 |
| IV | Zynq SoC | 4 |
| V | Çip Tasarımı | 24 |
| — | **Toplam** | **38** |

Ayrıca, bir hatayı ya da tutarsızlığı ayrıntılı anlatan 15 alt bölüm
Bölüm C.2'de dizinlenmiştir. Bunların 7'si C.1'deki kayıtların ayrıntı
bölümüdür; Kısım I'deki dört ve Kısım IV'teki dört alt bölüm (80.10, 83.6,
91.6, 92.3) ise yalnızca bu dizinde yer alır. Dizin, C.1'in "Ayrıntı"
sütununda geçen bölümlerin tümünü içermez; her kaydın ayrıntı bölümü o
sütunda gösterilir.

## C.1 Kayıtlar

| # | Kaynak | Bulgu | Doğrusu ya da nasıl ele alındığı | Ayrıntı |
|:----|:---------|:--------------|:------------------|:------|
| K1 (III) | `week4/register.v` (depo) ve aynı modülün slaytı | Port adı `rstn`, koşuldaki ad `rst`; dosya derlenmiyor. Slaytta ayrıca `always` bloğunda atanan `q_o` portu `output reg` yerine `output` bildirilmiş | Koşul `if (!rstn)` olmalı; `q_o`, `output reg` bildirilmeli (depoda düzeltilmiş) | Bölüm 50.4 |
| K2 (III) | `lecture08` s.11 ve `week8/lw_sw.asm` | `sw x9,48,(x22)`: fazladan virgül hem slaytta hem depoda | `sw x9,48(x22)` | Bölüm 59.5 |
| K3 (III) | `lecture08` s.12 | `slri x20,x20,3`; RV32I'da böyle bir buyruk yok | `srli x20,x20,3`; depodaki dosyada doğru yazılmış | Bölüm 59.5 |
| K4 (III) | `week8/procedure.asm` | Başlık yorumu "birinci argümandan ikinciye kadar sayıların toplamı" diyor; `a0` = 5, `a1` = 10 için bu 45 eder, kodun sonucu 50 | Yorum kodun yaptığı işi (`a0` × `a1`) anlatmalı ya da döngü 61.4'teki gibi değiştirilmeli | Bölüm 61.4 |
| K5 (III) | `week8/procedure.asm` | Sayaç ve toplam, ilklenmemiş `s0` kullanılarak sıfırlanmak isteniyor; `s0` 0 değilse sonuç yanlış çıkar | `s0` yerine `x0` kullanılmalı | Bölüm 61.4 |
| K6 (III) | `lecture01` s.43, `lecture06` s.6 | Çift duyarlık (double precision) 32 bit yazılmış | 64 bit | Bölüm 43.5 |
| K7 (III) | `lecture06` s.18 | Quad precision bias 16.363 yazılmış | 16.383 | Bölüm 56.2 |
| K8 (III) | `lecture04` s.12 ve `week4/fsm_mealy.v` | S0 → S1 geçişinde durum diyagramı Y = 0, kod `y_o <= 1` diyor | Ders hangisinin doğru olduğunu söylemiyor; diyagram esas alınırsa dal `y_o <= 0` olmalı | Bölüm 51.3 |
| K9 (III) | `lecture13` s.16 | Erişim izinin son iki satırı `10010 hit`, `10000 miss` yazılmış | `10010 miss`, `10000 hit` | Bölüm 70.3 |
| K10 (III) | Vize çözüm anahtarı, soru 4 | CPI formülünün iki satırında `0.2+2`; `T(P2)` ara değeri 0,66 ms diye kesilmiş | `0.2*2` ve 0,667 ms; anahtarın sonuçları doğru | Bölüm 62.4 |
| K11 (IV) | Ders 3 (video) | APU frekansı 666 MHz | Depodaki tasarımlarda **650 MHz** (`PCW_APU_PERIPHERAL_FREQMHZ`) | Bölüm 78.4 |
| K12 (IV) | Videolar ve `ders14/system_wrapper.xsa` | Videolarda araç sürümü 2020.1 | Depodaki `.xsa`, **2021.1** ile üretilmiş (15.01.2023) | Bölüm 85.2 |
| K13 (IV) | Ders 15 (video) | Scatter-gather'a değiniliyor; bu, tasarımda kullanıldığı izlenimini verebilir | Depodaki tasarımda kapalı (`C_INCLUDE_SG {0}`); kod `XAxiCdma_SimpleTransfer` kullanıyor | Bölüm 89.5 |
| K14 (IV) | Ders 15 (video) ve `ders15` kodu | Gerçek sistemde `XAxiCdma_IntrEnable` ile kesme kurulması öneriliyor | Çağrı ve kesme altyapısı (GIC kurulumu, işleyici) kodda zaten var; eksik olan, meşgul beklemenin kaldırılması | Bölüm 89.2 |
| K15 (V) | OpenLane README (Haziran 2022) | Nihai GDS için `results/magic/spm.gds` yolu veriliyor | `results/signoff/spm.gds`; dizin Kasım 2021'de değişmiş, README Eylül 2022'ye kadar güncellenmemiş | Bölüm 98.4 |
| K16 (V) | Ders 2 (video) | SRAM makrolarının PDK'nin içinde bulunduğu söyleniyor | `google/skywater-pdk` içinde SRAM kütüphanesi yok; hazır makrolar ayrı bir depoda ve `open_pdks` bunları isteğe bağlı kuruyor | Bölüm 95.7 |
| K17 (V) | Ders 2 (video) | SRAM'ın flip-flop'tan "katbekat" az yer kapladığı, nicelik verilmeden söyleniyor | Bit hücresi düzeyinde 10,6 kat; küçük OpenRAM makrolarında ise bit başına alan flip-flop hücresiyle aynı mertebede | Bölüm 95.7 |
| K18 (V) | Ders 2 (video) | SKY130 "aslında 150 nm, 130 nm eşdeğeri" diye tarif ediliyor | PDK belgesi süreci 180 nm–130 nm hibrit olarak tanımlıyor; 150 nm, `poly.1a` kuralındaki en küçük poly genişliğidir; en küçük çizim kapı uzunluğunu da bu değer belirler | Bölüm 95.2 |
| K19 (V) | Ders 3 (video) | `designs/`, `pdks/` ve `configuration/` birlikte OpenLane dizinleri olarak tanıtılıyor | `pdks/` depoda yoktur; PDK'yi `make pdk` sonradan kurar. Varsayılan konum dersin dönemindeki sürümde `./pdks`, OpenLane 2023.09.21'de `$HOME/.volare`'dir ve `PDK_ROOT` ile değiştirilebilir | Bölüm 97.1 |
| K20 (V) | OpenLane kaynak kodu (Temmuz 2022) | Değişken adı `SYNTH_CLOCK_UNCERTAINITY` (fazladan `I`) | 7 Eylül 2022'de `63b5966c` commit'iyle (PR #1333) `SYNTH_CLOCK_UNCERTAINTY` oldu; eski ad da kabul ediliyor | Bölüm 100.6 |
| K21 (V) | Hocanın picorv32 `config.tcl` dosyası, satır 23–24 | `SYNTH_CLOCK_UNCERTAINTY` art arda iki kez atanıyor | İki satırın da etkisi yok: seçilen `picorv32.sdc` bu değişkeni okumuyor | Bölüm 100.6 |
| K22 (V) | Hocanın `picorv32.sdc` dosyası | Yalnızca `set_units` ve `create_clock` içeriyor | Varsayılan SDC'nin yerine geçtiği için giriş/çıkış yolları kısıtsız kalıyor; belirsizlik, geçiş ve derate tanımlanmıyor | Bölüm 103.3 |
| K23 (V) | Hocanın I2C yapılandırması (`mbaykenar/openlane-designs`) | `config.tcl` `CLOCK_PERIOD` için 100 ns, `i2c_master_top.sdc` ise 10 ns yazıyor | STA, SDC'deki 10 ns'yi, sentez ise `CLOCK_PERIOD` değerini hedef alır; iki değer aynı olmalı, biri değişirse öbürü de güncellenmeli | Bölüm 103.3 |
| K24 (V) | OpenCores I2C çekirdeği (SVN rev 76) | `i2c_master_byte_ctrl.v` satır 230'daki `case (c_state)` tanımlı altı durumu içeriyor, ancak 5 bitlik `c_state`'in kalan 26 değeri için `default` dalı yok | Verilator `CASEINCOMPLETE` veriyor; satırdaki `full_case` yönergesi eksikliğin bilinçli olabileceğini düşündürüyor; yönerge simülasyondaki mantıksal davranışı değiştirmediğinden simülasyonla sentez ayrışabilir, gözden geçirilmeli | Bölüm 101.6 |
| K25 (V) | OpenCores I2C çekirdeği (SVN rev 76) | `i2c_master_bit_ctrl.v` satır 257'de 14 bitlik `filter_cnt`'e 16 bitlik ifade atanıyor | Verilator `WIDTHTRUNC` veriyor; kırpılan bitler 0 olduğundan zararsız | Bölüm 101.6 |
| K26 (V) | Ders 6 (video) | Flatten'in hücre sayısını düşürdüğü söyleniyor (774 → 691) ve bundan alan kazancı çıkarılıyor | Kitap için yapılan ölçümde flatten alanı azaltıyor (7.284,49 → 7.125,58 µm²) ama hücre sayısını artırıyor (748 → 769); iki ölçümün koşulları farklı | Bölüm 102.5–102.6 |
| K27 (V) | Ders 9 (video) | Tıkanıklık için `FP_CORE_UTIL`'in büyütülüp `PL_TARGET_DENSITY`'nin 0,1–0,3 aralığına çekilmesi öneriliyor | `FP_CORE_UTIL` küçültülmeli; hedef yoğunluk çekirdeğin gerçek doluluğunun altına indirilemez | Bölüm 105.5 |
| K28 (V) | Hocanın picorv32 `config.tcl` dosyası | `GRT_ALLOW_CONGESTION 1` ile tıkanıklığa rağmen devam ediliyor | Tıkanıklığı çözmez, erteler; detaylı yönlendirmede DRC ihlali olarak geri gelebilir | Bölüm 105.5 |
| K29 (V) | Ders 10 (video) | Netlist'te `wb_clk_i` geçen 157 satır "155 flip-flop + 2 wire" diye ayrılıyor | Kitap için üretilen netlist'te toplam aynı, ayrışım 154 flip-flop + `input` + `wire` + modül başlığı | Bölüm 106.2 |
| K30 (V) | Ders 10 (video) | `clkbuf_16`'daki 16'nın fan-out olduğu izlenimi veriliyor | Sonek sürücü gücünü gösterir; dallanmayı kümeleme ayarları ve yerleşim belirler | Bölüm 106.3–106.4 |
| K31 (V) | Ders 8, 11 ve 13 (video) | Aynı tasarım için üç boyut rakamı: çekirdek genişliği ~140 µm (strap aralığından çıkarım), 250 × 250 µm (çekirdek mi die mı belirtilmiyor) ve 300 × 300 µm die | Değerler farklı çalışmaların sonuçları olabilir; birbiriyle karşılaştırılmamalı | Bölüm 107.6, 109.5 |
| K32 (V) | Ders 12 (video) | DRC örneğinde iki metal çizgi arasında en az 1 mikron aralık olması gerektiği söyleniyor | SKY130'da met1 için en küçük aralık 0,140 µm, met3 için 0,300 µm, met5 için 1,600 µm | Bölüm 108.4 |
| K33 (V) | Ders 12 (video) | Elektro-göç, sign-off denetimleri arasında sayılıyor | Elektro-göç genel olarak bir sign-off denetimidir; ancak OpenLane `2023.09.21` akışı bu analizi yapmıyor | Bölüm 108.7 |
| K34 (V) | Ders 1, 2 ve 14 (video) | efabless, Open MPW ve chipIgnite güncel hizmetler olarak anlatılıyor | efabless Mart 2025'te kapandı; varlıklarını Eylül 2025'te ChipFoundry satın aldı. Google'ın desteklediği ücretsiz Open MPW programı SKY130'da sekiz, GF180MCU'da iki turu (bir deneme turu ve Kasım 2023'te duyurulan GFMPW-1) kapsadı ve sonra durduruldu; ücretli chipIgnite programı ChipFoundry'de sürüyor (Aralık 2026) | Bölüm 96, 110.6 |
| K35 (V) | Ders 14 ve Ders 15 (video) | Aynı ücret karşılığında çip adedi bir derste ~50, öbüründe 100 | Hangisinin doğru olduğu belirlenemedi | Bölüm 111.7 |
| K36 (V) | Ders 16 (video) | `user_project_wrapper` alanı 2.900 × 3.000 µm ölçülüyor | 2.920 × 3.520 µm | Bölüm 112.2 |
| K37 (V) | `mbaykenar/caravel-test` deposu | Yapılandırma `i2c_master_top_i` örneğini bekliyor; `user_project_wrapper.v` hâlâ şablonun `user_proj_example` modülünü örnekliyor | Sarmalayıcıda `user_proj_example` yerine `i2c_master_top` modülü, `i2c_master_top_i` örnek adıyla örneklenmeli | Bölüm 112.4 |
| K38 (V) | Ders 16 (video) | Hold onarımı için eklenen tamponlardan biri `clkbuf_12` diye anılıyor | `sky130_fd_sc_hd` kütüphanesinde bu adda hücre yok; `buf_12` var | Bölüm 112.6 |

## C.2 Ayrıntılı anlatılan bulgular (dizin)

| Kısım | Bölüm |
|---|---|
| I | 9.2 `reg` Zorunluluğu ve Bir Yanlış Anlaşılma |
| I | 9.3 Hassasiyet Listesi: Canlı Bir Hata Gösterimi |
| I | 13.5 K-Map Ödev Hataları ve Bir Canlı Hata Yakalama |
| I | 15.4 Bir Canlı Hata: Zamanlama Unutulursa Filtre Beklenen Yumuşatmayı Yapmaz |
| III | 50.4 N-bitlik yazmaç — ve iki ayrı hata |
| III | 59.5 Slaytlarda iki assembly hatası |
| IV | 80.10 Videodaki hata: unutulan kısıt dosyası |
| IV | 83.6 Testbench'i çalıştırma: beklenen başlangıç değeri sorunu |
| IV | 91.6 Bulunan bir tutarsızlık: işaretli mi, işaretsiz mi? |
| IV | 92.3 Depodaki kodda bulunan sorunlar |
| V | 95.7 SRAM meselesi: hoca haklı, ama ayrıntı önemli |
| V | 98.4 Tuzak: OpenLane'in kendi README'si Haziran 2022'de yanlış yol gösteriyordu |
| V | 100.6 Sessizce etkisiz kalan ayar: saat belirsizliği |
| V | 111.7 Çip adedi: dersler arası tutarsızlık |
| V | 112.6 Düzeltme: `sky130_fd_sc_hd` kütüphanesinde `clkbuf_12` yok |
