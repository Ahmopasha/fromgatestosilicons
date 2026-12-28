# Bölüm 98 — Çalışma dizini anatomisi

Ders 1'in sonunda hoca `runs/` klasörünü gezip `logs`, `reports` ve
`results` dizinlerini açar. Bu dizin yapısı sonraki bölümlerde, özellikle
Bölüm 102–109'da (Ders 6–13) sürekli kullanılır; bu derslerde anlatım "şu
aşamayı çalıştır, sonra şu rapor dosyasını aç" biçiminde ilerler.

## 98.1 Ağaç yapısı ✔

`scripts/tcl_commands/all.tcl`, etiket `2022.06.11_01.51.35`, satır
470–530'daki dizin kurma kodundan birebir çıkarıldı:

```
designs/<tasarım>/runs/<tag>/
├── config.tcl          ← çalışmanın çözümlenmiş yapılandırması
├── logs/
│   ├── synthesis/  floorplan/  placement/  cts/  routing/  eco/  signoff/
├── reports/
│   └── (aynı yedi alt klasör)
├── results/
│   └── (aynı yedi alt klasör)
└── tmp/
    └── (aynı yedi alt klasör)
```

Bu yapı çalışmanın başında kurulur; akış tamamlandığında `results/`
altında ayrıca `final/` klasörü oluşturulur (`save_final_views`). Ağaç
yalnızca bu kodun kurduğu klasörleri ve `config.tcl`'i gösterir; çalışma
dizininin kökünde akışın yazdığı başka dosyalar da bulunabilir. Ders 1'de
kurulan daha eski sürümde (`2022.02.23_02.50.41`, Bölüm 94.3) son klasörün
adı `signoff` değil `finishing`'dir.

İlgili kodun bir bölümü:

```tcl
set ::env(RESULTS_DIR)  "$::env(RUN_DIR)/results"
set ::env(TMP_DIR)      "$::env(RUN_DIR)/tmp"
set ::env(LOGS_DIR)     "$::env(RUN_DIR)/logs"
set ::env(REPORTS_DIR)  "$::env(RUN_DIR)/reports"
set ::env(GLB_CFG_FILE) "$::env(RUN_DIR)/config.tcl"

set run_subfolder_structure [list \
    synthesis\
    floorplan\
    placement\
    cts\
    routing\
    eco\
    signoff
]
```

Kodun alıntıya alınmayan kısmında her alt klasör için dört ayrı ortam
değişkeni tanımlanıyor — `synthesis_logs`, `synthesis_reports`, `synthesis_results`,
`synthesis_tmpfiles` gibi. İlerideki bölümlerde OpenLane script'lerinden
yapılan alıntılarda bu adlar sık geçer; `$::env(routing_reports)` ifadesinin
karşılığı `runs/<tag>/reports/routing/` dizinidir.

## 98.2 Dört dizinin işbölümü ◐

