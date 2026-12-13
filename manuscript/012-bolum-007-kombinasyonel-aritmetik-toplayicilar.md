# Bölüm 7 — Kombinasyonel Aritmetik: Toplayıcılar (Adders)

## 7.1 Yarım Toplayıcı (Half Adder)

Yarım toplayıcı iki 1-bitlik girişi (A, B) toplar; `S` o basamağın toplam bitini, `Cout` bir sonraki basamağa aktarılan eldeyi (carry) verir. Önceki basamaktan gelen elde girişi olmadığı için "yarım" denir.

| A | B | S | Cout |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 1 | 0 |
| 1 | 0 | 1 | 0 |
| 1 | 1 | 0 | 1 |

`S = A'B+AB' = A⊕B`, `Cout = AB` — K-haritasında birleştirilecek komşu 1 olmadığından `A'B+AB'`, çarpımlar toplamı biçiminde zaten en az terimli ifadedir; aynı fonksiyon tek bir XOR ile `A⊕B` olarak da yazılır.

```verilog
module half_adder (input a_i, input b_i, output s_o, output cout_o);
xor G1 (s_o, a_i, b_i);
and G2 (cout_o, a_i, b_i);
endmodule
```

## 7.2 Tam Toplayıcı (Full Adder): Doğruluk Tablosu, Türetme, İki Kod Yaklaşımı

Tam toplayıcı, iki girişe ek olarak önceki basamaktan gelen eldeyi (`Cin`) de toplar; aritmetik olarak `A + B + Cin = 2·Cout + S` eşitliği geçerlidir.

| A | B | Cin | S | Cout |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 | 0 |
| 0 | 1 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 0 | 1 |
| 1 | 1 | 1 | 1 | 1 |

**S ve Cout'un türetilişi** — her ikisi de kanonik minterim toplamından (doğruluk tablosunda ilgili çıkışın 1 olduğu satırlara karşılık gelen minterimlerin VEYA'sı; örneğin S için (A, B, Cin) = (0, 0, 1) satırı `A'B'Cin` terimini verir) başlar; S, Cin'e göre gruplanarak sadeleştirilir:
```
S = A'B'Cin + A'BCin' + AB'Cin' + ABCin
  = Cin'(A'B+AB') + Cin(A'B'+AB)
  = Cin'(A⊕B) + Cin(A⊕B)'          [A'B+AB'=A⊕B; A'B'+AB onun tümleyeni]
  = A⊕B⊕Cin                          [bu tam olarak XOR'un tanımı]

Cout = A'BCin + AB'Cin + ABCin' + ABCin  [Cout = 1 olan satırların minterimleri]
     = AB + ACin + BCin                  [K-haritasında üç örtüşen ikili grup; 3 girdiden en az 2'si 1 → "çoğunluk" fonksiyonu]
```

**Yaklaşım 1 — düz (flat) gate-level, formülü birebir kodla** (`full_adder.v`):
```verilog
module full_adder (input a_i, input b_i, input cin_i, output s_o, output cout_o);
wire and1, and2, and3;
xor G1 (s_o, a_i, b_i, cin_i);        // Verilog'un xor'u >2 girdi kabul eder
and G2 (and1, a_i, b_i);
and G3 (and2, a_i, cin_i);
and G4 (and3, b_i, cin_i);
or  G5 (cout_o, and1, and2, and3);
endmodule
```

**Yaklaşım 2 — hiyerarşik, iki half_adder'dan kur** (`full_adder_hier.v`):
```verilog
module full_adder_hier (input a_i, input b_i, input cin_i, output s_o, output cout_o);
wire ha1_s, ha1_cout, ha2_cout;

half_adder HA1 (.a_i(a_i),  .b_i(b_i),   .s_o(ha1_s), .cout_o(ha1_cout));
half_adder HA2 (.a_i(ha1_s), .b_i(cin_i), .s_o(s_o),   .cout_o(ha2_cout));
or G1 (cout_o, ha2_cout, ha1_cout);
endmodule
```
Fikir: ilk yarım toplayıcı `A` ile `B`'yi toplar; ikincisi bu ara toplamı `Cin` ile toplar; iki yarım toplayıcının elde çıkışlarının OR'u nihai `Cout`'u verir —
klasik "2 yarım toplayıcı + OR" tam toplayıcı inşası.

