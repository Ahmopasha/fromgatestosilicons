# Bölüm 101 — Linting: sıfırıncı aşama

Ders 5, seride bir yıllık aradan sonra gelen ilk video ve serinin tonunu
değiştiriyor: bu noktadan sonra akış tek tek, aşama aşama işleniyor.
Linting akışta sentezden önce çalışır; başlıktaki "sıfırıncı aşama" bunu
anlatır.

> **Neden ara verilip devam edilmiş** ○
> Hocanın gerekçesi Teknofest Çip Tasarım Yarışması. Hakemlik yaparken
> katılımcıların en çok OpenLane akışında — özellikle HDL'yi üretilebilir
> layout'a döndürme aşamasında — takıldığını görmüş ve aşamaları tek tek
> anlatmaya karar vermiş.

## 101.1 Linting sonradan eklendi — ne zaman ✔

Hocanın "bu aşama OpenLane'e sonradan eklendi" sözü doğru; eklenme
zamanı da bir aralığa yerleştirilebilir.

Ders 1–4'ün (Bölüm 93–95 ve 97–100) çekildiği dönemdeki sürümde
(`2022.07.14_01.36.48`) ne `RUN_LINTER` değişkeni ne de Verilator
tabanlı bir lint aşaması var. Aşama daha sonra
`RUN_VERILATOR` adıyla gelmiş, ardından yeniden adlandırılmış. Bu
yeniden adlandırma hâlâ kodda görünüyor:

```tcl
# scripts/tcl_commands/all.tcl, 2023.09.21
handle_deprecated_config QUIT_ON_VERILATOR_WARNINGS QUIT_ON_LINTER_WARNINGS
handle_deprecated_config QUIT_ON_VERILATOR_ERRORS   QUIT_ON_LINTER_ERRORS
handle_deprecated_config RUN_VERILATOR              RUN_LINTER
```

Ders 5'in yayın tarihine (23 Eylül 2023) en yakın etiket `2023.09.21`.
Bu bölümdeki kod parçaları ve varsayılan değerler bu etiketten
alınmıştır; videoda kullanılan OpenLane sürümünün bu etiket olduğu ayrıca
doğrulanmamıştır.
Aşamanın `2023.09.21` sürümündeki halini alması 19 Haziran 2023 tarihli
`a3c416c5` commit'iyle (PR #1837, "Linter (Verilator) enhancements")
olmuş; yani videonun yayımlanmasından yaklaşık üç ay önce. 19 Haziran
2023 aşamanın ilk eklendiği tarih değil, bu sürümdeki halini aldığı
tarihtir; ilk eklenme `2022.07.14_01.36.48` etiketi ile bu tarih arasına
düşer.

## 101.2 Linter nedir, ne değildir ○ ✔

Hocanın tanımı yerinde: linting sentez değil, **otomatik kod gözden
geçirme**. Dil kurallarına, tipik tasarım hatalarına ve sentezde sorun
çıkarabilecek bazı yapılara bakan bir ön kontrol; linter'dan temiz geçmek
kodun sentezlenebilir olduğunu garanti etmez.

`2023.09.21` sürümünde kodda karşılığı şu
(`scripts/tcl_commands/synthesis.tcl`, özet) — arka plandaki araç
**Verilator**:

```tcl
verilator \
    -Wall \
    --lint-only \
    --Wno-DECLFILENAME \
    --top-module $::env(DESIGN_NAME) \
    <verilog dosyaları> \
    -Wno-fatal \
    [--relative-includes] \
    [+define+...]
```

`--lint-only` anahtarı kritik: Verilator normalde C++ simülasyon modeli
üretir, burada yalnızca inceleme yapıp çıkıyor. `--Wno-DECLFILENAME`
ise "modül adı dosya adıyla aynı olmalı" uyarısını kapatıyor.
`-Wall` ek lint ve biçem uyarılarını açar;
`-Wno-fatal` ise uyarıların Verilator'ı hata koduyla sonlandırmasını
önler, böylece uyarıda durup durmama kararı OpenLane'in
`QUIT_ON_LINTER_WARNINGS` değişkenine kalır.

