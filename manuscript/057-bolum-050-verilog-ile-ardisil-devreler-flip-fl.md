# Bölüm 50 — Verilog ile Ardışıl Devreler: Flip-Flop ve Yazmaç

Bölüm 49'un tamamı hafızasız devrelerdi: giriş değişir, çıkış değişir,
geçmişin hiçbir izi kalmaz. Bu bölümde devreye **bellek** giriyor.

## 50.1 Ardışıl devre nedir

Slaydın tanımı:

> Çıkış sinyali, giriş sinyallerinin hem o anki hem de geçmiş değerine
> bağlı olan devrelerdir. İçlerinde bellek (memory) birimi bulunur.
> Devredeki belleğin o anki değeri, devrenin **durumu (state)** olarak
> adlandırılır.

Bölüm 49.1'deki benzetmeyi hatırlayın: kombinasyonel devre her zaman aynı
cevabı veren hafızasız bir varlık, ardışıl devre ise durumuna göre
farklı cevap verebilen bir varlıktı. Bu bölümden itibaren ikincisiyle
çalışıyoruz.

Bu, kitabın geri kalanı için dönüm noktası. Bir işlemcinin
*yapabildiği* her şey — program sayacını ilerletmek, yazmaç dosyasında
değer tutmak, buyruğu adım adım yürütmek — durum tutabilmesine
dayanır.

## 50.2 D flip-flop

Slaydın alıntıladığı tanım, ders kitabından ve altını çizmeye değer
biçimde ısrarlı:

> D flip-flop, saatin yükselen kenarında D'yi Q'ya kopyalar ve diğer
> bütün zamanlarda durumunu korur. Bu tanımı ezberleyene kadar tekrar
> okuyun; yeni başlayan sayısal tasarımcıların en sık düştüğü
> hatalardan biri flip-flop'un ne yaptığını unutmaktır.

Verilog'daki en yalın hâli:

```verilog
module dff
(
input  clk,
input  d_i,
output reg q_o
);

always @(posedge clk) begin
    q_o <= d_i;
end

endmodule
```

İki ayrıntı Bölüm 49'dan farklı:

- **`always @(posedge clk)`** — blok artık girişler değiştiğinde değil,
  yalnızca saatin yükselen kenarında tetikleniyor. Bölüm 49.3'teki
  `always@(i0_i or i1_i or sel_i)` ile aradaki fark tam olarak budur:
  orada duyarlılık listesi bütün girişlerdi ve devre birleşikti;
  burada yalnızca saat var ve devre bellekli.
- **`<=` (nonblocking atama)** — ardışıl bloklarda kullanılan atama
  türü. Bölüm 49'deki birleşik bloklarda `=` (blocking) kullanılmıştı.

Slayt düşen kenarla tetiklenen sürümü de veriyor; tek fark
`negedge clk`.

## 50.3 Reset'in dört hâli

Bir flip-flop'un başlangıç değerinin belirli olması gerekir; bunu
sağlayan sinyal reset'tir. Slayt reset'i **iki bağımsız eksende**
sınıflandırıyor ve dört kombinasyonun dördünü de ayrı ayrı kodluyor.

**Birinci eksen — etkin seviye:**

- **Aktif-yüksek (active-high):** sinyal `1` olduğunda sıfırlar.
  Koşul `if (rst)`.
- **Aktif-düşük (active-low):** sinyal `0` olduğunda sıfırlar.
  Koşul `if (!rstn)`.

**İkinci eksen — zamanlama:**

- **Senkron (synchronous):** reset yalnızca saat kenarında etki eder.
  Duyarlılık listesi yalnızca saati içerir.
- **Asenkron (asynchronous):** reset saat beklemeden, anında etki
  eder. Duyarlılık listesine reset de eklenir.

Dört kombinasyon:

| Tip | Duyarlılık listesi | Koşul |
|-----|-------------------|-------|
| Senkron, aktif-yüksek | `@(posedge clk)` | `if (rst)` |
| Senkron, aktif-düşük | `@(posedge clk)` | `if (!rstn)` |
| Asenkron, aktif-yüksek | `@(posedge clk, posedge rst)` | `if (rst)` |
| Asenkron, aktif-düşük | `@(posedge clk, negedge rstn)` | `if (!rstn)` |

