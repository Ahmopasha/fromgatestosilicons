# Bölüm 12 — FSM Devre Analizi ve Sayaçlar (Counters)

## 12.1 Sentez vs Analiz: Tersine Mühendislik

**Sentez (tasarım, design):** kelimelerden/isterlerden (requirements) donanıma
gitmek.
Burada sentez, isterlerden devre tasarlamak anlamındadır; Vivado gibi araçların HDL kodundan mantık elemanları ve flip-flop'lardan oluşan bir devre tanımı (netlist) üretmesine de sentez denir.

**Analiz:** bunun tersi — elinizde hazır, açıklamasız bir devre
şeması var, ondan yola çıkıp "bu devre aslında ne yapmak için
tasarlanmış?" sorusuna cevap arıyorsunuz. Saf bir tersine mühendislik
(reverse engineering) egzersizi.

## 12.2 Somut Örnek: Devreden Durum Tablosuna

İncelenen devrede A ve B, D flip-flop'larıdır; x giriş, y çıkıştır.
D flip-flop'ta sonraki durum D girişine eşittir; bu yüzden `A_next = D_A`, `B_next = D_B`.

Devreden çıkarılan fonksiyonlar:

```
A_next = Ax + Bx = x(A+B)
B_next = A'x
y      = A + B          (sadece duruma bağlı → Moore)
```

Kapı düzeyinde bu denklemler şu bağlantılara karşılık gelir: `D_A` girişini, Ax ve Bx terimlerini üreten iki AND kapısı ile bu iki terimi birleştiren bir OR kapısı sürer; `D_B` girişini, A'nın tümleyeni (A') ile x'i alan bir AND kapısı sürer; y çıkışı ise A ve B'yi alan bir OR kapısından gelir.

Bu örnek devre, M. Morris Mano ve Michael D. Ciletti'nin *Digital Design* kitabındaki benzer bir devre analizi örneğinden uyarlanmıştır.
Bu bölümde çıkış `y = A + B` (Moore) olarak ele alınır; ayrıntılar kitaptaki örnekten farklı olabilir.

Durum tablosu:

| x | A | B | y | A_next | B_next |
|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 | 0 | 0 |
| 0 | 1 | 0 | 1 | 0 | 0 |
| 0 | 1 | 1 | 1 | 0 | 0 |
| 1 | 0 | 0 | 0 | 0 | 1 |
| 1 | 0 | 1 | 1 | 1 | 1 |
| 1 | 1 | 0 | 1 | 1 | 0 |
| 1 | 1 | 1 | 1 | 1 | 0 |

