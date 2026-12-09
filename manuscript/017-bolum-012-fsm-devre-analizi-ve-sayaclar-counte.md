# Bölüm 12 — FSM Devre Analizi ve Sayaçlar (Counters)

## 12.1 Sentez vs Analiz: Tersine Mühendislik

**Sentez (Design):** kelimelerden/isterlerden (requirements) donanıma
gitmek. **Analiz:** bunun tersi — elinizde hazır, açıklamasız bir devre
şeması var, ondan yola çıkıp "bu devre aslında ne yapmak için
tasarlanmış?" sorusuna cevap arıyorsunuz. Saf bir tersine mühendislik
(reverse engineering) egzersizi.

**Hocanın notu — kaynak kitapta bir hata:** Morris Mano'nun kitabından
alınan örnek devre şemasında, Y çıkışıyla ilgili bir tutarsızlık
olduğunu fark ettiğini belirtiyor ve kitaptaki hatayı yok sayıp doğru
mantığa göre çözdüğünü söylüyor — bu yüzden aşağıdaki türetme kitaptaki
şemayla birebir eşleşmeyebilir, doğru olan budur.

## 12.2 Somut Örnek: Devreden Durum Tablosuna

Devreden çıkarılan fonksiyonlar (A, B: durum flip-flop'ları; x: giriş;
y: çıkış):
```
A_next = Ax + Bx = x(A+B)
B_next = A'x
y      = A + B          (sadece duruma bağlı → Moore)
```

Durum tablosu (elle ve Verilog ile iki kere doğruladım, ikisi de
birebir örtüşüyor):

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

4 durum, her biri Moore olduğu için çıkışı duruma yapışık (durumun
"içinde" yazılır, ok üzerinde değil) — Mealy olsaydı çıkış oklarda
(x/y şeklinde) görünecekti.

## 12.3 Hızlı Doldurma Taktiği: Kapı Mantığından Kısayollar

Durum tablosunu teker teker hesaplamak yerine kapı özelliklerini
kullanmak zaman kazandırır: **AND** kapısının bir girişi 0 ise diğerine
bakmaya gerek yok, sonuç kesin 0'dır; **OR** kapısının bir girişi 1 ise
sonuç kesin 1'dir. Yukarıdaki tabloda mesela `A_next=x(A+B)` için
`x=0` olan her satırda diğer hiçbir şeye bakmadan `A_next=0`
yazılabilir — tablonun yarısı saniyeler içinde dolar.

## 12.4 Neden Sayıcıya İhtiyacımız Var?

Bir FPGA saniyede 100 milyon kez (100 MHz) vurur. Saniyede 1 kez yanan
bir LED ya da saniyede 1 işlem yapan bir UART istiyorsanız, bu 100
milyon vuruşu **saymanız ve bölmeniz** gerekir — sayıcı burada bir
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
Çalıştırdım: `00→01→10→11→00→...` doğru sırayla sayıyor (2 bit, 4'te
sarıyor), reset her an (Bölüm 10.5'teki gibi asenkron) anında 0'a
çekiyor.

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
yan yana dizip N-bitlik bir sıfır üretiyor. N=4 ile test ettim: sayaç
15'ten 0'a doğru sarıyor, tam 16 durum (2⁴).

**Küçük bir tutarsızlık notu:** Gemini'nin özetinde taşmayı önlemek
için toplamada `{{N{1'b0)}, 1'b1}` deseninin kullanıldığı yazıyor —
repodaki dosyada bu tam olarak böyle değil; replication sadece resette
(`{N{1'b0}}`) var, artırma satırı düz `count+1`. Bu da zaten doğru
çalışıyor çünkü `count` zaten `[N-1:0]` genişliğinde tanımlı, toplama
otomatik o genişliğe sığdırılıp sarıyor. Slaytta muhtemelen daha
"savunmacı" (explicit width) bir ara adım gösterilmiş olabilir — repo
sadece nihai, sade hâli saklamış. `{{N{1'b0}},1'b1}` ifadesinin kendisi
gayet geçerli Verilog: N-bit sıfır + 1 bitlik `1`, yani (N+1)-bit
genişliğinde açıkça yazılmış bir "1" değeri — amacı, literal genişliği
varsayımlara bırakmamak.

## 12.7 Blocking mı Non-Blocking mi? (Kesin Kural)

Bölüm 11'in sonunda bıraktığımız açık başlık burada netleşiyor —
hocanın kuralı tek cümlede:

> **Kombinasyonel (LUT) devrelerde `=` (blocking), Sequential
> (Flip-Flop) devrelerde `<=` (non-blocking) kullanılır.**

Bazen `=` ile de Vivado doğru sentezleyebilir ama bu iyi mühendislik
sayılmaz — kural istisnasız uygulanmalı. (Bu ayrımın donanımda *neden*
fark yarattığı — blocking'in sıralı, non-blocking'in eşzamanlı
güncellemesi ve bunun kaydırmalı yazmaç gibi devrelerde yol açtığı somut
hatalar — kendi başına bir konu; Ders 11'in önizlediği gibi ayrı ele
alınmayı hak ediyor, ileride bir kaydırmalı yazmaç örneğiyle karşımıza
çıkarsa orada derinleşiriz.)

---

*Bölüm 12 kaynağı: Ders 13, `hafta06.pdf`'in FSM devre analizi bölümü
(A_next/B_next/y formülleri ve tam durum tablosu slayttan birebir
alındı, elle VE Verilog simülasyonuyla çift doğrulandı) ve
`week6/counter_2bit.v`, `counter_param.v` (ikisi de çalıştırıldı,
sayma/sarma/reset davranışı doğrulandı). Sentez/analiz felsefesi,
Morris Mano kitabındaki hata notu, hızlı-doldurma taktiği ve sayıcı
motivasyonu tamamen videoya özgü. `week6/fsm_mealy_1always.v`,
`fsm_mealy_3always.v`, `fsm_mealy_param.v` repoda zaten var ama Ders
13'te henüz kodlanmıyor (ders "sayaç"ta kalıyor, FSM hâlâ kâğıt
üzerinde) — bilerek bu bölüme dahil edilmedi.*

---
