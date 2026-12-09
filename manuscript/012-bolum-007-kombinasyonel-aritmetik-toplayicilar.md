# Bölüm 7 — Kombinasyonel Aritmetik: Toplayıcılar (Adders)

## 7.1 Yarım Toplayıcı (Half Adder)

| A | B | S | Cout |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 1 | 0 |
| 1 | 0 | 1 | 0 |
| 1 | 1 | 0 | 1 |

`S = A'B+AB' = A⊕B`, `Cout = AB` — ikisi de tek adımda K-Map'ten okunur,
sadeleştirmeye gerek yok.

```verilog
module half_adder (input a_i, input b_i, output s_o, output cout_o);
xor G1 (s_o, a_i, b_i);
and G2 (cout_o, a_i, b_i);
endmodule
```

## 7.2 Tam Toplayıcı (Full Adder): Doğruluk Tablosu, Türetme, İki Kod Yaklaşımı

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

**S'nin türetilişi** — canonical SoM'dan başlayıp Cin'e göre gruplayarak:
```
S = A'B'Cin + A'BCin' + AB'Cin' + ABCin
  = Cin'(A'B+AB') + Cin(A'B'+AB)
  = Cin'(A⊕B) + Cin(A⊕B)'          [A'B+AB'=A⊕B; A'B'+AB onun tümleyeni]
  = A⊕B⊕Cin                          [bu tam olarak XOR'un tanımı]

Cout = AB + ACin + BCin              [3 girdiden en az 2'si 1 → "çoğunluk" fonksiyonu]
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
Fikir: ilk yarım toplayıcı `A+B`'yi toplar; ikincisi bu ara toplamla `Cin`'i
toplar; iki yarım toplayıcının carry çıkışlarının OR'u nihai `Cout`'u verir —
klasik "2 yarım toplayıcı + OR" tam toplayıcı inşası.

## 7.3 Hiyerarşik Tasarım ve Port Eşleme

`.port_adı(bağlanacak_kablo)` sözdizimi (named port connection):
noktadan sonraki isim **çağrılan alt modülün kendi port adı** (sabit,
değişmez), parantez içindeki ise **üst modülde o porta bağlanacak
kablonun adı** (istediğiniz gibi seçebilirsiniz). `HA1`in ilk satırında
`.b_i(b_i)` — solundaki `b_i` half_adder'ın portu, sağındaki `b_i` üst
modülün kendi girişi; aynı isim olması tesadüf, zorunlu değil.

*(Videodaki slayt örneğinde port adları `.A(a)`, `.B(b)` gibi daha kısa
seçilmiş olabilir — repodaki gerçek kod `.a_i(...)`, `.cout_o(...)`
kullanıyor; sözdizimi ilkesi ikisinde de birebir aynı.)*

## 7.4 Vektörel Girişler: 2-bit Toplayıcı

2 bit ve üzeri bir veriyi `input a0, input a1, ...` diye tek tek açmak
hem yazımı hem hiyerarşik bağlamayı çıkmaza sokar. Çözüm **vektör**:
`input [1:0] a_i` — `a_i[0]` ve `a_i[1]` ile tek tek erişilebilen, ama
tek bir isimle taşınabilen 2-bitlik bir veri yolu.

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
Klasik ripple-carry: FA1'in `cout_fa`'sı FA2'nin `cin_i`'sine giriyor —
Bölüm 5.2'nin LUT mantığıyla karşılaştırıldığında, burada iki ayrı
kombinasyonel blok (iki FA) art arda bağlanıyor, tek bir dev LUT'a
sığdırılmıyor (girdi sayısı arttıkça sentezleyici otomatik olarak birden
fazla LUT'a bölüyor).

## 7.5 Testbench, Dalga Formu ve Zamanlama Raporu

**Testbench'te `reg` vs `wire` ayrımı:** DUT'a (Device Under Test)
uygulanacak girişler `reg` olmalı — testbench içinde `initial` blokla
zamanla değer *atanacak/sürülecek* bir şey. DUT'un çıkışları ise `wire` —
sadece gözlemlenecek, testbench'in kendisi onlara değer atamaz.

```verilog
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

