# Bölüm 103 — Statik zamanlama analizi, SDC ve SDF

Bölüm 102'de netlist üretildi; Ders 7 o netlist'in yeterince hızlı olup
olmadığını sorguluyor. Videonun ilk yarısı tarayıcıdan teori, ikinci
yarısı sentez sonrası SDF dosyasının metin editöründe okunması.

## 103.1 STA ile simülasyon arasındaki fark ○

Hocanın ayrımı: simülasyon ve test bench devrenin **ne yaptığını** kontrol
eder; STA fonksiyonaliteye bakmaz, yalnızca **zamanlamaya** bakar. STA gecikmeleri devrenin zamanlama grafı boyunca toplayarak her
noktadaki en erken ve en geç varış zamanını hesaplar; en
uzun yolların saat periyoduna sığıp sığmadığına (setup süresi), en kısa
yolların da hold süresini ihlal edip etmediğine bakar. Bu yüzden vektör
gerektirmez ve dinamik simülasyondan genellikle çok daha hızlıdır.

Pratik sonucu: STA'nın temiz çıkması devrenin doğru çalıştığı anlamına
gelmez. Bu kitapta Bölüm 101'deki linter (sözdizimi ve kodlama
sorunları), Bölüm 102'deki sentez (yapı) ve buradaki STA (hız) üç ayrı soruyu yanıtlıyor; hiçbiri
fonksiyonel doğrulamanın yerini tutmuyor.

## 103.2 Zamanlama yolları ○

STA aracının ayırdığı dört yol tipi:

| # | Başlangıç | Bitiş | Adı |
|---|---|---|---|
| 1 | Giriş portu | Flip-flop D girişi | input-to-register |
| 2 | Flip-flop saat pini | Flip-flop D girişi | register-to-register |
| 3 | Flip-flop saat pini | Çıkış portu | register-to-output |
| 4 | Giriş portu | Çıkış portu | input-to-output (kombinasyonel) |

İkincisi en kalabalık olanı ve tasarımın çalışma frekansını genellikle o
belirler. Diğer üçü **tasarımın dışına** bağlı olduğu için SDC'de
(Synopsys Design Constraints; zamanlama kısıtlarını yazmak için yaygın
kullanılan Tcl tabanlı biçim) varsayım girmek gerekiyor — Bölüm 103.3'teki `set_input_delay` ve
`set_output_delay` tam olarak bu boşluğu dolduruyor.

## 103.3 SDC: OpenLane ne üretiyor ✔

Bu bölümdeki OpenLane dosya atıfları 2023.09.21 sürümüne göredir.

Videoda SDC komutları sayılıyor: `create_clock`, `set_input_delay`,
`set_output_delay`, `set_max_delay`, `set_min_delay`, `set_false_path`,
`set_multicycle_path`, `set_clock_groups` ve `set_disable_timing`.
Bunlar SDC biçiminin genel komutları. OpenLane 2023.09.21 sürümünde
varsayılan olarak kullanılan dosya ise `scripts/base.sdc`; içeriği
(kısaltılmış olarak) şöyle:

```tcl
create_clock [get_ports $::env(CLOCK_PORT)] -name $::env(CLOCK_PORT) \
             -period $::env(CLOCK_PERIOD)

set input_delay_value  [expr $::env(CLOCK_PERIOD) * $::env(IO_PCT)]
set output_delay_value [expr $::env(CLOCK_PERIOD) * $::env(IO_PCT)]

set_max_fanout     $::env(MAX_FANOUT_CONSTRAINT) [current_design]
set_max_transition $::env(MAX_TRANSITION_CONSTRAINT) [current_design]

set_input_delay  $input_delay_value  -clock [get_clocks ...] $all_inputs_wo_clk_rst
set_output_delay $output_delay_value -clock [get_clocks ...] [all_outputs]

set_driving_cell -lib_cell $::env(SYNTH_DRIVING_CELL) -pin ... 
set_load $cap_load [all_outputs]

set_clock_uncertainty $::env(SYNTH_CLOCK_UNCERTAINTY) [get_clocks ...]
set_clock_transition  $::env(SYNTH_CLOCK_TRANSITION)  [get_clocks ...]

set_timing_derate -early [expr {1-$::env(SYNTH_TIMING_DERATE)}]
set_timing_derate -late  [expr {1+$::env(SYNTH_TIMING_DERATE)}]
```

