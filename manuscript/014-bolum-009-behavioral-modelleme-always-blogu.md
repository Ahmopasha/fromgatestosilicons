# Bölüm 9 — Behavioral Modelleme: `always` Bloğu

## 9.1 Neden Behavioral?

Kapı seviyesi veya dataflow ile küçük devreler rahatça yazılır, ama binlerce kapıdan oluşan bir işlemciyi kapı kapı çizmek pratik olmaktan çıkar ve hataya çok açık hâle gelir. `always` bloğu, donanımı `if`/`else`/`case` gibi yazılım
algoritmasına benzer bir soyutlamayla tarif etmeyi sağlar — bu kitapta ele alınan üçüncü ve en yüksek seviyeli modelleme biçimi.

## 9.2 `reg` Zorunluluğu ve Bir Yanlış Anlaşılma

Prosedürel bir blok (`always`, `initial`) içinde değer atanan her sinyal bir değişken türünde, pratikte çoğunlukla **`reg`** tipinde olmalı (`integer` gibi başka değişken türleri de vardır) — `wire` (net) olamaz, bu Verilog'un katı kurallarından biri.

**Yaygın yanlış anlaşılma:** `reg` yazmak otomatik olarak flip-flop
(bellek) anlamına gelmez. Sadece "bu sinyale bir prosedürel blok içinde
değer atanıyor" demektir.
Aşağıda göreceğimiz kombinasyonel `always` bloklarındaki `reg` çıkışların hiçbiri flip-flop'a sentezlenmiyor — bellek elemanı içermeyen kombinasyonel mantığın (kapılar ya da LUT'lar) çıkışı olarak sentezleniyorlar.
`reg`'in gerçekten bir flip-flop'a dönüşmesi, saat sinyaline bağlı ardışıl (sequential) bloklarda olacak — bu konu ilerleyen bölümlerde ele alınıyor.

## 9.3 Hassasiyet Listesi: Canlı Bir Hata Gösterimi

Kombinasyonel mantık tarif eden, açık listeli `always @(a, b)` yazımında bloğun okuduğu her giriş sinyalinin (koşul ve seçim ifadelerindekiler dahil) parantez içine eklenmesi **gerekir** — biri unutulursa simülasyon ile gerçek donanım birbirinden sapabilir. Simülatör, listede olmayan bir sinyal değiştiğinde bloğu tetiklemez ve çıkış eski değerini tutar; sentez aracı ise listeyi yok sayıp (çoğu zaman uyarı vererek) düz kombinasyonel mantık üretir — aşağıdaki `buggy_and` için bu bir AND kapısıdır. İstenmeyen latch ise ayrı bir sorundur: kombinasyonel blokta çıkışa bazı yollarda değer atanmamasından (eksik `else`/`default`) doğar.
Verilog-2001 (IEEE 1364-2001) ile gelen çözüm: `always @(*)`, sentezleyici/simülatörün listeyi otomatik doldurmasını sağlar.

Bu durum, kasıtlı olarak `b`'yi unutan bir `always @(a)` bloğu ile doğru yazılmış `always @(*)` bloğu yan yana simüle edilerek gösterildi (t değerleri simülasyon zaman birimi cinsindendir ve yalnızca olayların sırasını göstermek için verilmiştir):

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
**hiç tetiklenmiyor**, eski (`1`) değerde donup kalıyor.
Ancak bir süre sonra `a` da değiştiğinde (bu kez listede olduğu için) yeniden hesaplanıyor ve `b`'nin güncel değerini okuyarak doğru sonuca ulaşıyor — yani hata her zaman görünür şekilde patlamıyor, sinsice belirli bir zaman penceresinde yanlış değer taşıyor.
Gerçek bir projede bu, RTL simülasyonunun sentezlenen donanımı yansıtmaması demektir: simülasyonda sonraki modül o pencerede yanlış veri görür, oysa donanımda böyle bir pencere yoktur; bu yüzden doğrulama sonuçlarına güvenilemez.

## 9.4 if-else ile Öncelik: Priority Encoder

`if`-`else if` zinciri **öncelikli (priority)** mantık tanımlar: ilk doğru koşul kazanır. Optimize edilmemiş hâliyle bu, **art arda, kademeli** bir mux zinciri (cascaded mux) olarak düşünülebilir; uzun zincirlerde alt dallar daha fazla gecikme getirebilir. Küçük fonksiyonlarda ise sentez aracı yapıyı çoğunlukla sadeleştirir. Önceliği göstermenin en net yolu bir **priority
encoder**: birden fazla giriş aynı anda `1` olsa bile en yüksek indeksli
olan kazanır.

*(Bu örnek, if-else-if önceliğini somutlaştırmak için hazırlanmıştır; dersin örnek dosyaları arasında yer almaz.)*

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

