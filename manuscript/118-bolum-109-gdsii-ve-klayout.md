# Bölüm 109 — GDSII ve KLayout

Serinin RTL2GDS kısmını kapatan ders. Akış bu sefer adım adım değil,
tek komutla baştan sona çalıştırılıyor ve çıktısı bağımsız bir araçla
inceleniyor.

## 109.1 Tek komutla tam akış ✔

```bash
./flow.tcl -design master_top
```

`-interactive` olmadan çalıştırıldığında `run_non_interactive_mode`
devreye giriyor ve `flow.tcl` içinde tanımlı adım listesini baştan sona
işletiyor (`flow.tcl`, satır 183–195):

```
verilator_lint_check → synthesis → floorplan → placement → cts →
routing → parasitics_sta → irdrop → gds_magic → gds_klayout →
lvs → drc → antenna_check
```

**On üç üst düzey adım.** Videoda "40'a yakın adım" deniyor ○; bu
büyük olasılıkla alt yordamları da sayan bir ifade. Nitekim Bölüm 104.1'de `run_floorplan`'ın yedi, Bölüm 107.1'de `run_routing`'in sekiz
alt adımı olduğunu görmüştük — hepsi toplanınca kırk civarına
çıkıyor.

Akışın sonunda `run_timing_check_step` çalışıyor ve Bölüm 108.2'deki
`QUIT_ON_*` bayrakları burada hüküm veriyor. Ekrandaki yeşil
`Flow Complete SUCCESS` yazısı, o on bayrağın hepsinin geçilmiş
olması demek.

## 109.2 `DESIGN_IS_CORE` → `FP_PDN_MULTILAYER` yeniden adlandırması ✔

Videoda `DESIGN_IS_CORE` değişkeninin artık kullanılmadığı fark ediliyor
ve yerine `FP_PDN_MULTILAYER` yazılıyor.

**Hoca haklı ve zamanlama tam oturuyor.** Yeniden adlandırma OpenLane 1'e
**25 Aralık 2023** tarihli `dbcc8252` commit'iyle (PR #2066,
"Ameliorate Warnings, PDN Generation, and the default design") geldi —
videonun çekilmesinden yaklaşık iki ay önce.

Videonun tarihine en yakın sürüm `2024.01.12`. O sürümde:

```tcl
# scripts/tcl_commands/all.tcl, satır 436
handle_deprecated_config DESIGN_IS_CORE FP_PDN_MULTILAYER 1
```

```tcl
# scripts/openroad/pdn.tcl, satır 21
set ::env(DESIGN_IS_CORE) $::env(FP_PDN_MULTILAYER)
```

Yani `DESIGN_IS_CORE` artık **eski ad**, `FP_PDN_MULTILAYER` yeni ad,
varsayılan değer 1. Eskisi hâlâ kabul ediliyor ama uyarı veriyor.

Aynı yeniden adlandırma OpenLane 2'de de var
(`openlane/steps/common_variables.py`, `deprecated_names=["DESIGN_IS_CORE"]`) —
iki kolda paralel yapılmış.

> **Düzeltme — bu kitabın kendi hatası** ✔
> Bu bölümü ilk yazdığımda "FP_PDN_MULTILAYER OpenLane 1'de yok, sadece
> OpenLane 2'de var" demiştim. **Yanlıştı.** Kontrol için seçtiğim
> sürüm etiketi `2023.12.22`, yeniden adlandırma commit'inden üç gün
> öncesine denk geliyordu; aradaki `2024.01.09` ve `2024.01.12`
> etiketlerini gözden kaçırmıştım. Sonuç: doğru olan bir kullanımı
> hatalı olarak işaretlemişim. Ek C'deki A.31 ve A.32 maddeleri
> kaldırıldı.

## 109.3 `FP_PDN_MULTILAYER` ne yapıyor ✔

Ad "çok katmanlı" anlamına geliyor ve gerçekten de **PDN'nin üst metal
katmanları kullanıp kullanmayacağını** belirliyor.

`scripts/openroad/common/pdn_cfg.tcl`, sürüm `2024.01.12`:

```tcl
if { $::env(FP_PDN_MULTILAYER) == 1 } {
    define_pdn_grid -name stdcell_grid ... \
        -pins "$::env(FP_PDN_VERTICAL_LAYER) $::env(FP_PDN_HORIZONTAL_LAYER)"
    add_pdn_stripe -grid stdcell_grid \
        -layer $::env(FP_PDN_VERTICAL_LAYER) \
        -width $::env(FP_PDN_VWIDTH) -pitch $::env(FP_PDN_VPITCH) \
        ... -extend_to_core_ring
    ...
}
```

`1` iken üst katmanlarda (sky130'da met4/met5) strap ızgarası kuruluyor;
`0` iken kurulmuyor ve güç dağıtımı yalnızca met1 raylarıyla kalıyor.

Core ring ile ilişkisi de aynı dosyada, satır 106:

```tcl
if { $::env(FP_PDN_CORE_RING) == 1 } {
    if { $::env(FP_PDN_MULTILAYER) == 1 } {
        add_pdn_ring -grid stdcell_grid \
            -layers "..." -widths "..." -spacings "..." -core_offset "..."
    } else {
        throw APPLICATION "FP_PDN_CORE_RING cannot be used when \
                           FP_PDN_MULTILAYER is set to false."
    }
}
```

Yani **iki değişken zincirli**:

| `FP_PDN_MULTILAYER` | `FP_PDN_CORE_RING` | Sonuç |
|---|---|---|
| 1 (varsayılan) | 0 (varsayılan) | Üst katman strap'leri var, halka yok |
| 1 | 1 | Strap'ler + core ring |
| 0 | 0 | Yalnızca met1 rayları |
| 0 | 1 | **Hata** — akış durur |

Videodaki denemenin anlamı buradan çıkıyor: `FP_PDN_MULTILAYER 0`
yapmak yalnızca halkayı değil, **üst katman güç ızgarasının tamamını**
kapatıyor. `1`'e döndürüldüğünde strap'ler geri geliyor. Ekranda
KLayout'ta met4/met5 üzerinde görülen altın renkli yapılar da bunlar.

Adlandırmanın mantığı: bir tasarım çipin çekirdeği değil de içine
gömülecek bir makro ise, üst katmanları kendi güç ağına ayıramaz — o
katmanlar üst seviyedeki çipin güç dağıtımına aittir. Eski ad
(`DESIGN_IS_CORE`) bu niyeti anlatıyordu, yeni ad ise doğrudan yaptığı
işi. Ders 16'daki Caravel entegrasyonunda bu ayrım kritik olacak.

## 109.4 GDSII nerede, KLayout onu nasıl açıyor ✔

Nihai dosya Bölüm 98.3'te belirlediğim yerde:

```
runs/<tag>/results/signoff/<tasarım>.gds
```

Aynı dizinde Magic'in ve KLayout'un ayrı ürettiği sürümler de duruyor
(`.magic.gds`, `.klayout.gds`) ve XOR karşılaştırmasının sonucu
`reports/signoff/<tasarım>.xor.gds` olarak yazılıyor (Bölüm 108.1'deki
`gds_klayout` adımı).

Videoda katman renklerini düzeltmek için yüklenen `.lyp` dosyası PDK ile
geliyor:

```
open_pdks/sky130/klayout/sky130.lyp
```

Aynı dizinde `sky130.lyt` (teknoloji tanımı) ve `sky130.lydrc` (KLayout
DRC kural dosyası) da var. Sonuncusu, Bölüm 108.1'de varsayılan olarak
kapalı olduğunu belirttiğim `RUN_KLAYOUT_DRC` ayarının kullandığı
dosya.

KLayout'un bu akışta iki ayrı rolü olduğunu ayırmak gerekiyor:

| Rol | Ne zaman | Ayar |
|---|---|---|
| Akış içinde GDS üretimi + XOR | Sign-off adımında otomatik | `RUN_KLAYOUT`, `RUN_KLAYOUT_XOR` |
| Bağımsız görüntüleyici | Akıştan sonra, elle | — |

Ders 13'te yapılan ikincisi. Bu ayrım önemli çünkü OpenROAD GUI'nin
çalışmadığı durumlarda (Bölüm 100.7) layout'a bakmanın yolu budur ve
konteyner dışından da yapılabilir.

## 109.5 Sayılar ve önceki derslerle tutarlılık ○ ◐

Videoda geçen rakamlar:

| Değer | Video | Kitaptaki karşılığı |
|---|---|---|
| Hücre sayısı | 600–700 ○ | Ders 6'da 691 ○; benim ölçtüğüm 769 ✔ (Bölüm 102.5) |
| Die alanı | 300 × 300 µm ○ | Bkz. aşağıdaki not |
| Setup/hold ihlali | 0 ○ | Doğrulanamaz |
| `CLOCK_PERIOD` | 100 ns ○ | Hocanın picorv32 config'iyle aynı değer ✔ (Bölüm 100.5) |
| Max fanout | "8 veya 16" ○ | `CLOCK_BUFFER_FANOUT` = 16 ✔ |

Hücre sayısı tarafı tutarlı: 600–700 aralığı Ders 6'daki 691 ile
örtüşüyor, benim bağımsız ölçümüm olan 769 da aynı mertebede (fark
Yosys sürümünden, Bölüm 102.6).

"8 veya 16" ifadesindeki 16'nın kaynağı belli: `CLOCK_BUFFER_FANOUT`
OpenLane'de tam olarak 16 ✔.

**Die alanı meselesi çözüldü sayılır.** Ek C'deki A.28 maddesinde,
Ders 8'de ölçülen 35,07 µm strap aralığından çıkardığım ~140 µm'lik
çekirdek ile Ders 11'de söylenen 250 × 250 µm arasındaki çelişkiyi
çözememiştim. Ders 13'te üçüncü bir rakam geliyor: 300 × 300 µm.

Üç ders, üç farklı boyut. Açıklaması muhtemelen basit: **hoca akışı
dersler arasında farklı ayarlarla defalarca çalıştırmış.** Ders 10'da
akışı baştan derlediğini, Ders 13'te de `config.tcl`'i değiştirip iki
kez çalıştırdığını biliyoruz. Yani bunlar çelişki değil, farklı
çalışmaların sonuçları.

Kitap açısından sonucu: **bu serideki alan rakamları tek bir tasarıma
ait değil, birbirinden bağımsız çalışmalara aittir** ve birbirleriyle
karşılaştırılmamalıdır. A.28'i buna göre güncelliyorum.

## 109.6 Donanım gereksinimi ○

Hocanın tecrübesi: 1000 hücrenin altındaki tasarımlar için 16 GB RAM'lı
bir dizüstü yeterli; 50.000–100.000 hücrelik tasarımlarda akış 6–7 saat
veya daha uzun sürüyor ve iş istasyonu sınıfı donanım gerekiyor.

Doğrulayamıyorum, ama Bölüm 107.7'deki iterasyon sayıları bu ölçeğin
neden böyle olduğunu açıklıyor: `GRT_OVERFLOW_ITERS` 50,
`DRT_OPT_ITERS` 64, `GRT_ANT_ITERS` 15 — her tur tüm tasarımı yeniden
ele alıyor ve maliyet hücre sayısıyla doğrusaldan hızlı büyüyor.

## 109.7 Slack ve topluluk ○

Videonun sonunda Open Source Silicon Slack'inin `#openlane` kanalı
gösteriliyor; hoca kendi adını aratıp 441 mesaj attığını gösteriyor.

Kitap açısından anlamı, Bölüm 100.7'de not ettiğim şeyin
tekrarı: bu akışta karşılaşılan hataların çoğu belgelerde yazmıyor. Bu
kitabın yöntemi de aynı ihtiyacın başka bir cevabı — Slack'te aramak
yerine kaynağı okumak. Nitekim Bölüm 98.4, 100.6, 106.5 ve 109.2'deki
bulguların dördü de yalnızca depoyu okuyarak çıktı.

## 109.8 Bu bölümde neyi üretemedim ◐

Tam akış Docker, OpenROAD, Magic, Netgen ve KLayout gerektiriyor;
hiçbiri bu ortamda yok. `Flow Complete SUCCESS` çıktısını, terminal
özet tablosunu ve GDS görüntüsünü üretemedim.

Serinin RTL2GDS kısmı burada bitiyor. Kitabın Bölüm 101–109 arası bu dokuz
aşamayı kapsıyor; her birinde doğrulanabilen kaynak koddan, PDK'den ve
kendi ürettiğim sentez çıktılarından yararlandım, üretilemeyenleri de
tek tek işaretledim.
