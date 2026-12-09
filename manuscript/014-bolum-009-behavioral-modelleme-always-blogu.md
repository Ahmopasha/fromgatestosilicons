# Bölüm 9 — Behavioral Modelleme: `always` Bloğu

## 9.1 Neden Behavioral?

Hoca bu dersi IEEE 1364-2005 standart dokümanını bizzat okuyarak açıyor.
Gerekçe: kapı-seviyesi veya dataflow ile küçük devreler rahatça yazılır,
ama binlerce kapıdan oluşan bir işlemciyi kapı kapı çizmek imkânsız
hâle gelir. `always` bloğu, donanımı `if`/`else`/`case` gibi yazılım
algoritmasına benzer bir soyutlamayla tarif etmeyi sağlar — Verilog'un
üçüncü ve en yüksek seviyeli modelleme biçimi.

## 9.2 `reg` Zorunluluğu ve Bir Yanlış Anlaşılma

Prosedürel bir blok (`always`, `initial`) içinde değer atanan her sinyal
**`reg`** tipinde olmalı — `wire` olamaz, bu Verilog'un katı kurallarından
biri.

**Yaygın yanlış anlaşılma:** `reg` yazmak otomatik olarak flip-flop
(bellek) anlamına gelmez. Sadece "bu sinyale bir prosedürel blok içinde
değer atanıyor" demektir. Aşağıda göreceğimiz kombinasyonel `always`
bloklarındaki `reg` çıkışların hiçbiri flip-flop'a sentezlenmiyor — düz
kablo (wire) olarak kalıyorlar. `reg`'in gerçekten bir flip-flop'a
dönüşmesi, saat sinyaline bağlı ardışıl (sequential) bloklarda olacak —
bu konu bir sonraki hafta.

## 9.3 Hassasiyet Listesi: Canlı Bir Hata Gösterimi

Eski stil `always @(a, b)` yazımında, sağ tarafta okunan her sinyalin
parantez içine eklenmesi **gerekir** — biri unutulursa simülasyon ile
gerçek donanım birbirinden sapar (donanımda mandal/latch çıkarımı).
Verilog-2005'in çözümü: `always @(*)`, sentezleyici/simülatörün listeyi
otomatik doldurmasını sağlar.

Bunu soyut bırakmayıp gerçekten kırdım — kasıtlı olarak `b`'yi unutan bir
`always @(a)` bloğu ile doğru yazılmış `always @(*)` bloğunu yan yana
simüle ettim:

```verilog
module buggy_and (input a, input b, output reg out);
    always @(a) begin          // b UNUTULDU
        out = a & b;
    end
endmodule

module fixed_and (input a, input b, output reg out);
    always @(*) begin
        out = a & b;
    end
endmodule
```

```
t=5000   a=1 b=1  ->  buggy_and=1   fixed_and=1   (ikisi de doğru)
t=10000  a=1 b=0  ->  buggy_and=1   fixed_and=0   <<< UYUŞMAZLIK
t=15000  a=0 b=0  ->  buggy_and=0   fixed_and=0   (a değişince yakaladı,
                                                     ama yanlış zamanda)
```

`b` tek başına `0`'a düşünce `fixed_and` anında doğru sonucu (`0`)
veriyor; `buggy_and` ise `b` onun hassasiyet listesinde olmadığı için
**hiç tetiklenmiyor**, eski (`1`) değerde donup kalıyor. Ancak bir süre
sonra `a` da değiştiğinde (bu kez listede olduğu için) yeniden
hesaplanıyor ve tesadüfen doğru değere düşüyor — yani hata her zaman
görünür şekilde patlamıyor, sinsice belirli bir zaman penceresinde yanlış
değer taşıyor. Gerçek bir tasarımda bu, downstream bir modülün tam o
pencerede yanlış veri örneklemesi anlamına gelebilir.

## 9.4 if-else ile Öncelik: Priority Encoder

`if`-`else if` zinciri donanımda **art arda, kademeli** bir yapı
(cascaded mux) çıkarır — en üstteki koşul en hızlı yol, alttakiler
gecikme biriktirir. Bunu göstermenin en net yolu bir **priority
encoder**: birden fazla giriş aynı anda `1` olsa bile en yüksek indeksli
olan kazanır.

*(Bu modül repoda yok — Ders 10'un anlattığı if-else-if öncelik
mantığını somutlaştırmak için bu kitap için yazıldı.)*

```verilog
module priority_encoder_4_2 (input [3:0] d_i, output reg [1:0] y_o);
always @(*) begin
    if (d_i[3] == 1'b1)      y_o = 2'b11;
    else if (d_i[2] == 1'b1) y_o = 2'b10;
    else if (d_i[1] == 1'b1) y_o = 2'b01;
    else                      y_o = 2'b00;
end
endmodule
```

Doğrulama:

| d3 d2 d1 d0 | y | Not |
|---|---|---|
| 0 0 0 0 | 00 | hiçbiri yok |
| 0 0 0 1 | 00 | sadece d0 |
| 0 0 1 1 | 01 | d1 **ve** d0 bir — d1 kazandı |
| 0 1 1 0 | 10 | d2 **ve** d1 bir — d2 kazandı |
| 1 1 1 1 | 11 | hepsi bir — d3 kazandı |

