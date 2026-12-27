# Bölüm 95 — SKY130 PDK

Ders 2 baştan sona teorik: ekranda terminal, `config.tcl` veya log yok;
hoca tablet kalemiyle çizim yapıyor ve tarayıcıdan SkyWater'ın GitHub
deposunu geziyor. Gezilen depo herkese açık olduğu için videoda geçen
sayıların birçoğu doğrudan depodan denetlenebiliyor.

## 95.1 PDK neden zorunlu ○

Hocanın kurduğu karşıtlık şu: FPGA'da temel yapı taşları (LUT, flip-flop)
zaten silikonun içinde hazır ve fiziksel ayrıntıları üreticide gizli —
Xilinx'in bir LUT'unun fiziksel geometrisini bilmek gerekmez. ASIC'te ise
üretimi yapacak fabrika, o silikona ait fiziksel kuralları ve aygıt
modellerini tasarımcıya vermek zorunda; standart hücreler de fabrikadan ya da
başka bir sağlayıcıdan gelir. SKY130'da PDK bu paketin tamamını içerir: DRC
kuralları, LVS kuralları, transistör modelleri, standart hücre kütüphaneleri.

Bunun akış tarafındaki karşılığı Bölüm 94.2'deki tabloda görünüyor: PDK
olmadan `magic` DRC yapamaz, `netgen` LVS yapamaz, `yosys` hangi kapılara
eşleyeceğini bilemez.

## 95.2 SKY130 aslında kaç nanometre? ✔

Videoda hoca, SKY130'un aslında 150 nm olduğunu, sürecin ise 130 nm'ye
karşılık geldiğinin söylendiğini, günümüzde düğüm adlarının artık transistör
boyutunu göstermediğini anlatıyor ○. PDK'nin kendi belgeleri bunu
destekliyor ve ayrıntısını veriyor:

`docs/rules/background.rst`, SKY130'u olgun bir 180nm–130nm hibrit
teknoloji ("mature 180nm-130nm hybrid technology") olarak tanımlar. Aynı
belgede süreç 8. nesil SONOS (bir kalıcı bellek teknolojisi) teknoloji
nodu (130nm) olarak anılır ve 5 metal seviyesi bulunduğu belirtilir.

Kaynak: `docs/rules/background.rst`, `google/skywater-pdk` deposu,
commit `f70d8ca46961` (Bölüm 94.2'de belirlenen, Ders 1–2 dönemindeki
sürüm).

Peki 150nm nereden geliyor? Tasarım kuralları belgesindeki
(`periphery-rules.rst`) DRC kuralları tablosundan:

| Kural | Açıklama | Değer |
|---|---|---|
| `poly.1a` | Poly genişliği (yani minimum kapı uzunluğu) | **0,150 µm** |
| `difftap.1` | Diff (difüzyon) veya tap (kuyu ve alttaş bağlantısı) genişliği | 0,150 µm |

Kaynak: `docs/rules/periphery-rules.rst`.

Hocanın andığı 150 nm değerinin PDK belgelerindeki karşılığı burada görülüyor: **`poly.1a`
kuralına göre `hd` kütüphanesinde kullanılan 1,8 V'luk transistörlerin
minimum kapı uzunluğu 150 nm'dir.** Bazı aygıt türlerinde sınır daha
büyüktür: `hvl` kütüphanesindeki 5 V aygıtlar ve düşük eşikli 1,8 V PMOS
(`poly.1b`). "130nm" ise belgede 8. nesil SONOS teknoloji
noduyla birlikte anılır; minimum kapı uzunluğunu göstermez.

Bu nedenle alan tahmini yapılırken "130nm" adına değil, kütüphanenin
gerçek hücre boyutlarına bakmak gerekir.

## 95.3 PDK'nin içinde ne var ✔

`google/skywater-pdk` deposunda `libraries/` altında tam olarak on
kütüphane var:

| Kütüphane | Türü |
|---|---|
| `sky130_fd_pr` | Temel (primitive) aygıtlar (transistör, direnç, kapasitör modelleri) |
| `sky130_fd_pr_reram` | ReRAM aygıtları |
| `sky130_fd_io` | Giriş/çıkış (pad) hücreleri |
| `sky130_fd_sc_hd` | Standart hücre — high density |
| `sky130_fd_sc_hdll` | Standart hücre — high density, low leakage |
| `sky130_fd_sc_hs` | Standart hücre — high speed |
| `sky130_fd_sc_ls` | Standart hücre — low speed |
| `sky130_fd_sc_ms` | Standart hücre — medium speed |
| `sky130_fd_sc_lp` | Standart hücre — low power |
| `sky130_fd_sc_hvl` | Standart hücre — high voltage (5 V aygıtlı; gerilim seviyeleri arasında sinyal çeviren seviye kaydırıcı hücreler de içerir) |

İsimlendirme mantığı — hocanın videoda açıkladığı kısım — şu şekilde
okunuyor: `sky130` süreç, `fd` kütüphaneyi sağlayan taraf (foundry, yani
SkyWater'ın kendisi; başka sağlayıcılar için farklı kısaltmalar var),
`sc` standart hücre (`pr` temel aygıtlar, `io` giriş/çıkış hücreleri);
standart hücre kütüphanelerinde son ek kütüphanenin varyantını gösterir:
yoğunluk, hız, güç ya da `hvl`'de gerilim sınıfı.

## 95.4 "163 standart hücre" — doğrulandı ✔

Hoca high density kütüphanesinde 163 standart hücre olduğunu söylüyor.
`google/skywater-pdk-libs-sky130_fd_sc_hd` deposundaki `cells/`
dizininde tam olarak **163 giriş var.** Sayı birebir tutuyor.

Yedi standart hücre kütüphanesinin tamamı için aynı sayım:

| Kütüphane | Hücre tipi | Satır yüksekliği | Site adımı |
|---|---|---|---|
| `sky130_fd_sc_lp` | 186 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_hd` | **163** | **2,72 µm** | 0,46 µm |
| `sky130_fd_sc_ls` | 154 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_ms` | 151 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_hs` | 150 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_hdll` | 112 | 2,72 µm | 0,46 µm |
| `sky130_fd_sc_hvl` | 56 | 4,07 µm | 0,48 µm |

Satır yükseklikleri (standart hücrelerin yan yana dizildiği satırın
yüksekliği) ve site adımları (hücre genişliğinin katı olduğu en
küçük yatay birim) `tech/*.tlef` dosyalarındaki `SITE` tanımlarından, `lp`
ve `hvl` değerleri PDK belgesinden (`foundry-provided.rst`) alındı.

Bu tablo, hocanın az yer kaplaması istenen tasarımlarda `hd` kütüphanesinin
seçileceği yönündeki açıklamasını sayısallaştırıyor: **hd satırları 2,72 µm, hs/ls/ms satırları 3,33 µm.**
`hd` satırı `hs`/`ls`/`ms` satırından yaklaşık %18 daha kısadır. Hücre
genişlikleri aynı kalsaydı alan da yaklaşık %18 azalırdı; site adımı (0,46
ve 0,48 µm) ve hücre genişlikleri de farklı olduğundan gerçek kazanç
hücreden hücreye değişir. `hd` ve `hdll` aynı satır yüksekliğini paylaşır,
ama `hdll` hücreleri daha geniştir. PDK belgesine göre `hdll`, `hd`'ye göre
5–10 kat düşük sızıntı sağlar; karşılığında `nand2_1` ile ölçülen ham kapı
yoğunluğu 266 kGates/mm²'den 200 kGates/mm²'ye düşer.

## 95.5 163 hücre tipi ile 437 hücre arasındaki fark ✔

Burada bir incelik var; ilerideki sentez raporları (Bölüm 102) okunurken
kafa karıştırabiliyor.

163, **hücre tipi** (`cells/` altındaki dizin) sayısıdır. Bunların hepsi
ayrı bir mantık fonksiyonu değildir: aynı işlevin farklı amaçlı sürümleri
(ör. `buf` ve `clkbuf`) ile dolgu (fill), decap (besleme hattına bağlanan
ayırma kapasitörü) ve tap (kuyu ve alttaş bağlantısı) gibi mantık işlevi
olmayan fiziksel hücreler de bu sayıya dahildir. Bazı tipler tek boyutta
sunulur; birçoğunun ise birden çok **sürücü gücü varyantı** vardır.
Örneğin `nand2`:

```
sky130_fd_sc_hd__nand2_1
sky130_fd_sc_hd__nand2_2
sky130_fd_sc_hd__nand2_4
sky130_fd_sc_hd__nand2_8
```

LEF'i (hücrenin fiziksel boyut ve pin bilgisini veren dosya) olan hücreler,
her sürücü gücü varyantı ayrı sayıldığında toplam **437** eder. 163 hücre
tipi ile 437 hücre aynı şeyi anlatmaz. Mantık hücrelerinde adın sonundaki
sayı (ör. `_1`, `_2`, `_4`, `_8`; bazı tiplerde `_16` gibi daha büyükleri de
vardır) sürücü gücünü gösterir; yerleştirme ve zamanlama
optimizasyonunda araç, kısıtların ve izin verilen hücre listesinin
sınırları içinde bu boyutu değiştirebilir.

## 95.6 Zamanlama köşeleri ✔

`sky130_fd_sc_hd` deposunun `timing/` dizininde 16 zamanlama köşesine ait,
Liberty (`.lib`) üretiminde kullanılan `.lib.json` dosyaları var (artı
ortak bir `common` dosyası):

```
tt_025C_1v80   tt_100C_1v80
ff_n40C_1v56   ff_n40C_1v65   ff_n40C_1v76   ff_100C_1v65   ff_100C_1v95
ff_n40C_1v95_ccsnoise
ss_n40C_1v28   ss_n40C_1v35   ss_n40C_1v40   ss_n40C_1v44   ss_n40C_1v76
ss_100C_1v40   ss_100C_1v60   ss_n40C_1v60_ccsnoise
```

Okunuşu: süreç köşesi (ilk harf NMOS'un, ikinci harf PMOS'un hızını
gösterir: `tt` typical-typical, `ff` fast-fast, `ss` slow-slow),
sıcaklık (`n40C` = −40 °C, `025C`, `100C`) ve besleme gerilimi (`1v80`
= 1,8 V). `_ccsnoise` eki, dosyanın CCS (Composite Current Source; akım
kaynağı tabanlı hücre modeli) gürültü modeli verisi de
içerdiğini gösterir; süreç, sıcaklık ve gerilim noktasını değiştirmez.
Ders 2'de bu konuya girilmiyor ama Bölüm 103'te (STA) hangi köşeye göre
analiz yapıldığı kritik olacak. open_pdks (Bölüm 94.2) yapılandırmasında
(`sky130/openlane/sky130_fd_sc_hd/config.tcl`, OpenLane
2022.06.11_01.51.35'in sabitlediği `41c0908b4713` commit'i) sentez ve tek
köşeli STA `tt_025C_1v80` kullanır (LIB_SYNTH/LIB_TYPICAL); çok köşeli STA
buna, yapılandırmanın hızlı uç olarak seçtiği `ff_n40C_1v95` (LIB_FASTEST)
ile yavaş uç olarak seçtiği `ss_100C_1v60` (LIB_SLOWEST) Liberty dosyalarını
ekler. Listede daha düşük gerilimli, dolayısıyla daha yavaş `ss` köşeleri de
vardır (ör. `ss_100C_1v40`); LIB_SLOWEST adı akıştaki rolü anlatır, 16 köşe
arasındaki sıralamayı değil. `ff_n40C_1v95` yukarıdaki listede yalnızca
`_ccsnoise` ekiyle yer alır; kurulu PDK'deki dosya adı eksizdir. Akışta 16
köşenin hepsi değil, yalnızca bu üçü kullanılır.

## 95.7 SRAM meselesi: flip-flop yerine makro ✔ ○

Ders 2'nin en pratik uyarısı şu: çipe hafıza konacaksa bu, Verilog'da dizi
tanımlanıp flip-flop'larla kurulmamalı; hazır SRAM makrosu kullanılmalı.
Aksi hâlde sentez, bellek için çok büyük bir alan kaplayan bir flip-flop yığını üretir ○.
Büyük hafızalar için bu tavsiye yerindedir ve yaygın uygulamadır.

**SRAM makroları temel PDK'nin içinde değil.**

Hoca Sky130'un standart hücreleri arasında SRAM bulunmadığını söylüyor ve
OpenRAM projesini gösteriyor ○. Depolar bunu doğruluyor ✔:
`google/skywater-pdk` deposunda SRAM kütüphanesi yok, Bölüm 95.3'teki on
kütüphanenin hiçbiri SRAM değil. Durum şöyle:

- 6T (altı transistörlü) bit hücresinin kendisi ayrı bir depoda:
  `google/skywater-pdk-libs-sky130_fd_bd_sram`
- Kullanıma hazır SRAM makroları ise OpenRAM (açık kaynaklı bellek
  derleyicisi) ile üretiliyor ve `efabless/sky130_sram_macros` deposunda dağıtılıyor
- `open_pdks` bunları kurabiliyor, ama **isteğe bağlı olarak**:
  `--enable-sram-sky130` bayrağı verilmezse kurulmuyor
  (`sky130/Makefile.in`, commit `41c0908b4713`, satır 87–90 ve 590–596)

Yani PDK'nin kurulmuş olması SRAM makrolarının hazır olduğu anlamına
gelmez. Bölüm 112'de Caravel'e bir tasarım entegre edilirken bu ayrım işe
yarayacak.

**Alan farkı ne kadar?**

Videoda bir OpenRAM slaytı üzerinden flip-flop ile SRAM bit hücresinin alanı
karşılaştırılıyor; güç bağlantısı eklenmiş ve çift portlu hücreler de
gösteriliyor ○. Karşılaştırmanın hangi düzeyde yapıldığı, bulunan oranı büyük
ölçüde değiştiriyor.

*Bit hücresi düzeyinde — fark çok büyük:*

| Hücre | Boyut | Alan |
|---|---|---|
| `sky130_fd_bd_sram__sram_sp_cell` (6T) | 1,200 × 1,580 µm | **1,896 µm²** |
| `sky130_fd_sc_hd__dfxtp_1` (D flip-flop) | 7,360 × 2,720 µm | **20,019 µm²** |

Kaynak: `google/skywater-pdk-libs-sky130_fd_bd_sram` ve
`google/skywater-pdk-libs-sky130_fd_sc_hd` depoları.

**Oran: 10,6 kat.** Bir biti flip-flop'ta tutmak, 6T hücrede tutmaktan
on kat fazla alan yiyor. Bu oran yalnızca saklama hücreleri içindir; tam
bir hafızadaki fark için makro düzeyine bakmak gerekir.

*Tam makro düzeyinde — tablo değişiyor:*

| Makro | Alan | Kapasite | Bit başına |
|---|---|---|---|
| `sky130_sram_1kbyte_1rw1r_32x256_8` | 190.713 µm² | 8.192 bit | 23,28 µm² |
| `sky130_sram_2kbyte_1rw1r_32x512_8` | 284.538 µm² | 16.384 bit | 17,37 µm² |

Kaynak: `efabless/sky130_sram_macros` deposundaki LEF dosyaları
(479,78 × 397,5 µm ve 683,1 × 416,54 µm).

Bit başına 17–23 µm², yani çıplak flip-flop hücresiyle (20,02 µm²) aynı
mertebede: 1 kbyte makroda yaklaşık %16 fazla, 2 kbyte makroda yaklaşık %13
az. Sebebi şu:

| Makro | `sp` hücresiyle tahmini dizi alanı | Dizi verimliliği |
|---|---|---|
| 1 kbyte | 15.532 µm² | **%8,1** |
| 2 kbyte | 31.064 µm² | **%10,9** |

Bu makrolar 1rw1r tiptedir (bir okuma/yazma ve bir okuma portu) ve çift
portlu bit hücresi kullanır. Buradaki dizi alanı tek portlu `sp`
hücresinin alanıyla hesaplandığından verimlilik bir alt sınırdır; gerçek
dizi payı daha yüksektir.

Bu hesapta bit dizisinin payı 1 kbyte'ta en az %8,1, 2 kbyte'ta en az %10,9
çıkar. Geriye kalan bölümün (en çok sırasıyla %91,9 ve %89,1) tamamı çevre
devre değildir: bir kısmı yine dizinin içindedir, çünkü makrodaki çift portlu
hücre tek portlu hücreden büyüktür; kalanı adres kod çözücüler, sense
amplifier'lar (okuma yükselteçleri), sürücüler ve kontrol mantığı gibi çevre
devrelerden gelir.

**Peki karşılaştırma neden yanıltıcı?** Çünkü iki taraf simetrik
sayılmıyor. Flip-flop tarafındaki 20,02 µm² yalnızca saklama hücresi;
512 kelimelik bir dizide o flip-flop'lara erişmek için gereken adres kod
çözücü, yazma izni mantığı (`dfxtp_1`'in izin girişi yoktur; bit başına geri
besleme çoklayıcısı ya da kelime başına saat kapılama gerekir) ve devasa
okuma çoklayıcısı (32 bitlik çıkışın her biti için bir 512:1 çoklayıcı;
ikinci okuma portu aynı yapıyı bir kez daha gerektirir) bu sayının içinde
yok. SRAM makrosundaki çevre
devrenin bir bölümü, flip-flop tarafında sayılmayan bu erişim mantığının
karşılığıdır. Üstelik flip-flop'lar %100 yoğunlukla yerleştirilemez;
`PL_TARGET_DENSITY` (yerleştirmede hedeflenen hücre yoğunluğu) değeri
hocanın `config.tcl` dosyasında 0,55, OpenLane
2022.06.11_01.51.35'teki `spm` örneğinde 0,70'tir (2022.07.14_01.36.48 etiketindeki dosyada bu satır yoktur). Yerleşim
alanının da kabaca bu oranlarda dolduğu varsayılırsa flip-flop'ların etkin
alanı yaklaşık 1,4–1,8 katına çıkar: bit başına kabaca 29–36 µm²; adres kod çözücü, yazma izni mantığı ve okuma çoklayıcısı
hariç.

**Sonuç:** hocanın tavsiyesi geçerlidir, ama bit hücresi düzeyindeki on
katlık oran makro düzeyine doğrudan taşınamaz. İncelenen iki boyutta SRAM
makrosu (23,28 ve 17,37 µm²/bit), yukarıdaki iki yoğunluk değeriyle hesaplanan
ve erişim mantığı hiç sayılmayan flip-flop dizisinden (kabaca 29–36 µm²/bit)
küçüktür: 0,70 ve 0,55 yoğunluk için oran 1 kbyte'ta sırasıyla yaklaşık 1,2 ve
1,6 kat, 2 kbyte'ta yaklaşık 1,6 ve 2,1 kattır. Erişim mantığı eklendiğinde bu
oranlar büyür; daha yüksek bir yoğunlukta küçülür. Flip-flop tarafının erişim
mantığı hesaplanmadığı için gerçek oran bu sayılardan belirlenemez. Özetle:
*tek portlu 6T bit hücresi, flip-flop hücresinden yaklaşık on kat küçüktür
(makrolardaki çift portlu hücrede oran daha düşüktür); çevre devre kapasiteyle aynı oranda büyümediği için makro
büyüdükçe bit başına alan düşer. Çok küçük hafızalarda çevre devre payı
kazancı azaltabilir; başa baş noktası bu iki makrodan belirlenemez.* İki
makronun karşılaştırması ölçek etkisini gösteriyor: 1 kbyte'ta 23,28
µm²/bit, 2 kbyte'ta 17,37 µm²/bit — bu iki makro arasında kapasite iki
katına çıkarken bit başına alan yaklaşık %25 düşüyor.