Asenkron sürümlerdeki duyarlılık listesine dikkat: aktif-yüksek reset
için `posedge rst`, aktif-düşük için `negedge rstn`. Yani listede
**reset sinyalinin etkin hâle geçtiği kenar** yazılır. Bu, kolayca
gözden kaçan ama sentezi doğrudan etkileyen bir ayrıntıdır.

Depodaki `week4/dff.v` bunlardan birini seçmiş — senkron, aktif-düşük
— ve tipini yorum satırında belirtmiş:

```verilog
// active-low, synchronous reset
always @(posedge clk) begin
    if (!rstn) begin
        q_o <= 0;
    end else begin
        q_o <= d_i;
    end
end
```

Hocanın sözlü olarak eklediği sektör pratiği tam bu satırla ilgili:
ortak çalışılan projelerde reset'in tipi **hem sinyal adında hem yorum
satırında** belli olmalıdır. Aktif-düşükse ada `_n` eki gelir
(`rstn`, `reset_n`), senkron mu asenkron mu olduğu yoruma yazılır.
Aksi hâlde kodu okuyan bir başka mühendis yanlış varsayımla devam
eder.

### Farkı canlı görmek

Senkron ve asenkron reset arasındaki fark, ancak reset saat kenarları
*arasında* verildiğinde ortaya çıkar. Bu kitap için iki flip-flop
yan yana koşturuldu; 50 MHz saat, yükselen kenarlar 10, 30, 50 ns'de:

```
   zaman   clk rst | senkron  asenkron
    15 ns   1   0  |    1        1     (ikisi de d=1 yükledi)
    26 ns   0   1  |    1        0     <-- reset verildi, kenar YOK
    29 ns   0   1  |    1        0
    35 ns   1   1  |    0        0     <-- yükselen kenar geldi
    65 ns   0   0  |    1        1     (reset kalktı, tekrar d=1)
```

t=25 ns'de reset veriliyor, ama bir sonraki yükselen kenar t=30 ns'de.
**Asenkron flip-flop anında sıfırlanıyor; senkron olan beş nanosaniye
boyunca eski değerini koruyor** ve ancak kenar gelince sıfırlanıyor.

Bu beş nanosaniyelik pencere, gerçek tasarımlarda hangisinin
seçileceğini belirleyen şeydir. Asenkron reset saat çalışmıyorken bile
işe yarar — güç açılışında saat henüz kararlı değilken devreyi bilinen
bir duruma sokmanın tek yolu budur. Senkron reset ise zamanlama
analizine daha temiz girer ve saat alanları arasında sorun
çıkarmaz.

## 50.4 N-bitlik yazmaç — ve iki ayrı hata

Flip-flop tek bit tutar. Yazmaç (register), aynı saatle çalışan N
flip-flop'un yan yana dizilmiş hâlidir. Bir işlemcideki yazmaç
dosyasının (Register File) yapı taşı budur; Bölüm 63'te tek çevrimli
işlemciyi kurarken buraya geri döneceğiz.

Slayttaki kod:

```verilog
module register
#(parameter N = 8)
(
input clk,
input rstn,
input [N-1:0] d_i,
output [N-1:0] q_o          // <-- birinci sorun burada
);

always @(posedge clk) begin
    if (!rstn) begin
        q_o <= 0;
    end else begin
        q_o <= d_i;
    end
end

endmodule
```

Bu kod **derlenmiyor:**

```
error: q_o is not a valid l-value in register.
     : q_o is declared here as wire.
```

Sebep Bölüm 49.3'te anlatılmıştı: bir `always` bloğu içinde atama
yapılan sinyalin `reg` tipinde olması gerekir. `output` olarak ilan
edilen bir port varsayılan olarak `wire`'dır, dolayısıyla `q_o <= ...`
geçersizdir. Doğrusu `output reg [N-1:0] q_o`.

