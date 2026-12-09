# Bölüm 112 — Kendi tasarımını Caravel'e yerleştirmek

Serinin son dersi. Ders 4–13 arasında tasarlanan `i2c_master_top`,
Ders 14–15'te tanıtılan Caravel çerçevesine yerleştiriliyor ve
tape-out'a hazır hale getiriliyor.

## 112.1 Dosyalar nereye gidiyor ✔

Bölüm 111.2'deki ayrım burada uygulanıyor:

| İçerik | Konum |
|---|---|
| Verilog kaynakları | `verilog/rtl/i2c/` |
| Akış yapılandırması | `openlane/i2c_master_top/config.json` |
| Pin sırası | `openlane/i2c_master_top/pin_order.cfg` |
| Zamanlama kısıtları | `openlane/i2c_master_top/*.sdc` |

Videoda `config.tcl` yerine `config.json` kullanıldığı, Caravel
tarafının JSON'a geçtiği belirtiliyor ○. Depodaki durum bunu
doğruluyor: `caravel_user_project`'teki her iki blok da
(`user_proj_example`, `user_project_wrapper`) `config.json` kullanıyor ✔.
Bölüm 100.3'te anlattığım gibi OpenLane ikisini de kabul ediyor, ama
Caravel şablonu JSON'ı tercih etmiş.

## 112.2 Sarmalayıcının gerçek boyutu ✔

Videoda KLayout cetveliyle `user_project_wrapper` alanı **2900 × 3000 µm**
olarak ölçülüyor. Depodaki kesin değer
(`openlane/user_project_wrapper/config.json`):

```json
"pdk::sky130*": {
    "DIE_AREA": "0 0 2920 3520",
    "RT_MAX_LAYER": "met4",
    "FP_DEF_TEMPLATE": "dir::fixed_dont_change/user_project_wrapper.def"
}
```

Yani **2.920 × 3.520 µm**. Genişlik ölçümü isabetli (2900 ≈ 2920), ama
yükseklik 3000 olarak okunmuş — gerçek değerin %15 altında. Cetvel
ölçümünün bir alt bölgeyi kapsamış olması muhtemel.

Aynı dosyada bir de `gf180mcu` varyantı var ve onun `DIE_AREA` değeri
`0 0 3000 3000`. Videodaki 3000 rakamının kaynağı bu satır da olabilir ◐.

Dikkat edilecek bir ayrıntı: `FP_DEF_TEMPLATE` yolu
**`fixed_dont_change/`** klasörünü gösteriyor. Sarmalayıcının pin
konumları sabittir ve değiştirilemez — Caravel'in geri kalanıyla
hizalanması gerektiği için. Bölüm 104.5'te anlattığımız `pin_order.cfg`
serbestliği burada geçerli değil.

## 112.3 Alan karşılaştırması ✔

Hocanın "devede kulak" nitelemesi sayılarla:

| | Boyut | Alan | Oran |
|---|---|---|---|
| `user_project_wrapper` | 2.920 × 3.520 µm | 10.278.400 µm² | %100 |
| I2C makrosu | 300 × 300 µm | 90.000 µm² | **%0,88** |

Makro, kullanıcı alanının **yüzde birinden az** yer kaplıyor. Aynı
boyutta **114 makro** yan yana sığar.

Makronun kendi içindeki doluluk da düşük: Bölüm 102.5'te ölçtüğüm hücre
alanı 7.126 µm², yani 300 × 300'lük makronun **%7,9'u.** Bu, Bölüm 107.6'daki "alan israfı" itirafının Caravel tarafındaki devamı —
tasarım, ayrılan alanın çok altında kalıyor.

Hocanın 10 mm² hakkındaki değerlendirmesi ○ makul: 32 bit RISC-V
çekirdek, çarpanlar ve IoT hızlandırıcıları rahat sığar; Linux
koşturacak 64 bit uygulama işlemcisi 130 nm'de sığmaz. Karşılaştırma
için Bölüm 99.3'te ölçtüğüm `picorv32` 87.285 µm² hücre alanı
kaplıyordu — %50 dolulukla ~0,17 mm², yani kullanıcı alanının %1,7'si.
Yani onlarca picorv32 sığar.