## 7.3 Hiyerarşik Tasarım ve Port Eşleme

`.port_adı(bağlanacak_sinyal)` sözdizimi (named port connection): noktadan sonraki isim **örneklenen alt modülün kendi port adı** (sabit, değişmez), parantez içindeki ise **üst modülde o porta bağlanan sinyal** — bu, adı serbestçe seçilen bir kablo olabileceği gibi 7.4'teki `.a_i(a_i[0])` örneğindeki gibi bir vektörün tek biti de olabilir. `HA1` örneklemesinde
`.b_i(b_i)` — solundaki `b_i` half_adder'ın portu, sağındaki `b_i` üst
modülün kendi girişi; iki adın aynı olması zorunlu değildir; porta bağlanan sinyale aynı adı vermek yaygın bir adlandırma tercihidir.

## 7.4 Vektörel Girişler: 2-bit Toplayıcı

2 bit ve üzeri bir veriyi `input a0, input a1, ...` diye tek tek tanımlamak, veri genişledikçe port ve bağlantı sayısını artırır. Çözüm **vektör**:
`input [1:0] a_i` — `a_i[0]` ve `a_i[1]` ile tek tek erişilebilen, ama
tek bir isimle taşınabilen 2-bitlik bir veri yolu; `[1:0]` yazımında `a_i[1]` en anlamlı bit (MSB), `a_i[0]` en düşük anlamlı bittir (LSB).

