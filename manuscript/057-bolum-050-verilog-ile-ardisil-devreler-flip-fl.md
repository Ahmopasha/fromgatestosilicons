# Bölüm 50 — Verilog ile Ardışıl Devreler: Flip-Flop ve Yazmaç

Bölüm 49'un tamamı hafızasız devrelerdi: giriş değişir, çıkış değişir,
geçmişin hiçbir izi kalmaz. Bu bölümde devreye **bellek** giriyor.

## 50.1 Ardışıl devre nedir

Slaydın tanımı:

> Çıkış sinyali, giriş sinyallerinin hem o anki hem de geçmiş değerine
> bağlı olan devrelerdir. İçlerinde bellek (memory) birimi bulunur.
> Devredeki belleğin o anki değeri, devrenin **durumu (state)** olarak
> adlandırılır.

Bölüm 49.1'deki benzetmeye göre kombinasyonel devre her zaman
aynı cevabı veren hafızasız bir varlık, ardışıl devre ise durumuna göre
farklı cevap verebilen bir varlıktı. Bu bölümden itibaren ikincisi ele
alınır.

Bu, kitabın geri kalanı için dönüm noktası. Bir işlemcinin
program çalıştırabilmesi — program sayacını ilerletmek, yazmaç dosyasında
değer tutmak, buyruğu adım adım yürütmek — durum tutabilmesine
dayanır.

## 50.2 D flip-flop

Slaytta kaynak belirtilmeden verilen ve Harris & Harris'in *Digital
Design and Computer Architecture* kitabındaki tanımla örtüşen alıntı,
altını çizmeye değer biçimde ısrarlı:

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
  orada duyarlılık listesi bütün girişleri içeriyordu ve devre
  kombinasyoneldi; burada listede yalnızca saatin yükselen kenarı
  (`posedge clk`) var ve devre bellekli.
- **`<=` (nonblocking atama)** — ardışıl bloklarda kullanılan atama
  türü. Bölüm 49'daki kombinasyonel bloklarda `=` (blocking) kullanılmıştı.
  `<=` atamalarında sağ taraflar hemen hesaplanır, sol taraflar ise aynı
  zaman adımının sonunda birlikte güncellenir; böylece aynı kenarda
  tetiklenen flip-flop'lar birbirinin eski değerini okur.

Slayt düşen kenarla tetiklenen sürümü de veriyor; tek fark
`negedge clk`.

## 50.3 Reset'in dört hâli

Durum tutan flip-flop'ların çoğunda başlangıç değerinin belirli olması
istenir; bunu sağlamanın yaygın yolu reset sinyalidir. Slayt reset'i **iki bağımsız eksende**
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
(Duyarlılık listesindeki virgül, Bölüm 49.3'teki `or` ile eşdeğerdir;
kenarlardan herhangi biri bloğu tetikler.)

Depodaki `verilog/week4/dff.v` bunlardan birini seçmiş — senkron, aktif-düşük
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
satırında** belli olmalıdır. Aktif-düşükse ada `n` ya da `_n` eki gelir
(`rstn`, `reset_n`), senkron mu asenkron mu olduğu yoruma yazılır.
Aksi hâlde kodu okuyan bir başka mühendis yanlış varsayımla devam
eder.

### Farkı canlı görmek

