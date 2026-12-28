# Bölüm 100 — OpenLane'e kendi tasarımını eklemek

Ders 4'ün konusu, dışarıdan alınan bir IP'yi (OpenCores FPU) OpenLane'e
tanıtmak. Videonun ilk yarısı `config.tcl` yazımına, ikinci yarısı akışın
sonunda kalan hold ihlaline ve sonuçlara bakmaya ayrılıyor. Bölümün ağırlığı
yapılandırma anatomisindedir; hold ihlali 100.7'de ele alınıyor.

Aksi belirtilmedikçe OpenLane'e ait kod alıntıları, komut ve betik
davranışları, varsayılan değerler ve değişken sayısı 2022.07.14_01.36.48
sürümündendir.

> **Neden FPU seçilmiş** ○
> Hoca, C'de `float` ve `double` diye bilinen kayan noktalı sayılarla işlem
> yapan birimi çip olarak tasarlamak istediğini söyleyerek başlıyor. Asıl
> amaç **internetten hazır alınan açık kaynak bir IP'nin akışa nasıl
> ekleneceğini** göstermek. Videonun
> açıklamasında kaynak olarak OpenCores FPU projesi veriliyor ◐.

## 100.1 Tasarım dizininin anatomisi ✔

Videoda kurulan yapı (`config.tcl` yerine `config.json` da olabilir, bkz. 100.3):

```
OpenLane/designs/<klasör>/
├── config.tcl          ← akışın okuduğu yapılandırma
└── src/
    └── *.v             ← Verilog kaynakları
```

Videoda klasör `mba_fpu` adıyla açılıyor, indirilen tüm `.v` dosyaları
`src/` klasörüne konuyor.

## 100.2 Klasör adı ile `DESIGN_NAME` aynı şey değil ✔

Bu, videoda hızlı geçilen ama kolayca karıştırılan bir nokta.
Videoda klasör `mba_fpu`, `DESIGN_NAME` ise `"fpu"`. İkisi farklı ve
farklı olmaları **normaldir**, çünkü ayrı şeyleri adlandırıyorlar:

| Ad | Neyi adlandırır | Nerede kullanılır |
|---|---|---|
| Klasör adı (`mba_fpu`) | Diskteki dizin | `./flow.tcl -design mba_fpu` |
| `DESIGN_NAME` (`fpu`) | Verilog'daki en üst modül | `config.tcl` içinde |

Hoca da `DESIGN_NAME`'in en üst modülün adını alması gerektiğini söylüyor ○:
bu, Verilog'daki `module <ad>` satırındaki addır. Kaynaklarda bu adda bir modül yoksa
sentez hata verir; yanlışlıkla bir alt modülün adı yazılırsa hata çıkmaz,
yalnızca o modül ve altındakiler sentezlenir. Klasör adı serbestçe
seçilebilir.

`-design` argümanının nasıl çözümlendiği (`scripts/tcl_commands/all.tcl`,
`prep` yordamı):

```tcl
set ::env(DESIGN_DIR) [file normalize $arg_values(-design)]
if { ![file exists $::env(DESIGN_DIR)] } {
    set ::env(DESIGN_DIR) [file normalize $::env(OPENLANE_ROOT)/designs/$arg_values(-design)]
}
```

İki aşamalı: önce **yol** olarak denenir, bulunamazsa `designs/<ad>`
altına bakılır. Yani tasarımın `designs/` altında
olması zorunlu değil — `./flow.tcl -design /home/kullanici/projelerim/fpu`
de çalışır. Bu, tasarımı kendi git deposunda tutup OpenLane'i
güncellerken kaybetmemek için faydalı. OpenLane Docker içinde
çalıştırılıyorsa tasarım dizininin kapsayıcıya bağlanmış (mount) olması
gerekir.

## 100.3 Yapılandırma dosyası: hangi ad, hangi sıra ✔

`prep` şu sırayla bakar:

1. `-config_file` ile açıkça verilen dosya
2. `<tasarım dizini>/config.tcl`
3. `<tasarım dizini>/config.json`

`.tcl` ve `.json` biçimlerinin ikisi de destekleniyor; `.json`
`scripts/config/to_tcl.py` ile Tcl'ye çevriliyor. OpenLane'in kendi `spm`
tasarımında 2022.06.11 etiketinde `config.tcl` ve `config.json` birlikte
bulunur; 2022.07.14 etiketinde yalnızca `config.json` vardır (Bölüm 97.5).
`config.tcl` varsa `config.json`'a bakılmaz.

Sıfırdan bir yapılandırma iskeleti üretmek için:

```bash
./flow.tcl -design <klasör> -init_design_config -add_to_designs
```

