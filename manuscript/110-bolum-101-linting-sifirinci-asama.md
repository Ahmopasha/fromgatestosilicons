# Bölüm 101 — Linting: sıfırıncı aşama

Ders 5, seride bir yıllık aradan sonra gelen ilk video ve serinin tonunu
değiştiriyor: bu noktadan sonra akış tek tek, aşama aşama işleniyor.

> **Neden ara verilip devam edilmiş** ○
> Hocanın gerekçesi Teknofest Çip Tasarım Yarışması. Hakemlik yaparken
> katılımcıların en çok OpenLane akışında — özellikle HDL'yi üretilebilir
> layout'a döndürme aşamasında — takıldığını görmüş ve aşamaları tek tek
> anlatmaya karar vermiş.

## 101.1 Linting sonradan eklendi — ne zaman ✔

Hocanın "bu aşama OpenLane'e sonradan eklendi" sözü doğru ve
tarihlendirilebilir.

Ders 1–4'ün çekildiği dönemdeki sürümde (`2022.07.14_01.36.48`)
`RUN_LINTER` değişkeni **deponun hiçbir yerinde geçmiyor**;
`configuration/` altında bir linter dosyası da yok. Aşama daha sonra
`RUN_VERILATOR` adıyla gelmiş, ardından yeniden adlandırılmış. Bu
yeniden adlandırma hâlâ kodda görünüyor:

```tcl
# scripts/tcl_commands/all.tcl, 2023.09.21
handle_deprecated_config QUIT_ON_VERILATOR_WARNINGS QUIT_ON_LINTER_WARNINGS
handle_deprecated_config QUIT_ON_VERILATOR_ERRORS   QUIT_ON_LINTER_ERRORS
handle_deprecated_config RUN_VERILATOR              RUN_LINTER
```

Ders 5'in yayın tarihine (23 Eylül 2023) en yakın etiket `2023.09.21`.
Aşamanın bugünkü haline gelmesi 19 Haziran 2023 tarihli `a3c416c5`
commit'iyle (PR #1837, "Linter (Verilator) enhancements") olmuş — yani
video çekilmeden yalnızca üç ay önce.

## 101.2 Linter nedir, ne değildir ○ ✔

Hocanın tanımı yerinde: linting sentez değil, **otomatik kod gözden
geçirme**. Kodun sentezlenebilir olup olmadığına, dil kurallarına ve
tipik tasarım hatalarına bakan bir ön kontrol.

Kodda karşılığı şu — arka plandaki araç **Verilator**:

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
ise "modül adı dosya adıyla aynı olmalı" uyarısını kapatıyor — OpenLane
bunu gereksiz bulmuş.

## 101.3 Linter değişkenleri ✔

`configuration/general.tcl` ve `configuration/checkers.tcl`, sürüm
`2023.09.21`:

| Değişken | Varsayılan | İşlevi |
|---|---|---|
| `RUN_LINTER` | 1 | Aşamayı açar/kapatır |
| `QUIT_ON_LINTER_ERRORS` | **1** | Hata bulunursa akışı durdurur |
| `QUIT_ON_LINTER_WARNINGS` | 0 | Uyarıda durmaz |
| `LINTER_INCLUDE_PDK_MODELS` | 1 | PDK hücre modellerini de linter'a verir |
| `LINTER_RELATIVE_INCLUDES` | 1 | `--relative-includes` anahtarını ekler |
| `LINTER_DEFINES` | (yok) | Verilator'a `+define+` geçirir; verilmezse `SYNTH_DEFINES` kullanılır |

> **Düzeltme** ✔
> Gemini özeti hocanın `LINTER_INCLUDE_FILE` veya `LINTER_EXTRA_ARGS`
> denemeyi düşündüğünü aktarıyor. **Bu adlarda değişken yok.** Verilator'a
> parametre geçirmenin yolu `LINTER_DEFINES`; içerme yolları için de
> `LINTER_RELATIVE_INCLUDES` ve `VERILOG_INCLUDE_DIRS` var.

Hocanın kendi `config.tcl`'i (picorv32 projesi) bu üçlüyü şöyle
ayarlıyor:

```tcl
set ::env(RUN_LINTER) 1
set ::env(QUIT_ON_LINTER_WARNINGS) 0
set ::env(QUIT_ON_LINTER_ERRORS) 1
```

Yani depodaki dosyada `QUIT_ON_LINTER_ERRORS` **1** kalmış — videoda 0
yapılan değişiklik depoya yansımamış. İki farklı proje olduğu için bu
bir tutarsızlık değil, ama kitabı okurken depoya bakan biri videodaki
ayarı orada bulamayacak.

## 101.4 Log dosyası ✔

