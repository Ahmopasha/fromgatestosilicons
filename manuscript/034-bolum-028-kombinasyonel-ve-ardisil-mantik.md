# Bölüm 28 — Kombinasyonel ve Ardışıl Mantık

## 28.1 Kombinasyonel tasarım: 2×1 çoklayıcı (multiplexer)

**Video:** https://www.youtube.com/watch?v=QIuXW2lWHmA
**Dosya:** `ders9/mux2x1.vhd`

### Ne öğreniyorsun

Aynı devrenin üç farklı yazım biçimini. Hoca tek dosyada üç mux yapmış, üçü de birebir aynı donanımı üretiyor.

### Yazım 1 — Kapı seviyesi

```vhdl
temp1 <= not (a_i and s1_i);
temp2 <= not ((not s1_i) and b_i);
q1_o  <= not (temp1 and temp2);
```

Üç NAND kapısıyla mux. Doğru ama okunması zor — devre şemasını kafanda kurmadan ne yaptığını anlayamıyorsun. Ara sinyaller (`temp1`, `temp2`) sadece ifadeyi bölmek için var; hoca yorum satırında tek satırlık halini de bırakmış.

**Pratikte bu tarzda kod yazma.** Burada olmasının sebebi öğretici: sentez aracının senin için yaptığı işi bir kez elle görmen.

### Yazım 2 — Koşullu atama

```vhdl
q2_o <= c_i when s2_i = '1' else
        d_i;
```

Aynı devre, tek satır. Okunabilir ve açık.

### Yazım 3 — Process içinde

```vhdl
P_LABEL : process (s3_i, e_i, f_i) begin
    if (s3_i = '1') then
        q3_o <= e_i;
    else
        q3_o <= f_i;
    end if;
end process P_LABEL;
```

Aynı devre, if/else ile. Koşul karmaşıklaştığında (üç dört seviyeli iç içe if) bu biçim öne çıkar.

### Kombinasyonel process'te duyarlılık listesi

Serinin en sinsi tuzağı burada. `process (s3_i, e_i, f_i)` — parantez içi **duyarlılık listesi** (sensitivity list). Simülatöre "bu sinyallerden biri değişince bu bloğu yeniden hesapla" der.

**Kombinasyonel bir process'te, içeride okunan her sinyal listede olmak zorundadır.** Biri eksik kalırsa:

- **Simülasyonda** blok o sinyal değişince tetiklenmez → yanlış sonuç görürsün
- **Sentezde** araç listeyi umursamaz, doğru devreyi kurar → kart doğru çalışır

Sonuç: simülasyon ile donanım farklı davranır. Buna *simulation-synthesis mismatch* denir ve bulması çok zordur, çünkü ikisinden hangisine güveneceğini bilemezsin.

> **VHDL-2008 çözümü:** `process (all)` yaz. Derleyici listeyi kendi doldurur, unutma ihtimalin kalmaz. GHDL'de `--std=08`, Vivado'da dosya özelliklerinden VHDL-2008 seçerek kullanabilirsin. Kombinasyonel process'lerde alışkanlık edin.

Not: bu kural **kombinasyonel** process için. Ardışıl (saat tetiklemeli) process'te listede sadece `clk` — ve varsa asenkron reset — bulunur; Ders 10'da göreceksin.

---

## 28.2 Ardışıl mantık: timer ve counter

**Video:** https://www.youtube.com/watch?v=FtwLot3lbz0
**Dosya:** `ders10/top.vhd`

### Ne öğreniyorsun

Saatle çalışan devreleri. Buradan itibaren seride her şey saat tetiklemeli.

### Kod

```vhdl
generic ( c_clkfreq : integer := 100_000_000 );
port (
clk     : in  std_logic;
sw      : in  std_logic_vector (1 downto 0);
counter : out std_logic_vector (7 downto 0)
);

architecture Behavioral of top is

constant c_timer2seclim  : integer := c_clkfreq*2;
constant c_timer1seclim  : integer := c_clkfreq;
constant c_timer500mslim : integer := c_clkfreq/2;
constant c_timer250mslim : integer := c_clkfreq/4;

signal timer       : integer range 0 to c_timer2seclim := 0;
signal timerlim    : integer range 0 to c_timer2seclim := 0;
signal counter_int : std_logic_vector (7 downto 0) := (others => '0');

begin

timerlim <= c_timer2seclim  when sw = "00" else
            c_timer1seclim  when sw = "01" else
            c_timer500mslim when sw = "10" else
            c_timer250mslim;

process (clk) begin
if (rising_edge(clk)) then
    if (timer >= timerlim-1) then
        counter_int <= counter_int + 1;
        timer       <= 0;
    else
        timer <= timer + 1;
    end if;
end if;
end process;

counter <= counter_int;

end Behavioral;
```

### Açıklama

**`c_clkfreq : integer := 100_000_000`** — NEXYS4 DDR kartındaki osilatör 100 MHz. Yani saat her 10 nanosaniyede bir tik atıyor.

**Zaman sabitleri.** FPGA'de "1 saniye bekle" diye bir komut yoktur. Süre ölçmenin tek yolu saat tikini saymaktır: 1 saniye = 100.000.000 tik. Sabitler generic'ten türetildiği için frekans değişirse tek yeri güncellemen yeter.

**`signal timer : integer range 0 to c_timer2seclim`** — Ders 5'teki kural iş başında. Limit 200.000.000, bunun için 28 bit gerekiyor; `range` sayesinde araç 28 bit üretiyor. `range` olmasaydı 32 bit olurdu.

**`timerlim` — kombinasyonel seçici.** `begin`'den sonra ama process dışında, yani sürekli aktif bir mux. İki switch'in konumuna göre dört süreden birini seçiyor: 2 sn, 1 sn, 500 ms, 250 ms.