Saat çalışırken senkron ve asenkron reset arasındaki zamanlama farkı,
reset saat kenarları *arasında* verildiğinde açıkça görülür. Örnekte aktif-yüksek reset
(`rst`) kullanılır ve `d` girişi sürekli 1'dir. `rst` t=25 ns'de
etkinleştirilir ve t=50 ns'deki yükselen kenardan önce kaldırılır; iki
flip-flop da 50 ns kenarında yeniden 1 yükler. İki flip-flop aynı
girişlerle yan yana çalıştırıldığında koda göre beklenen değerler
şöyledir (50 MHz saat, yükselen kenarlar 10, 30, 50 ns'de):

```
   zaman   clk rst | senkron  asenkron
    15 ns   1   0  |    1        1     (ikisi de d=1 yükledi)
    26 ns   0   1  |    1        0     <-- reset verildi, kenar YOK
    29 ns   0   1  |    1        0
    35 ns   1   1  |    0        0     <-- yükselen kenar geldi
    65 ns   0   0  |    1        1     (reset kalktı, ikisi de yeniden 1 yükledi)
```

Reset verildikten sonraki ilk yükselen kenar t=30 ns'de.
**Asenkron flip-flop anında sıfırlanıyor; senkron olan beş nanosaniye
boyunca eski değerini koruyor** ve ancak kenar gelince sıfırlanıyor.

Bu gecikme örnekte 5 ns'dir; reset bir sonraki yükselen kenara kadar
etkin tutulduğu sürece en fazla bir saat periyodu olur. İki kenar
arasında verilip kaldırılan bir reset darbesini senkron flip-flop hiç
görmez. Hangi türün seçileceği ise saatin her zaman çalışıp
çalışmadığına, hedef teknolojiye ve zamanlama gereksinimlerine bağlıdır.
Asenkron reset saat çalışmıyorken de etki eder; bu yüzden güç
açılışında, saat henüz kararlı değilken devreyi bilinen bir duruma
sokmak için sık kullanılan bir yöntemdir. Asenkron reset'in
etkinleşmesi saatten bağımsızdır; ancak kaldırıldığı an saat kenarına
çok yakın olmamalıdır ve bu da zamanlama analizinde denetlenir.
Senkron reset ise sıradan bir
veri girişi gibi setup süresi ve hold süresi denetimlerine girer; ancak
etki etmesi için saatin çalışıyor olması gerekir. Başka bir saat
alanından gelen reset, türü ne olursa olsun hedef saat alanına
senkronlanmalıdır.

## 50.4 N-bitlik yazmaç — ve iki ayrı hata

Flip-flop tek bit tutar. Yazmaç (register), aynı saatle çalışan N
flip-flop'un yan yana dizilmiş hâlidir. Bir işlemcideki yazmaç
dosyası (Register File) da işlevsel olarak böyle N-bitlik yazmaçlardan
oluşan bir dizidir; Bölüm 63'te tek çevrimli işlemci kurulurken bu
yapıya geri dönülür.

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

Bu kod **derlenmez.** Icarus Verilog'un bu durumda vermesi beklenen
ileti şu biçimdedir:

```
error: q_o is not a valid l-value in register.
     : q_o is declared here as wire.
```

Sebep Bölüm 49.3'te anlatılmıştı: bir `always` bloğu içinde atama
yapılan sinyalin net (`wire`) değil, değişken tipinde olması gerekir;
burada kullanılan tip `reg`'dir. `output` olarak ilan
edilen bir port varsayılan olarak `wire`'dır, dolayısıyla `q_o <= ...`
geçersizdir. Doğrusu `output reg [N-1:0] q_o`.

**Depoda ne olmuş?** Git geçmişi ilginç bir hikâye anlatıyor.
`verilog/week4/register.v` depoya ilk eklendiğinde (`cc4d5d4`, "Add
week4 Verilog codes") port bildirimi slayttakiyle aynıydı
(`output [N-1:0] q_o`), ancak koşulda `rstn` yerine `rst` yazılmıştı.
Daha sonra hoca bir düzeltme commit'i atmış (`1dbfc32`, "Update
register.v") ve tek satırı değiştirmiş:

```diff
-output [N-1:0] q_o
+output reg [N-1:0] q_o
```

Yani hatayı fark edip düzeltmiş. Ama depodaki dosya bu hâliyle de
**derlenmez**, çünkü ikinci bir hata var ve o hiç düzeltilmemiş:

```verilog
input rstn,          // port adı: rstn
...
    if (!rst) begin  // kullanılan ad: rst
```

`rst` diye bir sinyal tanımlı değil. Icarus Verilog'un bu durumda
vermesi beklenen ileti şu biçimdedir:

```
register.v:11: error: Unable to bind wire/reg/memory `rst' in `register'
register.v:11: error: Unable to elaborate condition expression.
Elaboration failed
```

Bu ikinci hata dosyanın ilk hâlinden beri orada; düzeltme commit'inde
gözden kaçmış.

**Üç durumun karşılaştırması** (koda göre beklenen derleme sonucu):

| Sürüm | `q_o` bildirimi | Koşul | Sonuç |
|-------|-----------|-------|-------|
| Slayttaki | `output` | `if (!rstn)` | ✖ `q_o is not a valid l-value` |
| Depodaki | `output reg` | `if (!rst)` | ✖ `Unable to bind ... rst` |
| Düzeltilmiş | `output reg` | `if (!rstn)` | ✔ derlenir |

Düzeltmesi tek karakter:

```verilog
    if (!rstn) begin
```

> **Bu neden önemli.** Verilog'da bu iki hata da *derleme zamanında*
> yakalanıyor, yani sessizce yanlış davranan bir devre üretmiyorlar.
> Ama ikisi de aynı sınıfa giriyor: **kodun söylediği ile portun
> söylediğinin uyuşmaması.** İkinci hatanın bir düzeltmeden sonra
> da kalmış olması, her değişikliğin ardından kodun yeniden derlenmesi
> gerektiğini gösterir.

`verilog/week4/` klasöründeki `counter.v` ve `shreg.v` dosyalarında bu
tür bir port/ad uyuşmazlığı yoktur; ikisi Bölüm 51'de ele alınır.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin
7. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture
deposunun lecture_notes/ klasöründeki lecture04.pdf ders notundan, kodlar
aynı deponun verilog/week4 klasöründendir.*