```verilog
module binary_adder_2bit (input [1:0] a_i, input [1:0] b_i, input cin_i,
                           output [1:0] s_o, output cout_o);
wire cout_fa;

full_adder_hier FA1 (.a_i(a_i[0]), .b_i(b_i[0]), .cin_i(cin_i),
                      .s_o(s_o[0]), .cout_o(cout_fa));
full_adder_hier FA2 (.a_i(a_i[1]), .b_i(b_i[1]), .cin_i(cout_fa),
                      .s_o(s_o[1]), .cout_o(cout_o));
endmodule
```
Klasik ripple-carry: FA1 en düşük anlamlı bitleri (`a_i[0]`, `b_i[0]`), FA2 bir üst basamağı toplar; FA1'in `cout_fa`'sı FA2'nin `cin_i`'sine girer. Kaynak kodda iki FA'nın art arda bağlanması, sentez sonrası devrenin kaç LUT'a düşeceğini belirlemez: sentezleyici, ayarlara bağlı olarak hiyerarşiyi düzleştirebilir ve mantığı hedef FPGA'nın LUT'larına (ve varsa elde zincirine — carry chain: FPGA'da eldeyi bir bitten ötekine hızlı aktarmak için ayrılmış özel yol) kendisi eşler. Kaç LUT kullanılacağı çıkış sayısına, her çıkışın bağlı olduğu giriş sayısına ve hedef mimariye bağlıdır; kesin sayı sentez raporundan okunur.

## 7.5 Testbench, Dalga Formu ve Zamanlama Raporu

**Testbench'te `reg` vs `wire` ayrımı:** Bu testbench'te uyartım sinyallerine (`a_i`, `b_i`, `cin_i`) `initial` bloğunda değer atandığı için bunlar `reg` olarak bildirilir; `s_o` ve `cout_o`'yu DUT (Device Under Test) sürdüğü, testbench yalnızca gözlemlediği için bunlar `wire`'dır.

```verilog
`timescale 1ns / 1ps
module tb_binary_adder_2bit;
reg  [1:0] a_i, b_i;
reg        cin_i;
wire [1:0] s_o;
wire       cout_o;

binary_adder_2bit DUT (.a_i(a_i), .b_i(b_i), .cin_i(cin_i),
                        .s_o(s_o), .cout_o(cout_o));

initial begin
    a_i=2'b00; b_i=2'b00; cin_i=1'b0; #10;
    a_i=2'b01; b_i=2'b10; cin_i=1'b1; #10;
    a_i=2'b11; b_i=2'b11; cin_i=1'b1; #10;
    a_i=2'b11; b_i=2'b11; cin_i=1'b0; #10;
    a_i=2'b01; b_i=2'b01; cin_i=1'b1; #10;
    $finish;
end
endmodule
```

Her satırın sonundaki `#10`, o satırdaki uyartımın 10 zaman birimi boyunca girişlerde kalmasını sağlar; son `#10`'un ardından `$finish` simülasyonu bitirir. Birimin gerçek süresi `` `timescale `` yönergesiyle belirlenir; bu testbench'in başındaki `` `timescale 1ns / 1ps `` yönergesiyle bir birim 1 ns olduğundan `#10` 10 ns'ye karşılık gelir.

Beş uyartım için beklenen çıkışlar:

| `a_i` | `b_i` | `cin_i` | `cout_o` | `s_o` |
|---|---|---|---|---|
| 00 | 00 | 0 | 0 | 00 |
| 01 | 10 | 1 | 1 | 00 |
| 11 | 11 | 1 | 1 | 11 |
| 11 | 11 | 0 | 1 | 10 |
| 01 | 01 | 1 | 0 | 11 |

Örneğin ikinci uyartımda 1 + 2 + 1 = 4, ikilik gösterimle `100` olduğundan dalga formunda `cout_o = 1`, `s_o = 00` okunur.

**Dalga formu üretmek** — dalga formu kaydı için testbench'e şu blok eklenir:
```verilog
initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_binary_adder_2bit);
end
```
Bu `initial` bloğu `tb_binary_adder_2bit` modülünün içine, mevcut uyartım `initial` bloğunun yanına eklenir. Derlemeye testbench dosyasının yanında alt modül dosyaları da verilir:
```
iverilog -o sim tb_binary_adder_2bit.v binary_adder_2bit.v full_adder_hier.v half_adder.v
vvp sim
```
Çalıştırma sonunda `dump.vcd` üretilir. VCD, IEEE 1364'te tanımlı düz metin (ASCII) bir dosyadır ve sinyal değişimlerini zaman damgalarıyla kaydeder (dosyanın başındaki `$timescale` satırı kullanılan zaman birimini gösterir); GTKWave ile `gtkwave dump.vcd` komutuyla açılıp görsel olarak incelenir.

Sektörel not: ASIC'te üretimden sonra saptanan bir tasarım hatası yeni bir maske seti ve yeniden üretim gerektirebilir; üretim öncesi doğrulama (verification) bu tür hataları erken yakalamayı amaçlar.

**Zamanlama raporu:** Vivado'nun "Report Timing Summary" raporu, ayrıntısını listelediği yollar için veri yolu gecikmesini (`Data Path Delay`) mantık (hücre/LUT) ve kablo (net/routing) bileşenlerine ayırır; bu iki bileşenin oranı tasarıma, cihaza ve yerleşime göre değişir.

## 7.6 Gerçek Bir Kod Tuzağı: Örtük Kablo Tanımlama (Implicit Net Declaration)

Ders kodundaki `binary_adder_2bit.v` dosyasının özgün sürümünde kablo bildirimi ve iki örnekleme şöyledir:

```verilog
wire cout_fa1;

full_adder_hier FA1 (.a_i(a_i[0]), .b_i(b_i[0]), .cin_i(cin_i),
                      .s_o(s_o[0]), .cout_o(cout_fa));
full_adder_hier FA2 (.a_i(a_i[1]), .b_i(b_i[1]), .cin_i(cout_fa),
                      .s_o(s_o[1]), .cout_o(cout_o));
```

Dosya `wire cout_fa1;` diye bir kablo bildiriyor,
ama iki `full_adder_hier` örneklemesinde de (`.cout_o(cout_fa)` ve
`.cin_i(cout_fa)`) `cout_fa1` değil `cout_fa` kullanılıyor —
**bildirilen ile kullanılan isim uyuşmuyor.**

Devre yine de doğru çalışıyor, çünkü Verilog'da varsayılan ayarda (`` `default_nettype wire ``) bir port bağlantısında geçen, önceden bildirilmemiş bir isim **örtük olarak 1-bitlik bir wire** sayılır.
`cout_fa` her iki yerde de aynı yazıldığı için örtük olarak tek bir
kablo oluşuyor ve doğru bağlanıyor; `cout_fa1` ise bildirilmiş ama hiç
kullanılmamış, ölü kod olarak kalıyor. 7.4'teki kod bu hatayı içermeyen düzeltilmiş hâldir: orada kablo `wire cout_fa;` ile açıkça bildirildiği için örtük kablo oluşmaz.

**Aynı dosya üç farklı sıkılıkta derlendi:** tablodaki üç satırın üçü de yukarıdaki özgün (hatalı) sürüm üzerinde elde edildi.

| Derleme şekli | Sonuç |
|---|---|
| `iverilog binary_adder_2bit.v ...` (düz) | Sessizce derlenir, hiçbir uyarı yok |
| `iverilog -Wimplicit binary_adder_2bit.v ...` | `warning: implicit definition of wire 'cout_fa'` — FA1 örneklemesindeki `.cout_o(cout_fa)` bağlantısını gösterir |
| `` `default_nettype none `` dosyanın başına eklenirse | **Derleme hatası** — `Net cout_fa is not defined in this context` |

Tablodaki iletiler kısaltılmış ve özetlenmiştir; gerçek araç çıktısı bunlara ek olarak dosya:satır önekini ve ağın kapsam yolunu da içerir.

**Ders çıkarımı:** bu örnekte iki yazım tesadüfen birebir eşleşmiş,
zararsız kalmış. Eşleşmeselerdi (örn. FA2'nin `.cin_i` bağlantısında `cout_fa2` yazılsaydı)
varsayılan ayarda **iki ayrı, birbirinden bağımsız** örtük kablo oluşurdu ve Icarus Verilog, tablodaki düz derlemede olduğu gibi, kodu uyarı vermeden kabul ederdi; `cout_fa2` hiçbir yerden sürülmediği için Z (yüksek empedans) değerinde kalır ve FA2'nin toplam çıkışı `s_o[1]` simülasyonda X (bilinmeyen) olurdu; `a_i[1]` ile `b_i[1]` farklı olduğunda `cout_o` da X olurdu (7.5'teki ikinci uyartımda olduğu gibi). Düz derlemede hata böylece gözden kaçar; onu görünür kılan, simülasyon çıktısında ya da dalga formunda beliren bu X değerleridir. `-Wimplicit` bu tür hataları uyarıyla, `` `default_nettype none `` ise derleme hatasıyla yakalar; ikisi de geliştirmenin başından itibaren kullanılabilir. IEEE 1364'e göre net tipi yazılmamış bir port bildirimi de varsayılan net tipinde örtük bir net sayıldığından, `none` etkinken portların net tipi açıkça yazılmalıdır (`input wire a_i`); araçlar bu kuralı farklı katılıkta uygular.

*Kaynak: Mantıksal Devre Tasarımı serisinin Ders 8'i ve hafta 3 slaytları ile github.com/mbaykenar/digital-logic-design deposunun `verilog/week3/` klasöründeki `half_adder.v`, `full_adder.v`, `full_adder_hier.v`, `binary_adder_2bit.v` ve `tb_binary_adder_2bit.v` dosyaları; modüller Icarus Verilog ile derlenip çalıştırıldı, dalga formu ve örtük wire denemeleri kitap için ayrıca yapıldı.*
