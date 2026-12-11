# Bölüm 105 — Placement

Floorplan sınırları ve güç ağını kurdu; placement o boşluğa asıl mantık
hücrelerini diziyor. Videonun ilk yedi sekiz dakikası slayt, kalanı
OpenROAD GUI ve dosya incelemesi.

## 105.1 `run_placement` adımları ✔

`scripts/tcl_commands/placement.tcl`, satır 161:

```tcl
proc run_placement {args} {
    if { $::env(PL_RANDOM_GLB_PLACEMENT) } {
        random_global_placement          ;# çok küçük tasarımlar için
    } else {
        global_placement_or              ;# 1. global yerleştirme (OpenROAD)
    }
    run_resizer_design                   ;# 2. optimizasyon (resizer)
    detailed_placement_or                ;# 3. detaylı yerleştirme
    scrot_klayout ...
    run_sta -pre_cts -estimate_placement ;# 4. yerleşim sonrası STA
}
```

Videodaki üç adımlı anlatım doğru ✔. Kayda değer bir dördüncü adım daha
var ve Bölüm 103'e doğrudan bağlanıyor: yerleştirme biter bitmez
**tahmini kablo gecikmeleriyle STA çalışıyor** (`-estimate_placement`).

Bölüm 103.6'da sentez sonrası SDF'de bütün `(INTERCONNECT ...)`
satırlarının sıfır olduğunu görmüştük — sebebi hücrelerin koordinatı
olmamasıydı. Burada koordinatlar belirlendi, dolayısıyla OpenSTA artık
mesafeden yola çıkıp kablo gecikmesi **tahmin edebiliyor**. Hâlâ gerçek
değil (o routing sonrası SPEF ile gelecek), ama sıfır da değil. Akış
boyunca zamanlama tahmininin üç kademesi:

| Aşama | Kablo gecikmesi |
|---|---|
| Sentez sonrası | Sıfır |
| Yerleştirme sonrası | Tahmini (`PL_ESTIMATE_PARASITICS`, varsayılan 1) |
| Yönlendirme sonrası | Gerçek (SPEF ile çıkarılmış) |

## 105.2 Resizer ne yapıyor ✔

`run_resizer_design`, `PL_RESIZER_DESIGN_OPTIMIZATIONS` açıkken (varsayılan
1) çalışıyor ve tasarıma **hücre ekliyor.** İlgili varsayılanlar:

| Değişken | Varsayılan | İşlevi |
|---|---|---|
| `PL_RESIZER_DESIGN_OPTIMIZATIONS` | 1 | Tasarım kuralı düzeltmeleri (slew, kapasitans) |
| `PL_RESIZER_TIMING_OPTIMIZATIONS` | 1 | Zamanlama odaklı yeniden boyutlandırma |
| `PL_RESIZER_BUFFER_INPUT_PORTS` | 1 | Giriş portlarına tampon |
| `PL_RESIZER_BUFFER_OUTPUT_PORTS` | 1 | Çıkış portlarına tampon |
| `PL_RESIZER_MAX_SLEW_MARGIN` | 20 | Slew sınırında %20 pay |
| `PL_RESIZER_MAX_CAP_MARGIN` | 20 | Kapasitans sınırında %20 pay |
| `PL_RESIZER_HOLD_SLACK_MARGIN` | 0,1 ns | Hold payı |
| `PL_RESIZER_SETUP_SLACK_MARGIN` | 0,05 ns | Setup payı |
| `PL_RESIZER_SETUP_MAX_BUFFER_PERCENT` | 50 | Tampon sayısı üst sınırı (%) |

Bunun kitaba yazılması gereken bir sonucu var. Videoda tasarımın
"1000'e yakın logic cell" içerdiği söyleniyor ○. Bölüm 102.5'te aynı
tasarımı sentezleyip **769 hücre** ölçmüştüm. Aradaki fark tesadüf
değil: **resizer, yerleştirme sırasında tampon ekler ve hücreleri
büyütür.** Sentez sonrası sayı ile yerleştirme sonrası sayı aynı
olmaz, ikincisi daha büyüktür. 769'dan 1000 civarına çıkmak bu
mekanizmayla tutarlı ◐.

## 105.3 `PL_TARGET_DENSITY 0.55` keyfi bir seçim değil ✔

Bu bölümün en dikkat çekici bulgusu. Videoda hedef yoğunluk 0,55 olarak
veriliyor ve hocanın deposundaki `config.tcl` de aynı değeri taşıyor:

