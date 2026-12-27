# Bölüm 109 — GDSII ve KLayout

Serinin RTL2GDS kısmını kapatan Ders 13'te akış bu sefer adım adım değil, tek komutla baştan sona çalıştırılıyor ve çıktısı bağımsız bir araçla inceleniyor.

## 109.1 Tek komutla tam akış ✔

```bash
./flow.tcl -design master_top
```

`-interactive` olmadan çalıştırıldığında `run_non_interactive_mode` devreye giriyor ve `flow.tcl` içinde tanımlı adım listesini baştan sona işletiyor (`flow.tcl`, sürüm `2024.01.12`, satır 183–195):

```
verilator_lint_check → synthesis → floorplan → placement → cts →
routing → parasitics_sta → irdrop → gds_magic → gds_klayout →
lvs → drc → antenna_check
```

**On üç üst düzey adım.** Videoda "40'a yakın adım" deniyor ○; bu da doğru.
OpenLane ekrana üst düzey adımları değil, alt adımları numaralar: hocanın I2C tasarımı kitap için çalıştırıldığında son satırlar `[STEP 39]` (`2023.09.21`) ve `[STEP 40]` (`2024.01.12`) oldu ✔ (Bölüm 97.6).

Akışın sonunda `run_timing_check_step` çalışır ve yalnızca zamanlama bayraklarına (`QUIT_ON_TIMING_VIOLATIONS`, `QUIT_ON_SETUP_VIOLATIONS`, `QUIT_ON_HOLD_VIOLATIONS`) bakar; Bölüm 108.2'deki öteki `QUIT_ON_*` denetimleri kendi adımlarında akışı durdurur.
Sonda görülen `Flow complete.` iletisi, o çalıştırmada etkin olan denetimlerde durdurucu bir ihlal çıkmadığını gösterir; kapatılmış denetimler hakkında bilgi vermez.

## 109.2 `DESIGN_IS_CORE` → `FP_PDN_MULTILAYER` yeniden adlandırması ✔

Videoda `DESIGN_IS_CORE` değişkeninin artık kullanılmadığı fark ediliyor
ve yerine `FP_PDN_MULTILAYER` yazılıyor.

**Tespit özünde doğru:** ad değişmiştir, eski ad ise bir uyarıyla hâlâ kabul edilir. Yeniden adlandırma OpenLane 1'e
**25 Aralık 2023** tarihli `dbcc8252` commit'iyle (PR #2066,
"Ameliorate Warnings, PDN Generation, and the default design") geldi.
Değişiklik `2023.12.22` etiketinde yoktur, `2024.01.09` ve sonrasında vardır.

Değişikliği içeren `2024.01.12` sürümünde:

```tcl
# scripts/tcl_commands/all.tcl, satır 436
handle_deprecated_config DESIGN_IS_CORE FP_PDN_MULTILAYER 1
```

```tcl
# scripts/openroad/pdn.tcl, satır 21
set ::env(DESIGN_IS_CORE) $::env(FP_PDN_MULTILAYER)
```

Bu satır yeni değişkenin değerini eski ada da kopyalar.

Yani `DESIGN_IS_CORE` artık **eski ad**, `FP_PDN_MULTILAYER` yeni ad,
varsayılan değer 1.

Eski ad OpenLane 2'de de kullanımdan kaldırılmış ad olarak tanımlıdır (`openlane/steps/common_variables.py`, `deprecated_names=["DESIGN_IS_CORE"]`).

## 109.3 `FP_PDN_MULTILAYER` ne yapıyor ✔