## 9.5 case ile Paralellik: Kod Çözücü

Şartlar birbirini dışlıyorsa (mux/kod çözücü seçim sinyali gibi) `case`
donanımda **paralel** bir yapı çıkarır — her dal aynı gecikmeye sahiptir,
if-else'nin kademeli gecikme birikimi yoktur. `decoder_2_4_behav.v`
gerçek bir örnek:

```verilog
always @(a_i) begin
    case (a_i)
        2'b00   : d = 4'b0001;
        2'b01   : d = 4'b0010;
        2'b10   : d = 4'b0100;
        default : d = 4'b1000;
    endcase
end
```
Kendi testbench'imle çalıştırdım, Bölüm 8.4'teki dataflow (`decoder_2_4.v`)
hâliyle birebir aynı çıkışı veriyor. (Not: bu dosya hâlâ eski stil
`always @(a_i)` kullanıyor, `@(*)` değil — tek girişli olduğu için burada
zararsız, ama Bölüm 9.3'ün uyarısı akılda kalsın.)

## 9.6 Üç Kodlama Stili, Tek Fonksiyon: Kapanış Karşılaştırması

Artık üç modelleme seviyesini de gördük. Repoda hem `half_adder` hem
`mux_2_1`'in üç ayrı hâli var — üçünü aynı testbench'ten geçirdim:

**Yarım Toplayıcı** (gate / assign / behav):

| a | b | Gate-Level | Dataflow (`assign`) | Behavioral (`always`) |
|---|---|---|---|---|
| 0 | 0 | 0,0 | 0,0 | 0,0 |
| 0 | 1 | 1,0 | 1,0 | 1,0 |
| 1 | 0 | 1,0 | 1,0 | 1,0 |
| 1 | 1 | 0,1 | 0,1 | 0,1 |

**2:1 Mux** (gate / assign / behav) — 8 girdinin hepsinde üçü de eşit
çıktı verdi, tek satırda özetlersem: `out = sel ? i1 : i0` neresinde
yazılırsa yazılsın (primitif kapılarla, `assign` ternary ile, ya da
`always @(*)` + `if` ile) FPGA'in gördüğü şey aynı (bkz. Bölüm 5.2, 5.4
— hepsi tek bir LUT'a iner). Fark performansta değil, **yazım
soyutlaması ve büyük tasarımlardaki sürdürülebilirlikte.**

## 9.7 8-bit Toplayıcı/Çıkarıcı ve Ripple-Carry Sınırı

```verilog
module add_sub_8bit (input [7:0] in0_i, input [7:0] in1_i, input op_i,
                      output [7:0] result_o);
reg [7:0] result;
always @(in0_i, in1_i, op_i) begin
    if (op_i == 1'b0) result = in0_i + in1_i;
    else               result = in0_i - in1_i;
end
assign result_o = result;
endmodule
```
Reponun kendi testbench'iyle çalıştırdım, sonra kendi değerlerimle de
sınadım:

| a | b | op | sonuç | |
|---|---|---|---|---|
| 50 | 30 | topla | 80 | beklenen ✓ |
| 50 | 30 | çıkar | 20 | beklenen ✓ |
| 10 | 20 | çıkar | 246 | **−10'un 8-bit işaretsiz sarması** — Bölüm 2.4'ün taşma konusunun canlı örneği |

**Hocanın notu — ölçeklenme sınırı:** `a+b` (ya da art arda bağlanmış
tam toplayıcılar) donanımda **Ripple-Carry Adder** olarak sentezlenir —
Bölüm 7.4'ün 2-bit örneğinin doğal büyümüş hâli. Elde (carry) her
basamaktan tek tek geçtiği için genişlik arttıkça (örn. 64-bit) gecikme
ciddi biçimde büyür. Bilgisayar mimarları bu yüzden **Carry
Look-Ahead** gibi elde bitini önceden hesaplayan, daha karmaşık ama çok
daha hızlı toplayıcı mimarileri kullanır — bu kitabın kapsamı dışında,
ama Bölüm 7'nin toplayıcısının neden "gerçek CPU'lardaki gibi değil, öğretici
bir başlangıç" olduğunu açıklıyor.

---

*Bölüm 9 kaynağı: Ders 10 ve `week4/half_adder_behav.v`,
`mux_2_1_behav.v`, `decoder_2_4_behav.v`, `add_sub_8bit.v` +
`tb_add_sub_8bit.v`. Hassasiyet-listesi hatası, priority encoder modülü
ve üçlü karşılaştırma tabloları bu kitap için yazılıp test edildi —
priority encoder'ın repoda ya da slaytta karşılığı yok, sadece Ders 10'un
sözlü anlattığı if-else önceliği ilkesine dayanıyor. IEEE standardı
alıntısı ve Carry Look-Ahead notu tamamen videoya özgü, doğrulanamadı.*

---
