# Bölüm 112 — Kendi tasarımını Caravel'e yerleştirmek

Serinin yayımlanan son dersi. Bölüm 100–101'de yazılan ve Bölüm 102–109'da fiziksel akıştan geçirilen `i2c_master_top`, Bölüm 96, 110 ve 111'de tanıtılan Caravel çerçevesine yerleştiriliyor; tape-out öncesindeki ayarlar ve denetimler ele alınıyor. Videodan (Ders 16) aktarılan ifadeler dersin transkriptiyle karşılaştırılmıştır.

## 112.1 Dosyalar nereye gidiyor ✔

Bölüm 111.2'deki ayrım burada uygulanıyor:

| İçerik | Konum |
|---|---|
| Verilog kaynakları | `verilog/rtl/i2c/` |
| Akış yapılandırması | `openlane/i2c_master_top/config.json` |
| Pin sırası | `openlane/i2c_master_top/pin_order.cfg` |
| Zamanlama kısıtları | `openlane/i2c_master_top/*.sdc` |

Hoca önce önceki derslerdeki gibi `config.tcl` denediğini, hata alınca
`config.json`'a geçtiğini anlatıyor; Caravel tarafının da JSON'a geçtiğini
belirtiyor ○. Depodaki durum bunu
doğruluyor: `caravel_user_project` deposunun main dalında (Aralık 2026'da okundu; `OPENLANE_TAG` 2023.07.19-1) her iki blok da
(`user_proj_example`, `user_project_wrapper`) `config.json` kullanıyor ✔.
Bu bölümdeki öbür şablon değerleri de aynı sürümdendir; hocanın değerleri `mbaykenar/caravel-test` deposundan alınmıştır (5 Mart 2024; aynı `OPENLANE_TAG`, `MPW_TAG` mpw-9g).
Bölüm 100.3'te anlatıldığı gibi OpenLane ikisini de kabul ediyor, ama
Caravel şablonu JSON'ı tercih etmiş.

## 112.2 Sarmalayıcının gerçek boyutu ✔ ○

Videoda `user_project_wrapper` alanının boyutu yaklaşık olarak söyleniyor; genişlik 2.900 µm dolayındadır ○ (yükseklik transkriptte okunamıyor). Depodaki kesin değer
(`openlane/user_project_wrapper/config.json`):

```json
"pdk::sky130*": {
    "DIE_AREA": "0 0 2920 3520",
    "RT_MAX_LAYER": "met4",
    "FP_DEF_TEMPLATE": "dir::fixed_dont_change/user_project_wrapper.def"
}
```

Yani **2.920 × 3.520 µm**.

Aynı dosyadaki `gf180mcu` varyantının `DIE_AREA` değeri `0 0 3000 3000`'dir.

Dikkat edilecek bir ayrıntı: `FP_DEF_TEMPLATE` yolu
**`fixed_dont_change/`** klasörünü gösteriyor. Sarmalayıcının pin
konumları sabittir ve değiştirilemez — Caravel'in geri kalanıyla
hizalanması gerektiği için. Bölüm 104.5'te anlatılan `pin_order.cfg`
serbestliği burada geçerli değil.

## 112.3 Alan karşılaştırması ✔ ◐

Hoca tasarımının bu alanda çok küçük kaldığını söylüyor; sayılarla:

| | Boyut | Alan | Oran |
|---|---|---|---|
| `user_project_wrapper` | 2.920 × 3.520 µm | 10.278.400 µm² | %100 |
| I2C makrosu | 300 × 300 µm ✔ | 90.000 µm² | **%0,88** |

Makro boyutu, hocanın deposundaki `openlane/i2c_master_top/config.json` dosyasının `DIE_AREA` değeridir.

Makro, kullanıcı alanının **yüzde birinden az** yer kaplıyor.
Kullanıcı alanı, alanca makronun yaklaşık 114 katıdır. Aralıksız dizilimde ise en çok 9 × 11 = 99 makro sığar; yönlendirme ve güç ağı payı bu sayıyı daha da düşürür.

Makronun kendi içindeki doluluk da düşük:
Bölüm 102.5'te ölçülen sentez sonrası hücre alanı 9.298 µm², yani 300 × 300 µm'lik makro alanının yaklaşık %10,3'ü; resizer, saat ağacı ve tap hücreleri de eklenince 10.585 µm² ile yaklaşık %11,8'i olur ✔ (A çalıştırması, Bölüm 97.6; dolgu hücreleri hariç).
Bu, Bölüm 107.6'daki "alan israfı" gözleminin Caravel tarafındaki devamı:
tasarım, ayrılan alanın çok altında kalıyor.
Hoca da makroyu 300 × 300 yerine belki 100 × 100 µm'ye bile sığdırabileceğini söylüyor ○.
Kitabın çalıştırmalarında akış 120 × 120 µm die ile temiz bitti (Bölüm 107.6); çekirdek 101,20 × 100,64 µm'ye indirildiğinde ise yönlendirme tamamlanamadı (Bölüm 105.4) ✔.
100 × 100 µm'lik bir die'da varsayılan kenar boşluklarından sonra kalan çekirdek yaklaşık 6.800 µm² olur ve 9.298 µm²'lik hücre alanı buna sığmaz; bu tasarım için sınır 100 ile 120 µm arasındadır ◐.

Hocanın yaklaşık 10 mm²'lik kullanıcı alanı (10.278.400 µm² ≈ 10,3 mm²) hakkındaki değerlendirmesi ○: hocaya göre RV32IMC düzeyinde 32 bit bir mikrodenetleyici, denenecek başka IP'ler ya da IoT için bir yapay zekâ hızlandırıcısı bu alana sığar; Linux çalıştıracak 64 bit bir uygulama işlemcisi ise "pek mümkün değil". Sonuç seçilen çekirdeğe ve özellikle önbellek boyutuna bağlıdır.
Karşılaştırma için Bölüm 99.3'te ölçülen `picorv32` 113.765 µm² hücre alanı
kaplıyordu — %50 doluluk varsayılırsa yaklaşık 0,23 mm², yani kullanıcı alanının %2,2'si.
Kullanıcı alanı böylece alanca onlarca picorv32'ye karşılık gelir.

## 112.4 Makronun yerleşimi ✔ ○

Videoda I2C makrosu x ve y ekseninde 1.000 µm'ye, hocanın sözüyle "ortada bir yere" yerleştiriliyor ○.
Makro yerleşimini belirleyen dosya `openlane/user_project_wrapper/macro.cfg`
ve örnek projedeki içeriği tek satır:

```
mprj 60 15 N
```

Yani şablondaki örnek makro (`mprj`) sol alt köşeye yakın, (60, 15)
koordinatına, kuzey (N) yöneliminde yerleştiriliyor — köşeden 60 µm
sağa, 15 µm yukarı.

İlgili diğer ayarlar aynı klasördeki `config.json`'da. SPEF yolları burada kısaltılmıştır.

```json
"MACRO_PLACEMENT_CFG": "dir::macro.cfg",
"FP_PDN_MACRO_HOOKS": "mprj vccd1 vssd1 vccd1 vssd1",
"EXTRA_LEFS":      "dir::../../lef/user_proj_example.lef",
"EXTRA_GDS_FILES": "dir::../../gds/user_proj_example.gds",
"EXTRA_LIBS":      "dir::../../lib/user_proj_example.lib",
"EXTRA_SPEFS":     ["user_proj_example", ".../min.spef", ".../nom.spef", ".../max.spef"],
"VERILOG_FILES_BLACKBOX": ["dir::../../verilog/gl/user_proj_example.v"]
```

Bu satırlar şablondaki örnek makroya aittir. Kendi makrosunu yerleştiren tasarımda şunlar değişir:

- `EXTRA_*` yolları o makronun LEF, GDS, LIB ve SPEF dosyalarını gösterir.
- `EXTRA_SPEFS` listesinin ilk öğesi yol değil, makronun modül adıdır (örnek adı değil; şablonda `user_proj_example`).
- `VERILOG_FILES_BLACKBOX` makronun Verilog tanımını gösterir.
- `macro.cfg` ve `FP_PDN_MACRO_HOOKS` içindeki örnek (instance) adı, sarmalayıcı Verilog'undaki örnek adıyla aynı olur.
- `CLOCK_NET` bir örnek adı içeriyorsa (şablonda `mprj.clk`) o ad da güncellenir.

Hocanın deposunda aynı dosyalar kendi makrosuna uyarlanmıştır: `macro.cfg` satırı `i2c_master_top_i 1000 1000 N` ✔.
Bu satır makroyu köşeden 1.000 µm sağa ve 1.000 µm yukarıya koyar; videoda söylenen değerlerle aynıdır.
`FP_PDN_MACRO_HOOKS` aynı örnek adını taşır, `EXTRA_*` yolları ve `VERILOG_FILES_BLACKBOX` (`verilog/gl/i2c_master_top.v`) `i2c_master_top` dosyalarını gösterir, `EXTRA_SPEFS` listesinin ilk öğesi `i2c_master_top`'tur; `CLOCK_NET` ise örnek adı yerine sarmalayıcının saat portunu (`wb_clk_i`) gösterir ✔.
Hocanın deposundaki `user_project_wrapper.v` ise hâlâ şablonun `user_proj_example` modülünü örnekler; yerine `i2c_master_top` modülü `i2c_master_top_i` örnek adıyla konmalı, güç pinleri dahil port bağlantıları da bu modüle göre yazılmalıdır.
Hoca derste bunu yaptığını anlatıyor: örnek modülün yerine `i2c_master_top`'u koymuş, sinyallerin bir kısmını GPIO pinlerine, bir kısmını Wishbone'a, ayrıca güç pinlerini bağlamış ○. Depoya bu dosyanın son hâli konmamış görünüyor.

`EXTRA_*` dörtlüsü Bölüm 105.9'daki hard makro tanımının pratik
karşılığı: LEF (fiziksel sınır ve pinler), GDS (layout), LIB (zamanlama),
SPEF (parazitikler).
LEF ile GDS fiziksel adımlarda, LIB ile SPEF zamanlama analizinde kullanılır; şablon dördünü birlikte verir.

`FP_PDN_MACRO_HOOKS` ise makronun güç pinlerini sarmalayıcının güç ağına bağlıyor; Bölüm 108.8'de anlatılan LVS hatasını önleyen ayarlardan biri budur.

## 112.5 Hold ihlali: neden korkutucu ✔ ◐ ○

Hoca, makroyu tek başına sertleştirip sarmalayıcıya koyduğunda hold ihlali aldığını anlatıyor ve bunun setup ihlalinden daha sıkıntılı olduğunu vurguluyor: setup için araya yazmaç konabilir ya da frekans düşürülebilir, hold için elle yapılabilecek pek bir şey yoktur ○.

**Setup ihlali** yolun çok yavaş olması demek: veri, bir sonraki yakalama kenarından en az setup süresi kadar önce hedef flip-flop'un girişinde kararlı hale gelemiyor.
Her zaman başvurulabilecek yol frekansı düşürmektir: periyot uzayınca ihlal kaybolur. Hedef frekans korunacaksa yolun gecikmesi azaltılır.

**Hold ihlali** yolun çok hızlı olması demek: yeni veri, yakalama kenarından sonra hold süresi dolmadan hedef flip-flop'un girişine ulaşıyor ve yakalanmakta olan eski değeri bozuyor.
**Frekans düşürmek bunu çözmez** — aynı saat kenarıyla başlatılıp yakalanan olağan yollarda hold denetimi saat periyodundan bağımsızdır.
Bu yüzden üretilmiş bir çipte setup ihlali daha düşük frekansta çalışarak atlatılabilir; hold ihlali ise frekansla giderilemez.
Tasarım aşamasında başlıca çözüm, veri yoluna tampon ya da gecikme hücresiyle kasıtlı gecikme eklemektir; saat kaymasını azaltmak da bir yoldur.

Bu dersteki hata ayıklamanın çekirdeği bu ihlaldir.
İhlalin sarmalayıcı akışında neden kendiliğinden onarılmadığı şablondaki `user_project_wrapper/config.json` ayarlarından anlaşılıyor ✔:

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
"FP_PDN_ENABLE_RAILS": 0,
"GRT_REPAIR_ANTENNAS": 0,
"PL_RANDOM_GLB_PLACEMENT": 1
```

**Varsayılan sarmalayıcı yapılandırmasında eniyileme adımlarının çoğu kapalı.**
Sentez yok (yalnızca elaborasyon), saat ağacı yok, resizer'ların hepsi
kapalı, dolgu ve tap hücresi eklenmiyor, anten onarımı yok.
`SYNTH_ELABORATE_ONLY` dışında listede açık olan tek ayar `PL_RANDOM_GLB_PLACEMENT`'tır; global yerleştirmeyi rastgele yaptırır (100 hücreden küçük tasarımlar için önerilir).

Sebep mantıklı: varsayılan senaryoda sarmalayıcı yalnızca hazır bir makroyu yerleştiren ince bir kabuktur; içinde eniyilenecek standart hücre bulunmadığı için bu adımlar kapalı tutulur ◐.
Hold onarımını yapan zamanlama resizer'ları da (CTS sonrasında `PL_RESIZER_TIMING_OPTIMIZATIONS`, yönlendirme öncesinde `GLB_RESIZER_TIMING_OPTIMIZATIONS`) bu yüzden kapalıdır.
Bu, zamanlama sorunu çıkmayacağı anlamına gelmez; videodaki hold ihlali bunun örneğidir ○.

**Zamanlama resizer'ları kapalı olduğundan varsayılan sarmalayıcı akışı hold ihlalini kendiliğinden onarmaz.**
Hoca çözüm olarak Integration Method 3'e (makro + standart hücre) geçiyor; akışın bir saat ya da daha uzun sürdüğünü, sonunda yalnızca bir fan-out uyarısı kaldığını söylüyor ○. `mbaykenar/openlane-designs` deposundaki açıklama da ihlalin makro öncelikli akışta zamanlama eniyilemesinin yapılamamasından doğduğunu söylüyor ✔.
İki akış da kitap için çalıştırıldı; videodaki ihlal ilkinde çıktı, üçüncü yöntemde tipik köşede kayboldu (Bölüm 112.8).

Şablonun belgesi üç sertleştirme seçeneği sayar ✔: (1) makro önce ayrı olarak sertleştirilir, sonra üst düzeyde standart hücre olmadan sarmalayıcıya konur (yukarıdaki varsayılan senaryo, yani makro öncelikli akış); (2) makrolar sarmalayıcıyla birlikte düzleştirilir; (3) makrolar üst düzeyde standart hücrelerle birlikte yerleştirilir; hocanın "Method 3" dediği üçüncüsüdür.
Üçüncü seçenekte üst düzeyde standart hücre bulunabildiği için, ilgili bayraklar açıldığında zamanlama resizer'ları sarmalayıcı düzeyindeki yollara tampon ekleyebilir. Sertleştirilmiş makronun içindeki yolları ise değiştiremez; ihlal oradaysa onarım makronun kendi akışında yapılır ◐.

Hocanın `mbaykenar/caravel-test` deposundaki sarmalayıcı yapılandırmasında `SYNTH_ELABORATE_ONLY` 0'a çekilmiş; resizer'lar, saat ağacı, tap/decap, dolgu, anten onarımı (`GRT_REPAIR_ANTENNAS`) ve standart hücre güç raylarını açan `FP_PDN_ENABLE_RAILS` 1 yapılmıştır; `PL_RANDOM_GLB_PLACEMENT` ise 1 olarak kalmıştır ✔.

Pratik sonuç: sarmalayıcıda zamanlama sorunu görülürse önce `user_project_wrapper/config.json`'daki bu bayraklara bakılmalıdır.
Sorun tasarımda değil, varsayılanların bilinçli olarak minimal
tutulmasında olabilir.

## 112.6 Sarmalayıcıya eklenen tamponlar ✔ ○

Videoda, üçüncü yöntemle tamamlanan sarmalayıcıda makronun çevresine eklenen hücrelere bakılıyor: 8'li ve 12'li tamponlar ile diyotlar; başka mantık hücresi yok ○.
Bunlar `sky130_fd_sc_hd` kütüphanesinin olağan tampon ailesindendir ✔:

```
buf_1  buf_2  buf_4  buf_6  buf_8  buf_12  buf_16
```

Saat tamponu ailesinde (`clkbuf`, Bölüm 106.3) 12'li hücre yoktur; 12'li tampon görülüyorsa o `buf_12`'dir.
Hocanın ayarlarıyla kitap için çalıştırılan sarmalayıcıda (Bölüm 112.8) en çok kullanılan tampon da `buf_12`'dir: 49 tane ✔. Hold onarımında veri yoluna normal tamponlar ya da gecikme hücreleri (`dlygate`, `clkdlybuf`) eklenebilir.

## 112.7 Tape-out öncesi ikinci kontrol ✔ ○

Hocanın hatırlattığı nokta: yerel makinede akışın başarıyla tamamlanması yeterli değil; videonun çekildiği dönemde GDS sunucuya gönderildiğinde DRC ve LVS yeniden çalıştırılıyordu ○. Bunlardan geçen tasarım, hocanın verdiği rakamla 9.750 dolara 100 adet paketlenmiş çip olarak dönüyordu ○ (Bölüm 111.7).
Güncel durum Bölüm 110.6'da anlatılıyor.

Gönderimden önce yerelde çalıştırılabilen denetim, ön kontroldür (precheck, Bölüm 111.4).
`caravel_user_project`'in `make setup` zincirindeki son hedef olan `make precheck` yalnızca ön kontrol aracını indirir ve Docker imajını çeker; kontroller `make run-precheck` ile çalıştırılır ✔.

Bölüm 108.2'de anlatılan `QUIT_ON_*` bayrakları ile birlikte
düşünüldüğünde üç kademeli bir denetim çıkıyor.
Tablodaki ön kontrol listesi `mpw_precheck` deposunun mpw-9g ve 2024.09.12-1 sürümlerinden alınmıştır ✔.

| Kademe | Ne kontrol eder |
|---|---|
| OpenLane akışı | DRC, LVS, XOR ve zamanlama; ihlalde akışın durup durmayacağını `QUIT_ON_*` bayrakları belirler |
| `precheck` (`make run-precheck`) | Başlıcaları: lisans, Makefile, belgeleme, tutarlılık, GPIO tanımları, XOR, Magic DRC, KLayout denetimleri, OEB ve LVS |
| Sunucu tarafı (videonun çekildiği dönemde) | DRC ve LVS'nin bağımsız tekrarı ○ |

## 112.8 Sarmalayıcı akışını çalıştırmak ✔

Bu bölümde anlatılan akış kitap için dört kez çalıştırıldı. Araç ve PDK sürümü Caravel şablonunun sabitlediğidir (OpenLane `2023.07.19-1`, Bölüm 111.5). Makro hocanın I2C tasarımı ve ayarları, sarmalayıcı `mbaykenar/caravel-test` yapılandırmasıdır. Depoda `i2c_master_top` örneklemesi bulunmadığı için (Bölüm 112.4) bu parça yazıldı: Wishbone veri yolunun alt 8 biti makroya, SCL ve SDA 8. ve 9. GPIO'ya bağlandı.

![I2C makrosu Caravel'in kullanıcı alanında. Koyu kare, 300 × 300 µm'lik makrodur; sarı yatay çizgiler met5, mor dikey çizgiler met4 güç şeritleridir. KLayout, birinci yöntemin düzeltilmiş çalışması.](resim/sarmalayici.png)

| Çalışma | Tipik köşede hold ve removal | Yavaş ve hızlı köşe | Sonuç |
|---|---|---|---|
| 1. yöntem, şablonun bayrakları | `wbs_dat_i`: 40 yol, en kötü −0,40 ns; `wbs_adr_i`: 3 yol, −0,07 ns; asenkron sıfırlama: 143 yol, −1,60 ns | Benzer ihlaller | **Akış hold ihlaliyle durdu** |
| 3. yöntem, hocanın bayrakları | İhlal yok; en küçük pay 0,04 ns | Hızlı köşede 6 yol, −0,04 ns | Akış tamamlandı |
| 1. yöntem, makro dış gecikmelerle sertleştirildi | İhlal yok; en küçük pay 0,12 ns | İhlal yok | Akış tamamlandı |
| Üstteki, makro girişlerine diyot eklendi | İhlal yok; en küçük pay 0,12 ns | İhlal yok | Akış tamamlandı |

Dördünde de detaylı yönlendirme sonrasında DRC ihlali yok, Magic DRC'si sıfır, LVS temizdir.

**İlk satır videodaki sorundur.** İhlallerin hepsi sarmalayıcının girişlerinden makronun flip-flop'larına giden yollardadır; makronun kendi içinde ihlal yoktur. Kaynağı da bellidir. Makronun SDC dosyası yalnızca saati tanımlar (Bölüm 103.3), yani makro sertleştirilirken akış girişlerin ne zaman değişeceğini bilmiyordu. Caravel'in SDC dosyası ise bunu söyler: `wbs_dat_i` saat kenarından en erken 1,04 ns sonra değişir. Makronun içindeki saat ağacının gecikmesi buna eklenince pay eksiye düşer.

**İki çözüm denendi.** Hocanın seçtiği üçüncü yöntemde resizer, sarmalayıcıdaki sekiz uç noktada ihlal bulup sekiz tampon ekledi ve tipik köşeyi temizledi. Sıfırlama ihlalinin kaybolması ise eniyilemeden değil, bağlantıdandır: bu yöntemde sarmalayıcıya değil kapısı konabildiği için sıfırlama `wb_rst_i`'den türetildi, birinci yöntemde Logic Analyzer pininden geliyordu. Hızlı köşede 0,04 ns'lik ihlal kaldı; akış yalnızca tipik köşeye bakarak durur (Bölüm 108.3), bu yüzden bu ihlal raporda ayrıca aranmalıdır. Bu yöntemin bir bedeli de var: sarmalayıcının tamamı tap ve dolgu hücreleriyle kaplanır (143.637 tap hücresi). İlk yöntemin akışı 2 dakika sürerken bu akış, yarım saatten uzunu Magic DRC olmak üzere, bir saati geçti.

Öteki çözüm sorunu çıktığı yerde giderir: makro, Caravel SDC'sindeki dış gecikmeler giriş ve çıkışlarına yazılarak yeniden sertleştirilir.

```tcl
set_input_delay -max 4.61 -clock [get_clocks {clk}] [get_ports {wb_dat_i[*]}]
set_input_delay -min 1.04 -clock [get_clocks {clk}] [get_ports {wb_dat_i[*]}]
```

Akış bu kez makronun içine 103 gecikme hücresi (`dlygate4sd3_1`) koydu; sarmalayıcı, eniyileme bayrakları kapalıyken bile üç köşede ihlalsiz çıktı. **Makro sertleştirilirken konacağı yerin zamanlaması da kısıt olarak verilmelidir.**

**Anten ihlalleri.** Akışın durmadığı bir konu daha var: birinci yöntemde makronun 19 giriş pininde anten ihlali kalır. Bu pinlere giden teller sarmalayıcı boyunca uzanır ve şablonda anten onarımı kapalıdır. En kötü pinde oran izin verilenin ilk çalışmada 37, dış gecikmelerle sertleştirilmiş makroda 54 katıdır. Makro girişlerine diyot koyan `DIODE_ON_PORTS` ayarıyla ihlal sayısı yalnızca 18'e, ama en kötü oran 7,8 kata indi. Anten onarımı açık olan üçüncü yöntemde araç 63 diyot ekledi; geriye 8 ihlal kaldı ve en kötüsü sınırın 1,4 katıdır.

**Ön kontrol.** Üçüncü satırdaki proje, `mpw_precheck`'in bütün denetimlerinden geçirildi. On dokuzunun hepsi geçti: lisans, belge ve tutarlılık denetimleri, XOR, Magic ve KLayout DRC'leri, OEB ve LVS. Araç Docker dışında çalıştırıldığı için sonucun desteklenmediğini belirten bir uyarı verir. Denetimlerin hiçbiri anten oranına bakmaz; yukarıdaki 19 ihlal ön kontrolden geçti.

İki uyarı gerekir. Bu sonuçlar bir çip üretildiği anlamına gelmez; tasarım gönderilmedi. Pin bağlantıları da kitabındır, hocanınkilerle aynı olmayabilir; videodaki ihlal sayıları bu yüzden tabloyla karşılaştırılamaz ○.

## 112.9 Serinin kapanışı

Ders 16, serinin yayımlanan son dersidir; hoca dersi "bir sonraki derste görüşmek üzere" diye bitiriyor, ama oynatma listesinde 17. ders yoktur. Serinin kapsadığı yol:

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

Kitabın Bölüm 100–109'u bu akışın Verilog'dan GDSII'ye kadarki on aşamasını, Bölüm 110–112'si üretim tarafını kapsıyor.

## 112.10 Bu bölümün sınırları ◐

Makro ve sarmalayıcı akışı ile ön kontrol, kitap için Docker'sız çalıştırıldı (Bölüm 112.8); betikler `dogrulama/kisim-5/caravel/` altındadır. `make` hedeflerinin kendisi çalıştırılmadı. Öteki bilgiler `caravel_user_project` ve `caravel` depolarının yapılandırma dosyalarına, hocanın `mbaykenar/caravel-test` ve `mbaykenar/openlane-designs` depolarına, `mpw_precheck` deposuna (mpw-9g ve 2024.09.12-1 sürümleri), OpenLane belgesine (2023.09.21) ve SKY130 hücre kütüphanesine dayanır. Hold ihlali raporu, KLayout'taki yerleşim ve ○ ile işaretli öbür bilgiler yalnızca videodan bilinir.
