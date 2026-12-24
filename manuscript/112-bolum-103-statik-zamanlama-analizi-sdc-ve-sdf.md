# Bölüm 103 — Statik zamanlama analizi, SDC ve SDF

Bölüm 102'de netlist üretildi; Ders 7 o netlist'in yeterince hızlı olup
olmadığını sorguluyor. Videonun ilk yarısı tarayıcıdan teori, ikinci
yarısı sentez sonrası SDF dosyasının metin editöründe okunması.

## 103.1 STA ile simülasyon arasındaki fark ○

Hocanın ayrımı: dinamik simülasyon devrenin **ne yaptığını** kontrol
eder, STA **ne kadar sürede yaptığını.** STA fonksiyonaliteye
bakmaz; gecikmeleri devrenin zamanlama grafı boyunca toplayarak her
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
`set_output_delay`, `set_max_delay`, `set_min_delay`, `set_false_path`.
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

Son üçünü isteyen `BASE_SDC_FILE` değişkeniyle kendi dosyasını
gösterebilir. Bu dosya varsayılan `base.sdc`'nin yerine geçer, ona
eklenmez; varsayılan kısıtlar korunacaksa `create_clock` ve öteki
komutlar da yeni dosyada bulunmalıdır. Hocanın `config.tcl` dosyası da
aynı değişkeni kullanıyor:

```tcl
set ::env(BASE_SDC_FILE) [glob $::env(DESIGN_DIR)/src/*.sdc]
```

Gösterdiği `picorv32.sdc` ise bu üç komutu içermiyor; iki satırdan ibaret:

```tcl
set_units -time ns
create_clock [get_ports clk] -name core_clock -period 100
```

Bu SDC kullanıldığında giriş/çıkış yolları kısıtsız kalır; sürücü hücre,
çıkış yükü, saat belirsizliği, saat geçiş süresi ve derate (gecikme payı
katsayısı) tanımlanmaz, fanout ve geçiş sınırları da SDC'den gelmez. Bu
bilinçli bir sadeleştirme olabilir, ama etkisi büyük: STA yalnızca
register-to-register yollarını denetler; giriş ve çıkışlardaki olası
ihlaller raporda görünmez.

Videoda kullanılan I2C tasarımının `mbaykenar/openlane-designs`
deposundaki SDC dosyası da aynı iki satırdan oluşur, ama periyodu 10
ns'dir; aynı tasarımın `config.tcl` dosyasında `CLOCK_PERIOD` ise 100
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

Hocanın açıklaması genel olarak doğru: sıcaklık artınca taşıyıcı
hareketliliği düşer, gerilim düşünce sürme gücü azalır — her ikisi de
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

## 103.6 Neden interconnect gecikmeleri sıfır ◐

Videodaki en değerli gözlem bu ve gerekçesi de doğru. SDF'de sıfır
değerli `INTERCONNECT` satırı görülüyor (videodan ○):

```
(INTERCONNECT <kaynak> <hedef> (0.000:0.000:0.000))
```

Bu satır şematik örnektir; gerçek bir dosyadan alınmamıştır. Parantez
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

## 103.7 SDF'deki `nor3` gecikmeleri — liberty ile karşılaştırma ◐

Videoda `nor3` hücresi için A girişinden Y çıkışına iki değer okunuyor:
**0,234** (0→1) ve **0,073** (1→0). Hoca bunları 234 ps ve 73 ps olarak
telaffuz ediyor.

Bu sayılar `sky130_fd_sc_hd__nor3_1` hücresinin tipik köşe
(`tt_025C_1v80`) liberty tablolarıyla karşılaştırıldı; videodaki hücrenin
sürücü gücü kesin bilinmiyor. A girişinden Y çıkışına giden zamanlama
arkı (timing arc) için tablolardan şu değerler çıkarıldı:

| Tablo | En küçük | En büyük |
|---|---|---|
| `cell_rise` (Y: 0→1) | 0,1167 ns | 1,5922 ns |
| `cell_fall` (Y: 1→0) | 0,0224 ns | 0,6226 ns |

Tablolar 7×7: satırlar giriş eğimi (girişin geçiş süresi, slew;
0,01–1,5 ns), sütunlar çıkış yükü (çıkışa bağlı kapasitans;
0,0005–0,0522 pF). Videodaki iki değer de tablonun aynı bölgesine düşer:
giriş eğimi ~0,05–0,12 ns, yük ~0,005 pF. Örneğin 0,0051 pF yükte, eğim
0,0531 ns iken yükselme 0,2245 ns ve düşme 0,0566 ns; eğim 0,1225 ns iken
0,2492 ns ve 0,0820 ns'dir. Okunan değerler liberty tablosuyla uyumludur;
hangi eğim ve yük için hesaplandıkları bilinmemektedir ◐.

**Asıl ilginç olan oran.** Yükselme gecikmesi düşme gecikmesinin
3,2 katı. Bu farkın temel nedeni NOR kapısının topolojisidir; büyüklüğü
transistör boyutlarına, giriş eğimine ve yüke göre değişir:

- **Pull-up (0→1):** PMOS transistörler **seri** bağlıdır. Üç girişli
  NOR'da üç PMOS üst üste — direnç toplanır, çıkışı yukarı çekmek yavaştır;
  PMOS'un düşük taşıyıcı hareketliliği de farkı büyütür.
- **Pull-down (1→0):** NMOS transistörler **paralel** bağlıdır. Tek bir
  NMOS iletime geçse yeter — hızlıdır.

Tablonun en küçük giriş eğimi ve en küçük çıkış yükü noktasında oran daha
da belirgin: 0,1167 / 0,0224 = **5,2 kat**.

Bunun kitap açısından değeri şu: SDF'de belirgin biçimde yavaş yükselme,
seri PMOS içeren NOR türü bir yapıyla uyumludur, ama tek başına hücreyi
belirlemez. NAND'da seri bağlı olanlar NMOS'lardır; ancak PMOS'un
taşıyıcı hareketliliği daha düşük olduğundan sonuç boyutlandırmaya
bağlıdır ve iki gecikme genellikle birbirine daha yakındır. Bölüm 102'de
anlatılan standart hücreye eşlemede seçilen her hücre, yükselme ve düşme
gecikmelerini kendi liberty tablosunda taşır; hangi hücrenin seçildiği bu
yüzden yolun gecikmesini de etkiler.

> **Not** ○
> Videoda başka bir pin için 0,573 değeri de okunuyor; hangi hücrenin
> hangi zamanlama arkına ait olduğu videodan belirlenemediği için karşılaştırma
> yapılmadı.

## 103.8 Bu bölümün sınırları ◐

Bu bölüm için OpenSTA çalıştırılmadı; araç OpenLane kapsayıcısında ve
OpenROAD içinde hazır bulunur. Bu bölümdeki doğrulamalar canlı bir
zamanlama raporuna değil, liberty dosyasına ve OpenLane kaynak koduna
dayanır. `(INTERCONNECT ...)` satırının biçimi gerçek bir `.sdf`
dosyasıyla doğrulanmadı (○).