Bu, `designs/<klasör>/` altında varsayılan değerlerle bir `config.json`
oluşturup çıkar; komuta `-src` ile Verilog dosyaları da verilirse bunlar
`src/` altına kopyalanır. `-add_to_designs` verilmezse dosya, bulunulan dizinin
altındaki `./openlane/<klasör>/config.json` yolunda oluşur. Bu dosya bir
iskelettir; akış çalıştırılmadan önce 100.4'teki zorunlu değişkenlerin,
özellikle `DESIGN_NAME` değerinin (100.2), tasarıma uyduğu denetlenir.

Her çalıştırmanın çıktıları tasarım dizinindeki `runs/` altında ayrı bir
klasöre yazılır; klasör adı `-tag` ile verilmezse
`RUN_<yıl.ay.gün_saat.dakika.saniye>` biçiminde tarih-saat damgası
kullanılır. `-last_run` ise en son çalışmayı yeniden açar.

## 100.4 Zorunlu değişkenler ✔

`configuration/README.md` beş değişkeni zorunlu sayıyor:

| Değişken | Anlamı |
|---|---|
| `DESIGN_NAME` | En üst modülün adı |
| `VERILOG_FILES` | Verilog dosyalarının yolu, boşlukla ayrılmış |
| `CLOCK_PERIOD` | Saat periyodu, nanosaniye |
| `CLOCK_PORT` | STA'da kullanılacak saat portunun adı |
| `CLOCK_NET` | CTS'de kök saat tamponuna giren netin adı |

Hoca listeyi bu README'den okuyup beşine de değiniyor ○. `CLOCK_NET`
verilmese de akış çalışır, çünkü tanımlı değilse OpenLane ona `CLOCK_PORT`
değerini atar (`synthesis.tcl`, `cts.tcl`). `CLOCK_PERIOD` verilmezse
`configuration/general.tcl`'deki `10.0` varsayılanı geçerli
olur. README'nin zorunlu saydığı beş değişkenden bu ikisi için kodda
geri dönüş değeri vardır.

Videodaki değerlerle yazım şöyledir:

```tcl
set ::env(DESIGN_NAME)   "fpu"
set ::env(VERILOG_FILES) "$::env(DESIGN_DIR)/src/*.v"
set ::env(CLOCK_PORT)    "<fpu'nun saat portu>"
set ::env(CLOCK_PERIOD)  50.0
```

Açılı ayraç içindeki yer tutucunun yerine, üst modülün Verilog port
listesindeki saat girişinin adı aynen yazılır.