## 112.4 Makronun yerleşimi ✔

Videoda I2C makrosunun sarmalayıcının sol alt köşesine yerleştirildiği
gösteriliyor. Bunu belirleyen dosya `openlane/user_project_wrapper/macro.cfg`
ve örnek projedeki içeriği tek satır:

```
mprj 60 15 N
```

Yani `mprj` örneği (60, 15) koordinatına, kuzey (N) yöneliminde
yerleştiriliyor — sol alt köşeden 60 µm sağa, 15 µm yukarı. Videodaki
gözlem birebir tutuyor ✔.

İlgili diğer ayarlar aynı `config.json`'da:

```json
"MACRO_PLACEMENT_CFG": "dir::macro.cfg",
"FP_PDN_MACRO_HOOKS": "mprj vccd1 vssd1 vccd1 vssd1",
"EXTRA_LEFS":      "dir::../../lef/user_proj_example.lef",
"EXTRA_GDS_FILES": "dir::../../gds/user_proj_example.gds",
"EXTRA_LIBS":      "dir::../../lib/user_proj_example.lib",
"EXTRA_SPEFS":     ["user_proj_example", ".../min.spef", ".../nom.spef", ".../max.spef"]
```

`EXTRA_*` dörtlüsü Bölüm 105.9'daki hard makro tanımının pratik
karşılığı: LEF (fiziksel sınır ve pinler), GDS (layout), LIB (zamanlama),
SPEF (parazitikler). Dördü birden verilmezse sarmalayıcı akışı makroyu
tam olarak modelleyemez.

`FP_PDN_MACRO_HOOKS` ise makronun güç pinlerini sarmalayıcının güç
ağına bağlıyor — Bölüm 108.8'de anlatılan LVS hatasının önlendiği yer
tam olarak burası.

## 112.5 Hold ihlali: neden korkutucu ○ ✔

Hocanın vurgusu doğru ve nedeni açıklanmaya değer.

**Setup ihlali** yolun çok yavaş olması demek: sinyal bir sonraki saat
kenarına yetişemiyor. Çözümü frekansı düşürmek — periyodu uzatınca
ihlal kaybolur.

**Hold ihlali** yolun çok hızlı olması demek: veri, hedef flip-flop
onu yakalamadan önce değişiyor. **Frekans düşürmek bunu çözmez** —
hold, saat periyodundan bağımsızdır. Tek çözüm yola kasıtlı gecikme
eklemek, yani tampon koymak.

İşte Ders 16'daki hata ayıklamanın çekirdeği bu. Ve sebebi
`user_project_wrapper/config.json`'da açıkça duruyor:

```json
"SYNTH_ELABORATE_ONLY": 1,
"RUN_CTS": 0,
"PL_RESIZER_DESIGN_OPTIMIZATIONS": 0,
"PL_RESIZER_TIMING_OPTIMIZATIONS": 0,
"GLB_RESIZER_DESIGN_OPTIMIZATIONS": 0,
"GLB_RESIZER_TIMING_OPTIMIZATIONS": 0,
"PL_RESIZER_BUFFER_INPUT_PORTS": 0,
"RUN_FILL_INSERTION": 0,
"RUN_TAP_DECAP_INSERTION": 0,
"GRT_REPAIR_ANTENNAS": 0,
"PL_RANDOM_GLB_PLACEMENT": 1
```

**Varsayılan sarmalayıcı yapılandırmasında hemen her şey kapalı.**
Sentez yok (yalnızca elaborasyon), saat ağacı yok, resizer'ların hepsi
kapalı, dolgu ve tap hücresi eklenmiyor, anten onarımı yok.

Sebep mantıklı: varsayılan senaryoda sarmalayıcı yalnızca hazır bir
makroyu yerleştiren ince bir kabuktur; içinde standart hücre yoktur,
dolayısıyla eniyilemeye gerek yoktur. Bölüm 105.2'de anlattığım
resizer'ın hold onarımı da bu yüzden devre dışı.

