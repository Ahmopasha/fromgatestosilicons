# Bölüm 103 — Statik zamanlama analizi, SDC ve SDF

Ders 6'da netlist üretildi; Ders 7 o netlist'in yeterince hızlı olup
olmadığını sorguluyor. Videonun ilk yarısı tarayıcıdan teori, ikinci
yarısı sentez sonrası SDF dosyasının metin editöründe okunması.

## 103.1 STA ile simülasyon arasındaki fark ○

Hocanın ayrımı: dinamik simülasyon devrenin **ne yaptığını** kontrol
eder, STA **ne kadar sürede yaptığını.** STA fonksiyonaliteye hiç
bakmaz — her yolu bağımsız olarak gezer, gecikmeleri toplar, saat
periyoduna sığıp sığmadığına bakar. Bu yüzden vektör gerektirmez ve
karşılaştırılamayacak kadar hızlıdır.

Pratik sonucu: STA'nın temiz çıkması devrenin doğru çalıştığı anlamına
gelmez. Bu kitapta Ders 5'teki linter (sözdizimi), Ders 6'daki sentez
(yapı) ve buradaki STA (hız) üç ayrı soruyu yanıtlıyor; hiçbiri
fonksiyonel doğrulamanın yerini tutmuyor.

## 103.2 Zamanlama yolları ○

STA aracının ayırdığı dört yol tipi:

| # | Başlangıç | Bitiş | Adı |
|---|---|---|---|
| 1 | Giriş portu | Flip-flop D girişi | input-to-yazmaç |
| 2 | Flip-flop saat pini | Flip-flop D girişi | register-to-yazmaç |
| 3 | Flip-flop saat pini | Çıkış portu | register-to-output |
| 4 | Giriş portu | Çıkış portu | input-to-output (kombinasyonel) |

İkincisi en kalabalık olanı ve tasarımın çalışma frekansını genellikle o
belirler. Diğer üçü **tasarımın dışına** bağlı olduğu için SDC'de
varsayım girmek gerekiyor — Bölüm 103.3'teki `set_input_delay` ve
`set_output_delay` tam olarak bu boşluğu dolduruyor.

## 103.3 SDC: OpenLane ne üretiyor ✔

Videoda SDC komutları sayılıyor: `create_clock`, `set_input_delay`,
`set_output_delay`, `set_max_delay`, `set_min_delay`, `set_false_path`.
Bunlar SDC standardının genel komutları. OpenLane'in gerçekte ürettiği
dosya ise `scripts/base.sdc` ve içeriği daha dar:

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
gösterebilir. Hocanın kendi `config.tcl`'i tam olarak bunu yapıyor:

```tcl
set ::env(BASE_SDC_FILE) [glob $::env(DESIGN_DIR)/src/*.sdc]
```

ve gösterdiği `picorv32.sdc` iki satırdan ibaret:

```tcl
set_units -time ns
create_clock [get_ports clk] -name core_clock -period 100
```

Yani varsayılan SDC'nin bütün gelişmiş kısıtları (giriş/çıkış gecikmesi,
fanout, transition, derate) devre dışı kalıyor. Bu bilinçli bir
sadeleştirme olabilir, ama etkisi büyük: STA yalnızca
register-to-yazmaç yollarını görüyor, tasarımın dış dünyayla arayüzü
kısıtsız kalıyor.

İlgili varsayılanlar (`configuration/synthesis.tcl`):

| Değişken | Varsayılan | Anlamı |
|---|---|---|
| `IO_PCT` | 0,2 | Giriş/çıkış gecikmesi = periyodun %20'si |
| `SYNTH_CLOCK_UNCERTAINTY` | 0,25 ns | Saat belirsizliği |
| `SYNTH_CLOCK_TRANSITION` | 0,15 ns | Saat geçiş süresi |
| `SYNTH_TIMING_DERATE` | 0,05 | ±%5 gecikme pay katsayısı |

## 103.4 PVT köşeleri ○ ✔

Hocanın açıklaması fiziksel olarak doğru: sıcaklık artınca taşıyıcı
hareketliliği düşer, gerilim düşünce sürme gücü azalır — her ikisi de
devreyi yavaşlatır. Bu yüzden analiz tek noktada değil, köşelerde
yapılır.

Bölüm 95.6'da saydığım 16 köşe bu tablonun kendisi. Adlandırma:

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
içindeki `-multi_corner` bayrağı). Ders 12'de sign-off işlenirken bu
ayrım tekrar karşımıza çıkacak.

## 103.5 SDF nedir, nereye yazılır ✔

SDF (Standard Delay Format), netlist'teki her hücre ve her bağlantı için
gecikme değerlerini taşıyan metin dosyası. OpenLane'de OpenSTA
üretiyor:

```tcl
# scripts/openroad/common/io.tcl
write_sdf -include_typ -divider . -corner $corner_name $target
```

