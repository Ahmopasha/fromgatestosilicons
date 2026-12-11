# Bölüm 104 — Floorplan

Ders 7'ye kadar her şey mantıksaldı: kod, netlist, gecikme. Ders 8 ile
fiziksel tasarım başlıyor — çipin sınırları çiziliyor, pinler
yerleştiriliyor, güç ağı kuruluyor.

## 104.1 `run_floorplan` gerçekte ne çağırıyor ✔

`scripts/tcl_commands/floorplan.tcl`, sürüm `2023.09.21`, satır 451:

```tcl
proc run_floorplan {args} {
    init_floorplan                      ;# 1. alan hesabı, çekirdek/die sınırları
    if { [info exists ::env(FP_PIN_ORDER_CFG)] } {
        place_io_ol                     ;# 2a. pin_order.cfg'ye göre pin yerleşimi
    } else {
        place_io                        ;# 2b. otomatik pin yerleşimi
    }
    apply_def_template
    ...                                 ;# makro yerleşimi (EXTRA_LEFS varsa)
    if { $::env(RUN_TAP_DECAP_INSERTION) } {
        tap_decap_or                    ;# 3. tap ve decap hücreleri
    }
    scrot_klayout ...                   ;# ekran görüntüsü
    run_power_grid_generation           ;# 4. PDN (içeride gen_pdn)
}
```

Gemini özetindeki dört adım isimlendirmesi doğru yönde ama iki incelik
var:

- **`place_io` ile `place_io_ol` farklı yordamlar.** Hoca
  `FP_PIN_ORDER_CFG` tanımladığı için çalışan `place_io_ol`. Bunu bilmek
  log dosyasında doğru satırı aramak için gerekli.
- `gen_pdn` diye bir yordam gerçekten var (satır 291), ama `run_floorplan`
  onu doğrudan değil `run_power_grid_generation` (satır 315) üzerinden
  çağırıyor.

## 104.2 Die ile core arasındaki fark ○ ✔

Hocanın açıklaması doğru: **die** üretilen fiziksel parçanın en dış
sınırı, **core** onun içinde standart hücrelerin dizildiği aktif bölge.
Aradaki halka IO pinlerine ve çevresel yapılara ayrılıyor.

OpenLane bu halkanın kalınlığını dört değişkenle belirliyor
(`configuration/floorplan.tcl`):

| Değişken | Varsayılan |
|---|---|
| `BOTTOM_MARGIN_MULT` | 4 |
| `TOP_MARGIN_MULT` | 4 |
| `LEFT_MARGIN_MULT` | 12 |
| `RIGHT_MARGIN_MULT` | 12 |

Bunlar çarpan; birim, site yüksekliği ve genişliğidir (Bölüm 95.4:
`unithd` sitesi 0,46 × 2,72 µm). Yan kenarların üstten/alttan üç kat
geniş olması tesadüf değil — dikey metal katmanlarda pin çıkarmak daha
fazla yer istiyor.

## 104.3 Alan nasıl belirleniyor ✔

İki kip var, `FP_SIZING` ile seçiliyor:

| `FP_SIZING` | Nasıl çalışır |
|---|---|
| `relative` (varsayılan) | Alan, `FP_CORE_UTIL` ve `FP_ASPECT_RATIO`'dan **hesaplanır** |
| `absolute` | `DIE_AREA` ile **elle** verilir |

Hocanın deposundaki `config.tcl` (picorv32) `absolute` kullanıyor:

```tcl
set ::env(FP_SIZING) "absolute"
set ::env(DIE_AREA)  "0 0 600 600"
set ::env(FP_CORE_UTIL) 45
set ::env(FP_ASPECT_RATIO) 1
```

Burada bir incelik var: `FP_SIZING` `absolute` iken alanı `DIE_AREA`
belirler, `FP_CORE_UTIL` ise yalnızca yerleştirmeye yön veren bir hedef
haline gelir. Bölüm 99.4'te ölçtüğüm gibi picorv32 için bu die fazlasıyla
geniş.

Videodaki I2C tasarımında ise `FP_CORE_UTIL 45` ve `FP_ASPECT_RATIO 1`
kullanılıyor — kare çip, %45 doluluk hedefi. OpenLane varsayılanı 50;
yani hoca varsayılandan biraz daha bol bırakmış.

## 104.4 "33 pin" — birebir doğrulandı ✔

Videoda modülün toplam pin sayısı **33** olarak sayılıyor. Bunu
`i2c_master_top.v`'den doğrudan hesapladım.

Modülün 17 adet port adı var, ama üçü veri yolu:

| Port | Genişlik |
|---|---|
| `wb_adr_i [2:0]` | 3 |
| `wb_dat_i [7:0]` | 8 |
| `wb_dat_o [7:0]` | 8 |
| diğer 14 port | 1'er bit |