**Ama tam da bu yüzden hold ihlali çıktığında düzeltecek mekanizma
yok.** Hocanın "Integration Method 3"e (makro + standart hücre)
geçmek zorunda kalmasının sebebi bu: sarmalayıcının içine standart
hücre girmesine izin verip yukarıdaki bayrakları açmak gerekiyor.

Bu bölüm, kitabın en pratik uyarılarından biriyle kapanıyor:
**sarmalayıcıda zamanlama sorunu yaşıyorsanız, önce
`user_project_wrapper/config.json`'daki kapalı bayraklara bakın.**
Sorun tasarımınızda değil, varsayılanların bilinçli olarak minimal
tutulmasında olabilir.

## 112.6 Düzeltme: `clkbuf_12` diye bir hücre yok ✔

Videoda hold onarımı için eklenen tamponlar `clkbuf_8` ve `clkbuf_12`
olarak anılıyor ○.

`sky130_fd_sc_hd` kütüphanesinde saat tamponları yalnızca beş sürücü
gücünde var (Bölüm 106.3'te tablolamıştım):

```
clkbuf_1  clkbuf_2  clkbuf_4  clkbuf_8  clkbuf_16
```

**`clkbuf_12` yok.** Ama normal tampon ailesinde var:

```
buf_1  buf_2  buf_4  buf_6  buf_8  buf_12  buf_16
```

Yani ekranda görülen büyük olasılıkla `sky130_fd_sc_hd__buf_12`.
Zaten hold onarımında kullanılan hücreler saat tamponu değil, veri
yoluna gecikme ekleyen normal tamponlar olur — mantıken de `buf_12`
doğru olan.

## 112.7 Tape-out öncesi ikinci kontrol ○

Hocanın hatırlattığı nokta: kendi bilgisayarınızda
`Flow Complete SUCCESS` almanız yeterli değil; GDS sunucuya
gönderildiğinde DRC ve LVS testleri baştan çalıştırılıyor.

Bunun karşılığı `caravel_user_project`'in `make setup` zincirindeki son
hedef: **`precheck`** (Bölüm 111.4). Yani ön kontrol aracı zaten yerel
olarak kuruluyor; sunucuya göndermeden önce aynı kontrolleri kendi
makinenizde çalıştırabiliyorsunuz.

Bölüm 108.2'de anlattığım `QUIT_ON_*` bayrakları ile birlikte
düşünüldüğünde üç kademeli bir denetim çıkıyor:

| Kademe | Ne kontrol eder |
|---|---|
| OpenLane akışı | `QUIT_ON_*` bayrakları (DRC, LVS, XOR, zamanlama) |
| `precheck` | Tape-out kurallarına uygunluk (lisans, dosya yapısı, GDS bütünlüğü) |
| Sunucu tarafı | DRC ve LVS'in bağımsız tekrarı |

## 112.8 Serinin kapanışı

Ders 16 ile seri tamamlanıyor. Kitabın kapsadığı yol:

```
Verilog (Ders 4-5)
  → linting (Ders 5)
  → sentez (Ders 6)
  → STA (Ders 7)
  → floorplan (Ders 8)
  → placement (Ders 9)
  → CTS (Ders 10)
  → routing (Ders 11)
  → sign-off (Ders 12)
  → GDSII (Ders 13)
  → Caravel entegrasyonu (Ders 14-16)
  → tape-out
```

Kitabın Bölüm 101–109'si bu akışın dokuz aşamasını, Bölüm 110–112'si
üretim tarafını kapsıyor.

## 112.9 Bu bölümde neyi üretemedim ◐

Caravel entegrasyonu tam OpenLane kurulumu, Docker ve PDK gerektiriyor;
bu ortamda çalıştıramadım. Doğrulamalar `caravel_user_project` ve
`caravel` depolarının yapılandırma dosyaları ile SKY130 hücre
kütüphanesi üzerinden yapıldı.

Üretilemeyen: sertleştirilmiş I2C makrosunun gerçek boyutu, hold
ihlali raporu ve KLayout'taki yerleşim görüntüsü. Videodaki 300 × 300 µm
makro boyutu ○ olarak kalıyor.

---
