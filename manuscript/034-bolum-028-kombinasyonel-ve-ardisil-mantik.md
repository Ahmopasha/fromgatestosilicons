# Bölüm 28 — Kombinasyonel ve Ardışıl Mantık

## 28.1 Kombinasyonel tasarım: 2×1 çoklayıcı (multiplexer)

**Video:** https://www.youtube.com/watch?v=QIuXW2lWHmA
**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders9/mux2x1.vhd`

### Bu derste

Bu alt bölümde aynı işlevin üç farklı yazım biçimi ele alınır. Kaynak dosyada üç mux bir arada verilmiştir. Üçü de aynı mantık işlevini tanımlar; simülasyonda sekiz girişin hepsinde aynı sonucu verdiler. Sentez araçları tipik olarak her birini aynı yapıya indirger: GHDL ve Yosys 0.33 ile yapılan 7 serisi sentezinde üçü de tek bir LUT3 oldu.

### Yazım 1 — Kapı seviyesi

```vhdl
temp1 <= not (a_i and s1_i);
temp2 <= not ((not s1_i) and b_i);
q1_o  <= not (temp1 and temp2);
```

Üç NAND ve bir evirici (NOT) ile kurulmuş mux. Doğru ama okunması zordur: devre şeması zihinde kurulmadan ne yaptığı anlaşılamaz. Ara sinyaller (`temp1`, `temp2`) yalnızca ifadeyi bölmek içindir; kaynak dosyada aynı işlevin tek satırlık hali de yorum olarak verilmiştir: `q1_o <= not ((not (a_i and s1_i)) and (not ((not s1_i) and b_i)));`

**Pratikte bir mux bu biçimde, tek tek kapılarla yazılmaz.** Burada olmasının sebebi öğreticidir: mux işlevinin temel kapılarla nasıl kurulabileceği bir kez elle görülür.

### Yazım 2 — Koşullu atama

```vhdl
q2_o <= c_i when s2_i = '1' else
        d_i;
```

Aynı işlev, tek satır. Okunabilir ve açık.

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

Aynı işlev, if/else ile. Koşul karmaşıklaştığında (üç dört seviyeli iç içe if) bu biçim öne çıkar.

### Kombinasyonel process'te duyarlılık listesi

Bu kısımdaki önemli bir tuzak buradadır. `process (s3_i, e_i, f_i)` — parantez içi **duyarlılık listesi** (sensitivity list). Simülatöre "bu sinyallerden biri değişince bu bloğu yeniden hesapla" der.

**Kombinasyonel bir process'te, içeride okunan her sinyal listede olmak zorundadır.** Biri eksik kalırsa:

- **Simülasyonda** blok o sinyal değişince tetiklenmez; çıkış eski değerinde kalır ve yanlış sonuç görülür. (GHDL'de `s = '0'` iken `b` 0'dan 1'e çıkarıldığında, listesinde `b` olmayan process'in çıkışı 0'da kaldı; `process (all)` 1 verdi.)
- **Sentezde** araçlar genellikle listeyi dikkate almaz (çoğu yalnızca uyarı verir) ve process'te okunan tüm sinyallere tepki veren kombinasyonel devreyi kurar; eksik sinyal değiştiğinde kart, simülasyonun gösterdiğinden farklı davranabilir.

Bu duruma *simulation-synthesis mismatch* denir. Simülasyon ile kart farklı davrandığı için fark edilmesi güç olabilir; sentez araçlarının eksik duyarlılık listesi uyarıları bu yüzden dikkate alınmalıdır.

> **VHDL-2008 çözümü:** `process (all)` yazılır. Derleyici listeyi kendisi doldurur, sinyal unutma olasılığı kalmaz. GHDL'de `--std=08`, Vivado'da dosya özelliklerinden VHDL-2008 seçilerek kullanılabilir. Kombinasyonel process'lerde alışkanlık haline getirilmesi önerilir.

Not: bu kural **kombinasyonel** process içindir. Ardışıl (saat tetiklemeli) process'te listede sadece `clk` — ve varsa asenkron reset — bulunur; bu konu 28.2'de ele alınır.

---

## 28.2 Ardışıl mantık: timer ve counter

**Video:** https://www.youtube.com/watch?v=FtwLot3lbz0
**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders10/top.vhd`

### Bu derste

Bu alt bölümde saatle çalışan devreler ele alınır. Bu alt bölümden itibaren tasarımların merkezinde saat tetiklemeli mantık yer alır.

### Kod

Aşağıdaki blok bir kesittir: kütüphane bildirimleri ve `entity` sarmalı gösterilmemiştir. Dosyanın tamamı depoda `VHDL_ile_FPGA_PROGRAMLAMA/ders10/top.vhd` olarak bulunur.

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