Toplam: 3 + 8 + 8 + 14 = **33 sinyal biti.** Floorplan pin
yerleştirirken port adına değil bit sayısına bakar; `wb_dat_i` tek bir
pin değil, sekiz ayrı pindir.

> **Küçük düzeltme** ✔
> Gemini özeti bu 33'ün "güç pinleriyle birlikte" olduğunu söylüyor.
> Değil: 33 tam olarak **sinyal** pinlerinin sayısı. `vccd1`/`vssd1`
> eklenirse 35 olurdu. Güç pinleri zaten IO placer'ın işi değil, PDN'nin
> işidir.

## 104.5 Pin yerleşimi ve `pin_order.cfg` ✔

OpenLane'in varsayılanı pinleri rastgele dağıtmak:

```tcl
# configuration/floorplan.tcl
set ::env(FP_IO_MODE) 1; # 0 matching mode - 1 random equidistant mode
```

Hocanın "tool'un rastgele atamasını kapatıyorum" demesinin karşılığı bu
satır. `FP_PIN_ORDER_CFG` tanımlandığında `place_io_ol` devreye giriyor
ve rastgele mod devre dışı kalıyor.

Dosya biçimi `scripts/odbpy/io_place.py` içinde belgelenmiş:

```
#N|#S|#E|#W
pin1_regex    (düşük koordinattan yükseğe; alttan üste, soldan sağa)
pin2_regex
...
```

Üç önemli nokta:

1. **Yönler:** `#N` kuzey (üst), `#S` güney (alt), `#E` doğu (sağ),
   `#W` batı (sol).
2. **Düzenli ifade destekleniyor.** Videodaki `wb_.*` ve `scl.*`
   yazımları geçerli. Tek tek yazmak da mümkün — hocanın picorv32
   deposundaki dosya öyle:

   ```
   #N
   clk
   resetn
   mem_valid
   mem_addr\[0\]
   mem_addr\[1\]
   ...
   ```

   Köşeli parantezlerin `\[` ile kaçırılması zorunlu, çünkü satır bir
   düzenli ifade olarak yorumlanıyor.
3. **Sıra anlamlıdır.** Bir bölüm içindeki satırlar düşük koordinattan
   yükseğe doğru yerleştirilir.

Hocanın videodaki stratejisi ○: WISHBONE sinyalleri (`wb_.*`) güneye,
I2C hattı (`scl.*`, `sda.*`) batıya. Gerekçesi de mühendislik açısından
doğru — bu modül bir SoC içine makro olarak gömülecekse pinler
haberleştiği bloğa bakan kenara, dış dünyaya çıkacaksa çipin kenarına
konur.

## 104.6 Tap ve decap hücreleri ✔

`RUN_TAP_DECAP_INSERTION` (varsayılan 1) açıkken `tap_decap_or`
çalışıyor. PDK'nin belirlediği hücreler
(`open_pdks/sky130/openlane/sky130_fd_sc_hd/config.tcl`):

| Değişken | Hücre |
|---|---|
| `FP_WELLTAP_CELL` | `sky130_fd_sc_hd__tapvpwrvgnd_1` |
| `FP_ENDCAP_CELL` | `sky130_fd_sc_hd__decap_3` |
| `DECAP_CELL` | `sky130_ef_sc_hd__decap_12`, `decap_8`, `decap_6`, `decap_4`, `decap_3` |
| `FILL_CELL` | `sky130_fd_sc_hd__fill*` |
| `FP_TAPCELL_DIST` | **13 µm** |

Yani tap hücreleri en fazla 13 mikrometrede bir yerleştiriliyor.

Hocanın açıkladığı iki gerekçe de doğru:

- **Tap cell** — substrat ve kuyu (well) bağlantısını besleme
  gerilimine sabitler. Yoksa parazitik bipolar yapılar tetiklenip
  **latch-up** oluşur; çip kalıcı kısa devreye girer. Bu yüzden düzenli
  aralıklarla zorunludur, mantıksal bir işlevi yoktur.
- **Decap cell** — yerel bir kapasitans havuzu. Aynı anda çok sayıda
  hücre anahtarlandığında beslemede anlık çöküş (IR drop) olur; decap
  o anlık akımı yerelde karşılar. Boş kalan alanlar bu yüzden decap ile
  doldurulur.

Dikkat: `FP_ENDCAP_CELL` de bir decap hücresi (`decap_3`) — çekirdeğin
kenarlarını kapatmak için kullanılıyor.

## 104.7 "35,07 µm" nereden geliyor ✔ ◐

Videoda cetvelle iki güç hattı (strap) arasındaki mesafe **35,07 µm**
ölçülüyor. Bu sabit bir varsayılan değil; hesaplanmış bir değer.

PDK'nin verdiği PDN sabitleri:

| Değişken | Değer |
|---|---|
| `FP_PDN_VWIDTH` / `HWIDTH` | 1,6 µm |
| `FP_PDN_CORE_RING_VWIDTH` / `HWIDTH` | **1,6 µm** |
| `FP_PDN_VSPACING` / `HSPACING` | 1,7 µm |
| `FP_PDN_RAILS_LAYER` | met1 |
| `FP_PDN_LOWER_LAYER` | met4 |
| `FP_PDN_UPPER_LAYER` | met5 |

**Core ring genişliği için ölçtüğü 1,6 µm birebir tutuyor** ✔ — PDK'nin
`FP_PDN_CORE_RING_VWIDTH` değeri tam olarak bu.

Pitch (strap aralığı) ise otomatik ayarlanıyor.
`configuration/floorplan.tcl` içinde `FP_PDN_AUTO_ADJUST` varsayılanı 1
ve `floorplan.tcl` satır 73–94 şunu yapıyor: çekirdek alanı varsayılan
pitch için fazla küçükse, pitch **çekirdek genişliğinin dörtte biri**
olarak yeniden hesaplanıp imalat ızgarasına oturtuluyor
(`snap_to_grid.py`).

```
VPITCH = core_width / 4      HPITCH = core_height / 4
VOFFSET = core_width / 8     HOFFSET = core_height / 8
```

Buradan geriye doğru çıkarım ◐: 35,07 × 4 = **140,28 µm** çekirdek
genişliği, yani yaklaşık 19.700 µm² çekirdek alanı. Karşılaştırma için,
Bölüm 102.5'te ölçtüğüm hücre alanı 7.126 µm²; %45 doluluk hedefiyle
15.835 µm² çekirdek gerekiyor (kenar ~126 µm). Aynı mertebede — aradaki
fark kenar boşlukları ve ızgaraya oturtmadan geliyor olabilir.

Bir tutarlılık kontrolü daha: 35,07 / 0,005 = 7014, tam sayı. SKY130'un
imalat ızgarası 0,005 µm olduğu için bu değerin ızgaraya oturtulmuş
olması gerekiyordu ✔.

> **Pratik sonuç**
> Küçük tasarımlarda gördüğünüz PDN geometrisi PDK varsayılanı değildir,
> OpenLane'in küçülttüğü halidir. Terminalde şu uyarıyı görürseniz
> sebebi budur:
> *"Current core area is too small for the power grid settings chosen.
> The power grid will be scaled down."*

## 104.8 SKY130'da beş metal katman ✔

Videoda PDK'nin 5 metal katmanı olduğu, ancak tasarımda üst sınırın
`met4` yapıldığı söyleniyor. İkisi de doğrulandı:

- Beş katman: PDK belgeleri süreç yığınını "5 levels of metal (`p` —
  penta)" diye tanımlıyor (Bölüm 95.2, `docs/rules/background.rst`).
- Hocanın deposundaki `config.tcl`: `set ::env(RT_MAX_LAYER) "met4"`.

`met5`'i yönlendirmeye kapatmak PDN ile ilgili: `FP_PDN_UPPER_LAYER`
zaten met5. Ama **zorunlu değil** — PDK'nin varsayılanı `RT_MAX_LAYER`
= met5'tir, yani sinyaller normalde beş katmanı da kullanabilir. met4
sınırı hocanın tercihi. Ayrıntısı ve doğru katman paylaşımı tablosu
Bölüm 107.4'te.

## 104.9 GUI'de neden hiçbir kapı görünmüyor ○ ✔

Hocanın uyarısı yerinde: floorplan sonrası DEF dosyasında standart
hücre yok, çünkü yerleştirme henüz yapılmadı. Bu aşamada üretilen şey
sınırlar, pinler, güç ağı ve tap/decap hücreleri.

`run_floorplan`'ın çağrı sırası bunu doğruluyor — hiçbir adımda mantık
hücresi yerleştirilmiyor. Global ve detaylı yerleştirme Ders 9'un
konusu.

## 104.10 Bu bölümde neyi üretemedim ◐

Floorplan adımı OpenROAD gerektiriyor ve bu ortamda OpenROAD yok
(Bölüm 103.8'deki OpenSTA durumunun aynısı). Dolayısıyla bu bölümdeki
doğrulamalar üç kaynaktan yapıldı: OpenLane kaynak kodu, `open_pdks`
yapılandırması ve tasarımın Verilog'u.

Üretilemeyen: gerçek bir floorplan DEF'i, GUI ekran görüntüsü ve
`init_floorplan` log'undaki nihai `CORE_AREA` / `DIE_AREA` satırları.
Bölüm 104.7'deki 140,28 µm çıkarımı bu yüzden ◐ olarak kalıyor; gerçek
log tek satırda kesinleştirirdi.
