# Ek D — VHDL ↔ Verilog köprüsü

Bu kitap iki donanım tanımlama dili kullanır. Bölüm 93–96 ve III Verilog'la,
Bölüm 97–100 VHDL'le ilerler. Bu bir tutarsızlık değil, kaynak derslerin
gerçekliği: aynı hoca aynı kavramları iki farklı seride iki farklı dille
anlatıyor. Ayrı kitaplarda bu bir kusurdu; birleşik kitapta fırsata
dönüşüyor, çünkü aynı devrenin iki dildeki karşılığını yan yana koymak
mümkün.

Bu ekin amacı bir dili öğretmek değil. Amaç şu: bir kısımda öğrendiğin
yapıyı diğer kısımda tanıyabilmen.

> **Bu ekteki bütün kod çalıştırıldı.** İki tasarım da iki dilde yazıldı,
> GHDL 4.1.0 ve Icarus Verilog 12.0 ile simüle edildi ve çıktıları
> **satır satır karşılaştırıldı**. Komutlar ve sonuçlar D.4'te.

---

## D.1 Yapı karşılıkları

| Kavram | VHDL | Verilog |
|---|---|---|
| Tasarım birimi | `entity` + `architecture` (ayrı) | `module` (tek) |
| Parametre | `generic ( N : integer := 4 )` | `#(parameter N = 4)` |
| Giriş portu | `port ( a : in std_logic )` | `input wire a` |
| Vektör | `std_logic_vector(N-1 downto 0)` | `wire [N-1:0]` |
| Sürekli atama | `q <= a and b;` (mimarî içinde) | `assign q = a & b;` |
| Kombinasyonel blok | `process(a, b)` | `always @(*)` |
| Saatli blok | `process(clk)` + `if rising_edge(clk)` | `always @(posedge clk)` |
| Sinyal ataması | `<=` | `<=` (non-blocking) |
| Değişken ataması | `:=` (`variable`) | `=` (blocking) |
| Birleştirme | `a & b` | `{a, b}` |
| Yineleme | `(others => '0')` | `{N{1'b0}}` |
| Sabit | `constant N : integer := 4;` | `localparam N = 4;` |
| Koşullu ifade | `x when k else y` | `k ? x : y` |
| Örnekleme | `u1 : entity work.alt port map (...)` | `alt u1 (...);` |
| İsimli port bağlama | `port map (clk => clk)` | `.clk(clk)` |
| Yorum | `--` | `//` veya `/* */` |
| Blok sonu | `end process;` `end architecture;` | `end` `endmodule` |
| Simülasyon durdurma | `wait;` / `std.env.finish` | `$finish` |
| Ekrana yazma | `write` + `writeline(output, l)` | `$display` |

---

## D.2 Aynı devre, iki dil: N-bit sayaç

Genel parametre, senkron sıfırlama, yetkilendirme ve terminal sayım
çıkışı. Bölüm 93–96'da Verilog'la, Bölüm 97–100'de VHDL'le karşına çıkan yapının
tam karşılığı.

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

Dikkat edilecek tek asimetri son iki satırda. VHDL'de sayaç `unsigned`
tutulur ve çıkışa verilirken `std_logic_vector`'a **açıkça** dönüştürülür;
Verilog'da `reg [N-1:0]` hem sayı hem bit demeti olarak davrandığı için
böyle bir dönüşüm yoktur. Bu, iki dil arasındaki en temel felsefe farkının
görünür hâli: VHDL katı tipli, Verilog gevşek.

---

## D.3 Aynı FSM, iki dil

Üç durumlu Moore makinesi: girişte arka arkaya iki `1` görünce çıkış
yükselir ve giriş `1` kaldığı sürece yüksek kalır.

**VHDL — numaralandırılmış tip**

```vhdl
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
      default: sonraki = S0;         // ← Verilog'da zorunlu, VHDL'de gereksiz
    endcase

  assign y = (durum == S2);          // 3) Moore çıkışı
endmodule
```

Üç bloklu şablon (durum yazmacı / sonraki durum / çıkış) iki dilde de
aynıdır; Bölüm 13 ve Bölüm 29'da anlatılan yapının ta kendisi.

Aradaki fark `default` satırında. VHDL'de `durum_t` yalnızca üç değer
alabilir, `case` bunların üçünü de kapsar ve derleyici kapsamın tam
olduğunu bilir. Verilog'da `durum` iki bitlik bir `reg`'dir, yani `2'd3`
değerini de alabilir; o durumu yazmazsan sentez aracı `sonraki`'yi
korumak zorunda kalır ve **istemediğin bir latch üretir**. VHDL'nin katı
tipliliği burada bir güvenlik ağı sağlıyor.