Birden fazla köşe tanımlıysa her köşe için ayrı dosya yazılıyor
(`<tasarım>.<köşe>.sdf`), tek köşe varsa tek dosya.

## 103.6 Neden interconnect gecikmeleri sıfır ✔

Videodaki en değerli gözlem bu ve gerekçesi de doğru. SDF'te

```
(INTERCONNECT ... 0.000)
```

görülmesinin sebebi akışın henüz sentez aşamasında olması. Hücrelerin
fiziksel yerleri belirlenmediği (Ders 8–9) ve kablolar çekilmediği
(Ders 11) için aradaki mesafe bilinmiyor; direnç ve kapasitans
hesaplanamıyor, dolayısıyla sıfır yazılıyor.

Bunu OpenLane'in akış sırası doğruluyor: parazitik çıkarımı
(`RUN_SPEF_EXTRACTION`) ve `.spef` dosyaları ancak yönlendirme sonrası
üretiliyor; çok köşeli STA da `sta.tcl` içinde SPEF ile birlikte
çağrılıyor. Yani **gerçek kablo gecikmeleri ilk kez routing sonrası
SDF'te görülür.**

Pratik sonucu şu: sentez sonrası STA iyimserdir. Bu aşamada bol slack
görünmesi, routing sonrası da göreceğiniz anlamına gelmez. 130 nm'de
kablo gecikmesi toplam yolun küçümsenmeyecek bir kısmıdır.

## 103.7 SDF'teki `nor3` gecikmeleri — liberty'den doğruladım ✔

Videoda `nor3` hücresi için A girişinden Y çıkışına iki değer okunuyor:
**0,234** (0→1) ve **0,073** (1→0). Hoca bunları 234 ps ve 73 ps olarak
telaffuz ediyor.

Bu sayıların kaynağı `sky130_fd_sc_hd__nor3_1` hücresinin liberty
tablolarıdır. Tipik köşe dosyasından (`tt_025C_1v80`) A→Y arkını
çıkardım:

| Tablo | En küçük | En büyük |
|---|---|---|
| `cell_rise` (Y: 0→1) | 0,1167 ns | 1,1402 ns |
| `cell_fall` (Y: 1→0) | 0,0224 ns | 0,1994 ns |

Tablolar 7×7: satırlar giriş eğimi (0,01–1,5 ns), sütunlar çıkış yükü
(0,0005–0,0522 pF). Videodaki iki değer de bu aralıkların içinde —
0,234 ns yükselme, tablonun orta bölgesine (giriş eğimi ~0,12–0,28 ns,
yük ~0,002–0,005 pF) denk düşüyor; 0,073 ns düşme de benzer şekilde.
Yani okunan sayılar tutarlı ✔.

**Asıl ilginç olan oran.** Yükselme gecikmesi düşme gecikmesinin
3,2 katı. Bu tesadüf değil, NOR kapısının topolojisinden geliyor:

- **Pull-up (0→1):** PMOS transistörler **seri** bağlıdır. Üç girişli
  NOR'da üç PMOS üst üste — direnç toplanır, çıkışı yukarı çekmek yavaştır.
- **Pull-down (1→0):** NMOS transistörler **paralel** bağlıdır. Tek bir
  NMOS iletime geçse yeter — hızlıdır.

Tablonun en hızlı köşesinde oran daha da belirgin: 0,1167 / 0,0224 =
**5,2 kat**.

Bunun kitap açısından değeri şu: SDF'te bir hücrenin yükselme ve düşme
gecikmeleri arasında büyük bir asimetri görüyorsanız, hücrenin ne
olduğunu tahmin edebilirsiniz. NOR'da yükselme yavaştır, NAND'da tersi
(NMOS seri, PMOS paralel). Bu, Ders 6'da anlatılan "standart hücreye
eşleme"nin fiziksel karşılığı.

> **Not** ◐
> Videoda "başka bir pin için 0,573" değeri de okunuyor. Hangi hücrenin
> hangi arkı olduğu özetten anlaşılmadığı için doğrulanamadı. `nor3`
> A→Y yükselme tablosunda 0,573 civarı değerler var (örneğin 0,5829
> ve 0,5908), ama bunlar tablonun yüksek yük bölgesine denk geliyor.

## 103.8 Bu kitapta OpenSTA çalıştırılmadı ◐

Ders 5 ve 6'da linter ve sentez adımlarını bu ortamda yeniden ürettim;
STA'yı üretemedim. OpenSTA paket olarak mevcut değil ve kaynaktan
derlemek bu oturumun kapsamını aşıyor. Bu yüzden Bölüm 103'deki
doğrulamalar liberty dosyası ve OpenLane kaynağı üzerinden yapıldı,
canlı bir zamanlama raporu üzerinden değil.

Somut olarak eksik kalan: bir `.sdf` dosyasının gerçek başlık yapısı ve
`(INTERCONNECT ...)` satırlarının biçimi. Videonun bu kısmı ○ olarak
kalıyor.