Bu sade örnekte `0000` ile `0001` girişleri aynı `00` çıkışını verir; pratikte iki durumu ayırmak için ayrı bir geçerlilik (valid) çıkışı eklenir.

## 9.5 case ile Paralellik: Kod Çözücü

Şartlar birbirini dışlıyorsa (mux/kod çözücü seçim sinyali gibi) sentez aracı `case`'i öncelik zinciri yerine **paralel** bir seçim yapısına (mux ya da kod çözücü) dönüştürebilir; bu durumda dallar arasında if-else zincirindeki gibi bir kademe oluşmaz (gerçek gecikme yine araca ve hedef teknolojiye bağlıdır). `decoder_2_4_behav.v`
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
Ayrı bir testbench ile çalıştırıldığında, dört ikili giriş değerinin hepsinde (`00`, `01`, `10`, `11`) Bölüm 8.4'teki dataflow (`decoder_2_4.v`) hâliyle aynı çıkışı verdiği görüldü. (Not: bu dosya hâlâ açık listeli
`always @(a_i)` kullanıyor, `@(*)` değil — tek girişli olduğu için burada
zararsız, ama Bölüm 9.3'ün uyarısı akılda kalsın.)

## 9.6 Üç Kodlama Stili, Tek Fonksiyon: Kapanış Karşılaştırması

Artık üç modelleme seviyesini de gördük. Dersin örnek dosyaları arasında hem `half_adder`'ın hem `mux_2_1`'in üç ayrı hâli var — üçü de aynı testbench'ten geçirildi:

**Yarım Toplayıcı** (gate / assign / behav; hücreler toplam, elde sırasıyla):

| a | b | Gate-Level | Dataflow (`assign`) | Behavioral (`always`) |
|---|---|---|---|---|
| 0 | 0 | 0,0 | 0,0 | 0,0 |
| 0 | 1 | 1,0 | 1,0 | 1,0 |
| 1 | 0 | 1,0 | 1,0 | 1,0 |
| 1 | 1 | 0,1 | 0,1 | 0,1 |

**2:1 Mux** (gate / assign / behav) — 8 giriş kombinasyonunun hepsinde üçü de aynı çıktıyı verdi. Tek satırda özetlemek gerekirse: `out = sel ? i1 : i0` hangi modelleme stiliyle yazılırsa yazılsın (primitif kapılarla, `assign` ternary ile, ya da `always @(*)` + `if` ile) ikili (0/1) girişlerde işlevsel sonuç aynıdır; üç girişli bu fonksiyon FPGA'da tek bir LUT ile gerçeklenebilir (bkz. Bölüm 5.2, 5.4).
Bu basit örnekte fark performansta değil, **yazım soyutlaması ve büyük tasarımlardaki sürdürülebilirlikte.**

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
Modül, 131.072 giriş birleşiminin tamamında (iki 8 bitlik giriş ve `op_i`) beklenen sonucu verdi. Üç örnek:

| `in0_i` | `in1_i` | `op_i` | `result_o` | Not |
|---|---|---|---|---|
| 50 | 30 | 0 (topla) | 80 | beklenen ✓ |
| 50 | 30 | 1 (çıkar) | 20 | beklenen ✓ |
| 10 | 20 | 1 (çıkar) | 246 | **−10'un 8-bit işaretsiz sarması** — Bölüm 2.4'ün taşma konusunun canlı örneği |

8 bitlik işaretsiz sonuç 0–255 aralığında yorumlandığı için −10, 256 − 10 = 246 olarak görünür; aynı bit örüntüsü (`11110110`) 2'ye tümleyen yorumunda −10'dur.

**Not — ölçeklenme sınırı:** Tam toplayıcıları art arda bağlayarak kurulan yapı bir **Ripple-Carry Adder**'dır — Bölüm 7.4'teki 2-bit örneğin büyümüş hâli. Bu yapıda elde (carry) her basamaktan sırayla geçtiği için gecikme bit genişliğiyle artar. `a+b` yazıldığında ise mimariyi sentez aracı hedef teknolojiye ve zamanlama kısıtlarına göre seçer; FPGA'larda bu çoğunlukla adanmış hızlı elde zinciridir. **Carry Look-Ahead** ise seri elde bağımlılığını azaltan bir yaklaşımdır; Kısım III'te, Bölüm 53.2'de ele alınır. Ripple-carry yapısı, eldenin basamaklar arasında nasıl ilerlediğini açıkça gösterdiği için Bölüm 7'deki toplayıcı öğretici bir başlangıçtır.

*Bu bölüm, Mantıksal Devre Tasarımı serisinin Ders 10'una ve github.com/mbaykenar/digital-logic-design deposunun `verilog/week4/` klasöründeki örnek dosyalara dayanır; hassasiyet listesi ve priority encoder örnekleri bu kitap için hazırlanmıştır.*