`$::env(DESIGN_DIR)` kullanımı önemli: mutlak yol yazmak yerine bunu
kullanmak tasarımı taşınabilir kılıyor. Hocanın
`mbaykenar/apis_anatolia` deposundaki picorv32 yapılandırması
(`OPEN_SOURCE_ASIC_DESIGN/rtl/config.tcl`; depoya 2 Ocak
2024'te eklenmiştir, bu dersin fpu dosyası değildir) de aynı deseni
izliyor, ama `glob` ile sarmalayarak:

```tcl
set ::env(VERILOG_FILES) [glob $::env(DESIGN_DIR)/src/*.v]
```

`glob`, `*.v` kalıbını Tcl düzeyinde eşleşen dosyaların listesine çevirir;
tırnak içindeki yazımda Tcl kalıbı açmaz, kalıp metin olarak kalır ve
açılıp açılmayacağı onu okuyan betiğe bağlıdır.

## 100.5 Saat periyodu: ns ile MHz karışıklığı ✔

`CLOCK_PERIOD` **nanosaniye** cinsindendir, frekans değil. Videoda 50 ns
veriliyor, bunun 20 MHz olduğu ve değiştirilebileceği söyleniyor ○.
Dönüşüm: frekans (MHz) = 1.000 / periyot (ns). Örneğin 50 MHz
hedefleniyorsa değişkene 50 değil 20 yazılır; 50 yazılırsa hedef 20 MHz
olur.

Bazı `CLOCK_PERIOD` değerlerinin frekans karşılıkları:

| `CLOCK_PERIOD` | Frekans |
|---|---|
| 50,0 ns | 20 MHz |
| 20,0 ns | 50 MHz |
| 10,0 ns (OpenLane varsayılanı) | 100 MHz |
| 100,0 ns (hocanın picorv32 config'i) | 10 MHz |

50 ns (20 MHz), 130 nm'de birçok tasarım için gevşek bir hedeftir; yeterli
olup olmadığını tasarımın kritik yolu belirler ve STA sonucuyla anlaşılır.
Büyük olasılıkla ilk denemede setup ihlaliyle uğraşmamak için
seçilmiştir ◐; akışın sonunda kalan ihlal ise periyottan bağımsız olan hold
ihlalidir (100.7). Bölüm 103'te STA işlenirken bu değer sıkılaştığında
neler olduğu görülecek.

## 100.6 Sessizce etkisiz kalan ayar: saat belirsizliği ✔

Hocanın deposuna 2 Ocak 2024'te eklenen ve Ders 4'ün fpu dosyası olmayan
picorv32 `config.tcl` dosyasının (100.4) 23–24. satırları:

```tcl
set ::env(SYNTH_CLOCK_UNCERTAINTY) 0.25
set ::env(SYNTH_CLOCK_UNCERTAINTY) 0.15
```

Saat belirsizliği (clock uncertainty), saat kenarının beklenen andan
sapmasına (jitter, skew) karşı STA'nın zamanlama hesabında bıraktığı
paydır ve SDC dosyasında `set_clock_uncertainty` komutuyla verilir; SDC,
saat tanımı gibi zamanlama kısıtlarını içeren dosyadır (Bölüm 103).
Bu iki satırın STA'daki saat belirsizliğine etkisi yoktur, çünkü aynı
dosya `BASE_SDC_FILE` ile varsayılan `scripts/base.sdc` yerine
`picorv32.sdc` dosyasını seçer; bu SDC yalnızca `set_units` ve
`create_clock` içerir, `SYNTH_CLOCK_UNCERTAINTY` değişkenini okumaz.
Bu SDC'de `set_clock_uncertainty` komutu bulunmadığından değişkenin
OpenLane'deki varsayılan değeri de uygulanmaz; bu SDC ile saat
belirsizliği için bir pay tanımlanmaz.
`PNR_SDC_FILE` ve `SIGNOFF_SDC_FILE` tanımlanmadığında `BASE_SDC_FILE`
değerini alır; picorv32 `config.tcl` dosyası ikisini de tanımlamadığından
signoff dahil bütün STA adımları bu SDC'yi okur (2023.09.21 ve 2024.01.12
sürümleri).
Aynı nedenle STA'daki saat periyodu da `CLOCK_PERIOD` değerinden değil,
bu SDC'deki `create_clock` komutundan gelir (ikisi de 100 ns'dir).
Varsayılan `scripts/base.sdc` kullanılsaydı, değişkeni bu adla okuyan
sürümlerde ikinci atama (0,15 ns) geçerli olurdu.

picorv32 `config.tcl` dosyasındaki `SYNTH_CLOCK_UNCERTAINTY` adı, Eylül
2022 sonrası sürümlerin kullandığı addır; etkisizliğin nedeni ad değil, seçilen SDC dosyasıdır. Aynı sonuç ad
yüzünden de doğabilir: 2022.07.14 sürümünde ad **yazım hatasıyla**,
fazladan bir `I` ile tanımlıydı:

```tcl
# configuration/synthesis.tcl, sürüm 2022.07.14, satır 19
set ::env(SYNTH_CLOCK_UNCERTAINITY) 0.25
```

```tcl
# scripts/base.sdc, sürüm 2022.07.14, satır 44-45
puts "\[INFO\]: Setting clock uncertainity to: $::env(SYNTH_CLOCK_UNCERTAINITY)"
set_clock_uncertainty $::env(SYNTH_CLOCK_UNCERTAINITY) [get_clocks $::env(CLOCK_PORT)]
```

O sürümde değişken adı dört dosyada `SYNTH_CLOCK_UNCERTAINITY` biçiminde
geçer; doğru yazılmış `SYNTH_CLOCK_UNCERTAINTY` adlı bir değişken yoktur
(SDC komutu `set_clock_uncertainty` ise doğru yazılmıştır).

7 Eylül 2022 tarihli `63b5966c` commit'iyle (PR #1333) ad
`SYNTH_CLOCK_UNCERTAINTY` oldu; eski ad `handle_deprecated_config` ile
kabul edilir:

```tcl
handle_deprecated_config SYNTH_CLOCK_UNCERTAINITY SYNTH_CLOCK_UNCERTAINTY
```

Bunun bir dersi var: `set ::env(...)` bilinmeyen ya da hiçbir betiğin
okumadığı bir ad için hata vermez, ayar sessizce yok sayılır. Bir ayarın
etkili olduğunu anlamak için değişken adının kullanılan sürümün
`configuration/` ve `scripts/` klasörlerinde geçip geçmediğine ve hangi
SDC dosyasının okunduğuna bakılır. Hoca da Ders 4'te aynı yolu gösteriyor ○:
`FP_SIZING` değişkenini önce `configuration/README.md` dosyasında buluyor,
açıklama yetmeyince OpenLane'in Tcl betiklerini açıp değişkenin nerede
okunduğunu ve neyi değiştirdiğini arıyor.

