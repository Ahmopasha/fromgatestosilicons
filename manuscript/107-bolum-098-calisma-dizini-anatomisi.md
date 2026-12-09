# Bölüm 98 — Çalışma dizini anatomisi

Bu, Ders 1'in kitapta en kalıcı iz bırakan kısmı. Hocanın videoda yaptığı
şey `runs/` klasörünü gezip `logs`, `reports` ve `results` dizinlerini
açmak. Bu dizin yapısı serinin geri kalanının tamamında kullanılacak;
Ders 6'dan Ders 13'e kadar her ders "şu aşamayı çalıştır, sonra şu rapor
dosyasını aç" biçiminde ilerliyor.

## 98.1 Ağaç yapısı ✔

`scripts/tcl_commands/all.tcl`, etiket `2022.06.11_01.51.35`, satır
470–530'daki dizin kurma kodundan birebir çıkarıldı:

```
designs/<tasarım>/runs/<tag>/
├── config.tcl          ← çalışmanın çözümlenmiş tam yapılandırması
├── logs/
│   ├── synthesis/  floorplan/  placement/  cts/  routing/  eco/  signoff/
├── reports/
│   └── (aynı yedi alt klasör)
├── results/
│   └── (aynı yedi alt klasör)
└── tmp/
    └── (aynı yedi alt klasör)
```

İlgili kod:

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

Her alt klasör için dört ayrı ortam değişkeni tanımlanıyor —
`synthesis_logs`, `synthesis_reports`, `synthesis_results`,
`synthesis_tmpfiles` gibi. İlerideki bölümlerde OpenLane script'lerinden
alıntı yaparken bu adlar sık geçecek; `$::env(routing_reports)` gördüğünde
karşılığı `runs/<tag>/reports/routing/` demek.

## 98.2 Dört dizinin işbölümü ✔

| Dizin | İçeriği | Ne zaman bakılır |
|---|---|---|
| `logs/` | Altta çalışan aracın ham çıktısı | Akış çöktüğünde. Hatanın gerçek metni burada. |
| `reports/` | İnsan okuması için üretilmiş özetler (`.rpt`) | Sonuç değerlendirirken. Alan, timing, hücre sayıları. |
| `results/` | Bir sonraki aşamaya girdi olan tasarım dosyaları (`.v`, `.def`, `.gds`, `.spef`, `.sdf`) | Aşama zincirini takip ederken. |
| `tmp/` | Ara dosyalar | Normalde bakılmaz; derin hata ayıklamada işe yarar. |

Bu ayrım Ders 6'dan itibaren derslerin omurgası. Hoca genellikle önce
`logs/` altından aşamanın sorunsuz bittiğini teyit ediyor, sonra
`reports/` altından sayıları okuyor.

## 98.3 Nihai GDS nerede ✔

```tcl
# scripts/tcl_commands/magic.tcl
set ::env(CURRENT_GDS) $::env(signoff_results)/$::env(DESIGN_NAME).gds
```

Yani: `runs/<tag>/results/signoff/<tasarım>.gds`.

Aynı dizinde Magic'in ve KLayout'un ayrı ayrı ürettiği sürümler de
duruyor — `<tasarım>.magic.gds` ve `<tasarım>.klayout.gds`. İkisinin
karşılaştırılması (XOR) Ders 13'ün konusu; çıktısı
`reports/signoff/<tasarım>.xor.gds` olarak yazılıyor
(`scripts/tcl_commands/klayout.tcl`).

## 98.4 Tuzak: OpenLane'in kendi README'si o tarihte yanlış yol gösteriyordu ✔

Bu, bu bölümü yazarken çıkan ve kitapta belgelenmesi gereken bir bulgu.

`2022.06.11_01.51.35` etiketindeki README, kurulum doğrulaması için şunu
söylüyor: nihai layout `./designs/spm/runs/openlane_test/results/magic/spm.gds`
yolunda oluşacak.

**Ama o tarihte böyle bir dizin yoktu.** `results/magic/` alt klasörü
23 Kasım 2021 tarihli `3bc6fcd` numaralı "Artifact Reorganization"
commit'iyle (PR #723) kaldırılmış, yerine `signoff` gelmişti. README'deki
satır ise 12 Eylül 2022'deki "Documentation Restructure" commit'ine
(`cbb9e6b`, PR #1337) kadar düzeltilmedi.

Yani Ders 1'in çekildiği 14 Haziran 2022'de README'yi takip eden bir
kullanıcı, var olmayan bir klasörde çıktı arıyordu. Aynı depodaki
`Makefile` ise doğru yolu kullanıyordu (`results/signoff/`) — depo kendi
içinde tutarsızdı.

**Kitap açısından sonucu:** bu serideki dosya yollarında OpenLane'in
belgeleri değil, `Makefile` ve `scripts/tcl_commands/*.tcl` esas alınacak.

## 98.5 `config.tcl` çalışma dizinine kopyalanır ✔

`prep` aşaması, çözümlenmiş tüm ortam değişkenlerini
`runs/<tag>/config.tcl` dosyasına yazar. Bu dosya tasarımın kendi
`config.tcl`'inden farklıdır: içinde yalnızca sizin yazdıklarınız değil,
PDK'dan ve varsayılanlardan gelen **her şey** vardır.

Pratik değeri büyük: bir parametrenin gerçekte hangi değerle çalıştığını
öğrenmek için tasarımın config'ine değil, çalışmanın config'ine bakılır.
Ayrıca aynı etiketle ikinci kez çalıştırırsanız OpenLane bu dosyayı
kaynak alır ve tasarım config'indeki değişikliklerinizi **görmez** —
uyarıyı da verir:

> `A run for <tasarım> with tag '<tag>' already exists. Pass the -overwrite option to overwrite it.`
> `Sourcing <run>/config.tcl. Any changes to the DESIGN config file will NOT be applied.`

Bu, yeni başlayanların en sık düştüğü tuzaklardan biri: `config.tcl`'de
bir değeri değiştirip akışı aynı etiketle tekrar çalıştırınca hiçbir şeyin
değişmemesi. Çözüm `-overwrite` veya yeni bir `-tag`.

## 98.6 Neden bütün dosya adları sayıyla başlıyor ✔

`logs/` ve `reports/` altına bakınca dosya adlarının `1-`, `2-`, `12-`
gibi öneklerle başladığı görülür. Bu, `scripts/utils/utils.tcl` içindeki
`index_file` yordamından geliyor:

```tcl
proc index_file {args} {
    set file_full_name [lindex $args 0]
    ...
    set fbasename "$::env(CURRENT_INDEX)-$fbasename"
    ...
}
```

Önek, akış boyunca artan **tek bir küresel sayaçtır** (`CURRENT_INDEX`),
aşama başına değil. Yani `reports/routing/` içindeki `18-...` ile
`reports/synthesis/` içindeki `1-...` aynı sayacın farklı anlarıdır.

Pratik değeri şu: dosya adlarındaki sayılar **çalışma sırasını** verir.
Bir akış ortada çöktüğünde en büyük indeksli dosya, çökmeden hemen önce
çalışan adımdır. Sayaç ayrıca `runs/<tag>/config.tcl` içine de yazılır,
böylece `-interactive` kipinde akışa kaldığı yerden devam edilebilir.

---
