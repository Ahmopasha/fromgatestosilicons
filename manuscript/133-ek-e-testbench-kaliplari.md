# Ek E — Testbench Kalıpları

Kitap boyunca dağınık olarak anlatılan kalıpların tek sayfalık özeti. Kendi testbench'ini yazarken buraya bak.

## İskelet

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_tasarim is
end tb_tasarim;                      -- port YOK, testbench kapalı bir sistemdir

architecture sim of tb_tasarim is

constant c_clkperiod : time := 10 ns;              -- 100 MHz

signal clk    : std_logic := '0';
signal giris  : std_logic_vector(7 downto 0) := (others => '0');
signal cikis  : std_logic_vector(7 downto 0);      -- çıkışa ilk değer VERME

begin

DUT : entity work.tasarim
generic map ( c_clkfreq => 1000 )                  -- simülasyon için ez
port map ( clk => clk, giris_i => giris, cikis_o => cikis );

clk <= not clk after c_clkperiod/2;                -- sonsuz saat

P_STIMULI : process begin
    wait for 100 ns;
    -- test adımları
    assert false report "SIM DONE" severity failure;
end process;

end sim;
```

**Çıkış sinyaline ilk değer verme.** Hem sen hem tasarım sürersen `multiple driven net` alırsın.

**`entity work.tasarim`** yazımı `component` bloğunu gereksiz kılıyor. Seride `component` kullanılıyor ama modern yazım bu.

## Saat üretimi

```vhdl
clk <= not clk after c_clkperiod/2;
```

Tek satır, sonsuz saat. `after` sadece simülasyonda anlamlı, sentezlenmez.

Alternatif (seride kullanılan, aynı işi yapar):

```vhdl
P_CLKGEN : process begin
    clk <= '0';  wait for c_clkperiod/2;
    clk <= '1';  wait for c_clkperiod/2;
end process;
```

## Generic ezme — en önemli kalıp

Gerçek değerlerle simülasyon yapma. 100 MHz'de bir saniyeyi simüle etmek 100 milyon çevrim demek.

```vhdl
generic map ( c_clkfreq => 1000 )         -- 100_000_000 yerine
generic map ( c_baudrate => 10_000_000 )  -- 115_200 yerine (Ders 17)
```

Hoca kendisi de yapıyor. Mantığı test etmek için gerçek hızlara gerek yok.

## Sinyal sürme ve örnekleme

```vhdl
wait until falling_edge(clk);    -- düşen kenarda sür
giris <= x"A3";
wait until falling_edge(clk);    -- bir çevrim geçir
-- yükselen kenarda tasarım örnekledi, çıkış artık geçerli
```

Düşen kenarda sürüp yükselen kenarda örnekletmek setup/hold sorunlarından kaçınmanın en basit yolu.

## Sonlandırma

```vhdl
assert false report "SIM DONE" severity failure;
```

Kaba ama seride hep bu kullanılıyor. Konsolda hata görürsün, normaldir.

Modern alternatif (VHDL-2008):

```vhdl
use std.env.all;
...
finish;
```

Testbench kendini sonlandırmıyorsa komut satırından durdur:

```bash
ghdl -r --std=08 tb_x --stop-time=2ms
```

Ders 15, 26 ve 37'nin testbench'leri böyle — `--stop-time` vermezsen sonsuza koşarlar.

## Self-checking

Gözle dalga formuna bakmayı bırak, testbench doğrulasın:

```vhdl
wait for 20 ns;
assert cikis = beklenen
    report "HATA: toplama yanlis"
    severity error;              -- error: durdurmaz, uyarı basar
```

`severity` seviyeleri: `note` < `warning` < `error` < `failure`. Sadece `failure` simülasyonu durdurur. Test devam etsin ve tüm hataları görsün istiyorsan `error` kullan.

## ⚠ El sıkışma tuzağı

```vhdl
wait until rising_edge(hazir_o);    -- TEHLİKELİ
```

Sinyal sen beklemeye başlamadan **önce** gelip geçmişse sonsuza kadar beklersin. Ders 45'te bunu bizzat yaşadım.

Tasarımın gecikmesi belliyse kenar bekleme, sabit sayıda çevrim bekle:

```vhdl
wait until falling_edge(clk);
wait until falling_edge(clk);       -- 2 çevrim, deterministik
```

## Pulse üretme (Ders 14)

```vhdl
process (clk) begin
if (rising_edge(clk)) then
    tick <= '0';                    -- her çevrim koşulsuz sıfırla
    if (sayac = c_limit-1) then
        tick <= '1';                -- sadece bu çevrimde 1
    end if;
end if;
end process;
```

`else` yazmaya gerek yok. Sinyal tam bir çevrim 1 kalır.

## Kenar yakalama (Ders 12)

```vhdl
onceki <= simdiki;
if (simdiki = '1' and onceki = '0') then
    -- yükselen kenar, tek çevrim
end if;
```

`rising_edge()` sadece saat sinyalleri için. Veri sinyalinin kenarını böyle yakalarsın.

## Dosyadan okuma (Ders 45)

```vhdl
use std.textio.all;
use IEEE.STD_LOGIC_TEXTIO.ALL;
...
P_STIMULI : process
    variable L_RD : line;
    variable V_RD : std_logic_vector(31 downto 0);
    file   F_RD   : text open read_mode  is "girdi.txt";
    variable L_WR : line;
    file   F_WR   : text open write_mode is "cikti.txt";
begin
    while not endfile(F_RD) loop
        readline (F_RD, L_RD);
        hread    (L_RD, V_RD);      -- hex; read = ikilik/tamsayı
        ...
        hwrite    (L_WR, cikis);
        writeline (F_WR, L_WR);
    end loop;
end process;
```

VHDL-2008 gerekiyor (`hread` için). Göreli yol kullan, mutlak yol yazma.

## Zayıf yüksek — `'H'` (Ders 27)

I2C gibi pull-up dirençli hatlarda:

```vhdl
signal SDA : std_logic := 'H';       -- '1' değil
...
wait until SCL = 'H';                -- '1' yazarsan asla gerçekleşmez
```

## Dalga formunda ne görürsen ne demek

| Görüntü | Anlamı |
|---|---|
| `'U'` | Sinyale hiç değer atanmamış — ilk değer ver |
| `'X'` | Birden fazla sürücü çakışıyor — multiple driven net |
| `'Z'` | Yüksek empedans — `inout` hatlarında normal |
| `'H'` / `'L'` | Zayıf 1 / zayıf 0 — pull-up/pull-down |

---