> **Not**
> Aynı değişken üst üste iki kez atanmıştır (0,25, sonra 0,15); ikinci
> atama birincisini geçersiz kılar. İkinci satır büyük olasılıkla
> `SYNTH_CLOCK_TRANSITION` olacaktı (OpenLane'deki varsayılanı 0,15'tir) ◐.

## 100.7 Akışın sonu: hold ihlali ve açılmayan OpenROAD GUI ○

Hoca akışı sonuna kadar çalıştırıyor. GDSII üretiliyor, ama raporda ihlaller
kalıyor: geçiş süresi (slew), fan-out ve kapasitans sınırlarını aşan yerler
ve asıl önemlisi **hold ihlali**. Hocanın vurgusu şu: setup ihlali saat
yavaşlatılarak giderilebilir, hold ihlali giderilemez (nedeni Bölüm 36'da).
GDSII'nin üretilmiş olması da bir şey değiştirmez; hold ihlali olan bir çip
büyük olasılıkla doğru çalışmaz. Hoca bunun FPGA'da pek karşılaşılmayan bir
durum olduğunu ekliyor. ASIC'te saat ağı tasarıma özel kurulduğundan (Bölüm
106) hold denetimi akışın olağan bir parçasıdır.

Çözüm ararken izlenen yol da dersin konusu: hoca OpenLane deposunun
`issue`'larında, kapatılmış olanlar dahil, "hold violation" araması yapıyor,
Slack kanalına yazıyor ve önerilen yapılandırma değişkenlerini deniyor.
İhlal ders içinde giderilemiyor. Hold payını artıran
`PL_RESIZER_HOLD_SLACK_MARGIN` değişkeni Bölüm 105.2'dedir ✔.

Sonuca KLayout ile bakılıyor. Hoca, bağlantıları daha açık gösteren OpenROAD
GUI'sini ise kendi Ubuntu'sunda açamadığını söylüyor; GitHub'da aynı sorunu
bildiren kayda kendisi de yazmış, video çekildiğinde çözüm yoktu.

Bu kitap açısından pratik sonucu şu: **layout'a bakmak için OpenROAD
GUI'si zorunlu değildir.** Akışın ürettiği nihai GDS dosyası tasarım
dizinindeki `runs/<çalıştırma klasörü>/results/signoff/` altında durur
(Bölüm 98.3) ve KLayout ile açılabilir. Bölüm 109 tamamen bu yola ayrılmış.



## 100.8 `config.tcl` neyi belirler? ✔

Hoca, yeni bir tasarım eklerken asıl önemli kısmın `config.tcl` olduğunu
söylüyor ○. Bu şu anlamda
yerindedir: tasarıma özgü ayarların toplandığı asıl yer tasarımın yapılandırma dosyasıdır (`config.tcl` ya da
`config.json`); PDK ve standart hücre kütüphanesinin yapılandırma
dosyaları da bazı varsayılanları değiştirir. Bölüm 97.2'de sayıldığı gibi
OpenLane'in `configuration/` klasöründe 171 varsayılan atama (170 ayrı ad)
vardır. 171 sayısı 2022.07.14 sürümüne
aittir; picorv32 dosyası daha yeni bir sürüme göre yazıldığından
değişkenlerinin bir bölümü (ör. `QUIT_ON_LINTER_*`, `FP_PDN_MULTILAYER`)
bu listede yoktur ve iki sayı birbirine oranlanamaz. Hocanın deposundaki
picorv32 `config.tcl` dosyasında 49 atama, 47 ayrı değişken vardır;
dosyada ayarlanmayan değişkenler OpenLane'in, PDK'nin ya da hücre
kütüphanesinin verdiği değerde kalır.

Dosyadaki başlıklara göre dağılım:

| Dosyadaki başlık | Atama sayısı |
|---|---|
| Genel | 7 |
| Linting | 3 |
| Synthesis | 11 (10 ayrı ad) |
| Floorplan | 14 |
| Placement | 9 |
| Routing | 3 |
| Signoff | 2 |

Ayrı değişken sayısı iki yineleme yüzünden 47'dir:
`SYNTH_CLOCK_UNCERTAINTY` Synthesis başlığı altında iki kez (100.6),
`SYNTH_USE_PG_PINS_DEFINES` ise Synthesis ve Floorplan başlıkları altında
birer kez, aynı değerle atanır.

Başlıklar dosyanın kendi başlıklarıdır ve OpenLane'in yapılandırma dosyası
bölümlemesiyle birebir örtüşmez (ör. `RUN_CTS` dosyada Placement başlığı
altındadır).

En çok atama Floorplan (14) ve Synthesis (11) başlıkları altındadır. Bu
ayarların ilgili olanları Bölüm 102 ve Bölüm 104'te ele alınır.