```
runs/<tag>/logs/synthesis/linter.log
```

Kaynak: `set log $::env(synthesis_logs)/linter.log`.

Dikkat: bu dosya adı `index_file`'dan **geçmiyor**, yani Bölüm 98.6'da
anlatılan sayı önekini almıyor. Gemini özeti `0-linter.log` diye tahmin
etmiş; gerçek ad öneksiz `linter.log`. Ayrıca dosya `logs/synthesis/`
altında — linting ayrı bir aşama klasörü değil, sentezin altına
yerleştirilmiş.

## 101.5 Hata ve uyarı nasıl sayılıyor ✔

Bu kısım, videodaki "673 uyarı" gibi rakamların nereden geldiğini
açıklıyor. OpenLane sayımı düz `grep` ile yapıyor:

```tcl
set errors_count   [exec bash -c "grep -i '%Error'   $log | wc -l"]
set warnings_count [exec bash -c "grep -i '%Warning' $log | wc -l"]
```

Yani rakamlar, log dosyasında `%Error` / `%Warning` geçen **satır
sayısı**. Verilator her mesajı bu önekle başlattığı için pratikte mesaj
sayısına eşit.

Bunun öncesinde özel bir kontrol daha var ve Ders 5'in tam konusu bu:

```tcl
set timing_errors [exec bash -c "grep -i 'Error-NEEDTIMINGOPT' $log || true"]
if { $timing_errors ne "" } {
    set msg "Timing constructs found in the RTL. Please remove them or add a
             preprocessor guard. It is heavily discouraged to rely on timing
             constructs in synthesis."
    ...
}
```