**`c_clkfreq : integer := 100_000_000`** — Nexys 4 DDR kartındaki osilatör 100 MHz. Yani saat her 10 nanosaniyede bir tik atıyor.

**Zaman sabitleri.** FPGA'da "1 saniye bekle" diye bir komut yoktur. Süre, saat tikleri sayılarak ölçülür: 100 MHz'te 1 saniye = 100.000.000 tik. Sabitler generic'ten türetildiği için frekans değişirse tek bir yerin güncellenmesi yeterlidir.

**`signal timer : integer range 0 to c_timer2seclim`** — Burada integer sinyallere `range` verilerek bit genişliğinin sınırlanması kuralı uygulanır (bkz. Bölüm 26.3). Limit 200.000.000; bu değeri işaretsiz göstermek için 28 bit gerekir. `range` verildiğinde sentez aracı genişliği bu aralığa göre seçer; verilmeseydi `integer` tipik olarak 32 bit olarak sentezlenirdi. GHDL ve Yosys 0.33 ile yapılan sentezde bu modül 36 flip-flop tuttu: 28'i `timer`, 8'i `counter_int`.

**`timerlim` — kombinasyonel seçici.** `begin`'den sonra ama process dışında, yani sürekli aktif bir mux. İki switch'in konumuna göre dört süreden birini seçiyor: 2 s, 1 s, 500 ms, 250 ms.

**`process (clk)` + `rising_edge(clk)`** — Ardışıl mantığın standart kalıbı. Bu ikisi görüldüğünde "burada flip-flop üretiliyor" diye okunabilir. `if rising_edge(clk)` bloğunun içinde atanan her sinyal (burada `timer` ve `counter_int`) bir yazmaç olarak çıkarılır; dallar bu yazmacın bir sonraki değerini belirler.

Duyarlılık listesinde yalnızca `clk` vardır — 28.1'deki kombinasyonel process'in aksine. Ardışıl process'te doğru kalıp budur. Listeye `timer` ya da `timerlim` eklemek işlevsel bir hata doğurmaz, çünkü `rising_edge(clk)` koşulu sağlanmadıkça hiçbir atama yapılmaz. Yine de simülasyonda process'i gereksiz yere uyandırır ve kodu okuyanı yanıltır; bu nedenle listede yalnızca `clk` (ve varsa asenkron reset) tutulur.

**Sayma mantığı:**
```vhdl
if (timer >= timerlim-1) then
    counter_int <= counter_int + 1;
    timer <= 0;
else
    timer <= timer + 1;
end if;
```
`timer` her tikte bir artar; değeri `timerlim-1` iken gelen yükselen kenarda sıfırlanır ve `counter_int` bir artar. Sayma sıfırdan başladığı için `timer` 0, 1, …, `timerlim-1` değerlerini alır; bu tam `timerlim` tik eder ve sayaç her `timerlim` tikte bir artar. `counter_int` 8 bit olduğundan 255'ten sonraki artışta 0'a döner.

**Reset yok.** `process (clk)` içinde hiçbir reset kontrolü yok; sinyaller bildirimlerindeki ilk değerlerle (`timer` için `:= 0`, `counter_int` için `:= (others => '0')`) başlatılıyor. FPGA'da bu, hedef aygıt ilk değerleri destekliyorsa çalışır: SRAM tabanlı FPGA'larda yazmaçlar yapılandırma (bitstream yükleme) sırasında bu değerle dolar. ASIC'te yazmaçların açılış değeri tanımsızdır; `timer` ve `counter_int` gibi bir sonraki değeri kendi önceki değerine bağlı olan yazmaçlar bilinen duruma bir reset ile getirilir. Çalışma sırasında devrenin bilinen bir duruma döndürülmesi gerektiğinde ya da kodun ASIC'e taşınabilir olması istendiğinde açık bir reset eklenir; örneğin entity'ye bir `rst : in std_logic` girişi eklenerek senkron (saate bağlı) reset ile:

```vhdl
process (clk) begin
if (rising_edge(clk)) then
    if (rst = '1') then
        timer <= 0;
        counter_int <= (others => '0');
    elsif (timer >= timerlim-1) then
        ...
```

**`counter <= counter_int;`** — Neden ara sinyal? VHDL-2008 öncesinde `out` modundaki bir port mimari içinde okunamaz. `counter_int <= counter_int + 1;` satırında olduğu gibi çıkışın mevcut değerinin okunması gerektiğinde, değer bir iç sinyalde tutulur ve sonunda porta atanır. (VHDL-2008 bu kısıtı kaldırdı ama alışkanlık sürüyor ve taşınabilirlik açısından iyi bir alışkanlık.)

### ⚠ Kartsız çalışırken: gerçek saat frekansıyla simülasyon çok uzun sürer