```tcl
set ::env(FP_CORE_UTIL) 45
set ::env(PL_TARGET_DENSITY) 0.55
```

OpenLane bu değişken tanımlanmadığında onu **kendisi hesaplıyor**
(`scripts/tcl_commands/all.tcl`, satır 731):

```tcl
if { ![info exists ::env(PL_TARGET_DENSITY)] } {
    set ::env(PL_TARGET_DENSITY) \
        [expr ($::env(FP_CORE_UTIL) + 10.0 + (5 * $::env(GPL_CELL_PADDING))) / 100.0]
}
```

`FP_CORE_UTIL = 45` ve hücre dolgusu sıfırken:

```
(45 + 10 + 0) / 100 = 0.55
```

**Yani 0,55 tam olarak OpenLane'in kendi varsayılan formülünün ürettiği
değer.** Hoca ya bu formülü biliyor ya da aracın hesapladığı değeri
görüp elle sabitlemiş.

Formülün mantığı da öğretici: hedef yoğunluk, çekirdek doluluk oranından
**on puan fazla** seçiliyor. Sebebi, `FP_CORE_UTIL`'in tüm çekirdek
alanına göre hesaplanması, `PL_TARGET_DENSITY`'nin ise global
yerleştiricinin çalıştığı bölgeye göre tanımlanması. Aradaki on puanlık
pay, tap/decap hücrelerinin ve resizer'ın ekleyeceği tamponların yerini
karşılıyor.

> **Pratik sonuç** ✔
> `FP_CORE_UTIL`'i değiştirip `PL_TARGET_DENSITY`'yi elle sabit
> bırakmak sık yapılan bir hata. İkisi birbirine bağlı; birini
> değiştiriyorsanız diğerini de formüle göre güncelleyin, ya da
> `PL_TARGET_DENSITY`'yi hiç tanımlamayıp OpenLane'e bırakın.

## 105.4 Yoğunluk neden 1,0 olamaz ○ ✔

Videoda aracın %100 yoğunluğa asla ulaşamayacağı, zorlansa bile
0,70–0,75 civarında kalınacağı söyleniyor ○. Bu rakamı bağımsız
doğrulayamadım, ama nedeni kaynaktan görülebiliyor ve mantıklı:

- Satırlara **tap hücreleri** en fazla 13 µm'de bir giriyor
  (`FP_TAPCELL_DIST`, Bölüm 104.6) — bu alan mantığa kapalı.
- **Decap ve endcap** hücreleri yer kaplıyor.
- **Resizer** tampon ekliyor (Bölüm 105.2).
- Global yerleştirme `GPL_CELL_PADDING` kadar hücre başına dolgu
  bırakıyor.
- Yönlendirme için pinlere erişim gerekiyor; hücreler bitişik olursa
  metal yol geçecek yer kalmıyor.

Son madde, hocanın congestion tavsiyesinin temeli.

## 105.5 Congestion tavsiyesi ○

Videodaki hata ayıklama tüyosu: routing aşamasında congestion hatası
alınıyorsa yerleşim fazla sıkışıktır; `FP_CORE_UTIL` büyütülüp
`PL_TARGET_DENSITY` küçültülmelidir.

Yön doğru. Tek uyarım örnek aralıkla ilgili: videoda 0,1–0,3 aralığı
telaffuz ediliyor. Bu çok düşük — 0,55'ten 0,1'e inmek çekirdek alanının
büyük kısmını boş bırakmak demek ve alan maliyeti ciddi olur. Pratikte
önce 0,05–0,10'luk adımlarla (0,55 → 0,50 → 0,45) denemek, alan
kaybını sınırlı tutar. Bu, kitabın önerisi ○; videoda söylenen değil.

Hocanın kendi `config.tcl`'inde bu sorunu aşmak için başka bir yol
kullanılmış:

```tcl
set ::env(GRT_ALLOW_CONGESTION) 1
```

Yani global yönlendiricinin tıkanıklığa rağmen devam etmesine izin
veriliyor. Bu bir çözüm değil, hatayı ertelemek — detaylı yönlendirmede
DRC ihlali olarak geri gelebilir. Ders 11'de tekrar ele alınacak.

## 105.6 Çizgili defter: satır yapısı ✔

Hocanın analojisi fiziksel olarak tam yerinde. Standart hücrelerin
tamamı **aynı yükseklikte** (Bölüm 95.4: `sky130_fd_sc_hd` için 2,72 µm)
ve genişlikleri site adımının (0,46 µm) katları. Bu yüzden satırlara
hizalanabiliyorlar.

