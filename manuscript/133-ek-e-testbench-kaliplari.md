# Ek E — Testbench Kalıpları

Kitapta dağınık olarak anlatılan VHDL testbench kalıplarının kısa özeti. Ayrıntılar için, gösterildiği yerlerde ilgili bölüme bakılabilir. E.1, E.2, E.4–E.11'deki kalıplar küçük bir örnek tasarımla GHDL 4.1.0'da çalıştırıldı ve burada anlatıldığı gibi davrandı (`dogrulama/ekler`).

## E.1 İskelet

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_tasarim is
end tb_tasarim;                      -- port yok: testbench en üst birimdir

architecture sim of tb_tasarim is

constant c_clkperiod : time := 10 ns;              -- 100 MHz

signal clk    : std_logic := '0';
signal giris  : std_logic_vector(7 downto 0) := (others => '0');
signal cikis  : std_logic_vector(7 downto 0);      -- ilk değer gerekmez

begin

DUT : entity work.tasarim
generic map ( c_clkfreq => 1000 )                  -- simülasyon için küçük değer
port map ( clk => clk, giris_i => giris, cikis_o => cikis );

clk <= not clk after c_clkperiod/2;                -- saat

P_STIMULI : process begin
    wait for 100 ns;
    -- test adımları
    assert false report "SIM DONE" severity failure;
end process;

end sim;
```

**Çıkış sinyaline ilk değer verilmez.** Bildirimdeki ilk değer (`:=`) bir sürücü oluşturmaz, bu yüzden hata da değildir; ama gereksizdir. Porta bağlı bir sinyalin değerini tasarım belirler: port sürülmüyorsa sinyal `'U'` görünür ve eksiklik fark edilir (Bölüm 27.2). İlk değer yalnızca bağlantısı unutulmuş bir sinyalde görünür kalır ve bu eksikliği gizleyebilir. Testbench içinden bu sinyale atama yapılması ise ikinci bir sürücü oluşturur.

**`entity work.tasarim`** yazımı `component` bildirimini gereksiz kılar. Seride `component` kullanılır; iki yazım da geçerlidir.

## E.2 Saat üretimi

```vhdl
clk <= not clk after c_clkperiod/2;
```

Bu satır simülasyon boyunca süren bir saat üretir; çalışması için `clk` sinyaline ilk değer verilmiş olmalıdır. `after` yalnızca simülasyonda anlamlıdır; sentezde yok sayılır.

Seride kullanılan yazım aynı işi yapar:

```vhdl
P_CLKGEN : process begin
    clk <= '0';  wait for c_clkperiod/2;
    clk <= '1';  wait for c_clkperiod/2;
end process;
```

## E.3 Generic değerini küçültmek

Zamanı sayaçla ölçen bir tasarımın gerçek değerlerle simülasyonu çok uzun sürebilir: 100 MHz'de bir saniye 100 milyon saat çevrimidir. Sayaç sınırını belirleyen generic, testbench'te sınırı küçültecek yönde değiştirilir: saat frekansı küçültülür, baud hızı büyütülür:

```vhdl
generic map ( c_clkfreq => 1000 )         -- 100_000_000 yerine
generic map ( c_baudrate => 10_000_000 )  -- 115_200 yerine (Bölüm 31.2)
```

Tasarımın yapısı aynı kalır; değişen, sayaç sınırları ve bunlardan türetilen değerlerdir. Küçük değer, türetilen sınırlar 1'den büyük kalacak biçimde seçilir (E.8); gerçek değere özgü sorunlar (sayaç genişliği, bölme yuvarlaması) bu simülasyonda görülmez.

## E.4 Sinyal sürme ve örnekleme

```vhdl
wait until falling_edge(clk);    -- düşen kenarda sürülür
giris <= x"A3";
wait until falling_edge(clk);    -- bir çevrim geçer
-- aradaki yükselen kenarda tasarım girişi örnekledi;
-- tek çevrimlik tasarımda çıkış artık okunabilir
```

Girişler düşen kenarda değiştirildiğinde, tasarımın yükselen kenarda örneklediği değer kararlıdır ve dalga formunda hangi kenarın hangi değeri aldığı açıkça görülür.

## E.5 Sonlandırma

```vhdl
assert false report "SIM DONE" severity failure;
```

Seride kullanılan yöntem budur. Simülatör bunu hata olarak bildirir; `SIM DONE` iletisi görülüyorsa bu beklenen durumdur.

VHDL-2008'de hata bildirmeden bitirmek için `std.env` paketi kullanılır:

```vhdl
use std.env.all;
...
finish;
```

Kendini sonlandırmayan bir testbench, GHDL'de süre sınırıyla durdurulur:

```bash
ghdl -r --std=08 tb_x --stop-time=2ms
```

Saat sinyali sürekli değiştiği için, sonlandırma satırı ve süre sınırı olmayan bir simülasyon kendiliğinden bitmez.

## E.6 Kendini denetleyen testbench

Sonuç dalga formunda gözle aranmak yerine testbench'e denetletilir (Bölüm 27.2):

```vhdl
wait for 20 ns;
assert cikis = beklenen
    report "HATA: toplama yanlis"
    severity error;
