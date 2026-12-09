# Bölüm 95 — SKY130 PDK

Ders 2 baştan sona teorik: ekranda terminal, `config.tcl` veya log yok;
hoca tablet kalemiyle çizim yapıyor ve tarayıcıdan SkyWater'ın GitHub
deposunu geziyor. Bu, kitap açısından bir dezavantaj değil — çünkü
gezdiği depo elimde ve videoda söylenen her sayı doğrudan
sayılabiliyor.

## 95.1 PDK neden zorunlu ○

Hocanın kurduğu karşıtlık şu: FPGA'de standart hücreler (LUT, flip-flop)
zaten silikonun içinde ve üreticinin kütüphanesinde gizli — Xilinx'in bir
LUT'unun fiziksel geometrisini bilmeniz gerekmiyor. ASIC'te ise üretimi
yapacak fabrika, o silikona ait fiziksel kuralları ve kapıları size vermek
zorunda. PDK bu paketin adı: DRC kuralları, LVS kuralları, transistör
modelleri, standart hücre kütüphaneleri.

Bunun akış tarafındaki karşılığı Bölüm 94.2'deki tabloda görünüyor: PDK
olmadan `magic` DRC yapamaz, `netgen` LVS yapamaz, `yosys` hangi kapılara
eşleyeceğini bilemez.

## 95.2 SKY130 aslında kaç nanometre? ✔

Videoda hocanın söylediği, Gemini özetinde şöyle aktarılıyor: "aslında
150nm'lik bir altyapı ama 130nm eşdeğerine tekabül ediyor." Bu ifade
doğru yönde ama biraz bulanık; PDK'nın kendi belgeleri meseleyi tam olarak
şöyle koyuyor:

> SKY130, Cypress Semiconductor tarafından geliştirilmiş, olgun bir
> **180nm–130nm hibrit** teknolojidir ve pek çok üretim parçasında
> kullanılmıştır. "130nm" adı, sürecin **8. nesil SONOS teknoloji
> nodu** olmasından geliyor.

Kaynak: `docs/rules/background.rst`, `google/skywater-pdk` deposu,
commit `f70d8ca46961` (Bölüm 94.2'de belirlenen, Ders 1–2 dönemindeki
sürüm).

Peki 150nm nereden geliyor? Çevresel DRC kuralları tablosundan:

| Kural | Açıklama | Değer |
|---|---|---|
| `poly.1a` | Poly genişliği (yani minimum kapı uzunluğu) | **0,150 µm** |
| `difftap.1` | Diff veya tap genişliği | 0,150 µm |

Kaynak: `docs/rules/periphery-rules.rst`.

Yani hocanın söylediği doğru ve şimdi tam yerine oturuyor: **standart
hücrelerde kullanılan transistörlerin minimum kapı uzunluğu gerçekten
150 nm.** "130nm" ise pazarlama adı değil, SONOS nod kuşağının adı.
Metal katmanları ve tasarım kuralları ise 180nm kuşağına daha yakın —
belgelerin "hibrit" demesinin sebebi bu.

Pratik sonucu Ders 8'de floorplan yaparken görülecek: aynı kapı sayısı,
gerçek bir 130nm sürecinde beklenenden daha fazla alan kaplar.

## 95.3 PDK'nın içinde ne var ✔

`google/skywater-pdk` deposunda `libraries/` altında tam olarak on
kütüphane var:

| Kütüphane | Türü |
|---|---|
| `sky130_fd_pr` | Birincil aygıtlar (transistör, direnç, kapasitör modelleri) |
| `sky130_fd_pr_reram` | ReRAM aygıtları |
| `sky130_fd_io` | Giriş/çıkış (pad) hücreleri |
| `sky130_fd_sc_hd` | Standart hücre — high density |
| `sky130_fd_sc_hdll` | Standart hücre — high density, low leakage |
| `sky130_fd_sc_hs` | Standart hücre — high speed |
| `sky130_fd_sc_ls` | Standart hücre — low speed |
| `sky130_fd_sc_ms` | Standart hücre — medium speed |
| `sky130_fd_sc_lp` | Standart hücre — low power |
| `sky130_fd_sc_hvl` | Standart hücre — high voltage level shifter |