Bundan durum geçiş tablosuna (state diagram'ın metin hâli) geçmek
düz bir okuma:

| Durum (A,B) | x=0 → | x=1 → | y |
|---|---|---|---|
| 00 | 00 (kendine) | 01 | 0 |
| 01 | 00 | 11 | 1 |
| 10 | 00 | 10 (kendine) | 1 |
| 11 | 00 | 10 | 1 |

4 durum var. `y` yalnızca A ve B durum bitlerine bağlı olduğundan makine Moore tipindedir; durum diyagramında çıkış durumun içinde yazılır, ok üzerinde değil. Mealy olsaydı çıkış oklarda (x/y şeklinde) görünecekti.

Tablodan görüldüğü gibi x = 0 makineyi her durumdan 00'a döndürür, x = 1 ise 00 dışındaki bir duruma götürür; dolayısıyla ilk saat kenarından sonra y, x'in bir saat çevrimi gecikmiş hâlidir.

## 12.3 Hızlı Doldurma Taktiği: Kapı Mantığından Kısayollar

Durum tablosunu teker teker hesaplamak yerine kapı özelliklerini
kullanmak zaman kazandırır: **AND** kapısının bir girişi 0 ise diğerine
bakmaya gerek yok, sonuç kesin 0'dır; **OR** kapısının bir girişi 1 ise
sonuç kesin 1'dir. Yukarıdaki tabloda mesela `A_next=x(A+B)` için `x=0` olan dört satırda diğer hiçbir şeye bakmadan `A_next=0` yazılabilir; `B_next=A'x` de x ile AND'lendiği için aynı satırlarda 0 olur.

## 12.4 Neden Sayaca İhtiyacımız Var?

Örneğin 100 MHz'lik bir saatle çalışan bir FPGA tasarımında saat, saniyede 100 milyon çevrim üretir.
Saniyede bir kez yanıp sönen bir LED ya da saniyede bir kez veri gönderen bir UART uygulaması istiyorsanız, bu 100 milyon saat çevrimini **saymanız ve bölmeniz** gerekir — sayaç burada bir
**zamanlayıcı/frekans bölücü** olarak devreye giriyor, "1,2,3 diye
sayan oyuncak" değil.

## 12.5 2-bit Sayaç

```verilog
// counter_2bit.v
module counter_2bit (input clk, input rst_n, output [1:0] count_o);
reg [1:0] count;
always @(posedge clk, negedge rst_n) begin
    if (rst_n == 1'b0) count <= 2'b00;
    else                count <= count + 1;
end
assign count_o = count;
endmodule
```

Simülasyonda sayaç `00→01→10→11→00→...` sırasıyla sayar (2 bit, dört durumdan sonra sarar). `rst_n` 0'a çekildiğinde sayaç saat kenarı beklenmeden sıfırlanır (Bölüm 10.5'teki asenkron reset); reset kaldırıldıktan sonra her yükselen saat kenarında bir artar.

## 12.6 Parametrik Sayaç ve Replication Operatörü

```verilog
// counter_param.v
module counter_param #(parameter N = 8)
    (input clk, input rst_n, output [N-1:0] count_o);
reg [N-1:0] count;
always @(posedge clk, negedge rst_n) begin
    if (rst_n == 1'b0) count <= {N{1'b0}};   // N bitlik sifir
    else                count <= count + 1;
end
assign count_o = count;
endmodule
```

`{N{1'b0}}` **replication (çoğaltma)** operatörü — `1'b0`'ı N kere
yan yana dizip N-bitlik bir sıfır üretiyor. N = 4 için sayaç 0'dan 15'e kadar sayar (16 durum, 2^4^) ve 15'ten sonra doğrudan 0'a sarar.

`count + 1` ifadesindeki boyutsuz `1` en az 32 bitlik bir sabittir; ancak `count` yalnızca N bit tuttuğu için toplamın en düşük N biti saklanır, taşan üst bitler atılır. Bu yüzden sayaç 2^N^ − 1 değerinden sonra kendiliğinden 0'a sarar.

## 12.7 Blocking mı Non-Blocking mi? (Kodlama Kuralı)

Bölüm 10'da ardışıl mantıkta `<=` kullanıldığına değinilmişti. Genel kodlama kuralı tek cümleyle şöyledir:

> **`always` blokları içinde, kombinasyonel mantıkta `=` (blocking), saatli (flip-flop'a sentezlenen) ardışıl mantıkta `<=` (non-blocking) kullanılır.**

Bu, dilin zorunlu kıldığı bir kural değil, yerleşik bir kodlama kuralıdır: atamaların yazım sırasına bağlı beklenmedik davranışları ve simülasyon ile sentezlenen donanım arasındaki uyumsuzlukları önlemeye yardımcı olur. Bu kitaptaki örneklerde hep uygulanır.

Ayrımın neden fark yarattığı — blocking atamaların sırayla, non-blocking atamaların birlikte güncellenmesi — kısa bir kaydırmalı yazmaç örneğinde görülür: saatli bir `always` bloğunda `q1 <= d; q2 <= q1;` yazıldığında önce iki sağ taraf değerlendirilir, `q1` ve `q2` ancak bunun ardından birlikte güncellenir; bu yüzden `q2`, `q1`'in eski değerini alır ve iki kademeli bir kaydırmalı yazmaç elde edilir. Aynı satırlar `q1 = d; q2 = q1;` biçiminde yazılırsa `q1` ikinci satır çalışmadan önce güncellenir; `q2` aynı kenarda doğrudan `d`'yi alır; simülasyonda da sentezlenen devrede de kaydırma gerçekleşmez ve `q1` ve `q2` aynı değeri taşır.

*Kaynak: Mantıksal Devre Tasarımı, Ders 13. Örnek kodlar (counter_2bit.v, counter_param.v): github.com/mbaykenar/digital-logic-design, verilog/week6/.*
