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

**On üç üst düzey adım.** Hoca "sanırım 40 stepte" diyor ○; bu da doğru.
OpenLane ekrana üst düzey adımları değil, alt adımları numaralar: hocanın I2C tasarımı kitap için çalıştırıldığında son satırlar `[STEP 39]` (`2023.09.21`) ve `[STEP 40]` (`2024.01.12`) oldu ✔ (Bölüm 97.6).

Akışın sonunda `run_timing_check_step` çalışır ve yalnızca zamanlama bayraklarına (`QUIT_ON_TIMING_VIOLATIONS`, `QUIT_ON_SETUP_VIOLATIONS`, `QUIT_ON_HOLD_VIOLATIONS`) bakar; Bölüm 108.2'deki öteki `QUIT_ON_*` denetimleri kendi adımlarında akışı durdurur.
Sonda görülen `Flow complete.` iletisi, o çalıştırmada etkin olan denetimlerde durdurucu bir ihlal çıkmadığını gösterir; kapatılmış denetimler hakkında bilgi vermez.

## 109.2 `DESIGN_IS_CORE` → `FP_PDN_MULTILAYER` yeniden adlandırması ✔

Hoca belgeye bakınca `DESIGN_IS_CORE` değişkeninin artık kullanılmadığını,
yerini `FP_PDN_MULTILAYER`'ın aldığını görüyor ○; kendi `config.tcl`'inde yeni
ad zaten 0 değeriyle yazılıdır.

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

Videoda akış iki kez çalıştırılıyor ○: önce `FP_PDN_MULTILAYER` ve `FP_PDN_CORE_RING` 0, sonra ikisi de 1. İkinci çıktıda met5'teki yatay strap'ler ve çekirdeğin çevresindeki halka görülüyor; bunlar tablonun üçüncü ve ikinci satırlarıdır.
Beklenen ve yukarıdaki sınamada görülen sonuç da budur ✔: `FP_PDN_MULTILAYER 0` yapmak core ring'i kullanılamaz kılar ve met5'teki yatay strap'leri kaldırır; met4 dikey strap'ler ve met1 rayları kalır.
`1`'e döndürüldüğünde met5 strap'leri geri gelir.
Hoca KLayout'ta altın renkli görünen katmanın met5 olduğunu, bu katmanın yalnızca yatay güç hatlarında kullanıldığını söylüyor ○.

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

Aşağıdaki resim aynı araçla, kitap için üretilen bir GDSII'den alındı ✔. Yalnızca alt katmanlar açıktır. Yatay mavi bantlar hücre satırlarının güç hatlarıdır (met1); 2,72 µm'lik satır yüksekliği (Bölüm 104) iki bant arasındaki uzaklıktır. Yeşil alanlar difüzyon, kırmızı dikey çizgiler polisilikondur; ikisinin kesiştiği her yer bir transistörün kapısıdır. İnce mavi çizgiler hücreleri birbirine bağlayan met1 telleridir, geniş turuncu alanlar dolgu amaçlı ayrıştırma (decap) hücreleridir.