Ad "çok katmanlı" anlamına geliyor ve gerçekten de **PDN ızgarasının
yalnızca dikey katmanla (sky130'da met4) mı, yoksa dikey ve yatay iki
üst katmanla (met4 + met5) mı kurulacağını** belirliyor.

`scripts/openroad/common/pdn_cfg.tcl`, sürüm `2024.01.12`:

```tcl
if { $::env(FP_PDN_MULTILAYER) == 1 } {
    define_pdn_grid -name stdcell_grid ... \
        -pins "$::env(FP_PDN_VERTICAL_LAYER) $::env(FP_PDN_HORIZONTAL_LAYER)"
    add_pdn_stripe -grid stdcell_grid \
        -layer $::env(FP_PDN_VERTICAL_LAYER) \
        -width $::env(FP_PDN_VWIDTH) -pitch $::env(FP_PDN_VPITCH) \
        ... -extend_to_core_ring
    add_pdn_stripe ... -layer $::env(FP_PDN_HORIZONTAL_LAYER) ...
} else {
    define_pdn_grid -name stdcell_grid ... \
        -pins "$::env(FP_PDN_VERTICAL_LAYER)"
    add_pdn_stripe -grid stdcell_grid \
        -layer $::env(FP_PDN_VERTICAL_LAYER) \
        ... -extend_to_core_ring
}
```

`1` iken met4 dikey ve met5 yatay strap'lerden oluşan ızgara kuruluyor; `0` iken met5 çizilmiyor, met4 dikey strap'ler aynı dosyanın `else` dalında yine çiziliyor ve met1 raylarına bağlanıyor.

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
| 1 (varsayılan) | 0 (varsayılan) | met4 + met5 ızgara, halka yok |
| 1 | 1 | Izgara + core ring |
| 0 | 0 | met4 dikey strap'ler + met1 rayları (met5 yok) |
| 0 | 1 | **Hata**, akış durur |

Tablonun dört satırı da sınandı ✔ (hocanın I2C dosyası, 300 × 300 µm, `2024.01.12`). İlk satırda (1, 0) DEF'te 12 met4 ve 4 met5 strap parçası, üçüncü satırda (0, 0) yalnızca 4 met4 strap'i çıktı. İkinci satırda (1, 1) ızgaraya çekirdeği çevreleyen halka eklendi; akış DRC ve LVS hatası olmadan tamamlandı.
Son satırda (0, 1) akış güç ağı adımında durdu; ama ekranda yukarıdaki açıklayıcı ileti değil, `invalid command name "throw"` göründü, çünkü OpenROAD'un içindeki Tcl sürümü `throw` komutunu tanımıyor. Bu iletiyi gören birinin nedeni tahmin etmesi zordur; bakılacak yer bu iki değişkendir.
Değişkenin henüz bulunmadığı `2023.09.21` sürümü ise dosyadaki `FP_PDN_MULTILAYER 0` satırını sessizce yok sayar ve met5 strap'lerini çizer ✔.

met1 rayları, `FP_PDN_ENABLE_RAILS` 1 iken `FP_PDN_MULTILAYER`'ın iki değerinde de çizilir ve dikey katmana bağlanır; tablodaki fark met5 strap'leri ile core ring'dedir.

Videoda `config.tcl`'deki `FP_PDN_MULTILAYER` ayarı değiştirilip akış iki kez çalıştırılıyor ○.
Beklenen ve yukarıdaki sınamada görülen sonuç şu ✔: `FP_PDN_MULTILAYER 0` yapmak core ring'i kullanılamaz kılar ve met5'teki yatay strap'leri kaldırır; met4 dikey strap'ler ve met1 rayları kalır.
`1`'e döndürüldüğünde met5 strap'leri geri gelir.
Videoda KLayout'ta üst metal katmanlarda görülen altın renkli yapılar güç ızgarasının strap'leridir ○.

Adlandırmanın mantığı şu:
Bir tasarım çipin çekirdeği değil de içine gömülecek bir makro ise en üst katmanı (sky130'da met5) üst düzey çipin güç dağıtımına bırakır; kendi güç ağında met4'e kadar olan katmanları kullanır.
Bu davranış `FP_PDN_MULTILAYER` `0` yapıldığında elde edilir; varsayılan değer `1`'dir.
Hocanın `mbaykenar/openlane-designs` ve `mbaykenar/caravel-test` depolarındaki I2C yapılandırmaları da bu değişkeni `0` yapar ✔.
Eski ad (`DESIGN_IS_CORE`) bu niyeti anlatıyordu, yeni ad ise doğrudan
yaptığı işi. Bölüm 112'deki Caravel entegrasyonunda bu ayrım kritik olacak.

## 109.4 GDSII nerede, KLayout'un rolü ne ✔

GDSII, çipin her katmanındaki geometrik şekilleri taşıyan ve üretime gönderilen ikili dosya biçimidir.
Nihai dosya Bölüm 98.3'te belirtilen yerdedir:

```
runs/<tag>/results/signoff/<tasarım>.gds
```

Aynı dizinde Magic'in ve KLayout'un ayrı ürettiği sürümler de duruyor
(`.magic.gds`, `.klayout.gds`); nihai `.gds`, `PRIMARY_GDSII_STREAMOUT_TOOL` varsayılan değerindeyken (`magic`) `.magic.gds` dosyasının kopyasıdır (sürüm `2024.01.12`).
XOR karşılaştırmasının sonucu `reports/signoff/<n>-xor.rpt` (fark sayısı) ve
`<n>-xor.xml` (farkların yeri) dosyalarına yazılıyor ✔ (Bölüm 108.1'deki
`gds_klayout` adımı; `2023.09.21` ve `2024.01.12`). 2022 sürümlerinde fark
ayrıca `<tasarım>.xor.gds` olarak da kaydediliyordu (Bölüm 98.3); yeni
sürümlerin kodunda bu ad hâlâ geçer, ama dosya üretilmez.
Akış sonunda nihai dosyalar `results/final/` altına da kaydedilir (sürüm `2024.01.12`).

Videoda katman renklerini düzeltmek için KLayout'a PDK ile gelen `.lyp` dosyası yükleniyor ○.
Kurulu PDK'de (open_pdks `dd7771c`) `libs.tech/klayout/tech` altında `sky130A.lyp` (katman görünümü) ve `sky130A.lyt` (teknoloji tanımı) bulunur; KLayout'a yüklenen, bu kurulu `.lyp` dosyasıdır.

open_pdks kaynak deposunda `sky130.lydrc` (KLayout DRC kural dosyası) da var.
Bölüm 108.1'de varsayılan olarak kapalı olduğu belirtilen `RUN_KLAYOUT_DRC` ayarı `.lydrc` dosyasını değil, `KLAYOUT_DRC_TECH_SCRIPT` değişkeninin gösterdiği `libs.tech/klayout/drc/<PDK>_mr.drc` dosyasını (ör. `sky130A_mr.drc`) kullanır (open_pdks `dd7771c`).

KLayout'un bu akışta iki ayrı rolü olduğunu ayırmak gerekiyor:

| Rol | Ne zaman | Ayar |
|---|---|---|
| Akış içinde GDS üretimi + XOR | Sign-off adımında otomatik | `RUN_KLAYOUT`, `RUN_KLAYOUT_XOR`; isteğe bağlı DRC: `RUN_KLAYOUT_DRC` (Bölüm 108.1) |
| Bağımsız görüntüleyici | Akıştan sonra, elle | — |

Videoda elle gösterilen ikinci roldür ○; birincisi tam akışın içinde kendiliğinden gerçekleşir.
Bu ayrım önemli çünkü OpenROAD GUI'nin çalışmadığı durumlarda (Bölüm 100.7) layout'a bakmanın pratik yollarından biri budur ve konteyner dışından da yapılabilir.

## 109.5 Sayılar ve önceki derslerle tutarlılık ○ ◐

Videoda geçen rakamlar:

| Değer | Video | Kitaptaki karşılığı |
|---|---|---|
| Hücre sayısı | 600–700 ○ | Ders 6'da (Bölüm 102) 691 ○; kitap için çalıştırılan akışta 739 (`2023.09.21`) ve 726 (`2024.01.12`) ✔ (Bölüm 102.5) |
| Die alanı | 300 × 300 µm ○ | Depodaki I2C yapılandırmasıyla aynı ✔ (`mbaykenar/openlane-designs`) |
| Setup/hold ihlali | 0 ○ | 0 ✔ (iki sürümde, dokuz köşe bileşiminin hepsinde; Bölüm 108.9) |
| `CLOCK_PERIOD` | 100 ns ○ | I2C yapılandırmasında da 100 ✔; SDC dosyası ise 10 ns tanımlar (Bölüm 103) |
| Max fanout | "8 veya 16" ○ | Kaynağı doğrulanamadı ○; sınır `MAX_FANOUT_CONSTRAINT`'ten gelir |

600–700 aralığı Ders 6'daki (Bölüm 102) 691 ile örtüşüyor.
Kitap için alınan 739 ve 726 değerleri bu aralığın biraz üzerindedir; yalnızca strateji değişikliği bile bu tasarımda hücre sayısını 641 ile 988 arasında oynatır (Bölüm 102.6).

`set_max_fanout` sınırı `MAX_FANOUT_CONSTRAINT` değişkeninden gelir.
Adında fanout geçen `CLOCK_BUFFER_FANOUT` değişkeni bu değerin kaynağı olarak gösterilemez: `2023.09.21` belgesinde "Removed: Unused" diye işaretlidir. Videodaki "8 veya 16" değerinin kaynağı doğrulanamadı ○.

Üç derste üç farklı boyut geçiyor: Ders 8'de (Bölüm 104) 35,07 µm strap aralığından çıkarılan, kenarı yaklaşık 140 µm olan çekirdek, Ders 11'de (Bölüm 107) türü belirtilmeyen 250 × 250 µm ○, bu derste 300 × 300 µm die ✔.
İlk değer çekirdeğe aittir, die boyutu değildir; bu nedenle ötekilerle doğrudan karşılaştırılamaz.
Bu değerler tek bir çalışmaya ait değildir: hocanın `mbaykenar/openlane-designs` deposundaki I2C yapılandırmasında `relative` satırı yoruma alınmış, yerine 300 × 300 µm'lik mutlak boyut yazılmıştır.
Kitap için iki ayar da çalıştırıldı ✔: `relative` ayarı 143,52 × 141,44 µm çekirdek ve 35,875 µm strap aralığı, mutlak boyut ise 153,6 µm strap aralığı verdi (Bölüm 104.7, 107.6). Yani 35,07 µm'lik ölçüm `relative` ayarıyla yapılmış bir çalışmadan gelir.
Bu nedenle serideki alan rakamları birbiriyle doğrudan karşılaştırılmamalıdır.

## 109.6 Donanım gereksinimi ○

Hocanın tecrübesi: 1.000 hücrenin altındaki tasarımlar için 16 GB RAM'lı bir dizüstü yeterli; 50.000–100.000 hücrelik tasarımlarda akış 6–7 saat veya daha uzun sürüyor ve iş istasyonu sınıfı donanım gerekiyor.

Küçük tasarım için söylenen kitap için sınandı ✔: 739 hücrelik I2C tasarımı, 4 çekirdekli ve 15 GB bellekli bir bulut makinesinde RTL'den GDSII'ye yaklaşık 3–9 dakikada geldi; bu sırada aynı makinede birkaç akış birden çalışıyordu.
10.519 hücrelik picorv32 ise aynı makinede 22 dakika sürdü; detaylı yönlendirmenin bellek kullanımı yaklaşık 1,7 GB'ye çıktı ✔.
50.000 hücrenin üzerindeki tasarımlar için verilen süreler ise denenmedi ○.

## 109.7 Slack ve topluluk ○

Videonun sonunda Open Source Silicon Slack'inin `#openlane` kanalı
gösteriliyor; hoca kendi adını aratıp 441 mesaj attığını gösteriyor.

Bölüm 100.7'de belirtildiği gibi, bu akışta karşılaşılan bazı sorunların yanıtı belgelerde bulunmayabilir; bu durumda topluluk kanalı ve kaynak kod iki tamamlayıcı başvuru yeridir.

## 109.8 Bu bölümün sınırları ◐

Hocanın I2C tasarımı kitap için iki OpenLane sürümünde (`2023.09.21` ve `2024.01.12`) GDSII'ye kadar götürüldü (Bölüm 97.6); bu bölümdeki ✔ işaretli çıktılar oradandır.
Videodaki GDS görüntüsüne ilişkin gözlemler ve 109.5'teki ○ işaretli değerler videoya dayanır ○; akış sonu iletisinin metni (`Flow complete.`) ve denetimlerin davranışı `flow.tcl` kaynak kodundan alınmıştır (sürüm `2024.01.12`).

Serinin RTL2GDS kısmı burada bitiyor; Bölüm 101–109 bu akışı kapsıyor.
