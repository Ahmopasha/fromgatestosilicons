# Bölüm 104 — Floorplan

Bölüm 103'ün sonuna kadar her şey mantıksaldı: kod, netlist, gecikme.
Bu bölümle (Ders 8) fiziksel tasarım başlıyor — çipin sınırları
çiziliyor, pinler yerleştiriliyor, güç ağı kuruluyor. Bu bölümdeki satır
numaraları ve OpenLane varsayılanları `2023.09.21` sürümüne aittir.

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
        tap_decap_or                    ;# 3. tap ve endcap hücreleri
    }
    scrot_klayout ...                   ;# ekran görüntüsü
    run_power_grid_generation           ;# 4. PDN (içeride gen_pdn)
}
```

Akış dört adımda özetlenebilir: alan hesabı, pin yerleşimi, tap/endcap
yerleşimi ve PDN (power delivery network, güç dağıtım ağı). İki ayrıntıya
dikkat edilmelidir:

- **`place_io` ile `place_io_ol` farklı yordamlar.** Hoca
  `FP_PIN_ORDER_CFG` tanımladığı için çalışan `place_io_ol`. Bunu bilmek
  log dosyasında doğru satırı aramak için gerekli.
- PDN'yi üreten `gen_pdn` yordamını (satır 291) `run_floorplan` doğrudan
  değil, `run_power_grid_generation` (satır 315) üzerinden çağırıyor.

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
`unithd` sitesi 0,46 × 2,72 µm). Alt ve üst çarpan site yüksekliğiyle,
sol ve sağ çarpan site genişliğiyle çarpılır
(`scripts/openroad/floorplan.tcl`): alt ve üst boşluk 4 × 2,72 =
10,88 µm, sol ve sağ boşluk 12 × 0,46 = 5,52 µm. Çarpanı büyük olsa da
yan boşluklar alt/üst boşlukların yaklaşık yarısıdır.

## 104.3 Alan nasıl belirleniyor ✔ ◐ ○

İki kip var, `FP_SIZING` ile seçiliyor:

| `FP_SIZING` | Nasıl çalışır |
|---|---|
| `relative` (varsayılan) | Alan, sentez sonrası toplam hücre alanı, `FP_CORE_UTIL` ve `FP_ASPECT_RATIO` kullanılarak **hesaplanır** |
| `absolute` | `DIE_AREA` ile **elle** verilir |

Hocanın deposundaki `config.tcl` (picorv32) `absolute` kullanıyor:

```tcl
set ::env(FP_SIZING) "absolute"
set ::env(DIE_AREA)  "0 0 600 600"
set ::env(FP_CORE_UTIL) 45
set ::env(FP_ASPECT_RATIO) 1
```

`DIE_AREA` die'ın sol alt ve sağ üst köşesinin koordinatlarını µm
cinsinden verir (x0 y0 x1 y1); burada 600 × 600 µm'lik bir die
tanımlanıyor.

Burada bir incelik var: `FP_SIZING` `absolute` iken alanı `DIE_AREA`
belirler. `FP_CORE_UTIL` yalnızca `PL_TARGET_DENSITY` (global
yerleştirmenin hedeflediği hücre yoğunluğu; Bölüm 105.3) tanımlı değilse
onun varsayılan değerinin hesabında kullanılır. Aynı dosyada, yukarıdaki
parçada gösterilmeyen bir satırda `PL_TARGET_DENSITY` 0,55 olarak ayrıca
verildiği için `FP_CORE_UTIL 45` satırının etkisi yoktur.
`FP_ASPECT_RATIO` da yalnızca `relative` kipte kullanılır; burada biçimi
`DIE_AREA` belirler. Bölüm 99.4'te hesaplandığı gibi picorv32 için bu
die fazlasıyla geniş.

Videodaki I2C tasarımında ise `FP_SIZING relative`, `FP_CORE_UTIL 45` ve `FP_ASPECT_RATIO 1`
kullanılıyor ○ — kareye yakın bir çekirdek, %45 doluluk hedefi. OpenLane
varsayılanı 50; yani hoca varsayılandan biraz daha bol bırakmış.
Slaytta doluluğun etkisi üç die boyutuyla gösteriliyor ○:

| `FP_CORE_UTIL` | Die |
|---|---|
| 60 | 132 × 143 µm |
| 45 | 151 × 162 µm |
| 15 | 254 × 265 µm |

`FP_ASPECT_RATIO` için hoca, emin olmadığını belirterek, 2 değerinin genişliği
yüksekliğin iki katı yapacağını söylüyor. OpenLane belgesinde oran tersinedir ✔:
yükseklik / genişlik, yani 2 değeri dik bir çekirdek verir.

Hocanın `mbaykenar/openlane-designs` deposundaki I2C yapılandırması
(`designs/i2c_master_top/config.tcl`, Ocak 2024) aynı iki değeri taşır,
ama kipi `absolute`, `DIE_AREA`'sı 300 × 300 µm'dir; bir üstteki
`relative` satırı yoruma alınmıştır ✔. Bu derste ve bir sonrakinde
kullanılan, bu yoruma alınmış ayardır (Bölüm 105.10).

## 104.4 "33 pin" — birebir doğrulandı ✔ ○

Videoda modülün toplam pin sayısı **33** olarak sayılıyor ○. Bu sayı
`i2c_master_top.v` üzerinde doğrulandı.

Modülün 17 port adı var; bunların üçü çok bitli (vektör) porttur:

| Port | Genişlik |
|---|---|
| `wb_adr_i [2:0]` | 3 |
| `wb_dat_i [7:0]` | 8 |
| `wb_dat_o [7:0]` | 8 |
| diğer 14 port | 1'er bit |

Toplam: 3 + 8 + 8 + 14 = **33 sinyal biti.** Floorplan pin
yerleştirirken vektör portunu tek parça olarak değil, bit bit ele alır:
`wb_dat_i` tek bir pin değil, her biri kendi adını taşıyan sekiz ayrı
pindir.

> **33, güç pinlerini içermez** ✔
> 33 yalnızca sinyal pinlerinin sayısıdır. Besleme ve toprak pinleri
> (Caravel kullanıcı alanındaki adlarıyla `vccd1`/`vssd1`; standart
> hücrelerde VPWR/VGND) de sayılırsa toplam 35'tir: kitap için çalıştırılan
> akışta (Bölüm 97.6) floorplan sonrası DEF dosyası `PINS 35` satırıyla
> başlar ve bunların ikisi `vccd1` ile `vssd1`'dir. Güç pinlerini IO
> yerleştirici değil PDN adımı oluşturur.

## 104.5 Pin yerleşimi ve `pin_order.cfg` ✔ ○

OpenLane'in varsayılanı pinleri rastgele dağıtmak:

```tcl
# configuration/floorplan.tcl
set ::env(FP_IO_MODE) 1; # 0 matching mode - 1 random equidistant mode
```

Hocanın anlattığı gibi, kısıt verilmezse araç pinleri rastgele yerleştirir ○.
Yerleri belirlemek için bu varsayılanı değiştirmek değil,
`FP_PIN_ORDER_CFG` tanımlamak gerekir ✔: tanımlandığında `place_io` yerine `place_io_ol` çalışır ve yukarıdaki
varsayılan kip kullanılmaz.

Dosya biçimi `scripts/odbpy/io_place.py` içinde belgelenmiş. Aşağıdaki
gösterim şematiktir: ilk satır `#N`, `#S`, `#E`, `#W` başlıklarından
biridir, altındaki her satır bir düzenli ifadedir:

```
#N|#S|#E|#W
pin1_regex
pin2_regex
...
```

Üç önemli nokta:

1. **Yönler:** `#N` kuzey (üst), `#S` güney (alt), `#E` doğu (sağ),
   `#W` batı (sol).
2. **Düzenli ifade destekleniyor.** `wb_.*` gibi bir satır, adı `wb_` ile
   başlayan bütün pinleri kapsar. Tek tek yazmak da mümkün — hoca
   derste öyle yapıyor, deposundaki picorv32 dosyası da öyle:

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
3. **Sıra anlamlıdır.** Bir yön başlığı altındaki satırlar düşük
   koordinattan yükseğe doğru (alttan üste, soldan sağa) yerleştirilir. Yön adının sonuna `R` eklenirse (`#NR`)
   sıra ters çevrilir; `$3` gibi bir satırla (`$` ve bir sayı) araya o
   sayıda sanal pin (boşluk) konabilir.

Hoca pinleri dört kenara eşit dağıtmaya çalıştığını, kenarları "öylesine"
seçtiğini söylüyor ○: veri girişleri batıda, veri çıkışları doğuda, SCL ile
ilgili sinyaller kuzeyde, saat ve ötekiler güneyde. Bu düzen
`mbaykenar/openlane-designs` deposundaki I2C `pin_order.cfg` dosyasıyla
aynıdır ✔: `scl_*`, WISHBONE denetim pinleri ve kesme çıkışı kuzeyde; saat,
reset'ler (`arst_i` dahil), adres ve `sda_*` güneyde; `wb_dat_o` doğuda,
`wb_dat_i` batıdadır.