```

`severity` düzeyleri `note`, `warning`, `error` ve `failure`'dır. GHDL varsayılan ayarda yalnızca `failure` düzeyinde durur (`--assert-level` ile değiştirilebilir); bu yüzden `error` kullanılırsa test sürer ve bütün hatalar tek çalıştırmada görülür.

## E.7 ⚠ El sıkışma tuzağı

```vhdl
wait until rising_edge(hazir_o);    -- dikkat
```

Sinyal, bekleme başlamadan **önce** yükselmişse bu satır o kenarı kaçırır. Sinyal yeniden yükselmezse process burada takılı kalır: saat işlemeyi sürdürür, ama test adımları ilerlemez; yeniden yükselirse satır sonraki işlemin kenarını yakalar (Bölüm 30.1). Beklemenin olası yükselişten önce başlaması gerekir.

Tasarımın gecikmesi biliniyorsa sabit sayıda çevrim beklenebilir:

```vhdl
wait until falling_edge(clk);
wait until falling_edge(clk);       -- düşen kenardan başlandıysa 2 çevrim
```

## E.8 Tek çevrimlik darbe

```vhdl
process (clk) begin
if (rising_edge(clk)) then
    tick <= '0';                    -- her çevrimde varsayılan değer
    if (sayac = c_limit-1) then
        sayac <= 0;
        tick  <= '1';               -- yalnızca bu çevrimde 1
    else
        sayac <= sayac + 1;
    end if;
end if;
end process;
```

`tick` için ayrıca `else` dalı yazmak gerekmez: aynı process'te sonra gelen atama öncekinin yerini alır. `c_limit` 1'den büyükken darbe tam bir çevrim sürer (Bölüm 29.4).

## E.9 Kenar yakalama

```vhdl
if (rising_edge(clk)) then
    onceki <= simdiki;
    if (simdiki = '1' and onceki = '0') then
        -- yükselen kenar: bu koşul tek çevrim sağlanır
    end if;
end if;
```

Tasarım kodunda `rising_edge()` yalnızca saat sinyalleri için kullanılır; veri sinyalinin kenarı böyle, saatle örneklenerek yakalanır (Bölüm 29.2). `simdiki` başka bir saat alanından ya da dışarıdan geliyorsa önce senkronizatörden geçirilir (Bölüm 37.1).

## E.10 Dosyadan okuma

```vhdl
use std.textio.all;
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
        hread    (L_RD, V_RD);      -- onaltılık; read ikilik okur
        ...
        hwrite    (L_WR, cikis);
        writeline (F_WR, L_WR);
    end loop;
    wait;                       -- yalnızca bu process durur; sonlandırma için E.5
end process;
```

VHDL-2008'de `hread` ve `hwrite`, `std_logic_1164` paketinin içindedir; daha eski standartlarda `IEEE.STD_LOGIC_TEXTIO` paketi gerekir. Dosya yolu göreli yazılır; GHDL göreli yolu `ghdl -r` komutunun verildiği dizine göre çözer (Bölüm 30.1).

## E.11 Zayıf yüksek: `'H'`

I2C gibi pull-up dirençli hatlarda boştaki hat zayıf 1 değerini alır (Bölüm 35.3):

```vhdl
signal SDA : std_logic := 'H';
signal SCL : std_logic := 'H';
...
SDA <= 'H';                          -- pull-up modeli: sürekli zayıf 1
SCL <= 'H';                          -- SCL için de aynı model
...
wait until SCL = 'H';                -- hat yalnızca pull-up ile yükseliyorsa '1' koşulu sağlanmaz
```

`to_x01(SCL) = '1'` karşılaştırması `'1'` ve `'H'` değerlerinin ikisini de kabul eder; hattı `'1'` ile süren bir sürücü olduğunda da çalışır.

## E.12 Dalga formundaki özel değerler

| Görüntü | Olası anlamı |
|---|---|
| `'U'` | Sinyale henüz değer atanmamış: ilk değer, sıfırlama ya da bağlantı eksik; ya da kaynağındaki bir `'U'` yayılıyor |
| `'X'` | Sürücüler çelişiyor ya da girişteki bir belirsizlik yayılıyor |
| `'Z'` | Yüksek empedans: sürücüler `'Z'` vererek hattı bırakmış; `inout` hatlarında olağandır |
| `'H'` / `'L'` | Zayıf 1 / zayıf 0: pull-up ya da pull-down |
