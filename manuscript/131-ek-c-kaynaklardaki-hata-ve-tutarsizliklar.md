# Ek C — Kaynaklardaki hata ve tutarsızlıklar

Bu ek, kaynak materyalde (video anlatımı, slayt, depo kodu, vize çözüm anahtarı) ve başvurulan
üçüncü taraf kaynaklarda (OpenLane, OpenCores) bulunan hataları,
tutarsızlıkları, güncelliğini yitirmiş bilgileri ve ek açıklama gerektiren
ifadeleri tek yerde toplar. Her kaydın gerekçesi, "Ayrıntı"
sütununda gösterilen bölümdedir. Amaç eleştiri değil, aynı materyali
kullanacak bir sonraki kişiye zaman kazandırmaktır.

Kitabın 1.1 sürümünde 38 kayıt vardı. Aralık 2026'da kodlar baştan
çalıştırılınca listeye 13 kayıt eklendi, bir kayıt da çıkarıldı: Ders 6'da
flatten'in hücre sayısını düşürdüğünü söyleyen hoca haklıydı, yanlış olan
kitabın kendi ölçümüydü (Bölüm 102.5).

Aynı ay, yalnızca videoya dayanan yerler için on dersin YouTube transkripti
kitapla karşılaştırıldı. Listeden on kayıt çıkarıldı. Bunların dokuzunda hata
hocanın değildi: video özeti hocanın söylemediği bir sözü ona yüklemiş ya da
sözünü eksik aktarmıştı. Onuncusunda, Caravel sarmalayıcısının boyutunda,
söylenen sayı transkriptte okunamıyor; duyularak doğrulanana kadar kayıt
listede tutulmuyor. Buna karşılık bir kayıt eklendi (anten etkisi).

Kayıtlar yalnızca bu kitapta karşılaştırılan kaynaklara dayanır; bir
hatanın burada bulunmaması, kaynağın o noktada denetlendiği anlamına
gelmez. "(video)" diye gösterilen kayıtlardan Ders 9, 10, 12 ve 16'ya
(Kısım V) dayananlar transkriptle karşılaştırılmıştır; ötekiler video
özetine dayanır.

| Kısım | Konu | Kayıt |
|---|---|---|
| II | VHDL ve FPGA | 5 |
| III | Bilgisayar Mimarisi | 12 |
| IV | Zynq SoC | 8 |
| V | Çip Tasarımı | 16 |
| — | **Toplam** | **41** |

Ayrıca, bir hatayı ya da tutarsızlığı ayrıntılı anlatan 13 alt bölüm
Bölüm C.2'de dizinlenmiştir. Bunların 6'sı C.1'deki kayıtların ayrıntı
bölümüdür; Kısım I'deki dört ve Kısım IV'teki üç alt bölüm (80.10, 91.6,
92.3) ise yalnızca bu dizinde yer alır. Dizin, C.1'in "Ayrıntı"
sütununda geçen bölümlerin tümünü içermez; her kaydın ayrıntı bölümü o
sütunda gösterilir.

## C.1 Kayıtlar