Gerçek bir tasarımda kenar seçiminin genel ilkesini de anlatıyor:
modül bir SoC içine makro olarak gömülecekse her pin, modülün
bağlanacağı yere bakan kenarına konur; başka bir blokla haberleşen
pinler o bloğa bakan kenara, dış dünyaya çıkacak pinler çipin ilgili IO
tarafına bakan kenara.

## 104.6 Tap ve decap hücreleri ✔

`RUN_TAP_DECAP_INSERTION` (varsayılan 1) açıkken `tap_decap_or`
çalışıyor. PDK'nin belirlediği hücreler
(`open_pdks/sky130/openlane/sky130_fd_sc_hd/config.tcl`, commit
41c0908b4713 ve sonrası):

| Değişken | Hücre |
|---|---|
| `FP_WELLTAP_CELL` | `sky130_fd_sc_hd__tapvpwrvgnd_1` |
| `FP_ENDCAP_CELL` | `sky130_fd_sc_hd__decap_3` |
| `DECAP_CELL` | `sky130_ef_sc_hd__decap_12`, `sky130_fd_sc_hd__decap_8`, `sky130_fd_sc_hd__decap_6`, `sky130_fd_sc_hd__decap_4`, `sky130_fd_sc_hd__decap_3` |
| `FILL_CELL` | `sky130_fd_sc_hd__fill*` |
| `FP_TAPCELL_DIST` | **13 µm** |

OpenROAD'un `tapcell` komutu bu değerle dama düzeni kurar: iç satırlarda
aynı satırdaki tap hücreleri 26 µm (2 × 13) aralıklıdır ve komşu satırlar
13 µm kaydırılır. Aralık yalnızca ilk ve son satırda ve makro
kenarlarındaki satırlarda 13 µm'dir (`src/tap/src/tapcell.cpp`, OpenROAD
commit 0b8b7ae255f8).

Bu düzen üretilen DEF'te de görülür ✔ (A çalıştırması, Bölüm 97.6): 102
satıra 1.144 tap ve 204 endcap hücresi konmuştur; ardışık tap hücreleri iç
satırlarda 25,76 µm, ilk ve son satırda 12,88 µm aralıklıdır ve komşu
satırlarda 12,88 µm kaydırılmıştır. Ölçülerin 26 ve 13 µm'den biraz küçük
olması, konumların 0,46 µm'lik site ızgarasına aşağı yuvarlanmasındandır
(28 × 0,46 = 12,88).

Videodaki küçük çekirdekte log 102 "kapasitör" ve 265 tap hücresi bildiriyor ○.
102 sayısı endcap hücrelerinindir (`decap_3`, satır başına iki tane) ve 51 satıra
karşılık gelir; 51 × 2,72 = 138,72 µm, aynı derste okunan 138 µm'lik çekirdek
yüksekliğiyle uyuşur (104.7).