**Depoda ne olmuş?** Git geçmişi ilginç bir hikâye anlatıyor. Dosya
depoya ilk eklendiğinde (`cc4d5d4`, "Add week4 Verilog codes") slaytla
birebir aynıydı — `output [N-1:0] q_o`. Daha sonra hoca bir düzeltme
commit'i atmış (`1dbfc32`, "Update yazmaç.v") ve tek satırı
değiştirmiş:

```diff
-output [N-1:0] q_o
+output reg [N-1:0] q_o
```

Yani hatayı fark edip düzeltmiş. Ama depodaki dosya **hâlâ
derlenmiyor**, çünkü ikinci bir hata var ve o hiç düzeltilmemiş:

```verilog
input rstn,          // port adı: rstn
...
    if (!rst) begin  // kullanılan ad: rst
```

`rst` diye bir sinyal tanımlı değil. Icarus'un mesajı:

```
register.v:11: error: Unable to bind wire/reg/memory `rst' in `register'
register.v:11: error: Unable to elaborate condition expression.
Elaboration failed
```

Bu ikinci hata dosyanın ilk hâlinden beri orada; düzeltme commit'inde
gözden kaçmış.

**Üç durumun karşılaştırması** (hepsi bu ortamda derlendi):

| Sürüm | `q_o` tipi | Koşul | Sonuç |
|-------|-----------|-------|-------|
| Slayttaki | `output` | `if (!rstn)` | ✖ `q_o is not a valid l-value` |
| Depodaki | `output reg` | `if (!rst)` | ✖ `Unable to bind ... rst` |
| Düzeltilmiş | `output reg` | `if (!rstn)` | ✔ derleniyor |

Düzeltmesi tek karakter:

```verilog
    if (!rstn) begin
```

> **Bu neden önemli.** Verilog'da bu iki hata da *derleme zamanında*
> yakalanıyor, yani sessizce yanlış davranan bir devre üretmiyorlar.
> Ama ikisi de aynı sınıfa giriyor: **kodun söylediği ile portun
> söylediğinin uyuşmaması.** İkinci hatanın bir düzeltme commit'inden
> sağ çıkmış olması, hocanın 50.3'te anlattığı isimlendirme
> disiplininin neden gerekli olduğunu kendiliğinden gösteriyor.

Aynı deponun `counter.v` ve `shreg.v` dosyaları doğru yazılmış ve
sorunsuz derleniyor; hata yalnızca `register.v`'de.

---

**Bölüm 50 kaynak notu**

- **50.1** — `lecture04.pdf` s.5. Tanım slayttadır.
- **50.2** — s.6. D flip-flop tanımı slaytta İngilizce alıntı olarak
  veriliyor; buradaki çeviri bu kitaba aittir. `posedge`/`negedge`
  sürümleri ve `<=` ile `=` arasındaki fark s.7'nin görselinden
  okundu.
- **50.3** — s.7 (görsel olarak okundu). Dört reset varyantının
  tamamı slayttadır. Tablo bu kitabın düzenlemesidir. Senkron/asenkron
  fark gösterimi bu kitap için yazılıp bu ortamda koşturuldu; slaytta
  ve videoda dalga formu yok. `_n` eki ve yorum satırı disiplini
  **hocanın sözlü anlatımından**.
- **50.4** — s.7 (yazmaç kodu) ve `week4/register.v`. Üç sürümün
  derleme sonuçları bu ortamda üretildi. Git geçmişi
  `github.com/mbaykenar/computer-architecture` deposunun tam
  commit ağacından okundu (`cc4d5d4` ve `1dbfc32`).
- **Kapsam notu.** Ders 7 burada bitiyor. Sayaç, kaydırmalı yazmaç ve
  sonlu durum makineleri (`lecture04.pdf` s.8-13) ile durağan zaman
  analizi (s.14-17) sonraki derslerin konusudur.
- **Kod durumu:** `week4/dff.v` ✔, `week4/register.v` ✖ (düzeltmesi
  yukarıda), `week4/counter.v` ve `shreg.v` ✔ (Bölüm 51'de
  işlendi).

---
