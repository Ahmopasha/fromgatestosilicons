# Ek D — VHDL ↔ Verilog köprüsü

Bu kitap iki donanım tanımlama dili kullanır: Kısım I, III ve V'te kod
Verilog'la, Kısım II ve IV'te VHDL'ledir. Bu bir tutarsızlık değildir;
kaynak dersler aynı kavramları farklı serilerde farklı dillerle anlatır.
Bu ek aynı devrenin iki dildeki karşılığını yan yana koyar.

Amaç bir dili öğretmek değil, bir kısımda öğrenilen yapının öbür kısımda
tanınmasını sağlamaktır.

> Bu ekteki tasarımlar derslerdeki örneklerden uyarlanmıştır (lisans için
> Önsöz'e bakın). Ekteki kodlar kitap için GHDL 4.1.0, Icarus Verilog
> 12.0 ve Yosys 0.33 ile çalıştırıldı; testbench'ler kitabın deposunda
> `dogrulama/ekler`, çıktılar `dogrulama/ciktilar/ekler` klasöründedir.

## D.1 Yapı karşılıkları

| Kavram | VHDL | Verilog |
|---|---|---|
| Tasarım birimi | `entity` + `architecture` (ayrı) | `module` (tek) |
| Parametre | `generic ( N : integer := 4 )` | `#(parameter N = 4)` |
| Giriş portu | `port ( a : in std_logic )` | `input wire a` |
| Vektör | `std_logic_vector(N-1 downto 0)` | `wire [N-1:0]` |
| Sürekli atama | `q <= a and b;` (mimarî içinde) | `assign q = a & b;` |
| Kombinasyonel blok | `process(all)` (VHDL-2008) ya da okunan bütün sinyallerin listesi | `always @(*)` |
| Saatli blok | `process(clk)` + `if rising_edge(clk)` | `always @(posedge clk)` |
| Saatli blokta atama | `<=` (sinyal) | `<=` (non-blocking) |
| Hemen etkili atama | `:=` (`variable`) | `=` (blocking) |
| Birleştirme | `a & b` | `{a, b}` |
| Bütün bitleri sıfırlama | `(others => '0')` | `{N{1'b0}}` |
| Sabit | `constant N : integer := 4;` | `localparam N = 4;` |
| Koşullu atama | `q <= x when k = '1' else y;` | `assign q = k ? x : y;` |
| Örnekleme | `u1 : entity work.alt port map (...)` | `alt u1 (...);` |
| İsimli port bağlama | `port map (clk => clk)` | `.clk(clk)` |
| Yorum | `--` | `//` veya `/* */` |
| Blok sonu | `end process;` `end architecture;` | `end` `endmodule` |
| Simülasyonu bitirme | `std.env.finish` (VHDL-2008) | `$finish` |
| Ekrana yazma | `write` + `writeline(output, l)` | `$display` |

## D.2 Aynı devre, iki dil: N-bit sayaç

Örnek; genişlik parametresi, senkron sıfırlama, sayma izni (enable) ve son
değer (terminal count) çıkışı olan bir sayaçtır. Benzer sayaçlar Bölüm 12
ve 51'de Verilog'la, Bölüm 28'de VHDL'le anlatılır.

**VHDL**

```vhdl
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity counter is
  generic ( N : integer := 4 );
  port ( clk : in  std_logic;
         rst : in  std_logic;
         en  : in  std_logic;
         q   : out std_logic_vector(N-1 downto 0);
         tc  : out std_logic );
end entity;

architecture rtl of counter is
  signal cnt : unsigned(N-1 downto 0) := (others => '0');
begin
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        cnt <= (others => '0');
      elsif en = '1' then
        cnt <= cnt + 1;
      end if;
    end if;
  end process;
  q  <= std_logic_vector(cnt);
  tc <= '1' when cnt = (2**N - 1) else '0';
end architecture;
```

**Verilog**

```verilog
module counter #(parameter N = 4)
  ( input  wire         clk,
    input  wire         rst,
    input  wire         en,
    output wire [N-1:0] q,
    output wire         tc );

  reg [N-1:0] cnt = {N{1'b0}};

  always @(posedge clk) begin
    if (rst)      cnt <= {N{1'b0}};
    else if (en)  cnt <= cnt + 1'b1;
  end

  assign q  = cnt;
  assign tc = (cnt == {N{1'b1}}) ? 1'b1 : 1'b0;
endmodule
```

İki kod arasındaki asıl fark çıkış atamasındadır. VHDL'de sayaç `unsigned`
türünde tutulur ve çıkışa verilirken `std_logic_vector`'a **açıkça**
dönüştürülür; Verilog'da `reg [N-1:0]` hem sayı hem bit demeti olarak
kullanılabildiği için böyle bir dönüşüm yoktur. VHDL güçlü tipli bir
dildir, Verilog'un tip denetimi ise gevşektir.

VHDL'deki `2**N - 1` ifadesi `integer` olarak hesaplanır; bu yazım
`N` 30'u geçmediği sürece kullanılabilir. `N = 31` ile çalıştırıldığında
GHDL `overflow in exponentiation` hatasıyla durdu.

## D.3 Aynı FSM, iki dil

Örnek, üç durumlu bir Moore makinesidir: girişte arka arkaya iki saat
kenarında `1` örneklenince çıkış yükselir ve giriş `1` kaldığı sürece
yüksek kalır.

**VHDL — numaralandırılmış tip**

```vhdl
library ieee;
use ieee.std_logic_1164.all;

entity fsm is
  port ( clk, rst, x : in  std_logic;
         y           : out std_logic );
end entity;

architecture rtl of fsm is
  type durum_t is (S0, S1, S2);
  signal durum, sonraki : durum_t;
begin
  process(clk)                       -- 1) durum yazmacı
  begin
    if rising_edge(clk) then
      if rst = '1' then durum <= S0;
      else              durum <= sonraki;
      end if;
    end if;
  end process;

  process(durum, x)                  -- 2) sonraki durum
  begin
    case durum is
      when S0 => if x = '1' then sonraki <= S1; else sonraki <= S0; end if;
      when S1 => if x = '1' then sonraki <= S2; else sonraki <= S0; end if;
      when S2 => if x = '1' then sonraki <= S2; else sonraki <= S0; end if;
    end case;
  end process;

  y <= '1' when durum = S2 else '0'; -- 3) Moore çıkışı
end architecture;
```

**Verilog — `localparam` kodlaması**

```verilog
module fsm (input wire clk, rst, x, output wire y);
  localparam S0 = 2'd0, S1 = 2'd1, S2 = 2'd2;
  reg [1:0] durum, sonraki;

  always @(posedge clk)              // 1) durum yazmacı
    if (rst) durum <= S0;
    else     durum <= sonraki;

  always @(*)                        // 2) sonraki durum
    case (durum)
      S0: sonraki = x ? S1 : S0;
      S1: sonraki = x ? S2 : S0;
      S2: sonraki = x ? S2 : S0;
      default: sonraki = S0;         // yazılmazsa 2'd3 için latch oluşur
    endcase

  assign y = (durum == S2);          // 3) Moore çıkışı
endmodule
```

Üç bloklu şablon (durum yazmacı, sonraki durum, çıkış) iki dilde de
aynıdır ve Bölüm 13'te anlatılır.

Fark `default` satırındadır. VHDL'de `durum_t` yalnızca üç değer alabilir;
`case` deyiminin bütün değerleri kapsaması dilin kuralıdır, eksik bir dal
derleme hatası verir. Verilog'da `durum` iki bitlik bir `reg`'dir ve
`2'd3` değerini de alabilir; bu değer için `sonraki`'ye atama yapılmazsa
eski değerin korunması gerekir ve sentez aracı **istenmeyen bir latch**
üretir. `default` dalı bunu önler. İki durum da denendi: `default` satırı
silinince Yosys `sonraki` için `Latch inferred` iletisi verdi; VHDL'de `S2`
dalı silinince GHDL dosyayı `no choice for S2` hatasıyla reddetti.

## D.4 İki sürümü karşılaştırma

Tasarımlar `counter.vhd` ve `counter.v` adlarıyla, testbench'leri de
`tb_counter.vhd` ve `tb_counter.v` adlarıyla kaydedildiğinde iki dilde
şöyle çalıştırılır (testbench iskeleti Ek E'de, GHDL seçenekleri Ek
F'dedir):

```bash
# VHDL
ghdl -a --std=08 counter.vhd tb_counter.vhd
ghdl -e --std=08 tb_counter
ghdl -r --std=08 tb_counter --stop-time=300ns > vhdl.out

# Verilog
iverilog -o tb_counter.vvp counter.v tb_counter.v
vvp tb_counter.vvp > verilog.out

# karşılaştırma
diff vhdl.out verilog.out
```

FSM için aynı komutlar `counter` yerine `fsm` yazılarak (`fsm.vhd`,
`tb_fsm.vhd`, `fsm.v`, `tb_fsm.v`) kullanılır.

Kitap için yazılan iki testbench aynı girişleri sürer ve her yükselen
kenardan sonra aynı biçimde bir satır yazar. Araçların eklediği iletiler
(dosya adı, zaman, bitiş bildirimi) dışında iki dilin çıktısı aynı çıktı:
sayaçta 40, durum makinesinde 1.012 satırın hepsi tuttu. Sayaç
denemesi sayma izninin kapatılmasını ve sıfırlamayı, durum makinesi
denemesi 1.000 adımlık sözde rastgele bir giriş dizisini de içerir.

`rst = 0`, `en = 1` ve `N = 4` iken sayacın ilk 18 satırından bazıları:

```
cev 0  q=0001 tc=0
cev 14 q=1111 tc=1     ← son değer
cev 15 q=0000 tc=0     ← başa dönüş
cev 17 q=0010 tc=0
```

FSM'ye S0 durumundan başlayarak her çevrimde bir bit olmak üzere
`011011101100` dizisi verildiğinde ilk adımlar (`y`, yükselen kenardan
sonraki değerdir):

```
adim 0 x=0 y=0
adim 1 x=1 y=0
adim 2 x=1 y=1     ← ikinci 1, çıkış yükseldi
adim 3 x=0 y=0
```

## D.5 Aynı görünüp aynı olmayanlar

İki dil arasında kod taşırken sık hata çıkaran noktalardan bazıları aşağıdadır.
Bir bölümü öbür dilde de geçerli kod olarak kalır ve derleyici uyarmaz.

**`reg` yazmaç demek değildir.** Verilog'da `reg`, yordamsal bir blokta
(`always`, `initial`) atanabilen bir değişken türüdür. Kombinasyonel
`always @(*)` içinde bütün yollarda değer alan bir `reg`, sentezde bellek
elemanına dönüşmez. VHDL'de `signal` da tek başına bellek anlamına gelmez.
Yazmaç, saat kenarına bağlı atamadan doğar. Konu Bölüm 9.2'de ayrıntılı
ele alınır.

**`<=` iki dilde tam olarak aynı şey değildir.** VHDL'de `<=` sinyal
atamasıdır; `variable` için `:=` kullanılır. Verilog'da `<=` non-blocking,
`=` blocking atamadır. Verilog'daki yaygın kural saatli blokta `<=`,
kombinasyonel blokta `=` kullanmaktır; VHDL'de sinyallere her iki blokta da
`<=` ile atanır. Ancak bu atama kombinasyonel `process` içinde de hemen
etkili olmaz; aynı çalışmada sinyal okunursa eski değeri görülür.
Verilog'daki `=` gibi ara değer gerekiyorsa `variable` ve `:=` kullanılır.
İki dilde de `<=` ifade içinde "küçük ya da eşit" işlecidir.

**`&` iki dilde farklı işlem yapar.** VHDL'de `&` birleştirmedir
(`"01" & "10"` → `"0110"`). Verilog'da `&` bit düzeyinde VE işlemidir;
birleştirme `{}` ile yapılır. VHDL'den olduğu gibi taşınan bir `a & b`
Verilog'da da derlenir, ama yanlış sonuç verir.

**`posedge` ile `rising_edge` aynı değildir.** `rising_edge(clk)` yalnızca
`'0'`→`'1'` geçişinde doğrudur (zayıf değerler `'L'` ve `'H'` de 0 ve 1
sayılır). Verilog'da `posedge`, `0`→`1` geçişinin yanında `0`→`x`, `0`→`z`,
`x`→`1` ve `z`→`1` geçişlerinde de tetiklenir. Simülasyonun ilk anlarında,
`clk` henüz belirsizken, iki dil bu yüzden farklı davranabilir. Aynı saat
dizisi (belirsiz → `1` → `0` → `x` → `1` → `0` → `z` → `1`) iki dilde de
sürüldüğünde Verilog beş kez tetiklendi, VHDL ise hiç.

**Vektör yönü.** VHDL'de `downto` da `to` da yazılabilir; Verilog'da
karşılıkları `[N-1:0]` ve `[0:N-1]` biçimleridir. İki dilde de soldaki bit
en anlamlı bittir; bu yüzden `(0 to 7)` bildiriminde `v(0)` en anlamlı
bit olur. Aynı genişlikte ama yönleri farklı iki vektör arasındaki atamada
en soldaki bit en soldaki bite gider: sayı değeri korunur, ama aynı indis
iki tarafta farklı bitleri gösterir.
Hata genellikle tek tek bitlere indisle erişirken ortaya çıkar.

**Genişlik uyumu.** Verilog'da atamanın iki yanı farklı genişlikteyse dar
değer genişletilir, geniş değerin üst bitleri kesilir; araç en çok uyarı
verir. VHDL'de atamanın iki yanı aynı uzunlukta olmalıdır, uymazsa derleme
ya da simülasyon hata verir. `numeric_std` toplama işleci farklı
uzunlukta operandları kabul eder; sonuç uzun olanın genişliğindedir ve
elde biti için ayrıca yer açılmaz.

**İlk değer.** VHDL'de başlangıç değeri verilmeyen bir sinyal, tipinin en
soldaki değeriyle başlar: `std_logic` için `'U'`, `integer` için
`integer'left` (yaygın araçlarda −2.147.483.648). Bölüm 92.3'te bunun
simülasyonu sıfırıncı anda durdurması beklenen bir örneği anlatılır.
Verilog'da `reg` `x` ile başlar. Sentezde FPGA yazmaçlarının başlangıç
değeri yapılandırmayla yüklenebilir; ASIC'te böyle bir olanak yoktur ve
başlangıç durumu sıfırlama ile kurulur.

## D.6 Hangi kısımda hangisi

| Kısım | HDL | Not |
|---|---|---|
| I — Mantıksal Devre Tasarımı | Verilog | Kaynak dersin dili |
| II — VHDL ile FPGA Programlama | VHDL | Kaynak dersin dili |
| III — Bilgisayar Mimarisi | Verilog | Ayrıca RISC-V assembly |
| IV — Zynq SoC | VHDL | IP'ler VHDL, sürücüler C |
| V — Çip Tasarımı | Verilog | OpenLane akışının girdisi |

Kısım II ya da IV'ten Kısım V'e geçerken D.1'deki tablo başvuru olarak
kullanılabilir.