Floorplan sırasında yalnızca `FP_WELLTAP_CELL` ve `FP_ENDCAP_CELL`
hücreleri konur. `DECAP_CELL` ve `FILL_CELL` listelerindeki dolgu
hücreleri yönlendirme aşamasındaki `ins_fill_cells` adımında eklenir
(Bölüm 107.1).

Hocanın açıkladığı iki gerekçe de doğru:

- **Tap cell** — n-kuyuyu VPWR'ye, p-substratı VGND'ye bağlar. Bu
  bağlantılar seyrek kalırsa parazitik bipolar yapıların tetiklenip
  **latch-up** oluşturma riski artar: besleme ile toprak arasında,
  besleme kesilene kadar süren düşük dirençli bir yol açılır ve aşırı
  akım çipe kalıcı hasar verebilir. Bu yüzden düzenli aralıklarla
  yerleştirilmesi zorunludur. Mantıksal bir işlevi yoktur.
- **Decap cell** — yerel bir kapasitans havuzu. Aynı anda çok sayıda
  hücre anahtarlandığında beslemede anlık gerilim düşümü (dinamik IR
  drop) olur; decap o anlık akımı yerelde karşılayarak bu düşümü azaltır.
  Yerleştirmeden sonra boş kalan alanlara bu yüzden decap hücreleri
  konur. Geriye kalan boşlukları fill hücreleri kapatır; bunların görevi
  kapasitans sağlamak değil, n-kuyunun ve besleme raylarının
  sürekliliğini korumaktır.

Dikkat: `FP_ENDCAP_CELL` de bir decap hücresidir (`decap_3`). Endcap, her
standart hücre satırının iki ucuna konan hücredir; burada satır uçlarını,
yani çekirdeğin sol ve sağ kenarını kapatmak için kullanılıyor.

## 104.7 "35,07 µm" nereden geliyor ✔ ○

Strap, çekirdeği boydan boya geçen güç hattı; core ring, çekirdeği
çevreleyen güç halkasıdır. Videoda cetvelle iki `vccd1` strap'i arasındaki mesafe
**35,07 µm** ölçülüyor ○. Bu değer sabit bir varsayılan değil,
OpenLane'in çekirdek boyutundan hesapladığı bir değerdir.

PDK'nin verdiği PDN sabitleri:

| Değişken | Değer |
|---|---|
| `FP_PDN_VWIDTH` / `HWIDTH` | 1,6 µm |
| `FP_PDN_CORE_RING_VWIDTH` / `HWIDTH` | **1,6 µm** |
| `FP_PDN_VSPACING` / `HSPACING` | 1,7 µm |
| `FP_PDN_VPITCH` / `FP_PDN_HPITCH` | 153,6 µm / 153,18 µm (OpenLane belgesi, `pdk_configuration.md`) |
| `FP_PDN_RAIL_LAYER` | met1 |
| `FP_PDN_VERTICAL_LAYER` | met4 |
| `FP_PDN_HORIZONTAL_LAYER` | met5 |

Son üç ad, open_pdks `dd7771c` sürümündeki adlardır; eski sürümlerde
sırasıyla `FP_PDN_RAILS_LAYER`, `FP_PDN_LOWER_LAYER` ve
`FP_PDN_UPPER_LAYER` diye geçer. OpenLane `2023.09.21` eski adları da
kabul eder.

Videoda core ring genişliği olarak ölçülen 1,6 µm ○, PDK'nin hem halka
(`FP_PDN_CORE_RING_VWIDTH`) hem strap (`FP_PDN_VWIDTH`) genişliğiyle
aynıdır ◐; değer tutarlıdır, ama tek başına ölçülen şeklin halka olduğunu
göstermez. OpenLane `2023.09.21` sürümünde core ring varsayılan olarak
kapalıdır (`FP_PDN_CORE_RING` = 0).