---

## D.4 Doğrulama

Dört dosya da bu kitap için yazıldı ve çalıştırıldı.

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

Sayaç testi 18 saat çevrimi izler. Her iki simülatörün ürettiği 18 satır
**birebir aynıdır**; tek fark Icarus'un eklediği `$finish` bildirimidir.
İlk ve son satırlar:

```
cev 0  q=0001 tc=0
cev 14 q=1111 tc=1     ← terminal sayım
cev 15 q=0000 tc=0     ← sarma
cev 17 q=0010 tc=0
```

FSM testi `011011101100` dizisini uygular. Çıktı yine iki dilde birebir
aynı; `y` yalnızca arka arkaya iki `1`'den sonra yükseliyor:

```
adim 1 x=1 y=0
adim 2 x=1 y=1     ← ikinci 1, çıkış yükseldi
adim 3 x=0 y=0
```

---

## D.5 Aynı görünüp aynı olmayanlar

Köprüyü geçerken asıl tehlike bunlar. Hepsi iki dilde de yasal koddur,
yani derleyici seni uyarmaz.

**`reg` yazmaç demek değildir.** Verilog'da `reg`, "bir `always` bloğunda
atanır" demektir; kombinasyonel `always @(*)` içinde atanan `reg` düpedüz
tel olur. VHDL'de `signal` da aynı şekilde bellek anlamına gelmez. Bellek,
saatli blokta atama yapmaktan doğar. Bölüm 9.2 bu yanlış anlaşılmayı
ayrıntısıyla ele alıyor.

**`<=` iki dilde aynı şey değildir.** VHDL'de `<=` sinyal atamasıdır ve
`variable` için `:=` kullanılır. Verilog'da `<=` non-blocking, `=`
blocking atamadır. Kural şudur: saatli blokta `<=`, kombinasyonel blokta
`=` (Verilog) — VHDL'de sinyalle çalışıyorsan zaten hep `<=`.

**`&` iki dilde birbirinin tam tersidir.** VHDL'de `&` birleştirmedir
(`"01" & "10"` → `"0110"`). Verilog'da `&` bit düzeyinde AND'dir;
birleştirme `{}` ile yapılır. İki dil arasında kod taşırken en sessiz
hata kaynağı budur.

**`posedge` ile `rising_edge` aynı değildir.** `rising_edge(clk)` yalnızca
`'0'`→`'1'` geçişinde doğrudur. Verilog'un `posedge`'i `x`→`1` ve `z`→`1`
geçişlerinde de tetiklenir. Simülasyonun ilk anlarında, `clk` henüz
tanımsızken, iki dil farklı davranabilir.

**Vektör yönü serbesttir ama karışır.** VHDL'de hem `downto` hem `to`
yasaldır; `to` kullanılan bir vektörde `v(0)` en anlamlı bittir. Verilog'da
`[N-1:0]` yerine `[0:N-1]` yazmak aynı sonucu doğurur. Karışık yönlü iki
vektörü birbirine atadığında derleyici ses çıkarmaz, bitler ters gider.

**Genişlik uyumu.** Verilog dar operandı sessizce genişletir; VHDL
`numeric_std` ile çalışırken genişlikler tutmazsa hata verir. Verilog'un
bu esnekliği yazmayı kolaylaştırır, hata bulmayı zorlaştırır.

**İlk değer.** VHDL'de bir `std_logic` sinyalin varsayılan başlangıcı
`'U'`, `integer`'ınki ise `integer'left` yani çok büyük bir negatif
sayıdır — Bölüm 92.3'te anlatılan gerçek bir çökme bu yüzden yaşandı.
Verilog'da `reg` `x` ile başlar. İkisinde de sentezde başlangıç değerine
güvenmek yerine sıfırlama devresi kurulur.

---

## D.6 Hangi kısımda hangisi

| Kısım | Dil | Neden |
|---|---|---|
| I — Mantıksal Devre | Verilog | Kaynak ders Verilog kullanıyor |
| II — VHDL ile FPGA | VHDL | Kaynak ders VHDL kullanıyor |
| III — Bilgisayar Mimarisi | Verilog | Bölüm 93–96 ile aynı çizgide |
| IV — Zynq SoC | VHDL + C | Özel IP VHDL, sürücü C |
| V — Çip Tasarımı | Verilog | OpenLane akışının girdisi |

Pratik sonuç: **FPGA tarafında iki dil de yaşıyor, ASIC tarafında ağırlık
Verilog'da.** Kısım V'e geçtiğinde OpenLane'e verdiğin RTL Verilog
olacak. Bölüm 97–100'de VHDL öğrendiysen, D.1'deki tabloyu yanına al.