| # | Kaynak | Bulgu | Doğrusu ya da nasıl ele alındığı | Ayrıntı |
|:----|:---------|:--------------|:------------------|:------|
| K1 (II) | `ders20` ve `ders22` `block_ram.vhd`, `ders24` `lfsr.vhd` ve `tb_lfsr.vhd`, `ders27`–`ders28` `i2c_master.vhd` | VHDL standardına uymayan üç yazım: bildirim ile gövdesi farklı `clogb2`, yerel olarak statik olmayan aggregate ve `case` seçimleri. Vivado kabul ediyor, GHDL reddediyor | Her biri için küçük bir düzeltme verildi; düzeltilmiş dosyalar GHDL'de çalıştırıldı | Bölüm 33.1, 34.1, 35.3 |
| K2 (II) | `ders22/top.vhd` | BRAM çıkışı bir çevrim erken okunuyor; son işlem yapılandan farklı bir adres okunursa önceki adresin verisi dönüyor | `S_OKU` durumundaki koşul `cntr = 2` olmalı | Bölüm 33.2 |
| K3 (II) | `ders22` klasörü | `ram_pkg` paketi hem `block_ram.vhd`'de hem `top.vhd`'de tanımlı; GHDL'de `block_ram` örneği bağlanmıyor ve veri `X` okunuyor | `top.vhd`'deki kopya silinmeli | Bölüm 33.2 |
| K4 (II) | `ders32/top.vhd` | LED sayacı iki alıcının darbesi aynı çevrimde gelirse artıyor; senkronizatörlü yolun darbesi üç çevrim geç geldiği için sayaç hiç artmıyor | İki yol ayrı ayrı sayılmalı | Bölüm 37.1 |
| K5 (II) | `ders38/top.vhd` | Bayrak çıkışlarının ilk değeri yok; simülasyonda `'U'` değeri toggle yazmacına kilitleniyor ve yanıt hiç gelmiyor (kartta görülmez) | `flaga_o` ve `flagb_o` portlarına `:= '0'` verilmeli | Bölüm 37.7 |
| K6 (III) | `week4/register.v` (depo) ve aynı modülün slaytı | Port adı `rstn`, koşuldaki ad `rst`; dosya derlenmiyor. Slaytta ayrıca `always` bloğunda atanan `q_o` portu `output reg` yerine `output` bildirilmiş | Koşul `if (!rstn)` olmalı; `q_o`, `output reg` bildirilmeli (depoda düzeltilmiş) | Bölüm 50.4 |
| K7 (III) | `lecture08` s.11 ve `week8/lw_sw.asm` | `sw x9,48,(x22)`: fazladan virgül hem slaytta hem depoda | `sw x9,48(x22)` | Bölüm 59.5 |
| K8 (III) | `lecture08` s.12 | `slri x20,x20,3`; RV32I'da böyle bir buyruk yok | `srli x20,x20,3`; depodaki dosyada doğru yazılmış | Bölüm 59.5 |
| K9 (III) | `week8/procedure.asm` | Başlık yorumu "birinci argümandan ikinciye kadar sayıların toplamı" diyor; `a0` = 5, `a1` = 10 için bu 45 eder, kodun sonucu 50 | Yorum kodun yaptığı işi (`a0` × `a1`) anlatmalı ya da döngü 61.4'teki gibi değiştirilmeli | Bölüm 61.4 |
| K10 (III) | `week8/procedure.asm` | Sayaç ve toplam, ilklenmemiş `s0` kullanılarak sıfırlanmak isteniyor; `s0` 0 değilse sonuç yanlış çıkar | `s0` yerine `x0` kullanılmalı | Bölüm 61.4 |
| K11 (III) | `lecture01` s.43, `lecture06` s.6 | Çift duyarlık (double precision) 32 bit yazılmış | 64 bit | Bölüm 43.5 |
| K12 (III) | `lecture06` s.18 | Quad precision bias 16.363 yazılmış | 16.383 | Bölüm 56.2 |
| K13 (III) | `lecture04` s.12 ve `week4/fsm_mealy.v` | S0 → S1 geçişinde durum diyagramı Y = 0, kod `y_o <= 1` diyor | Ders hangisinin doğru olduğunu söylemiyor; diyagram esas alınırsa dal `y_o <= 0` olmalı | Bölüm 51.3 |
| K14 (III) | `lecture13` s.16 | Erişim izinin son iki satırı `10010 hit`, `10000 miss` yazılmış | `10010 miss`, `10000 hit` | Bölüm 70.3 |
| K15 (III) | Vize çözüm anahtarı, soru 4 | CPI formülünün iki satırında `0.2+2`; `T(P2)` ara değeri 0,66 ms diye kesilmiş | `0.2*2` ve 0,667 ms; anahtarın sonuçları doğru | Bölüm 62.4 |
| K16 (III) | `lecture11` s.12 | Dallanma hedefi `PC + immediate` diye verilmiş; PC bu sırada 4 artırılmış olduğundan hedef 4 bayt kayıyor | Hedef, dallanma buyruğunun kendi adresine göre hesaplanmalı | Bölüm 65.3 |
| K17 (III) | `lecture06` s.9 ve 11 | Filtre hedefleri 1 dB dalgalanma ve 60 dB bastırma; depodaki katsayılarla filtre 1,73 dB ve yaklaşık 55 dB veriyor | Hedefler gerekliyse filtre derecesi artırılmalı | Bölüm 55.4 |
| K18 (IV) | Ders 3 (video) | APU frekansı 666 MHz | Depodaki tasarımlarda **650 MHz** (`PCW_APU_PERIPHERAL_FREQMHZ`) | Bölüm 78.4 |
| K19 (IV) | Videolar ve `ders14/system_wrapper.xsa` | Videolarda araç sürümü 2020.1 | Depodaki `.xsa`, **2021.1** ile üretilmiş (15.01.2023) | Bölüm 85.2 |
| K20 (IV) | `ders9` UART IP'si (Vivado'nun AXI4 şablonu) | İki `integer` sinyalin başlangıç değeri yok; simülasyon GHDL'de sıfırıncı anda sınır hatasıyla duruyor | Bildirimlere `:= 0` eklenince hocanın UVVM testbench'i hatasız tamamlanıyor | Bölüm 83.6 |
| K21 (IV) | Vivado'nun AXI4-Lite şablonu (`ders6` IP'si bunu kullanıyor) | İlk okumanın yanıtı alınmadan ikinci adres verilirse iki adresi de kabul edip tek yanıt döndürüyor | Bekleyen yanıt alınana kadar `axi_arready` 1 yapılmamalı; tek satırlık düzeltme sınandı | Bölüm 82.8 |
| K22 (IV) | `ders14` ve `ders15` C kodları | Kesme işleyicisinin değiştirdiği `Done` bayrağı `volatile` değil; `-O2` derlemesinde döngü sonsuza giriyor | `volatile int Done = 0;` (`ders15`'te `Error` da) | Bölüm 88.4, 89.2 |
| K23 (IV) | `ders15/lscript.ld` | `.mba_bram_section`, dosyada tanımlı olmayan `axi_bram_ctrl_0_Mem0` bölgesine yollanıyor; bağlayıcı yalnızca uyarı verip tamponu 0 adresine koyuyor | Bölge adı `MEMORY` bloğundakiyle aynı olmalı | Bölüm 86.4 |
| K24 (IV) | `ders17` AXI4-Stream IP'si | Alıcı duraklayınca veri kayboluyor ve yineleniyor (%30 duraklamada 1.000 veriden 480'i kayıp, 153'ü iki kez) | El sıkışmaya bağlı bir yazmaç dilimi ya da küçük bir FIFO eklenmeli; düzeltilmiş hâli yazıldı ve sınandı | Bölüm 91.3, 91.10 |
| K25 (IV) | `ders18` testbench'i | Tamamlanmamış: varlık adı uyuşmuyor, dört sabit bildirilmemiş, DUT'un AXI4-Lite portları bağlanmamış | Kitap için tamamlandı ve çalıştırıldı | Bölüm 91.9 |
| K26 (V) | OpenLane README (Haziran 2022) | Nihai GDS için `results/magic/spm.gds` yolu veriliyor | `results/signoff/spm.gds`; dizin Kasım 2021'de değişmiş, README Eylül 2022'ye kadar güncellenmemiş | Bölüm 98.4 |
| K27 (V) | Ders 3 (video) | `designs/`, `pdks/` ve `configuration/` birlikte OpenLane dizinleri olarak tanıtılıyor | `pdks/` depoda yoktur; PDK'yi `make pdk` sonradan kurar. Varsayılan konum dersin dönemindeki sürümde `./pdks`, OpenLane 2023.09.21'de `$HOME/.volare`'dir ve `PDK_ROOT` ile değiştirilebilir | Bölüm 97.1 |
| K28 (V) | OpenLane kaynak kodu (Temmuz 2022) | Değişken adı `SYNTH_CLOCK_UNCERTAINITY` (fazladan `I`) | 7 Eylül 2022'de `63b5966c` commit'iyle (PR #1333) `SYNTH_CLOCK_UNCERTAINTY` oldu; eski ad da kabul ediliyor | Bölüm 100.6 |
| K29 (V) | Hocanın picorv32 `config.tcl` dosyası, satır 23–24 | `SYNTH_CLOCK_UNCERTAINTY` art arda iki kez atanıyor | İki satırın da etkisi yok: seçilen `picorv32.sdc` bu değişkeni okumuyor | Bölüm 100.6 |
| K30 (V) | Hocanın `picorv32.sdc` dosyası | Yalnızca `set_units` ve `create_clock` içeriyor | Varsayılan SDC'nin yerine geçtiği için giriş/çıkış yolları kısıtsız kalıyor; belirsizlik, geçiş ve derate tanımlanmıyor | Bölüm 103.3 |
| K31 (V) | Hocanın I2C yapılandırması (`mbaykenar/openlane-designs`) | `config.tcl` `CLOCK_PERIOD` için 100 ns, `i2c_master_top.sdc` ise 10 ns yazıyor | STA, SDC'deki 10 ns'yi, sentez ise `CLOCK_PERIOD` değerini hedef alır; iki değer aynı olmalı, biri değişirse öbürü de güncellenmeli | Bölüm 103.3 |
| K32 (V) | OpenCores I2C çekirdeği (SVN rev 76) | `i2c_master_byte_ctrl.v` satır 230'daki `case (c_state)` tanımlı altı durumu içeriyor, ancak 5 bitlik `c_state`'in kalan 26 değeri için `default` dalı yok | Verilator `CASEINCOMPLETE` veriyor; satırdaki `full_case` yönergesi eksikliğin bilinçli olabileceğini düşündürüyor; yönerge simülasyondaki mantıksal davranışı değiştirmediğinden simülasyonla sentez ayrışabilir, gözden geçirilmeli | Bölüm 101.6 |
| K33 (V) | OpenCores I2C çekirdeği (SVN rev 76) | `i2c_master_bit_ctrl.v` satır 257'de 14 bitlik `filter_cnt`'e 16 bitlik ifade atanıyor | Verilator `WIDTHTRUNC` veriyor; kırpılan bitler 0 olduğundan zararsız | Bölüm 101.6 |
| K34 (V) | Hocanın picorv32 `config.tcl` dosyası | `GRT_ALLOW_CONGESTION 1` ile tıkanıklığa rağmen devam ediliyor | Tıkanıklığı çözmez, erteler; detaylı yönlendirmede DRC ihlali olarak geri gelebilir | Bölüm 105.5 |
| K35 (V) | Ders 10 (video) | "16'lı" ve "8'li" saat tamponlarındaki sayı fan-out gibi okunuyor; 8'linin 12 flip-flop sürmesi buna göre açıklanıyor | Sonek sürücü gücünü gösterir; dallanmayı kümeleme ayarları ve yerleşim belirler | Bölüm 106.3–106.4 |
| K36 (V) | Ders 9, 11 ve 13 (video) | Aynı tasarım için üç boyut rakamı: 140 × 138 µm çekirdek, 250 × 250 µm (çekirdek mi die mı belirtilmiyor) ve 300 × 300 µm die | Tek bir çalışmaya ait olamazlar: kitap için çalıştırılan akışta ~35 µm'lik strap aralığı yalnızca `FP_SIZING relative` ile çıktı, 250 ve 300 µm'lik die'larda 153,6 µm kaldı | Bölüm 107.6, 109.5 |
| K37 (V) | Ders 12 (video) | Anten etkisi, ucu boşta kalan telin anten gibi yayın yapıp sinyal bütünlüğünü bozması olarak anlatılıyor | Denetimin baktığı etki üretim sırasındadır: plazma işlemlerinde metalde biriken yük, bağlı olduğu transistörün kapı oksidine zarar verebilir | Bölüm 108.6 |
| K38 (V) | Ders 12 (video) | Elektro-göç, sign-off denetimleri anlatılırken sayılıyor; OpenLane'in bunu yapmadığı belirtilmiyor | Elektro-göç genel olarak bir sign-off denetimidir; ancak OpenLane `2023.09.21` akışı bu analizi yapmıyor | Bölüm 108.7 |
| K39 (V) | Ders 1, 2 ve 14 (video) | efabless, Open MPW ve chipIgnite güncel hizmetler olarak anlatılıyor | efabless Mart 2025'te kapandı; varlıklarını Eylül 2025'te ChipFoundry satın aldı. Google'ın desteklediği ücretsiz Open MPW programı SKY130'da sekiz, GF180MCU'da iki turu (bir deneme turu ve Kasım 2023'te duyurulan GFMPW-1) kapsadı ve sonra durduruldu; ücretli chipIgnite programı ChipFoundry'de sürüyor (Aralık 2026) | Bölüm 96, 110.6 |
| K40 (V) | Ders 14, 15 ve 16 (video) | Aynı ücret karşılığında çip adedi Ders 14'te ~50, Ders 15 ve 16'da 100 | Hangisinin doğru olduğu belirlenemedi | Bölüm 111.7 |
| K41 (V) | `mbaykenar/caravel-test` deposu | Yapılandırma `i2c_master_top_i` örneğini bekliyor; `user_project_wrapper.v` hâlâ şablonun `user_proj_example` modülünü örnekliyor (hoca Ders 16'da değiştirdiğini anlatıyor, dosyanın son hâli depoda yok) | Sarmalayıcıda `user_proj_example` yerine `i2c_master_top` modülü, `i2c_master_top_i` örnek adıyla örneklenmeli; kitap bunu yazıp akışı çalıştırdı | Bölüm 112.4, 112.8 |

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
| V | 98.4 Tuzak: OpenLane'in kendi README'si Haziran 2022'de yanlış yol gösteriyordu |
| V | 100.6 Sessizce etkisiz kalan ayar: saat belirsizliği |
| V | 111.7 Çip adedi: dersler arası tutarsızlık |