İsimlendirme mantığı — hocanın videoda açıkladığı kısım — şu şekilde
okunuyor: `sky130` süreç, `fd` kütüphaneyi sağlayan taraf (foundry, yani
SkyWater'ın kendisi; başka sağlayıcılar için farklı kısaltmalar var),
`sc` standart hücre, son ek ise kütüphanenin optimizasyon hedefi.

## 95.4 "163 standart hücre" — doğrulandı ✔

Hoca high density kütüphanesinde 163 standart hücre olduğunu söylüyor.
`google/skywater-pdk-libs-sky130_fd_sc_hd` deposundaki `cells/`
dizininde tam olarak **163 giriş var.** Sayı birebir tutuyor.

Yedi kütüphanenin tamamı için aynı sayım:

| Kütüphane | Hücre tipi | Satır yüksekliği | Site adımı |
|---|---|---|---|
| `sky130_fd_sc_lp` | 186 | — | — |
| `sky130_fd_sc_hd` | **163** | **2,72 µm** | 0,46 µm |
| `sky130_fd_sc_ls` | 154 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_ms` | 151 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_hs` | 150 | 3,33 µm | 0,48 µm |
| `sky130_fd_sc_hdll` | 112 | 2,72 µm | 0,46 µm |
| `sky130_fd_sc_hvl` | 56 | — | — |

Satır yükseklikleri `tech/*.tlef` dosyalarındaki `SITE` tanımlarından
alındı.

Bu tablo hocanın "az yer kaplasın istiyorsak hd seçeriz" sözünü
sayısallaştırıyor: **hd satırları 2,72 µm, hs/ls/ms satırları 3,33 µm.**
Yaklaşık %18 daha kısa satır demek, aynı mantık için yaklaşık %18 daha az
alan demek. `hd` ve `hdll` aynı satır yüksekliğini paylaşıyor — aradaki
fark alan değil, sızıntı akımı.

## 95.5 163 hücre tipi ile 437 hücre arasındaki fark ✔

Burada kitaba yazılması gereken bir incelik var, çünkü ilerideki sentez
raporlarını (Ders 6) okurken kafa karıştırıyor.

163 sayısı **hücre tipi** sayısı — yani ayrı mantık fonksiyonu sayısı.
Her tipin birden çok **sürücü gücü varyantı** var:

```
sky130_fd_sc_hd__nand2_1
sky130_fd_sc_hd__nand2_2
sky130_fd_sc_hd__nand2_4
sky130_fd_sc_hd__nand2_8
```

Fiziksel hücreleri (LEF dosyası olanları) saydığımızda toplam **437**
çıkıyor. Sentez raporunda "437 farklı hücre kullanılabilir" ile "163
farklı fonksiyon var" ifadeleri aynı şeyi söylemiyor; sondaki sayı
sürücü gücüdür ve yerleştirme/zamanlama optimizasyonunda araç bunu
serbestçe değiştirir.

## 95.6 Zamanlama köşeleri ✔

`timing/` dizininde 16 adet `.lib` köşesi var (artı ortak bir `common`
dosyası):

```
tt_025C_1v80   tt_100C_1v80
ff_n40C_1v56   ff_n40C_1v65   ff_n40C_1v76   ff_100C_1v65   ff_100C_1v95
ff_n40C_1v95_ccsnoise
ss_n40C_1v28   ss_n40C_1v35   ss_n40C_1v40   ss_n40C_1v44   ss_n40C_1v76
ss_100C_1v40   ss_100C_1v60   ss_n40C_1v60_ccsnoise
```

Okunuşu: süreç köşesi (`tt` typical, `ff` fast-fast, `ss` slow-slow),
sıcaklık (`n40C` = −40 °C, `025C`, `100C`) ve besleme gerilimi (`1v80`
= 1,8 V). Ders 2'de bu konuya girilmiyor ama Ders 7'de (STA) hangi
köşeye göre analiz yapıldığı kritik olacak; OpenLane varsayılan olarak
`tt_025C_1v80` kullanır.

## 95.7 SRAM meselesi: hoca haklı, ama gerekçe düzeltilmeli ✔

Ders 2'nin en pratik uyarısı şu: çipe hafıza koyacaksanız bunu Verilog'da
dizi tanımlayıp flip-flop'larla yapmayın, hazır SRAM makrosu kullanın —
aksi halde korkunç bir alan israfı olur.

Bu tavsiye doğru ve sektörde standart. Ama iki noktanın düzeltilmesi
gerekiyor, ve düzeltirken ortaya videoda olmayan somut sayılar çıkıyor.

**Düzeltme 1: SRAM makroları temel PDK'nın içinde değil.**

`google/skywater-pdk` deposunda SRAM kütüphanesi yok — Bölüm 95.3'teki on
kütüphanenin hiçbiri SRAM değil. Durum şöyle:

- 6T bit hücresinin kendisi ayrı bir depoda:
  `google/skywater-pdk-libs-sky130_fd_bd_sram`
- Kullanıma hazır SRAM makroları ise OpenRAM ile üretiliyor ve
  `efabless/sky130_sram_macros` deposunda dağıtılıyor
- `open_pdks` bunları kurabiliyor, ama **isteğe bağlı olarak**:
  `--enable-sram-sky130` bayrağı verilmezse kurulmuyor
  (`sky130/Makefile.in`, satır 87–90 ve 590–596)

Yani "PDK'yı kurdum, SRAM makrolarım hazır" doğru değil. Ders 16'da
Caravel'e bir tasarım entegre edilirken bu ayrım işe yarayacak.

**Düzeltme 2: "katbekat" ne kadar? Ölçtüm.**

Karşılaştırmanın hangi düzeyde yapıldığı sonucu tamamen değiştiriyor.

*Bit hücresi düzeyinde — hoca kesinlikle haklı:*

| Hücre | Boyut | Alan |
|---|---|---|
| `sky130_fd_bd_sram__sram_sp_cell` (6T) | 1,200 × 1,580 µm | **1,896 µm²** |
| `sky130_fd_sc_hd__dfxtp_1` (D flip-flop) | 7,360 × 2,720 µm | **20,019 µm²** |

**Oran: 10,6 kat.** Bir biti flip-flop'ta tutmak, 6T hücrede tutmaktan
on kat fazla alan yiyor. "Korkunç israf" nitelemesi yerinde.

*Tam makro düzeyinde — tablo değişiyor:*

| Makro | Alan | Kapasite | Bit başına |
|---|---|---|---|
| `sky130_sram_1kbyte_1rw1r_32x256_8` | 190.720 µm² | 8.192 bit | 23,28 µm² |
| `sky130_sram_2kbyte_1rw1r_32x512_8` | 284.511 µm² | 16.384 bit | 17,37 µm² |

Bit başına 17–23 µm², yani çıplak flip-flop hücresinin (20,02 µm²)
neredeyse aynısı. Sebebi şu:

| Makro | Saf bit dizisi | Dizi verimliliği |
|---|---|---|
| 1 kbyte | 15.532 µm² | **%8,1** |
| 2 kbyte | 31.064 µm² | **%10,9** |

OpenRAM'in ürettiği bu makrolarda alanın **%89–92'si çevre devre**:
adres kod çözücüler, sense amplifier'lar, sürücüler, kontrol mantığı.
Bit dizisinin kendisi makronun onda birinden az.

**Peki karşılaştırma neden yanıltıcı?** Çünkü iki taraf simetrik
sayılmıyor. Flip-flop tarafındaki 20,02 µm² yalnızca saklama hücresi;
512 kelimelik bir dizide o flip-flop'lara erişmek için gereken adres kod
çözücü ve devasa okuma çoklayıcısı (her bit için 512:1) bu sayının içinde
yok. SRAM makrosundaki %89'luk çevre devre, tam da flip-flop tarafında
sayılmayan o mantığın karşılığı. Üstelik flip-flop'lar %100 yoğunlukla
yerleştirilemez; OpenLane'in tipik `PL_TARGET_DENSITY` değeri 0,55–0,70
aralığında (Bölüm 97.5'teki `spm` yapılandırmasında 0,70), bu da etkin
alanı bir kat daha büyütüyor.

**Sonuç:** hocanın tavsiyesi geçerli, ama gerekçe "SRAM makrosu her zaman
katbekat küçüktür" değil. Doğru ifadesi şu: *bit hücresi on kat daha
verimli, dolayısıyla makro büyüdükçe SRAM kazanır; küçük hafızalarda
OpenRAM'in sabit çevre devre maliyeti kazancı yiyebilir.* İki makronun
karşılaştırması bunu doğrudan gösteriyor: 1 kbyte'ta 23,28 µm²/bit,
2 kbyte'ta 17,37 µm²/bit — kapasite iki katına çıkınca bit başına maliyet
%25 düşüyor.

---