Alıntı kısaltılmıştır; `$all_inputs_wo_clk_rst` ve `$cap_load` dosyanın
önceki satırlarında tanımlanır. `set_driving_cell` saat girişine de
ayrıca uygulanır.

Videodaki listeyle karşılaştırma:

| Komut | OpenLane varsayılan SDC'sinde | Not |
|---|---|---|
| `create_clock` | ✔ var | Zorunlu |
| `set_input_delay` | ✔ var | `IO_PCT` × periyot |
| `set_output_delay` | ✔ var | `IO_PCT` × periyot |
| `set_max_delay` | ✘ yok | Gerekirse elle eklenir |
| `set_min_delay` | ✘ yok | Gerekirse elle eklenir |
| `set_false_path` | ✘ yok | Gerekirse elle eklenir |
| `set_multicycle_path` | ✘ yok | Gerekirse elle eklenir |
| `set_clock_groups` | ✘ yok | Birden çok saat varsa elle eklenir |
| `set_disable_timing` | ✘ yok | Gerekirse elle eklenir |

Varsayılan dosyada bulunmayanları isteyen `BASE_SDC_FILE` değişkeniyle kendi dosyasını
gösterebilir. Bu dosya varsayılan `base.sdc`'nin yerine geçer, ona
eklenmez; varsayılan kısıtlar korunacaksa `create_clock` ve öteki
komutlar da yeni dosyada bulunmalıdır. Hocanın `config.tcl` dosyası da
aynı değişkeni kullanıyor:

```tcl
set ::env(BASE_SDC_FILE) [glob $::env(DESIGN_DIR)/src/*.sdc]
```

Gösterdiği `picorv32.sdc` ise yalnızca iki satırdan ibaret:

```tcl
set_units -time ns
create_clock [get_ports clk] -name core_clock -period 100
```

Bu SDC kullanıldığında giriş/çıkış yolları kısıtsız kalır; sürücü hücre,
çıkış yükü, saat belirsizliği, saat geçiş süresi ve derate (gecikme payı
katsayısı) tanımlanmaz, fanout ve geçiş sınırları da SDC'den gelmez. Etkisi
büyüktür: STA yalnızca
register-to-register yollarını denetler; giriş ve çıkışlardaki olası
ihlaller raporda görünmez. Hoca Ders 7'de, aynı iki satırla çalışan I2C
tasarımında, gecikmesi tanımlanmamış 18 giriş ve 16 çıkış için verilen
uyarıyı gösteriyor; bunların normalde tanımlanması gerektiğini, konuyu
uzatmamak için girmediğini söylüyor ○. Yani bu, bilinçli bir
sadeleştirmedir.

Videoda kullanılan I2C tasarımının `mbaykenar/openlane-designs`
deposundaki SDC dosyası da aynı iki satırdan oluşur, ama periyodu 10
ns'dir (hoca derste 100 ns ile başlıyor, ihlal göstermek için 2 ns'yi de
deniyor ○); aynı tasarımın `config.tcl` dosyasında `CLOCK_PERIOD` ise 100
ns'dir. `BASE_SDC_FILE` tanımlı olduğundan STA 100 ns'yi değil, SDC'deki
10 ns'yi kullanır (Bölüm 100.6). İki değer birlikte güncellenmelidir;
yoksa sentez ile STA farklı hedeflere göre çalışır.

`base.sdc` kullanıldığında geçerli olan ilgili varsayılanlar (OpenLane
2023.09.21, `configuration/synthesis.tcl`):

| Değişken | Varsayılan | Anlamı |
|---|---|---|
| `IO_PCT` | 0,2 | Giriş/çıkış gecikmesi = periyodun %20'si |
| `SYNTH_CLOCK_UNCERTAINTY` | 0,25 ns | Saat belirsizliği |
| `SYNTH_CLOCK_TRANSITION` | 0,15 ns | Saat geçiş süresi |
| `SYNTH_TIMING_DERATE` | 0,05 | Gecikme payı: erken (early) gecikmeler 0,95, geç (late) gecikmeler 1,05 ile çarpılır |

## 103.4 PVT köşeleri ◐