## 101.3 Linter değişkenleri ✔

`configuration/general.tcl` ve `configuration/checkers.tcl`, sürüm
`2023.09.21`:

| Değişken | Varsayılan | İşlevi |
|---|---|---|
| `RUN_LINTER` | 1 | Aşamayı açar/kapatır |
| `QUIT_ON_LINTER_ERRORS` | **1** | Hata bulunursa akışı durdurur |
| `QUIT_ON_LINTER_WARNINGS` | 0 | Uyarı bulunursa akışı durdurur (varsayılanda kapalı) |
| `LINTER_INCLUDE_PDK_MODELS` | 1 | PDK hücre modellerini de linter'a verir |
| `LINTER_RELATIVE_INCLUDES` | 1 | `--relative-includes` anahtarını ekler |
| `LINTER_DEFINES` | (yok) | Verilator'a `+define+` geçirir; verilmezse `SYNTH_DEFINES` kullanılır |

> **Dikkat** ✔
> `LINTER_INCLUDE_FILE` ya da `LINTER_EXTRA_ARGS` adında bir değişken
> yoktur. `2023.09.21` sürümünde `run_verilator` yordamı, tasarım
> dosyaları ve üst modül adı dışında Verilator'a ne geçirileceğini yalnızca
> `LINTER_RELATIVE_INCLUDES`, `LINTER_DEFINES` (verilmezse
> `SYNTH_DEFINES`), `LINTER_INCLUDE_PDK_MODELS` ve
> `VERILOG_FILES_BLACKBOX` değişkenlerinden belirler. `LINTER_DEFINES`
> yalnızca `+define+` makroları ekler; genel bir argüman kanalı değildir.
> `VERILOG_INCLUDE_DIRS` bu aşamada Verilator'a geçirilmez.

Hocanın `mbaykenar/apis_anatolia` deposundaki `config.tcl` dosyası
`RUN_LINTER`, `QUIT_ON_LINTER_WARNINGS` ve `QUIT_ON_LINTER_ERRORS`
değişkenlerini şöyle ayarlıyor:

```tcl
set ::env(RUN_LINTER) 1
set ::env(QUIT_ON_LINTER_WARNINGS) 0
set ::env(QUIT_ON_LINTER_ERRORS) 1
```

Depodaki bu dosya picorv32 projesine aittir ve 2 Ocak 2024 tarihlidir;
`QUIT_ON_LINTER_ERRORS` burada 1'dir. Videoda 0 yapılan ayar I2C
projesine aittir. O projenin hocanın sonradan açtığı iki depodaki
yapılandırmaları farklıdır: `mbaykenar/caravel-test` içindekinde
(`openlane/i2c_master_top/config.json`) değer 0,
`mbaykenar/openlane-designs` içindekinde
(`designs/i2c_master_top/config.tcl`) 1'dir.

## 101.4 Log dosyası ✔

```
runs/<tag>/logs/synthesis/linter.log
```

Kaynak: `set log $::env(synthesis_logs)/linter.log`
(`scripts/tcl_commands/synthesis.tcl`, `2023.09.21`).

Dikkat: bu dosya adı `index_file`'dan **geçmiyor**, yani Bölüm 98.6'da
anlatılan sayı önekini almıyor; gerçek ad `linter.log`'dur. Ayrıca dosya `logs/synthesis/`
altında — linting ayrı bir aşama klasörü değil, sentezin altına
yerleştirilmiş.

## 101.5 Hata ve uyarı nasıl sayılıyor ✔

Bu kısım, videodaki "673 uyarı" gibi rakamların nasıl sayıldığını
açıklıyor; bu sayının neyden oluşabileceği Bölüm 101.7'de ele alınıyor.
OpenLane `2023.09.21` sayımı düz `grep` ile yapıyor:

```tcl
# scripts/tcl_commands/synthesis.tcl, 2023.09.21
set errors_count   [exec bash -c "grep -i '%Error'   $log | wc -l"]
set warnings_count [exec bash -c "grep -i '%Warning' $log | wc -l"]
```

Yani rakamlar, log dosyasında `%Error` / `%Warning` geçen **satır
sayısı**. Verilator her mesajı bu önekle başlattığı için sayı pratikte
mesaj sayısına yaklaşık eşittir; Verilator'ın kapanış satırı
(`%Error: Exiting due to N error(s)`) log'a yazılırsa o da sayılır.

Bunun öncesinde özel bir kontrol daha var; Ders 5'te üzerinde durulan
hata da budur. Kontrol, log'da `NEEDTIMINGOPT` hatasını arar; bu hata
koddaki `<= #1` gibi gecikme yapılarından kaynaklanır (ayrıntısı Bölüm
101.6'da):

```tcl
# scripts/tcl_commands/synthesis.tcl, 2023.09.21
set timing_errors [exec bash -c "grep -i 'Error-NEEDTIMINGOPT' $log || true"]
if { $timing_errors ne "" } {
    set msg "Timing constructs found in the RTL. Please remove them or add a
             preprocessor guard. It is heavily discouraged to rely on timing
             constructs in synthesis."
    ...
}
```

**OpenLane'in kendi hata mesajı, hocanın verdiği tavsiyeyi de
içeriyor:** zamanlama yapılarını kaldırın ya da bir önişlemci koruması
(`` `ifdef ``) içine alın.

> **Dikkat** ✔
> `QUIT_ON_LINTER_ERRORS 0` hataları uyarıya çevirmez. Değişken yalnızca
> akışın **durup durmayacağını** belirler; log dosyasındaki `%Error`
> satırları olduğu gibi kalıyor, OpenLane sadece konsola hata yerine
> uyarı seviyesinde bir mesaj basıp devam ediyor.

## 101.6 Videodaki linter mesajlarının yeniden üretilmesi ✔

Bu bölümün en somut kısmı. Hocanın kullandığı tasarım OpenCores'un I2C
master çekirdeği (`i2c_master_top`). OpenLane'in Bölüm 101.2'deki komutu,
yalnızca tasarım dosyalarıyla, aynı çekirdeğin kaynak koduna Verilator
5.020 ile uygulandı (sürüm farkı için Bölüm 101.7).

Kullanılan sürüm: OpenCores SVN rev 76 ile eşitlenmiş hal
(`freecores/i2c` deposunda `dba90b2`). Bu revizyonda `<= #1` gecikme
işaretlemeleri hâlâ duruyor; deponun `master` dalında ise 19 Ekim 2013
tarihli "remove time delay annotations" commit'iyle temizlenmişler.
Videoda bu gecikmelere ilişkin hatalar görüldüğüne göre hocanın kullandığı
dosyalar bu temizliği içermiyor. Hocanın Ocak 2024'te açtığı
`mbaykenar/openlane-designs` deposundaki I2C kaynakları da bunu
doğruluyor: iki kontrolcü dosyası bu revizyonla birebir aynıdır; üst
modüle yalnızca koşullu güç pinleri (`USE_POWER_PINS`) eklenmiş, iki
`include` satırı yoruma alınmıştır. `<= #1`, atanan değerin simülasyonda bir
zaman birimi sonra görünmesini sağlar; Verilog'da geçerli bir yazımdır,
ama sentezde karşılığı yoktur (Bölüm 101.8).

Dosya başına gecikme sayısı:

| Dosya | `<= #1` adedi |
|---|---|
| `i2c_master_bit_ctrl.v` | 132 |
| `i2c_master_byte_ctrl.v` | 62 |
| `i2c_master_top.v` | 40 |
| **Toplam** | **234** |

OpenLane'in komutuyla çalıştırıldığında:

```
%Error-NEEDTIMINGOPT: i2c_master_bit_ctrl.v:194:19: Use --timing or --no-timing
                      to specify how timing controls should be handled
  194 |       dscl_oen <= #1 scl_oen;
      |                   ^
%Error-NEEDTIMINGOPT: i2c_master_bit_ctrl.v:211:21: ...
  211 |           cnt    <= #1 16'h0;
%Error-NEEDTIMINGOPT: i2c_master_bit_ctrl.v:212:21: ...
  212 |           clk_en <= #1 1'b1;
```

**Verilator'ın işaretlediği ilk üç satır: 194, 211, 212.** Videoda
hocanın okuduğu satırlar da bunlardır; bu, aynı kaynak revizyonunun
kullanıldığını destekler. Toplam uyarı sayısı ise yeniden üretilmemiştir
(Bölüm 101.7). `NEEDTIMINGOPT` kodun geçersiz olduğunu değil, Verilator'a
bu gecikmelerin nasıl ele alınacağının (`--timing` ya da `--no-timing`)
söylenmediğini bildirir.

Aşağıdaki dağılım, aynı komuta `--no-timing` eklenerek ve yalnızca
tasarım dosyalarıyla alınmıştır. `--no-timing`, Verilator'a gecikmeleri
yok saymasını söyler; bu durumda `<= #1` atamaları hata yerine
`ASSIGNDLY` uyarısı üretir. OpenLane bu anahtarı geçirmez; kendi
`linter.log` dosyasındaki dağılım farklı olabilir.

| Uyarı türü | Adet | Ne demek |
|---|---|---|
| `ASSIGNDLY` | **234** | `<= #1` gecikmeli atama — yukarıdaki sayımla birebir |
| `CASEINCOMPLETE` | 1 | `case`, `c_state`'in olası bütün değerlerini kapsamıyor (`default` yok) |
| `WIDTHTRUNC` | 1 | Genişlik uyuşmazlığı (burada zararsız: kırpılan bitler 0) |
| **Toplam** | **236** | |

Aynı `--no-timing` ölçümünde `CASEINCOMPLETE` uyarısının yeri:

```
%Warning-CASEINCOMPLETE: i2c_master_byte_ctrl.v:230:8:
    Case values incompletely covered (example pattern 0x3)
  230 |        case (c_state)
```

**Satır 230.** Hoca da videoda satır 230'daki `case`'in `default`'u
olmadığını söylüyor. Dosya `i2c_master_byte_ctrl.v` — byte
kontrolcüsünün durum makinesi. Satır numarası videodakiyle aynıdır.

Kaynak dosyada bu satırın sonunda `// synopsys full_case parallel_case`
yorumu vardır (yukarıdaki çıktıda satır kısaltılarak verilmiştir).
Tanımlı altı durumun hepsi `case` içindedir; kapsanmayanlar, 5 bitlik
`c_state`'in kullanılmayan değerleridir. Yorum, bunun bilerek
bırakıldığını düşündürür. `full_case`, sentez aracına listelenmeyen
değerlerin oluşmayacağını bildirir; araç bu değerleri "fark etmez"
sayabilir, simülasyonda ise bu değerlerde hiçbir `case` dalı çalışmaz. Bu
yüzden yorum bazı araçlarda sentez ile simülasyon sonucunun ayrışmasına
yol açabilir ve uyarı gözden geçirilmelidir. Aynı yorumdaki
`parallel_case` ise dalların birbiriyle çakışmadığını bildirir; bu
uyarının konusu değildir.

`WIDTHTRUNC` uyarısına hoca videoda değinmiyor:

```
%Warning-WIDTHTRUNC: i2c_master_bit_ctrl.v:257:41: Operator ASSIGNDLY expects
    14 bits on the Assign RHS, but Assign RHS's SHIFTR generates 16 bits.
  257 |       else if (~|filter_cnt) filter_cnt <= clk_cnt >> 2;
```

Mesajdaki `ASSIGNDLY`, Verilator'ın `<=` atama işlecine verdiği iç addır;
yukarıdaki tabloda geçen `ASSIGNDLY` uyarı türü değildir ve 257. satırda
gecikme yoktur. Verilator genişliği sözdizimsel olarak denetler: sağ taraf 16 bit, hedef
14 bittir. Ancak `clk_cnt` 16 bit olduğundan iki bit sağa kaydırmadan
sonra üst iki bit zaten 0'dır; 14 bitlik `filter_cnt`'e atamada bilgi
kaybolmaz. Uyarı burada zararsızdır.

## 101.7 "673 uyarı" nereden geliyor? ◐

Videoda `QUIT_ON_LINTER_ERRORS 0` yapıldıktan sonra 673 uyarı
görüldüğü söyleniyor. Yalnızca tasarım dosyalarıyla ölçülen sayı
**236**'dır. Bu ölçüm OpenLane'in komutuyla birebir aynı koşulda
alınmamıştır: OpenLane'in komutunda olduğu gibi `--timing` de
`--no-timing` de verilmediğinde gecikmeli atamalar uyarı değil
`NEEDTIMINGOPT` hatası olarak raporlanır. Bu yüzden 236 ile 673 doğrudan
karşılaştırılamaz.

Aradaki fark için olası bir açıklama `LINTER_INCLUDE_PDK_MODELS`
değişkeni. Varsayılanı 1 (Bölüm 101.3) ve OpenLane bu durumda PDK'nin standart hücre
modellerini de kara kutu (yalnızca giriş-çıkış uçları tanımlı, içi boş
modül) haline getirip linter'a veriyor
(`scripts/tcl_commands/synthesis.tcl`, `2023.09.21`, `pdk_model_blackbox` listesi).
Tasarımın kendi uyarılarına, kütüphane modellerinden gelenler ekleniyor
olabilir.

Bölüm 95.5'te `sky130_fd_sc_hd` kütüphanesinde **437** fiziksel hücre
sayılmıştı.

```
236 (tasarım) + 437 (kütüphane hücresi) = 673
```

Toplam 673'e eşittir; ancak bu yalnızca bir tahmindir ve rastlantı da
olabilir. Her kara kutu modelin tam olarak bir uyarı ürettiği
doğrulanmamıştır, iki sayı birbirinden bağımsız ölçümlerdir ve ölçüm
koşulları da farklıdır (yukarıdaki not). Tahminin bilinen bir zayıflığı da
vardır: OpenLane'in komutunda gecikmeli atamalar `%Error-NEEDTIMINGOPT`
satırı olarak yazılır ve `%Warning` sayımına girmez (Bölüm 101.5); bu
durumda tasarımın uyarı katkısının 236 olması beklenmez. Kara kutu model
sayısının 437 olduğu da doğrulanmamıştır. Eşitlik bu yüzden bir açıklama
olarak değil, sayısal bir örtüşme olarak okunmalıdır. Kesin yanıt için
videodaki `linter.log` dosyası gerekir.

> **Sürüm uyarısı** ◐
> Bölüm 101.6'daki çıktılar kitap hazırlanırken Verilator 5.020 ile
> alınmıştır; OpenLane `2023.09.21` ise `947402bc5762` commit'ini sabitler. İkisi de
> Verilator 5.x kuşağıdır; `NEEDTIMINGOPT` hatası yalnızca 5.x'te vardır,
> 4.x'te `<= #1` yalnızca uyarı üretirdi. Karşılaştırılabilen satır
> numaraları videodakilerle eşleşmektedir; ancak OpenLane'in sabitlediği
> sürümle ayrıca ölçüm yapılmadığından uyarı türleri ve toplam sayı farklı
> çıkabilir.

## 101.8 Doğru çözüm ile pratik çözüm ○ ✔

Videoda iki yol karşılaştırılıyor:

**Doğru çözüm** — simülasyona özgü yapıları önişlemci koruması içine
almak:

```verilog
`ifdef SIMULATION
    dscl_oen <= #1 scl_oen;
`else
    dscl_oen <= scl_oen;
`endif
```

`SIMULATION` hazır tanımlı bir makro değildir; yalnızca simülasyon
komutunda tanımlanır (ör. Icarus Verilog'da `-DSIMULATION`), linter ve
sentez için tanımlanmaz.

Hocanın "sektör kuralı" diye anlattığı bu; OpenLane'in kendi hata mesajı
da bu yolu, gecikmeleri koddan kaldırmanın yanında ikinci seçenek olarak
öneriyor (Bölüm 101.5).

**Pratik çözüm** — hocanın kendi tabiriyle "gıcıkça" olan yol:

```tcl
set ::env(QUIT_ON_LINTER_ERRORS) 0
```

234 yere `` `ifdef `` yazmamak için akışın durmasını engellemek.
Çalışıyor, ama ne yaptığını bilmek şartıyla: bu ayar linter'ı susturmuyor,
yalnızca **onu dinlemeyi bırakıyor.** `<= #1` atamalarındaki `#1`
gecikmesini Yosys yok sayar; dolayısıyla bu gecikme işaretlemeleri
üretilen netlist'i etkilemez. Ama aynı ayar, gecikmelerle ilgisi olmayan
başka linter hatalarında da akışın durmasını engeller. `CASEINCOMPLETE`
gibi uyarılar ise varsayılan ayarda (`QUIT_ON_LINTER_WARNINGS` 0,
`2023.09.21`) zaten akışı durdurmaz; bunlar ancak `linter.log` okunarak
görülür.

Kitabın tavsiyesi: `QUIT_ON_LINTER_ERRORS 0` yapıldığında
`linter.log` mutlaka elle okunmalı. Sayıya bakmak yetmez: kitap
hazırlanırken `--no-timing` eklenerek alınan ölçümde 236 uyarının 234'ü
gecikme işaretlemesidir; OpenLane'in komutunda bu atamalar uyarı değil
`%Error-NEEDTIMINGOPT` hatası olarak raporlanır (Bölüm 101.6), bunların
kaçının OpenLane'in log'unda listelendiği ise doğrulanmamıştır.
Kalan ikisinden `WIDTHTRUNC` incelendiğinde zararsız çıkar,
`CASEINCOMPLETE` ise `full_case` yorumu nedeniyle gözden geçirilmelidir.
Bu ayrım sayıya bakılarak değil, ancak mesajlar tek tek okunarak
yapılabilir. Bu iki uyarı `--no-timing` ile alınan ölçümde görülmüştür; OpenLane'in kendi `linter.log` dosyasında yer
alıp almadıkları doğrulanmamıştır. Hata içeren bir log'da bir uyarının
bulunmaması, tasarımın o denetimden temiz geçtiği anlamına gelmez.

## 101.9 Akışı bilerek durdurmak ○ ✔

Videoda hoca `./flow.tcl -design <tasarım>` ile akışı başlatıp, sentez
başlamadan `Ctrl+C` ile durduruyor — amacı yalnızca linter loglarına
bakmak.

Daha temiz bir alternatif OpenLane'in `-interactive` kipidir: akış bu
kipte tek tek komutlarla yürütülür ve istenen aşamadan sonra durulabilir.
`2023.09.21` sürümünde `flow.tcl`'in `-from` ve `-to` argümanları
desteklenmez; kullanıldıklarında akış "-from and -to are no longer
supported." hatasıyla çıkar. Bölüm 102'den (Ders 6) itibaren hoca da akışı
`-interactive` kipinde yürütüyor (kipin kullanımı orada anlatılıyor).