Pitch, aynı ağın (örneğin iki VPWR strap'inin) ardışık iki hattı
arasındaki uzaklıktır; komşu VPWR ve VGND strap'leri arasındaki uzaklık
değildir. Spacing (`FP_PDN_VSPACING` / `HSPACING`), yan yana duran VPWR ve
VGND strap'lerinin kenarları arasındaki boşluktur; offset, ilk strap'in
çekirdek kenarına uzaklığıdır. `V` önekli değerler dikey, `H` önekli
değerler yatay strap'lere aittir; dikey strap'ler çekirdek genişliği
boyunca yan yana dizildiği için `VPITCH` genişlikten, `HPITCH`
yükseklikten hesaplanır. Çekirdek varsayılan pitch için küçükse
OpenLane pitch'i otomatik olarak yeniden hesaplar.
`configuration/floorplan.tcl` içinde `FP_PDN_AUTO_ADJUST` varsayılanı 1
ve `scripts/tcl_commands/floorplan.tcl` satır 73–94 şunu yapıyor:
çekirdek genişliği VOFFSET + VPITCH toplamından küçük ya da ona eşitse
veya çekirdek yüksekliği HOFFSET + HPITCH toplamından küçük ya da ona
eşitse (koşullardan birinin sağlanması yeter), VPITCH çekirdek
genişliğinin, HPITCH çekirdek yüksekliğinin **dörtte biri**, offset'ler de
sekizde biri olarak yeniden hesaplanıp imalat ızgarasına oturtuluyor
(`snap_to_grid.py`).

```
VPITCH = core_width / 4      HPITCH = core_height / 4
VOFFSET = core_width / 8     HOFFSET = core_height / 8
```

Bu, hocanın I2C tasarımıyla sınandı ✔. Depodaki `config.tcl`'de yoruma
alınmış `FP_SIZING relative` satırı etkinleştirilip akış OpenLane
`2023.09.21` ile çalıştırıldı (B çalıştırması, Bölüm 97.6); başka hiçbir
ayara dokunulmadı:

| | `2023.09.21` | `2024.01.12` | Video ○ |
|---|---|---|---|
| Sentez sonrası hücre alanı | 9.297,67 µm² | 9.114,99 µm² | — |
| Çekirdek | 143,52 × 141,44 µm | 142,14 × 141,44 µm | "140'a 138" µm |
| `FP_PDN_VPITCH` | **35,875 µm** | **35,535 µm** | **35,07 µm** |
| `FP_PDN_HPITCH` | 35,360 µm | 35,360 µm | — |

Hücre alanı %45 doluluk hedefine bölünür (9.297,67 / 0,45 ≈ 20.660 µm²),
kare bir çekirdek için kenar yaklaşık 143,7 µm çıkar ve site ızgarasına
oturtulur; dörtte biri strap aralığıdır. Akış bu sırada aşağıdaki uyarıyı
da verir. Videodaki 35,07 µm, geriye doğru gidildiğinde yaklaşık 140,3 µm'lik
bir çekirdek genişliğine (305 site) ve yaklaşık 8.900 µm² hücre alanına
karşılık gelir. Buradaki iki değerle fark %1–2'dir ve videodaki sentezin
biraz daha az hücre üretmiş olmasıyla uyumludur (videoda 691 hücre, burada
739 ve 726; Bölüm 102.6). Bu hesabı dersin kendisi doğruluyor ○: hoca aynı
çalıştırmanın log'unda çekirdeğin "140'a 138" µm olduğunu ve alanın güç ağı
için küçük kaldığını bildiren uyarıyı okuyor. Ders 9'da da aynı boyutu
görüyor, `FP_CORE_UTIL` 25 olunca kenar 188 µm'ye çıkıyor (Bölüm 105.10).

Deponun `absolute` kipteki 300 × 300 µm'lik hali ise bu ölçümü vermez ✔: orada
çekirdek 288,88 × 277,44 µm'dir, otomatik ayar devreye girmez ve strap
aralıkları varsayılan 153,6 ve 153,18 µm'de kalır (A çalıştırması).

> **Pratik sonuç**
> `FP_PDN_AUTO_ADJUST` açıkken çekirdek varsayılan pitch için küçükse,
> strap pitch ve offset değerleri PDK varsayılanı değil, OpenLane'in
> yeniden hesapladığı değerlerdir; strap genişlikleri
> (`FP_PDN_VWIDTH` / `HWIDTH`) ve spacing değerleri (`FP_PDN_VSPACING` /
> `HSPACING`) değişmez. Terminalde şu uyarı görülürse nedeni budur:
> *"Current core area is too small for the power grid settings chosen.
> The power grid will be scaled down."*

## 104.8 SKY130'da beş metal katman ✔ ○

Hoca PDK'nin 5 metal katmanı olduğunu Ders 6'da, son katmanın sinyal
yönlendirmesinde kullanılmayıp güce ayrıldığını Ders 11'de söylüyor ○. İlki
PDK belgesinde doğrulandı; ikincisinin karşılığı olan ayar hocanın
depolarındaki picorv32 ve I2C yapılandırmalarında var:

- Beş katman: PDK belgeleri süreç yığınını "5 levels of metal (`p` —
  penta)" diye tanımlıyor (Bölüm 95.2, `docs/rules/background.rst`).
