# Bölüm 100 — OpenLane'e kendi tasarımını eklemek

Ders 4, serideki ilk pratik ders: dışarıdan alınan bir IP'yi (OpenCores
FPU) OpenLane'e tanıtmak. Videoda ekranda geçen mesai büyük ölçüde
`config.tcl` yazımında harcanıyor, sentez sayıları okunmuyor. Bu yüzden
bölümün ağırlığı da yapılandırma anatomisinde.

> **Neden FPU seçilmiş** ○
> Hocanın gerekçesi pedagojik: C tarafında `float`/`double` diye bilinen
> şeyin donanımdaki karşılığının ayrı ve karmaşık bir aritmetik birim
> olduğunu göstermek, ve daha önemlisi **internetten hazır alınan açık
> kaynak bir IP'nin akışa nasıl sokulacağını** göstermek. Videonun
> açıklamasında kaynak olarak OpenCores FPU projesi veriliyor ◐.
> Gemini özeti ayrıca bir GitHub kopyası (Mustafa Doğru) olduğunu
> söylüyor; bunu doğrulayamadım, ○ olarak bırakıyorum.

## 100.1 Tasarım dizininin anatomisi ✔

Kanonik yapı:

```
OpenLane/designs/<klasör>/
├── config.tcl          ← akışın okuduğu yapılandırma
└── src/
    └── *.v             ← Verilog kaynakları
```

Videoda klasör `mba_fpu` adıyla açılıyor, `src/` içine indirilen tüm
`.v` dosyaları atılıyor.

## 100.2 Klasör adı ile `DESIGN_NAME` aynı şey değil ✔

Bu, videonun üstünden hızlı geçtiği ama en çok hataya yol açan nokta.
Videoda klasör `mba_fpu`, `DESIGN_NAME` ise `"fpu"`. İkisi farklı ve
farklı olmaları **normaldir**, çünkü ayrı şeyleri adlandırıyorlar:

| Ad | Neyi adlandırır | Nerede kullanılır |
|---|---|---|
| Klasör adı (`mba_fpu`) | Diskteki dizin | `./flow.tcl -design mba_fpu` |
| `DESIGN_NAME` (`fpu`) | Verilog'daki en üst modül | `config.tcl` içinde |

Hocanın "tasarım adı ile top modül adı uyuşmazsa akış çöker" uyarısı
**klasör adıyla ilgili değil** — `DESIGN_NAME` ile Verilog'daki
`module <ad>` satırının uyuşmasıyla ilgili. Klasör adı istediğiniz gibi
olabilir.

`-design` argümanının nasıl çözümlendiği (`scripts/tcl_commands/all.tcl`,
`prep` yordamı):

```tcl
set ::env(DESIGN_DIR) [file normalize $arg_values(-design)]
if { ![file exists $::env(DESIGN_DIR)] } {
    set ::env(DESIGN_DIR) [file normalize $::env(OPENLANE_ROOT)/designs/$arg_values(-design)]
}
```

İki aşamalı: önce **yol** olarak denenir, bulunamazsa `designs/<ad>`
altına bakılır. Yani yaygın kanının aksine tasarımın `designs/` altında
olması zorunlu değil — `./flow.tcl -design /home/kullanici/projelerim/fpu`
de çalışır. Bu, tasarımı kendi git deposunda tutup OpenLane'i
güncellerken kaybetmemek için faydalı.

## 100.3 Yapılandırma dosyası: hangi ad, hangi sıra ✔

`prep` şu sırayla bakar:

1. `-config_file` ile açıkça verilen dosya
2. `<tasarım dizini>/config.tcl`
3. `<tasarım dizini>/config.json`

`.tcl` ve `.json` biçimlerinin ikisi de destekleniyor; `.json`
`scripts/config/to_tcl.py` ile Tcl'e çevriliyor. OpenLane'in kendi `spm`
tasarımı ikisini birden barındırıyor (Bölüm 97.5).

Sıfırdan bir yapılandırma iskeleti üretmek için:

```bash
./flow.tcl -design <klasör> -init_design_config
```

Bu, varsayılan değerlerle bir `config.json` oluşturup çıkar.