**`process (clk)` + `rising_edge(clk)`** — Ardışıl mantığın standart kalıbı. Bu ikisini gördüğün an "burada flip-flop üretiliyor" diye okuyabilirsin. `if` bloğunun içindeki her sinyal ataması bir yazmaca dönüşür.

Duyarlılık listesinde sadece `clk` var — Ders 9'un aksine. Ardışıl process'te doğrusu budur; `timer` veya `timerlim`'i listeye eklemek hataya yol açar.

**Sayma mantığı:**
```vhdl
if (timer >= timerlim-1) then
    counter_int <= counter_int + 1;
    timer <= 0;
else
    timer <= timer + 1;
end if;
```
Her tikte `timer` bir artar; limite varınca sıfırlanır ve `counter` bir artar. `timerlim-1` çünkü sayma sıfırdan başlıyor: 0'dan limit-1'e kadar tam olarak `limit` adet tik eder.

**Reset yok.** `process (clk)` içinde hiçbir reset kontrolü yok; sinyaller `:= 0` ile başlatılıyor. FPGA'de bu çalışır (bitstream yüklenirken yazmaçlar bu değerle doluyor). ASIC'te çalışmaz. Endüstriyel FPGA kodunda da genelde açık bir reset tercih edilir:

```vhdl
process (clk) begin
if (rising_edge(clk)) then
    if (rst = '1') then
        timer <= 0;
        counter_int <= (others => '0');
    elsif (timer >= timerlim-1) then
        ...
```

**`counter <= counter_int;`** — Neden ara sinyal? Çünkü VHDL'de bir `out` portunu **okuyamazsın.** `timer >= timerlim-1` karşılaştırması gibi bir yerde çıkışı okuman gerekiyorsa, iç sinyalde tut ve sonunda porta ata. (VHDL-2008 bu kısıtı kaldırdı ama alışkanlık sürüyor ve taşınabilirlik açısından iyi bir alışkanlık.)

### ⚠ Kartsız çalışırken: bu dersi olduğu gibi simüle etme

Buradaki en önemli pratik uyarı bu. `c_clkfreq = 100_000_000` iken `counter`'ın **bir kez** artmasını görmek için 200 milyon saat çevrimi simüle etmen gerekir. GHDL'de bu dakikalar sürer, Vivado XSim'de daha da uzun. Ekran başında boşuna beklersin.

**Çözüm: generic'i simülasyon için ez.**

```vhdl
DUT : top
generic map ( c_clkfreq => 1000 )   -- 100.000.000 yerine
port map ( clk => clk, sw => sw, counter => counter );
```

Artık "2 saniye" 2000 tik demek, göz açıp kapayıncaya kadar biter ve mantığın doğruluğunu birebir aynı şekilde görürsün. Ders 5'teki `c_is_sim : boolean := false` generic'inin varlık sebebi tam olarak buydu.

Testbench'e saat üretmen de gerekiyor, seride hazır yok. Aşağıdaki dosyayı yazdım ve GHDL 4.1 ile koşturup doğruladım:

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity tb_top10 is
end tb_top10;

architecture sim of tb_top10 is

constant c_clkperiod : time    := 10 ns;    -- 100 MHz
constant c_simfreq   : integer := 1000;     -- 100_000_000 yerine

component top is
generic ( c_clkfreq : integer := 100_000_000 );
port (
clk     : in  std_logic;
sw      : in  std_logic_vector (1 downto 0);
counter : out std_logic_vector (7 downto 0)
);
end component;

signal clk     : std_logic := '0';
signal sw      : std_logic_vector (1 downto 0) := "11";
signal counter : std_logic_vector (7 downto 0);

begin

clk <= not clk after c_clkperiod/2;

DUT : top
generic map ( c_clkfreq => c_simfreq )
port map ( clk => clk, sw => sw, counter => counter );

STIMULI : process begin
    wait for 20 us;
    assert counter /= x"00"
        report "HATA: sayac hic artmadi"
        severity error;
    report "counter simdi = " & integer'image(conv_integer(counter));
    assert false report "SIM DONE" severity failure;
end process;

end sim;
```

Koştur:

```bash
ghdl -a --std=08 -fsynopsys top.vhd tb_top10.vhd
ghdl -e --std=08 -fsynopsys tb_top10
ghdl -r --std=08 -fsynopsys tb_top10 --wave=w.ghw
```

Beklenen çıktı: `counter simdi = 8`.

**Bu sayıyı elle doğrula, alıştırmanın asıl kısmı orası.** `sw = "11"` olduğu için `timerlim = c_simfreq/4 = 250`. Saat periyodu 10 ns, yani 250 tik = 2500 ns = 2,5 µs. 20 µs içinde 20 / 2,5 = 8 artış. Simülatörün verdiği sayı ile senin hesabın tutuyorsa hem kodu hem testbench'i doğru okumuşsun demektir.

`clk <= not clk after c_clkperiod/2;` tek satırı sonsuz saat üretir. `after` yalnızca simülasyonda anlamlıdır, sentezlenmez. Testbench'te `wait` ile process durdurmadığın sürece saat üretimi için bu kalıbı kullan.

`conv_integer` fonksiyonu `std_logic_unsigned` paketinden geliyor — Ders 4'te konuştuğumuz Synopsys paketlerinden. `numeric_std` kullansaydın `to_integer(unsigned(counter))` yazacaktın.

**Bu kalıbı ezberle** — saat üretimi + generic ezme + assert ile doğrulama. Ders 12'den sonraki her simülasyonda üçüne de ihtiyacın olacak.

---