**OpenLane'in kendi hata mesajı, hocanın verdiği tavsiyenin aynısını
söylüyor:** zamanlama yapılarını kaldırın ya da bir önişlemci koruması
(`` `ifdef ``) içine alın.

> **Düzeltme** ✔
> Gemini özeti `QUIT_ON_LINTER_ERRORS 0` yapmanın "hataları uyarıya
> çevirdiğini" söylüyor. Kod bunu yapmıyor. Değişken yalnızca akışın
> **durup durmayacağını** belirliyor; log dosyasındaki `%Error`
> satırları olduğu gibi kalıyor, OpenLane sadece konsola hata yerine
> uyarı seviyesinde bir mesaj basıp devam ediyor.

## 101.6 Videodaki linter çıktısını yeniden ürettim ✔

Bu bölümün en somut kısmı. Hocanın kullandığı tasarım OpenCores'un I2C
master çekirdeği (`i2c_master_top`). Verilator'ı kurup OpenLane'in tam
komutunu, aynı kaynak koda uyguladım.

Kullanılan sürüm: OpenCores SVN rev 76 ile eşitlenmiş hal
(`freecores/i2c` deposunda `dba90b2`). Bu revizyonda `<= #1` gecikme
işaretlemeleri hâlâ duruyor; deponun `master` dalında ise 19 Ekim 2013
tarihli "remove time delay annotations" commit'iyle temizlenmişler. Yani
hocanın indirdiği kopya eski revizyon.

Dosya başına gecikme sayısı:

| Dosya | `<= #1` adedi |
|---|---|
| `i2c_master_bit_ctrl.v` | 132 |
| `i2c_master_byte_ctrl.v` | 62 |
| `i2c_master_top.v` | 40 |
| **Toplam** | **234** |

OpenLane'in komutuyla çalıştırdığımda:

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

**Verilator'ın işaretlediği ilk üç satır: 194, 211, 212.** Gemini
özetinde hocanın videoda okuduğu satırlar da tam olarak bunlar. Yani
videodaki ekran çıktısı bağımsız olarak yeniden üretildi.

Zamanlama hataları aşıldığında (`--no-timing`) ortaya çıkan uyarı
dağılımı:

| Uyarı türü | Adet | Ne demek |
|---|---|---|
| `ASSIGNDLY` | **234** | `<= #1` gecikmeli atama — yukarıdaki sayımla birebir |
| `CASEINCOMPLETE` | 1 | `case` tüm durumları kapsamıyor |
| `WIDTHTRUNC` | 1 | Genişlik uyuşmazlığı, üst bitler kırpılıyor |
| **Toplam** | **236** | |

Ve `CASEINCOMPLETE` uyarısının yeri:

```
%Warning-CASEINCOMPLETE: i2c_master_byte_ctrl.v:230:8:
    Case values incompletely covered (example pattern 0x3)
  230 |        case (c_state)
```

**Satır 230.** Gemini özeti hocanın "satır 230'da bir `case`'in
`default`'u yok" dediğini aktarıyor. Dosya `i2c_master_byte_ctrl.v` —
byte kontrolcüsünün durum makinesi. Bu da birebir tuttu.

`WIDTHTRUNC` uyarısı ise hocanın videoda değinmediği ama daha sinsi bir
hata:

```
%Warning-WIDTHTRUNC: i2c_master_bit_ctrl.v:257:41: Operator ASSIGNDLY expects
    14 bits on the Assign RHS, but Assign RHS's SHIFTR generates 16 bits.
  257 |       else if (~|filter_cnt) filter_cnt <= clk_cnt >> 2;
```

14 bitlik `filter_cnt`'e 16 bitlik bir ifade atanıyor; üst iki bit sessizce
düşüyor. Simülasyonda ve donanımda aynı davranır, o yüzden "hata" değil,
ama linter'ın var olma sebebi tam olarak böyle şeyler.

## 101.7 "673 uyarı" nereden geliyor? ◐

Videoda `QUIT_ON_LINTER_ERRORS 0` yapıldıktan sonra 673 uyarı
görüldüğü söyleniyor. Benim ölçtüğüm, yalnızca tasarım dosyalarıyla,
**236**.

Aradaki fark için en makul açıklama `LINTER_INCLUDE_PDK_MODELS`
değişkeni. Varsayılanı 1 ve OpenLane bu durumda PDK'nin standart hücre
modellerini de kara kutu haline getirip linter'a veriyor
(`scripts/tcl_commands/synthesis.tcl`, `pdk_model_blackbox` listesi).
Tasarımın kendi uyarılarına, kütüphane modellerinden gelenler ekleniyor.

Burada dikkat çekici bir aritmetik var: Bölüm 95.5'te
`sky130_fd_sc_hd` kütüphanesinde **437** fiziksel hücre saymıştım.

```
236 (tasarım) + 437 (kütüphane hücresi) = 673
```

Rakam birebir oturuyor. Yine de bunu **kanıtlanmış saymıyorum**: her
kara kutu modelin tam olarak bir uyarı ürettiğini doğrulamadım ve iki
sayı da birbirinden bağımsız ölçümler. Videodaki `linter.log` dosyasının
kendisi elimde olsaydı bu bir satırda kesinleşirdi. Şimdilik güçlü bir
tahmin olarak ◐ işaretiyle duruyor.

> **Sürüm uyarısı** ◐
> Bu ortamda Verilator 5.020 kullandım; OpenLane `2023.09.21`
> sürümünde `947402bc5762` commit'ini sabitliyor. İkisi de Verilator
> 5.x kuşağı — `NEEDTIMINGOPT` hatası zaten yalnızca 5.x'te var, 4.x'te
> `<= #1` sadece uyarı üretirdi. Satır numaraları ve uyarı türleri
> eşleştiği için sürüm farkı bu bölümdeki sonuçları etkilemiyor, ama
> toplam uyarı sayısı sürüme göre oynayabilir.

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

Hocanın "sektör kuralı" diye anlattığı bu; OpenLane'in kendi hata mesajı
da aynı şeyi öneriyor (Bölüm 101.5).

**Pratik çözüm** — hocanın kendi tabiriyle "gıcıkça" olan yol:

```tcl
set ::env(QUIT_ON_LINTER_ERRORS) 0
```

234 yere `` `ifdef `` yazmamak için akışın durmasını engellemek.
Çalışıyor, ama ne yaptığını bilmek şartıyla: bu ayar linter'ı susturmuyor,
yalnızca **onu dinlemeyi bırakıyor.** `<= #1` ifadeleri Yosys tarafından
zaten yok sayılacak (sentez gecikme işaretlemelerini atar), dolayısıyla
bu özel durumda üretilen donanım doğru çıkar. Ama aynı ayar,
`CASEINCOMPLETE` gibi gerçek bir tasarım hatasını da sessizce geçirir.

Kitabın tavsiyesi: `QUIT_ON_LINTER_ERRORS 0` yapıldığında
`linter.log` mutlaka elle okunmalı. Sayıya bakmak yetmez — 236 uyarının
234'ü zararsız gecikme işaretlemesi, ikisi ise gerçek bulgu.

## 101.9 Akışı bilerek durdurmak ○

Videoda hoca `./flow.tcl -design master_top` ile akışı başlatıp, sentez
başlamadan `Ctrl+C` ile durduruyor — amacı yalnızca linter loglarına
bakmak.

Daha temiz bir alternatif OpenLane'in kendi mekanizması: `-interactive`
kipinde akış tek tek komutlarla yürütülebiliyor, ya da `flow.tcl`'in
`-to` argümanıyla belirli bir aşamada durdurulabiliyor. Ders 6'dan
itibaren hocanın kullandığı yöntem de bu yönde ilerliyor.