**Dalga formu üretmek** — Yöntem ve Kaynaklar bölümünde söz verdiğimiz `$dumpfile`/
`$dumpvars` eklemesini burada gerçekten yaptım:
```verilog
initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_binary_adder_2bit);
end
```
Bu iki satırı testbench'in başına ekleyip `iverilog` + `vvp` ile
çalıştırdım — `dump.vcd` başarıyla üretildi (GTKWave ile
`gtkwave dump.vcd` diye açılabilir; bu bir metin/ikili log dosyası
olduğu için üretimi bu ortamda doğrulanabiliyor, görsel incelemesi
GTKWave kurulu bir masaüstünde yapılır).

**Zamanlama raporu (hocanın notu):** Vivado'nun ürettiği "Report Timing
Summary", gecikmenin kabaca %70'inin mantık (kapı) seviyesinde, %30'unun
fiziksel kablo yönlendirmesinde (routing) oluştuğunu gösteriyor — bu
oranlar videoya özgü, slaytta rapor görsel olarak var ama sayı olarak
metne dökülmemiş, doğrulayamadım. Sektörel not: doğrulama (verification)
mühendisi sayısı çoğu çip firmasında tasarımcıdan fazladır — ASIC'te
hatanın maliyeti (kalıp/tape-out) milyon dolar mertebesinde olduğu için.

## 7.6 Gerçek Bir Kod Tuzağı: Örtük Kablo Tanımlama (Implicit Net Declaration)

`binary_adder_2bit.v`'yi satır satır okurken repoda gerçek bir
tutarsızlık buldum: dosya `wire cout_fa1;` diye bir kablo bildiriyor,
ama iki `full_adder_hier` örneklemesinde de (`.cout_o(cout_fa)` ve
`.cin_i(cout_fa)`) `cout_fa1` değil `cout_fa` kullanılıyor —
**bildirilen ile kullanılan isim uyuşmuyor.**

Devre yine de doğru çalışıyor (üstteki 7.4'te zaten `cout_fa` ile
yazdım), çünkü Verilog'da bir port bağlantısında geçen, önceden
bildirilmemiş bir isim **örtük olarak 1-bit'lik bir wire** sayılır.
`cout_fa` her iki yerde de aynı yazıldığı için örtük olarak tek bir
kablo oluşuyor ve doğru bağlanıyor; `cout_fa1` ise bildirilmiş ama hiç
kullanılmamış, ölü kod olarak kalıyor.

**Üç farklı sıkılıkta test ettim, aynı dosya üzerinde:**

| Derleme şekli | Sonuç |
|---|---|
| `iverilog binary_adder_2bit.v ...` (düz) | Sessizce derlenir, hiçbir uyarı yok |
| `iverilog -Wimplicit binary_adder_2bit.v ...` | `warning: implicit definition of wire 'cout_fa'` — satır 40'ı gösterir |
| `` `default_nettype none `` dosyanın başına eklenirse | **Derleme hatası** — `Net cout_fa is not defined in this context` |

**Ders çıkarımı:** bu örnekte iki yazım tesadüfen birebir eşleşmiş,
zararsız kalmış. Eşleşmeselerdi (örn. ikinci yerde `cout_fa2` yazılsaydı)
Verilog **iki ayrı, birbirinden habersiz** örtük kablo oluşturur ve
devre hiçbir hata vermeden sessizce yanlış çalışırdı. `-Wimplicit`
geliştirme sırasında, `` `default_nettype none `` ise üretim/teslim
kodunda önerilir — bu kitaptaki ileri bölümlerde kod örneklerini bu
şekilde derleyip flag'i özellikle belirteceğim.

---

*Bölüm 7 kaynağı: Ders 8, `hafta03.pdf`'in half/tam toplayıcı ve 2-bit
toplayıcı bölümü (doğruluk tabloları, S'nin türetilişi, Cout formülü
slayttan birebir alındı) ve `week3/half_adder.v`, `full_adder.v`,
`full_adder_hier.v`, `binary_adder_2bit.v`, `tb_binary_adder_2bit.v`.
Tüm modüller Icarus Verilog ile derlenip çalıştırıldı. Dalga formu
üretimi ve implicit-wire testleri bu kitap için ayrıca yapıldı — repoda
ya da slaytta yoktu. Zamanlama raporundaki %70/%30 oranı ve "doğrulama
mühendisi" sektör notu tamamen videoya özgü, doğrulanamadı.*

---