Satırların kendisi floorplan'da çizilen güç raylarıyla tanımlı
(`FP_PDN_RAILS_LAYER` = met1, Bölüm 104.7). Her hücrenin `VPWR` ve
`VGND` pinleri satırın üst ve alt kenarına denk geliyor; hücre satıra
oturduğu anda beslemeye bağlanmış oluyor. Ardışık satırlar ayna
simetrisiyle yerleştirildiği için komşu satırlar aynı rayı paylaşıyor —
`PL_OPTIMIZE_MIRRORING` (varsayılan 1) bunu yapıyor.

## 105.7 `.nl.v` ile `.pnl.v` farkı ✔

Videoda iki netlist dosyası karşılaştırılıyor. Fark tek bir OpenROAD
bayrağı (`scripts/openroad/common/io.tcl`, satır 232–241):

```tcl
if { [info exists ::env(SAVE_NETLIST)] } {
    write_verilog $::env(SAVE_NETLIST)                    ;# .nl.v
}
if { [info exists ::env(SAVE_POWERED_NETLIST)] } {
    write_verilog -include_pwr_gnd $::env(SAVE_POWERED_NETLIST)   ;# .pnl.v
}
```

`.nl.v` dosyasının başına OpenLane açıkça şunu yazıyor:

```verilog
// This is the unpowered netlist.
```

`.pnl.v` ise her hücre örneğinde `VPWR`, `VGND`, `VPB`, `VNB` pinlerini
de listeliyor. LVS (Ders 12) bu dosyayı kullanır, çünkü layout'tan
çıkarılan devrede güç bağlantıları da vardır; karşılaştırmanın anlamlı
olması için netlist tarafında da bulunmaları gerekir.

## 105.8 Tap ve decap hücrelerinin sinyal pini yok — doğrulandı ✔

Videoda bu hücrelerin fonksiyonel bir işlevi olmadığı, dolayısıyla
netlist'te giriş/çıkış pini taşımadıkları gösteriliyor. LEF
dosyalarından birebir doğruladım:

| Hücre | `CLASS` | Boyut | Pinleri |
|---|---|---|---|
| `sky130_fd_sc_hd__tapvpwrvgnd_1` | `CORE WELLTAP` | 0,46 × 2,72 µm | yalnızca `VGND`, `VPWR` |
| `sky130_fd_sc_hd__decap_3` | `CORE` | 1,38 × 2,72 µm | yalnızca `VGND`, `VPWR` |
| `sky130_fd_sc_hd__fill_1` | `CORE SPACER` | 0,46 × 2,72 µm | yalnızca `VGND`, `VPWR` |

Üçünde de tek bir sinyal pini yok ✔. `CLASS` alanındaki `WELLTAP` ve
`SPACER` nitelemeleri de araçlara bu hücrelerin mantıksal olmadığını
söylüyor.

Dikkat çekici bir ayrıntı: tap hücresi bir site genişliğinde
(0,46 µm), yani mümkün olan en dar hücre. 13 µm'de bir yerleştirildiği
düşünülürse satır alanının yaklaşık %3,5'ini yiyor.

## 105.9 Soft ve hard makro ○

Videodaki ayrım standart ve doğru:

| | Soft macro | Hard macro |
|---|---|---|
| Ne | Netlist (RTL veya gate-level) | Tamamlanmış layout (GDS + LEF) |
| Yerleşimi | Akış içinde belirlenir | Dondurulmuş |
| Örnek | Kendi yazdığınız modül | OpenRAM SRAM makrosu (Bölüm 95.7) |

OpenLane tarafındaki karşılığı `EXTRA_LEFS` ve `EXTRA_GDS_FILES`
değişkenleri: hard makro kullanıldığında bunlarla tanıtılıyor ve
`run_floorplan` içindeki makro yerleştirme dalı (Bölüm 104.1) devreye
giriyor. Bu seride hard makro kullanılmıyor.

## 105.10 Alan örnekleri ○

Videoda "300 × 400 µm alan verir, zorlanırsa 250 × 300'e sıkışır" gibi
rakamsal örnekler geçiyor. Bunlar somut ölçüm değil, mertebe göstermek
için verilen örnekler; kitapta ○ olarak kalıyorlar.

Karşılaştırma için elimdeki gerçek sayı Bölüm 104.7'deki çıkarım:
I2C tasarımının çekirdeği yaklaşık 140 × 140 µm. Yani videodaki örnekler
bu tasarımdan değil, genel bir büyüklük duygusu vermek için verilmiş.