- Hocanın `config.tcl` dosyaları (picorv32 ve I2C):
  `set ::env(RT_MAX_LAYER) "met4"`.

`met5` aynı zamanda PDN'nin üst katmanıdır (`FP_PDN_HORIZONTAL_LAYER`).
Yönlendirmenin `met4` ile sınırlanması tek başına üretilen bir blok için
**zorunlu değil** — PDK'nin varsayılanı `RT_MAX_LAYER` = met5'tir, yani
sinyaller normalde beş katmanı da kullanabilir. Blok, üst düzeyinde met5
güç hatları bulunan bir tasarıma (örneğin Caravel'in
`user_project_wrapper`'ına) makro olarak gömülecekse sinyal
yönlendirmesi için bu sınır gereklidir; yoksa makronun met5 sinyal
yolları bu hatlarla kısa devre yapabilir. `RT_MAX_LAYER` yalnızca sinyal
yönlendirmesini sınırlar; makronun kendi güç hatlarının katmanını PDN
ayarları belirler. Hocanın
yapılandırma dosyalarında sınırın neden met4 seçildiği belirtilmemiştir;
`mbaykenar/openlane-designs` deposunun README dosyası, değişken
tanımlanmadığında IR düşümü adımının hata verdiğini ve SKY130 için `met4`
yazılması gerektiğini not eder. Ayrıntısı ve katman
paylaşımı tablosu Bölüm 107.4'te.

## 104.9 GUI'de neden hiçbir kapı görünmüyor ○ ✔

Hocanın uyarısı yerinde: floorplan sonrasında mantık hücreleri henüz
yerleştirilmemiştir. DEF'te bileşen olarak listelenirler, ama
koordinatları yoktur. Bu aşamada
yerleştirilmiş olanlar sınırlar, pinler, güç ağı ve tap/endcap
hücreleridir.

A çalıştırmasının (Bölüm 97.6) floorplan sonrası DEF'i bunu sayıyla gösterir ✔:
2.087 bileşenin 1.348'i (1.144 tap ve 204 endcap) `FIXED` konumludur;
geriye kalan 739 mantık hücresinin hiçbirinde konum bilgisi yoktur. Global ve detaylı yerleştirme Bölüm 105'in
konusudur.

## 104.10 Bu bölümün sınırları ◐

Çekirdek boyutları, PDN aralıkları, tap/endcap ve pin sayıları kitap için
çalıştırılan OpenLane akışlarından alınmıştır (Bölüm 97.6). Öteki bilgiler
OpenLane ve OpenROAD kaynak koduna, OpenLane belgesine, `open_pdks`
yapılandırmasına, PDK belgelerine, hocanın depolarındaki yapılandırma
dosyalarına ve tasarımın Verilog koduna dayanır. Videodan gelen değerler
○ ile işaretlidir. OpenROAD'un grafik arayüzü kitap için açılmadı; GUI'ye
ilişkin gözlemler videodandır.