![109.7'deki UART'tan 20 × 12 µm'lik bir kesit: standart hücreler ve met1. KLayout, sky130A.lyp renkleri.](resim/hucre.png)

## 109.5 Sayılar ve önceki derslerle tutarlılık ○ ◐

Videoda geçen rakamlar:

| Değer | Video | Kitaptaki karşılığı |
|---|---|---|
| Hücre sayısı | "600–700" ve 1.000 ○ | Ders 6'da (Bölüm 102) 691 ○; kitap için çalıştırılan akışta 739 (`2023.09.21`) ve 726 (`2024.01.12`) ✔ (Bölüm 102.5) |
| Die alanı | 300 × 300 µm ○ | Depodaki I2C yapılandırmasıyla aynı ✔ (`mbaykenar/openlane-designs`) |
| Setup/hold ihlali | 0 ○ | 0 ✔ (iki sürümde, dokuz köşe bileşiminin hepsinde; Bölüm 108.9) |
| `CLOCK_PERIOD` | 100 ns ○ | I2C yapılandırmasında da 100 ✔; SDC dosyası ise 10 ns tanımlar (Bölüm 103) |
| Max fanout | "8 miydi, 16 mıydı" ○ | 10 ✔ (`MAX_FANOUT_CONSTRAINT`, PDK'den; Ek J) |

600–700, hocanın akış başlarken hatırladığı sayıdır ve Ders 6'daki (Bölüm 102) 691 ile örtüşüyor.
1.000 ise sonradan sentez raporundan okuduğu sayıdır; açtığı dosya, adından anlaşıldığı kadarıyla, ABC eşlemesinden önce yazılan ara rapordur (`-synthesis_dff.stat`, Bölüm 102.3) ◐. Öyleyse nihai hücre sayısı değildir.
Kitap için alınan 739 ve 726 değerleri bu aralığın biraz üzerindedir; yalnızca strateji değişikliği bile bu tasarımda hücre sayısını 641 ile 988 arasında oynatır (Bölüm 102.6).

`set_max_fanout` sınırı `MAX_FANOUT_CONSTRAINT` değişkeninden gelir; hoca sayıyı hatırlamaya çalışıyor, rapordan okumuyor.
Adında fanout geçen `CLOCK_BUFFER_FANOUT` değişkeninin bu sınırla ilgisi yoktur: `2023.09.21` belgesinde "Removed: Unused" diye işaretlidir.

Üç derste üç farklı boyut geçiyor: Ders 8–10'da okunan, kenarı yaklaşık 140 µm olan çekirdek ○ (Bölüm 104.7, 105.10), Ders 11'de elle verilen 250 × 250 µm die ○ (Bölüm 107.6), bu derste 300 × 300 µm die ✔.
Bunlar bir tutarsızlık değil, farklı ayarlarla yapılmış ayrı çalıştırmalardır; ilk değer ayrıca çekirdeğe aittir, die boyutu değildir.
Hocanın `mbaykenar/openlane-designs` deposundaki I2C yapılandırmasında `relative` satırı yoruma alınmış, yerine 300 × 300 µm'lik mutlak boyut yazılmıştır.
Kitap için iki ayar da çalıştırıldı ✔: `relative` ayarı 143,52 × 141,44 µm çekirdek ve 35,875 µm strap aralığı, mutlak boyut ise 153,6 µm strap aralığı verdi (Bölüm 104.7, 107.6). Yani 35,07 µm'lik ölçüm `relative` ayarıyla yapılmış bir çalışmadan gelir.
Serideki alan rakamları karşılaştırılırken hangi ayarla alındıklarına bakılmalıdır.

## 109.6 Donanım gereksinimi ○

Hocanın tecrübesi: 1.000 hücre dolayındaki tasarımlar için 16 GB RAM'lı bir dizüstü yeterli (kendi dizüstünde 32 GB var), 5.000–10.000 hücrede bilgisayar zorlanmaya başlıyor, 50.000–100.000 kapılık tasarımlarda ise 32 GB'nin yetmeyeceğini düşünüyor. Ders 6'da sunucu için en az 32 GB, tercihen 64 ya da 128 GB öneriyor. Büyük tasarımlarda akış, özellikle LVS ve DRC yüzünden 4–7 saat sürebiliyor.

Küçük tasarım için söylenen kitap için sınandı ✔: 739 hücrelik I2C tasarımı, 4 çekirdekli ve 15 GB bellekli bir bulut makinesinde RTL'den GDSII'ye yaklaşık 3–9 dakikada geldi; bu sırada aynı makinede birkaç akış birden çalışıyordu.
10.519 hücrelik picorv32 ise aynı makinede 22 dakika sürdü; detaylı yönlendirmenin bellek kullanımı yaklaşık 1,7 GB'ye çıktı ✔.
50.000 hücrenin üzerindeki tasarımlar için verilen süreler ise denenmedi ○.

## 109.7 Kısım II'den bir tasarım: VHDL UART'ı GDSII'ye götürmek ✔

Kitabın adındaki yolun iki ucu burada birleşiyor: Bölüm 31'deki UART vericisi ve alıcısı, hocanın VHDL dosyalarına dokunmadan OpenLane'e verildi. OpenLane VHDL okumaz; GHDL'in `--synth --out=verilog` seçeneği iki modülü ve onları bağlayan küçük bir üst modülü Verilog'a çevirdi. Saat 100 MHz, baud hızı 115.200'dür.

![UART vericisi ve alıcısı, 89 × 99,8 µm (reset'li sürüm). Mor dikey ve sarı yatay şeritler güç ağıdır (met4 ve met5). KLayout.](resim/uart.png)

| | Hocanın kodu | Senkron reset eklenmiş |
|---|---|---|
| Sentez sonrası hücre | 230 | 254 |
| Flip-flop | 50 | 50 |
| Die alanı | 8.304 µm² | 8.882 µm² |
| Tel uzunluğu | 4.836 µm | 5.493 µm |
| DRC, LVS, anten | Temiz | Temiz |
| Setup ve hold ihlali | Yok | Yok |
| Netlist simülasyonunda doğru alınan bayt | **24'te 0** | 24'te 24 |

**İlk sütun, bütün denetimlerden geçen ama çalışmayan bir çiptir.** Verici alıcıya bağlanıp 24 bayt gönderildiğinde Verilog RTL'i hepsini doğru alır; sentez netlist'i ve yönlendirilmiş netlist hiçbirini almaz. DRC, LVS ve STA bunu göremez, çünkü hiçbiri devrenin ne yaptığına bakmaz. Kod yanlış değildir; FPGA için yazılmıştır ve orada doğru çalışır.

Sebep reset'in olmamasıdır. Kod yazmaçların ilk değerini bildirimde verir:

```vhdl
signal bitcntr : integer range 0 to 7 := 0;
```

FPGA'da bu değer bitstream ile yüklenir. Çipte böyle bir düzenek yoktur; sentez `:= 0`'ı atar ve flip-flop besleme geldiğinde 0 ya da 1 olabilir. Bölüm 10.6'daki uyarının somut hâli budur. Simülatör bilinmeyen değeri `x` ile gösterir ve `x` devrede yayılır.

`x` gerçek bir çipten daha karamsardır. Bunun için ikinci bir deneme yapıldı: yazmaçlara `x` yerine rastgele 0 ve 1 verildi ve reset'siz tasarım 100 farklı açılışla sınandı. Besleme geldikten 20 çevrim sonra dört bayt gönderildi ve 100 denemenin hepsinde bayt kayboldu. 20.000 çevrim beklendiğinde 31 denemede yine kayıp vardı, 68 denemede alıcı hiç gönderilmemiş fazladan bir bayt bildirdi; yalnızca biri hatasızdı. Beklemek yetmez, çünkü alıcının `bitcntr` sayacı `S_IDLE` durumunda sıfırlanmaz: rastgele bir değerle başlayan sayaç ilk çerçeveyi erken bitirir ve sonraki baytı da kaydırır.

Düzeltme, her süreçte bildirimdeki değerleri yükleyen bir senkron reset dalıdır. Bedeli alanda %7'dir. Reset'li tasarım aynı 100 denemede hatasız çalıştı; yönlendirilmiş netlist, SDF gecikmeleriyle üç köşede ve 100 MHz'de 24 baytı doğru aldı.

**FPGA için yazılmış bir kod çipe götürülürken ilk bakılacak yer, `:=` ile başlatılan ama reset'i olmayan yazmaçlardır.**

Betikler `dogrulama/kisim-5/vhdl/` altındadır.

## 109.8 Slack ve topluluk ○

Videonun sonunda Open Source Silicon Slack'inin `#openlane` kanalı
gösteriliyor; hoca kendi adını aratıp 441 mesaj attığını gösteriyor.

Bölüm 100.7'de belirtildiği gibi, bu akışta karşılaşılan bazı sorunların yanıtı belgelerde bulunmayabilir; bu durumda topluluk kanalı ve kaynak kod iki tamamlayıcı başvuru yeridir.

## 109.9 Bu bölümün sınırları ◐

Hocanın I2C tasarımı kitap için iki OpenLane sürümünde (`2023.09.21` ve `2024.01.12`) GDSII'ye kadar götürüldü (Bölüm 97.6); bu bölümdeki ✔ işaretli çıktılar oradandır.
Videodaki GDS görüntüsüne ilişkin gözlemler ve 109.5'teki ○ işaretli değerler videoya dayanır ○; akış sonu iletisinin metni (`Flow complete.`) ve denetimlerin davranışı `flow.tcl` kaynak kodundan alınmıştır (sürüm `2024.01.12`).

Serinin RTL2GDS kısmı burada bitiyor; Bölüm 101–109 bu akışı kapsıyor.