| Dizin | İçeriği | Ne zaman bakılır |
|---|---|---|
| `logs/` | Altta çalışan aracın ham çıktısı | Aşamanın sorunsuz bittiğini teyit ederken ve akış çöktüğünde. Aracın hata metni çoğunlukla buradadır. |
| `reports/` | Çoğunlukla insan okuması için üretilmiş özetler (`.rpt`); XOR sonucu gibi başka denetim çıktıları da burada durur | Sonuç değerlendirirken. Alan, timing, hücre sayıları. |
| `results/` | Aşamanın ürettiği tasarım dosyaları (`.v`, `.def`, `.gds`, `.spef`, `.sdf`); çoğu bir sonraki aşamanın girdisidir, akışın nihai çıktısı da `signoff` altındadır (hangi dosya olduğu 98.3'te) | Aşama zincirini takip ederken. |
| `tmp/` | Ara dosyalar | Normalde bakılmaz; derin hata ayıklamada işe yarar. |

Bu ayrım Bölüm 102'den (Ders 6) itibaren anlatımın omurgasıdır. Hoca genellikle önce
`logs/` altından aşamanın sorunsuz bittiğini teyit ediyor, sonra
`reports/` altından sayıları okuyor.

## 98.3 Nihai GDS nerede ✔

```tcl
# scripts/tcl_commands/magic.tcl
set ::env(CURRENT_GDS) $::env(signoff_results)/$::env(DESIGN_NAME).gds
```

Bu atama, `2022.06.11_01.51.35` etiketinde, birincil signoff aracı Magic
olduğunda (`PRIMARY_SIGNOFF_TOOL` değeri `magic`) `magic.tcl` içinde
(satır 40) yapılır; birincil araç `klayout` ise aynı atama `klayout.tcl`
içindedir (satır 53). Dosya yolu iki durumda da aynıdır.

Yani: `runs/<tag>/results/signoff/<tasarım>.gds`. Nihai çıktı dosyaları akış
sonunda `results/final/` altına da kaydedilir (`save_final_views`).

`results/signoff/` altında Magic'in ve KLayout'un ayrı ayrı ürettiği
sürümler de duruyor — `<tasarım>.magic.gds` ve `<tasarım>.klayout.gds`;
`CURRENT_GDS` ile gösterilen nihai dosya, araç adı taşımayan
`<tasarım>.gds` dosyasıdır. `<tasarım>.gds`, birincil signoff aracının
ürettiği sürümün kopyasıdır. Magic ve KLayout sürümlerinin geometrik
farkını çıkaran XOR karşılaştırması Bölüm 109'da (Ders 13) ele alınır; çıktısı `reports/signoff/<tasarım>.xor.gds` olarak
yazılır (`scripts/tcl_commands/klayout.tcl`).

## 98.4 Tuzak: OpenLane'in kendi README'si Haziran 2022'de yanlış yol gösteriyordu ✔

`2022.06.11_01.51.35` etiketindeki README, kurulum doğrulaması için şunu
söylüyor: nihai layout `./designs/spm/runs/openlane_test/results/magic/spm.gds`
yolunda oluşacak.

**Ama bu etikette böyle bir dizin oluşturulmuyordu.** `results/magic/` alt klasörü
23 Kasım 2021 tarihli `3bc6fcd` numaralı "Artifact Reorganization"
commit'iyle (PR #723) kaldırılmış, yerine önce `finishing`, Nisan 2022'de de
`signoff` gelmişti. README'deki
satır ise 12 Eylül 2022'deki "Documentation Restructure" commit'ine
(`cbb9e6b`, PR #1337) kadar düzeltilmedi.

Yani Ders 1'in yayımlandığı 14 Haziran 2022'de README'yi izleyen biri
çıktıyı var olmayan bir klasörde arayacaktı. Aynı depodaki
`Makefile` ise doğru yolu kullanıyordu (`results/signoff/`) — depo kendi
içinde tutarsızdı.

Bu nedenle bu kısımdaki dosya yollarında OpenLane'in belgeleri değil,
`Makefile` ve `scripts/tcl_commands/*.tcl` esas alınmıştır.

## 98.5 Çalışma dizinine çözümlenmiş bir `config.tcl` yazılır ✔

Akışın başındaki hazırlık adımı (`scripts/tcl_commands/all.tcl` içindeki
`prep` yordamı), çözümlenmiş yapılandırma değişkenlerini
`runs/<tag>/config.tcl` dosyasına yazar. Bu dosya tasarımın kendi
`config.tcl`'inden farklıdır: içinde yalnızca tasarım config'inde
yazılanlar değil, PDK'den ve varsayılanlardan gelen değerler de vardır.

Pratik değeri büyük: bir parametrenin gerçekte hangi değerle çalıştığını
öğrenmek için tasarımın config'ine değil, çalışmanın config'ine bakılır.
Ayrıca aynı çalışma etiketiyle (`flow.tcl`'e `-tag` ile verilen ad),
`-overwrite` verilmeden ikinci kez çalıştırıldığında OpenLane bu dosyayı
kaynak alır; tasarım config'inde yapılan değişiklikler **uygulanmaz**. OpenLane bunu iki satırla bildirir;
ilki uyarı, ikincisi bilgi satırıdır:

```text
A run for <tasarım> with tag '<tag>' already exists. Pass the -overwrite option to overwrite it.
Sourcing .../runs/<tag>/config.tcl. Any changes to the DESIGN config file will NOT be applied.
```

Değişikliklerin uygulanmayacağını söyleyen satır bilgi düzeyindedir;
yalnızca uyarılara bakıldığında gözden kaçabilir.

Bu, kolayca düşülebilecek bir tuzaktır: tasarımın `config.tcl`'inde bir
değeri değiştirip akışı aynı çalışma etiketiyle, `-overwrite` vermeden
tekrar çalıştırınca yeni değer kullanılmaz; akış `runs/<tag>/config.tcl`
içindeki önceki değerle çalışır. Çözüm, yeni bir `-tag` vermek ya da önceki çalışmanın
çıktıları gerekmiyorsa `-overwrite` kullanmaktır. `-overwrite` aynı
etiketli önceki çalışmanın üzerine yazar, ama çalışma dizinini temizlemez:
`2022.06.11_01.51.35` etiketinde yalnızca `runs/<tag>/config.tcl` dosyasını
siler. Önceki çalışmadan kalan günlük, rapor ve sonuç dosyaları dizinde
kalabilir; yeni çalışma signoff aşamasına ulaşmadan kesilirse
`results/signoff/<tasarım>.gds` önceki çalışmadan kalmış olabilir. Temiz bir
dizin için yeni bir `-tag` daha güvenlidir.

## 98.6 Dosya adlarının çoğu neden sayıyla başlıyor ✔

`logs/` ve `reports/` altındaki dosyaların çoğunun adı `1-`, `2-`, `12-`
gibi bir önekle başlar. Bu, `2022.06.11_01.51.35` etiketinde
`scripts/utils/utils.tcl` içindeki `index_file` yordamından geliyor:

```tcl
proc index_file {args} {
    set file_full_name [lindex $args 0]
    ...
    set fbasename "$::env(CURRENT_INDEX)-$fbasename"
    ...
}
```

Her dosya bu yordamdan geçmez; örneğin `results/signoff/<tasarım>.gds` önek taşımaz.

Önek, akış boyunca artan **tek bir küresel sayaçtır** (`CURRENT_INDEX`),
aşama başına değil. Yani `reports/routing/` içindeki `18-...` ile
`reports/synthesis/` içindeki `1-...` aynı sayacın farklı anlarıdır.

Dosya adlarındaki sayılar adımların **çalışma sırasını** verir; aynı adımın
birden çok dosyası aynı öneki taşır. Akış ortada çöktüğünde `logs/`
altındaki en büyük önekli dosyalar en son başlatılan adıma, yani genellikle
hatanın oluştuğu adıma aittir; incelemeye bunlardan başlanır. Sayaç
`runs/<tag>/config.tcl` içine de yazılır; aynı çalışma etiketiyle,
`-overwrite` verilmeden sürdürülen bir çalışmada numaralandırma böylece
kaldığı yerden devam eder. `-overwrite` ile yeniden başlatılan bir çalışmada
ise bu dosya silindiği için sayaç baştan başlar; önceki çalışmadan kalan
dosyalar yenilerinden büyük önek taşıyabilir. Bu durumda en büyük önekli
dosya kuralı yanıltabilir; dosyaların değiştirilme zamanına da bakılır.