Hoca, gerilim yükselince ve sıcaklık düşünce sinyalin hızlandığını söylüyor ○;
bu genel olarak doğrudur. Sıcaklık artınca taşıyıcı
hareketliliği düşer, gerilim düşünce sürme gücü azalır; her ikisi de
devreyi yavaşlatır. Sıcaklığın bu etkisi yüksek besleme geriliminde
geçerlidir; düşük beslemede eşik geriliminin sıcaklıkla düşmesi baskın
çıkabilir ve devre soğukta daha yavaş olabilir (sıcaklık terslenmesi).
Bu yüzden analiz tek noktada değil, PVT (süreç, gerilim, sıcaklık)
köşelerinde yapılır.

Bölüm 95.6'da listelenen 16 kitaplık dosyasının her biri bir PVT
köşesidir; adları aşağıdaki kalıbı izler. Süreç köşesi üretim
değişkenliğini temsil eder; iki harf sırasıyla NMOS ve PMOS
transistörlerin yavaş (s), tipik (t) ya da hızlı (f) olduğunu gösterir.

```
ss_n40C_1v28    →  slow-slow süreç, −40 °C, 1,28 V
tt_025C_1v80    →  typical, 25 °C, 1,80 V     ← videodaki "typical corner"
ff_100C_1v95    →  fast-fast, 100 °C, 1,95 V
```

Videoda typical köşe "25 derece, 1,8 V" olarak veriliyor — dosya adıyla
birebir tutuyor ✔.

Dikkat edilecek nokta: sentez ve sentez sonrası STA **yalnızca tipik
köşede** çalışıyor. Çok köşeli analiz akışın sonunda, parazitik çıkarımı
yapıldıktan sonra devreye giriyor (`scripts/tcl_commands/sta.tcl`
içindeki `-multi_corner` bayrağı). Akış bu köşelerin tamamını kullanmaz:
tek köşeli STA tipik kitaplıkla (`tt_025C_1v80`), çok köşeli STA üç
kitaplıkla çalışır: tipik `tt_025C_1v80` (`LIB_TYPICAL`), hızlı köşe
`ff_n40C_1v95` (`LIB_FASTEST`), yavaş köşe `ss_100C_1v60`
(`LIB_SLOWEST`) (open_pdks, `sky130_fd_sc_hd/config.tcl`). Bu adlar
akışın seçtiği üçlüdeki rolleri gösterir; 16 köşenin tamamı arasındaki
bir sıralama değildir. Yukarıdaki `ss_n40C_1v28` ve `ff_100C_1v95` yalnızca adlandırmayı
gösterir, bu üçlüde yer almaz. Bölüm 108'de sign-off işlenirken bu ayrım
yeniden ele alınır.

## 103.5 SDF nedir, nereye yazılır ✔

SDF (Standard Delay Format), netlist'teki her hücre ve her bağlantı için
gecikme değerlerini taşıyan metin dosyası. Biçim IEEE 1497 ile
standartlaştırılmıştır; gecikmelerin yanında setup/hold gibi zamanlama
denetimlerini de taşıyabilir ve başlıca kapı düzeyi simülasyonda
gecikmeleri modele işlemek için kullanılır. OpenLane'de dosyayı OpenSTA
üretiyor:

```tcl
# scripts/openroad/common/io.tcl
write_sdf -include_typ -divider . -corner $corner_name $target
```

Birden fazla köşe tanımlıysa her köşe için ayrı dosya yazılıyor
(`<tasarım>.<köşe>.sdf`), tek köşe varsa tek dosya. Sentez sonrası SDF,
çalıştırma klasöründe (`runs/<tag>/`) `results/synthesis/` altına yazılır.

## 103.6 Neden interconnect gecikmeleri sıfır ✔

Videodaki en değerli gözlem bu ve gerekçesi de doğru: sentez sonrası
SDF'de `INTERCONNECT` satırlarının değerleri sıfırdır. Aynı tasarım kitap
için OpenLane `2023.09.21` ile sentezlendi (Bölüm 97.6); üretilen
`results/synthesis/i2c_master_top.sdf` dosyasında 2.327 `INTERCONNECT`
satırı var ve hepsi sıfır:

```
(INTERCONNECT wb_clk_i _1166_.CLK (0.000:0.000:0.000))
```