`c_clkfreq = 100_000_000` ve `sw = "00"` iken `counter`'ın bir kez artması için 200 milyon saat çevriminin simüle edilmesi gerekir (öteki kiplerde 100, 50 ve 25 milyon). Bu, simülatöre, bilgisayara ve dalga biçimi kaydına bağlı olarak dakikalar alabilir.

**Çözüm: generic simülasyon için ezilir.**

```vhdl
DUT : top
generic map ( c_clkfreq => 1000 )   -- 100.000.000 yerine
port map ( clk => clk, sw => sw, counter => counter );
```

Bu durumda `sw = "00"` kipindeki 2 saniyelik eşik 2000 tike, 10 ns'lik saatle 20 µs'ye iner; simülasyon kısa sürede biter ve sayma ile seçme mantığı aynı biçimde gözlenir. `timer`'ın gerçek frekanstaki bit genişliği ise bu simülasyonla sınanmış olmaz. Bölüm 26.3'teki `c_is_sim : boolean := false` generic'inin varlık sebebi tam olarak buydu.

Testbench'te saat üretimi de gerekir. Depodaki `ders10` klasöründe bu tasarım için bir testbench bulunmaz; aşağıdaki testbench bu kitap için eklenmiş bir örnektir:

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
    report "counter simdi = " & integer'image(conv_integer(counter));
    assert counter = x"08"
        report "HATA: counter 8 olmali"
        severity failure;
    std.env.finish;
end process;

end sim;
```

Yukarıdaki testbench `tb_top10.vhd` adıyla kaydedilir ve depodaki tam `top.vhd` ile aynı klasöre konur. Çalıştırma komutları:

```bash
ghdl -a --std=08 -fsynopsys top.vhd tb_top10.vhd
ghdl -e --std=08 -fsynopsys tb_top10
ghdl -r --std=08 -fsynopsys tb_top10 --wave=w.ghw
```

Kesitte gösterilmeyen bildirimlerde `top.vhd`, `IEEE.STD_LOGIC_UNSIGNED` ve `IEEE.STD_LOGIC_ARITH` paketlerini kullanır; `std_logic_vector` türündeki `counter_int + 1` toplaması `STD_LOGIC_UNSIGNED` sayesinde derlenir. `-fsynopsys`, bu standart dışı Synopsys paketlerinin GHDL'de kullanılabilmesi için hem `top.vhd` hem `tb_top10.vhd` için gereklidir.

GHDL 4.1.0'ın çıktısı:

```
tb_top10.vhd:36:5:@20us:(report note): counter simdi = 8
simulation finished @20us
```

Öteki anahtar konumları da denendi: sayaç `sw = "00"`, `"01"`, `"10"` ve `"11"` iken sırasıyla 2.000, 1.000, 500 ve 250 çevrimde bir arttı ve 255'ten sonra 0'a döndü.

**Bu sayı elle de doğrulanabilir.** `sw = "11"` olduğu için `timerlim = c_simfreq/4 = 250`. Saat periyodu 10 ns, yani 250 tik = 2.500 ns = 2,5 µs. 20 µs içinde 20 / 2,5 = 8 artış. Saat `'0'` ile başladığından ilk yükselen kenar 5 ns'dedir; 8. artış 19.995 ns'de, denetim anından 5 ns önce gerçekleşir. Denetim anı bir saat kenarına bu kadar yakın olduğunda sonuç, saatin başlangıç değeri gibi küçük değişikliklere duyarlıdır. Simülatörün verdiği sayı bu hesapla aynıdır. Testbench yalnızca bu andaki sayaç değerini denetler, tasarımın bütün davranışını doğrulamaz.

`clk <= not clk after c_clkperiod/2;` tek satırı sonsuz saat üretir. `after` yalnızca simülasyonda anlamlıdır, sentezlenmez. Process dışındaki bu eş zamanlı (concurrent) atama, `STIMULI` process'i `wait for 20 us` ile beklerken de saati üretmeyi sürdürür. Saat sonsuza dek olay ürettiğinden simülasyon kendiliğinden bitmez; açıkça sonlandırılması gerekir. Bu testbench'te sonlandırma, VHDL-2008 ile gelen `std.env.finish` ile yapılır; çalıştırma komutlarındaki `--std=08` seçeneği bu yüzden gereklidir.

`conv_integer` fonksiyonu `std_logic_unsigned` paketinden gelir — Bölüm 26.2'de ele alınan Synopsys paketlerinden. `numeric_std` kullanılsaydı `to_integer(unsigned(counter))` yazılacaktı.

**Saat üretimi, generic ezme ve assert ile doğrulama** kalıbı, ilerleyen bölümlerdeki saatli tasarımların simülasyonunda sıkça kullanılır.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 9 ve Ders 10'una dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders9 ve ders10 klasörlerindedir.*