Çalışma etiketi verilmezse `RUN_<yyyy.aa.gg_ss.dd.ss>` biçiminde
tarih-saat damgası kullanılır; `-last_run` ise en son çalışmayı yeniden
açar.

## 100.4 Zorunlu değişkenler ✔

`configuration/README.md` beş değişkeni zorunlu sayıyor:

| Değişken | Anlamı |
|---|---|
| `DESIGN_NAME` | En üst modülün adı |
| `VERILOG_FILES` | Verilog dosyalarının yolu, boşlukla ayrılmış |
| `CLOCK_PERIOD` | Saat periyodu, nanosaniye |
| `CLOCK_PORT` | STA'da kullanılacak saat portunun adı |
| `CLOCK_NET` | CTS'te kök saat tamponuna giren netin adı |

Videoda dördü ayarlanıyor; `CLOCK_NET` geçmiyor. Pratikte akış yine de
çalışır, çünkü `CLOCK_PERIOD` için `configuration/general.tcl`'de
varsayılan var (`10.0`) ve `CLOCK_NET` genellikle `CLOCK_PORT` ile aynı
verilir. "Zorunlu" burada dokümantasyon düzeyinde bir ifade, kod
düzeyinde katı bir kontrol değil.

Videodaki yazım:

```tcl
set ::env(DESIGN_NAME)   "fpu"
set ::env(VERILOG_FILES) "$::env(DESIGN_DIR)/src/*.v"
set ::env(CLOCK_PORT)    "<fpu'nun saat pini>"
set ::env(CLOCK_PERIOD)  50.0
```

`$::env(DESIGN_DIR)` kullanımı önemli: mutlak yol yazmak yerine bunu
kullanmak tasarımı taşınabilir kılıyor. Hocanın deposundaki `config.tcl`
de aynı deseni izliyor, ama `glob` ile sarmalayarak:

```tcl
set ::env(VERILOG_FILES) [glob $::env(DESIGN_DIR)/src/*.v]
```

## 100.5 Saat periyodu: ns ile MHz karışıklığı ✔

`CLOCK_PERIOD` **nanosaniye** cinsindendir, frekans değil. Videoda 50,0
ns veriliyor ve "20 MHz, 50 MHz gibi değiştirebilirsiniz" deniyor.
Karşılıkları:

| `CLOCK_PERIOD` | Frekans |
|---|---|
| 50,0 ns | 20 MHz |
| 20,0 ns | 50 MHz |
| 10,0 ns (OpenLane varsayılanı) | 100 MHz |
| 100,0 ns (hocanın picorv32 config'i) | 10 MHz |

50 ns, 130 nm için oldukça rahat bir hedef. Bunun bilinçli seçildiği
belli: ilk denemede zamanlama ihlali almamak, akışın sonuna kadar
gitmesini sağlamak için. Ders 7'de STA işlenirken bu değer sıkılaştığında
neler olduğu görülecek.

## 100.6 Bulunan hata: hocanın `config.tcl`'inde etkisiz iki satır — ama sadece bir dönem ✔

Depodaki `OPEN_SOURCE_ASIC_DESIGN/rtl/config.tcl` dosyasının 23–24.
satırları:

```tcl
set ::env(SYNTH_CLOCK_UNCERTAINTY) 0.25
set ::env(SYNTH_CLOCK_UNCERTAINTY) 0.15
```

Ders 4'ün çekildiği tarihte (20 Temmuz 2022) **bu iki satırın hiçbir
etkisi yoktu.** O sürümde OpenLane değişkeni **yazım hatasıyla**
tanımlıyordu — fazladan bir `I` ile:

```tcl
# configuration/synthesis.tcl, sürüm 2022.07.14, satır 19
set ::env(SYNTH_CLOCK_UNCERTAINITY) 0.25
```

```tcl
# scripts/base.sdc, sürüm 2022.07.14, satır 44-45
puts "\[INFO\]: Setting clock uncertainity to: $::env(SYNTH_CLOCK_UNCERTAINITY)"
set_clock_uncertainty $::env(SYNTH_CLOCK_UNCERTAINITY) [get_clocks $::env(CLOCK_PORT)]
```

O sürümde `UNCERTAINITY` yazımı dört dosyada geçiyor, doğru İngilizce
yazım olan `UNCERTAINTY` ise deponun hiçbir yerinde yok.

**Düzeltme — bu bulguyu sonradan daralttım** ◐

Ders 7 için OpenLane'in 2023 sürümüne baktığımda yazım hatasının
düzeltilmiş olduğunu gördüm. Düzeltme **7 Eylül 2022** tarihli `63b5966c`
commit'iyle (PR #1333) gelmiş ve geriye uyumluluk da eklenmiş:

```tcl
handle_deprecated_config SYNTH_CLOCK_UNCERTAINITY SYNTH_CLOCK_UNCERTAINTY
```

Dolayısıyla tam tablo şu:

| Dönem | Hocanın yazımı (`UNCERTAINTY`) | Sonuç |
|---|---|---|
| Ders 4 zamanı (Tem. 2022) | okunmuyor | Belirsizlik varsayılan 0,25 ns'de kalıyor |
| Eyl. 2022 sonrası | okunuyor | 0,15 ns uygulanıyor |

Aynı dosya bugün çalıştırılırsa doğru davranır. Ama yazıldığı dönemde
sessizce yok sayılıyordu — ve sessizce, çünkü `set ::env(...)` bilinmeyen
bir ad için hata vermez, yalnızca kimsenin okumadığı bir ortam değişkeni
oluşturur.

Bunun bir dersi var ve Ders 4'ün kendi tavsiyesini destekliyor: hoca
"parametreleri ezberlemeyin, daima OpenLane'in dokümanına bakın" diyor.
2022'de dokümana bakmak bu hatayı önlerdi —
`configuration/README.md` de aynı (yanlış ama tutarlı) yazımı
kullanıyordu.

> **Not** ◐
> Ayrıca aynı değişken üst üste iki kez atanmış (0.25 sonra 0.15);
> doğru yazımla bile ikinci satır birincisini geçersiz kılar. İlk
> satır muhtemelen unutulmuş bir deneme kalıntısı.

## 100.7 OpenROAD GUI çökmesi ○

Dersin sonunda hoca `openroad -gui` ile sonuçlara bakmak istiyor ama
Ubuntu üzerinde araç çöküyor. GitHub'da kendi açtığı hata bildirimini
göstererek "Ubuntu 112.04'te bu oluyor, henüz çözülmedi" diyor ve
KLayout/Magic'e geçiyor.

Bu kitap açısından pratik sonucu şu: **layout'a bakmak için OpenROAD
GUI'sine bağımlı değiliz.** Akışın ürettiği dosyalar zaten
`results/signoff/` altında duruyor (Bölüm 98.3) ve KLayout ile
açılabiliyor. Ders 13 tamamen bu yola ayrılmış.

Hocanın topluluk tavsiyesi ○: garip hatalar için OpenLane'in Slack
kanalı ve deponun açık `issue`'ları taranmalı. Bu kitapta izlenen yöntem
de bunun bir başka biçimi — Bölüm 98.4 ve 100.6'daki bulguların ikisi de
deponun kaynağını okumakla çıktı.

## 100.8 `config.tcl` gerçekten "akışın kalbi" mi? ✔

Hocanın nitelemesi doğru ve sayıyla desteklenebilir. Bölüm 97.2'de
saydığım gibi OpenLane'in 171 varsayılan değişkeni var; tasarımın
`config.tcl`'i bunların üzerine yazan tek yer. Hocanın kendi
`config.tcl`'i ~35 değişken tanımlıyor — yani akışın davranışının
yaklaşık beşte birini elle belirliyor, kalanını varsayılanlara bırakıyor.

Aşamalara göre dağılım (dosyadaki kendi başlıklarından):

| Bölüm | Ayarlanan | O aşamanın toplam değişkeni |
|---|---|---|
| Genel | 7 | 46 |
| Linting | 3 | Ders 5'te |
| Synthesis | 10 | 19 |
| Floorplan | 12 | 33 |
| Placement | 8 | 26 |
| Routing | 3 | 22 |
| Signoff | 2 | 12 |

En yoğun müdahale floorplan ve sentezde. Ders 6 ve Ders 8 geldiğinde bu
tablonun her satırı tek tek açılacak.