Sıfırdan farklı satır yalnızca bir durumda görülür: OpenLane'in
varsayılan `base.sdc` dosyası giriş portlarına bir sürücü hücre atar
(`set_driving_cell`); o zaman giriş portlarından çıkan satırlara bu
hücrenin gecikmesi yazılır (kitap için sentezlenen `counter`'da 62 satırın
24'ü). Hücreden hücreye giden satırlar orada da sıfırdır ✔. Hocanın I2C
SDC dosyasında sürücü hücre tanımlı değildir.

İlk iki alan bağlantının kaynağı ve hedefidir. Parantez
içindeki üç değer sırasıyla en küçük, tipik ve en büyük gecikmedir
(min:typ:max). Sıfır görülmesinin sebebi akışın henüz sentez aşamasında olması. Hücrelerin
fiziksel yerleri belirlenmediği (Bölüm 104–105) ve kablolar çekilmediği
(Bölüm 107) için aradaki mesafe bilinmiyor; kablonun direnci ve
kapasitansı hesaplanamıyor, dolayısıyla bağlantı gecikmesi sıfır
yazılıyor. Hücre gecikmeleri ise sıfır değildir; bağlı giriş pinlerinin
liberty'deki kapasitansları bu aşamada da bilinir.

Bunu OpenLane'in akış sırası doğruluyor (kaynak koddan ✔): parazitik
çıkarımı (`RUN_SPEF_EXTRACTION`) ve SPEF (çıkarılmış parazitikleri
taşıyan dosya) ancak yönlendirme (routing) sonrası üretiliyor; çok köşeli
STA da `sta.tcl` içinde SPEF ile birlikte çağrılıyor. Yerleştirme ve CTS
(Clock Tree Synthesis, saat ağacı sentezi) sonrası STA adımları kablo gecikmelerini yerleşimden kestirilen parazitiklerle
(`-estimate_placement`) hesaplar; bu adımlarda sıfırdan farklı değerler
görülebilir (Bölüm 105.1). Çıkarılmış (SPEF) parazitiklere dayanan kablo
gecikmeleri ise ilk kez yönlendirme sonrasında elde edilir.

Pratik sonucu şu: sentez sonrası STA, setup açısından genellikle
iyimserdir; hold sonuçları ise saat ağı ve kablolar oluşmadan güvenilir
biçimde değerlendirilemez. Bu aşamada bol slack (gereken varış zamanı ile
gerçekleşen arasındaki pay) görünmesi, yönlendirme sonrasında da görüleceği
anlamına gelmez. Kablo gecikmesinin payı tasarıma ve kablo uzunluğuna
bağlıdır; uzun bağlantılarda belirgin olabilir.

Aynı çalıştırmada (A çalıştırması, Bölüm 97.6; saat periyodu SDC'den 10 ns) akış
boyunca okunan en kötü setup payı şöyle değişti ✔:

| Aşama | En kötü setup payı | En kötü hold payı |
|---|---|---|
| Sentez sonrası | 7,50 ns | 0,41 ns |
| Yerleştirme sonrası | 7,69 ns | 0,45 ns |
| CTS sonrası | 7,69 ns | 0,45 ns |
| Global yönlendirme sonrası | 7,80 ns | 0,42 ns |
| Sign-off, tipik köşe (SPEF ile) | 7,42 ns | 0,45 ns |
| Sign-off, yavaş köşe (SPEF ile) | **4,88 ns** | 0,92 ns |
| Sign-off, hızlı köşe (SPEF ile) | 8,39 ns | **0,28 ns** |

Bu küçük tasarımda gerçek kabloların etkisi azdır: tipik köşede pay
sentezdeki tahminden yalnızca 0,08 ns aşağıdadır. Ara aşamalarda payın
artması, resizer'ın sürücüleri büyütmesinden ve tampon eklemesinden gelir
(Bölüm 105.2). Asıl büyük fark kablodan değil köşeden doğuyor: yavaş
köşede setup payı 2,5 ns daha küçüktür, hold payı ise hızlı köşede en
küçüktür. Setup'ın yavaş, hold'un hızlı köşede denetlenmesinin nedeni
budur.

Ders 7'de okunan sayılar da bu tabloyla aynı mertebededir ○. Hoca 100 ns
periyotta yaklaşık 97 ns setup payı ve 0,4 ns dolayında hold payı okuyor;
periyodu 2 ns'ye indirince setup payı −0,82 ns'ye düşüyor. Demek ki en uzun
yol yaklaşık 2,8 ns istiyor; kitabın çalıştırmasında bu, sentez sonrasında
2,5 ns'dir (10 − 7,50).

## 103.7 SDF'deki `nor3` gecikmeleri — liberty ile karşılaştırma ◐

Videoda `nor3` hücresi için A girişinden Y çıkışına iki değer okunuyor:
**0,234** (0→1) ve **0,073** (1→0). Hoca bunları 234 ps ve 73 ps olarak
telaffuz ediyor.

Hocanın okuduğu hücre adı "nor3_2"dir. Sayılar
`sky130_fd_sc_hd__nor3_2` hücresinin tipik köşe
(`tt_025C_1v80`) liberty tablolarıyla karşılaştırıldı. A girişinden Y
çıkışına giden zamanlama
arkı (timing arc) için tablolardan şu değerler çıkarıldı:

| Tablo | En küçük | En büyük |
|---|---|---|
| `cell_rise` (Y: 0→1) | 0,1193 ns | 1,6080 ns |
| `cell_fall` (Y: 1→0) | 0,0180 ns | 0,5634 ns |

Tablolar 7×7: satırlar giriş eğimi (girişin geçiş süresi, slew;
0,01–1,5 ns), sütunlar çıkış yükü (çıkışa bağlı kapasitans;
0,0005–0,0925 pF). Videodaki iki değer tabloda tek bir noktada buluşur:
giriş eğimi 0,148 ns ve çıkış yükü 0,0061 pF alınınca ara değer hesabı
0,2341 ns yükselme ve 0,0729 ns düşme verir ✔. Yani okunan çift bu hücrenin
tablosuyla uyumludur; videodaki gerçek eğim ve yük ekranda görünmediği için
bu nokta bir geri hesaptır ◐.

Kitap için üretilen SDF'deki `nor3` hücreleri de aynı mertebededir ✔:
`sky130_fd_sc_hd__nor3_2` hücresinin 12 örneğinde A→Y yükselmesi
0,17–0,34 ns, düşmesi 0,05–0,10 ns arasındadır (A çalıştırması, sentez
sonrası, tipik köşe). Videodakine en yakın çift 0,224 ns ve 0,071 ns'dir.

**Asıl ilginç olan oran.** Yükselme gecikmesi düşme gecikmesinin
3,2 katı. Bu farkın temel nedeni NOR kapısının topolojisidir; büyüklüğü
transistör boyutlarına, giriş eğimine ve yüke göre değişir:

- **Pull-up (0→1):** PMOS transistörler **seri** bağlıdır. Üç girişli
  NOR'da üç PMOS üst üste — direnç toplanır, çıkışı yukarı çekmek yavaştır;
  PMOS'un düşük taşıyıcı hareketliliği de farkı büyütür.
- **Pull-down (1→0):** NMOS transistörler **paralel** bağlıdır. Tek bir
  NMOS iletime geçse yeter — hızlıdır.

Tablonun en küçük giriş eğimi ve en küçük çıkış yükü noktasında oran daha
da belirgin: 0,1193 / 0,0180 = **6,6 kat**.

Bunun kitap açısından değeri şu: SDF'de belirgin biçimde yavaş yükselme,
seri PMOS içeren NOR türü bir yapıyla uyumludur, ama tek başına hücreyi
belirlemez. NAND'da seri bağlı olanlar NMOS'lardır; ancak PMOS'un
taşıyıcı hareketliliği daha düşük olduğundan sonuç boyutlandırmaya
bağlıdır ve iki gecikme genellikle birbirine daha yakındır. Bölüm 102'de
anlatılan standart hücreye eşlemede seçilen her hücre, yükselme ve düşme
gecikmelerini kendi liberty tablosunda taşır; hangi hücrenin seçildiği bu
yüzden yolun gecikmesini de etkiler.

> **Girişler eşit hızda değildir** ○ ✔
> Hoca aynı dosyada başka bir üç girişli NOR örneğine de bakıyor ve C
> girişinden çıkışa gecikmenin daha küçük olduğunu gösterip bunu C'nin
> konumuna bağlıyor. Liberty tablosu bunu doğruluyor: `nor3_2`'de en küçük
> yükselme gecikmesi A'dan 0,119 ns, B'den 0,101 ns, C'den 0,059 ns'dir. Seri
> PMOS yığınında çıkışa yakın transistörün açılması yetiyorsa çıkış daha
> çabuk yükselir.

## 103.8 Netlist'i SDF gecikmeleriyle simüle etmek ✔

STA hiçbir sinyal değeri uygulamadan bütün yolları denetler. Gecikmeli kapı
düzeyi simülasyon (gate-level simulation) ise tersini yapar: netlist'i gerçek
uyaranlarla, SDF'deki gecikmelerle çalıştırır. Seride bu adım gösterilmiyor.
Kitap için hocanın I2C tasarımına bir testbench yazıldı ve aynı testbench
tasarımın üç hâline uygulandı: RTL, sentez netlist'i ve yönlendirme sonrası
netlist. Testbench çekirdeği Wishbone'dan ayarlar, bir köleye iki bayt yazar,
geri okur ve olmayan bir köleden NACK geldiğini denetler. Üçünde de hata
çıkmadı.

Yönlendirilmiş netlist ardından üç köşenin SDF dosyalarıyla, 100 ns ve
10 ns periyotta çalıştırıldı. Altı çalıştırmanın hepsinde işlev doğru,
setup ve hold ihlali sıfırdır. Periyot kısaltılınca yavaş köşede şunlar
görüldü (STA bu köşede en kısa periyodu 5,12 ns verir):

| Periyot | Olağan test | En uzun yolu da çalıştıran test |
|---|---|---|
| 5,2–4,8 ns | İhlal yok | İhlal yok |
| 4,6–4,4 ns | **İhlal yok** | 1 setup ihlali |
| 4,2 ns | 519 setup ihlali | 519 setup ihlali |
| 4,0 ns | 519 setup ihlali | 521 setup ihlali |
| 3,8 ns | İşlev bozuk | İşlev bozuk |

STA'nın güvenli bulmadığı 4,4 ns'de olağan test hiçbir sorun göstermedi. En
uzun yol süzgeç sayacının ödünç zinciridir; sayaç belirli bir değerden
geçmedikçe bu yol çalışmaz. Test, sayacı o değere getirecek biçimde
genişletilince ihlal ortaya çıktı. **Simülasyon yalnızca uyaranın geçtiği
yolları görür; STA hepsini görür.** Kapı düzeyi simülasyon bu yüzden STA'nın
yerine geçmez. Onun yakaladığı başka şeylerdir: sentezin işlevi değiştirmesi,
eksik sıfırlama (Bölüm 109.7'de böyle bir kusur bu yolla bulunuyor) ve yanlış
yazılmış zamanlama istisnaları.

Tablodaki 4,6–4,0 ns satırlarında işlev, ihlale karşın doğru görünür. Bu
bir pay değildir: simülasyondaki flip-flop, ihlal edilen kenarda da bir
değer alır; gerçek flip-flop metastabil duruma düşebilir (Bölüm 16.5).

Araç hakkında iki not: Ubuntu 24.04'ün getirdiği Icarus Verilog 12, SDF'nin
`INTERCONNECT` satırlarını uygulamıyor; bu deneme kaynak koddan derlenen
13.0 sürümüyle yapıldı. İkisi de hücre modellerindeki setup/hold
denetimlerini çalıştırmıyor; denetimi, sınırları SDF'den okuyan küçük bir
modül yapıyor (`dogrulama/kisim-5/netlist/`).

## 103.9 Bu bölümün sınırları ◐

103.6'daki zamanlama değerleri ve SDF satırları, kitap için çalıştırılan
OpenLane `2023.09.21` akışından (OpenSTA) alınmıştır (Bölüm 97.6). Öteki
doğrulamalar liberty dosyasına ve OpenLane kaynak koduna dayanır. Videoda
okunan tek tek gecikme değerleri (0,234 ve 0,073) videonun kendi
SDF dosyasına aittir; liberty tablosuyla uyumludur, ama birebir yeniden
üretilememiştir ○.
