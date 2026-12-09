# Bölüm 27 — Hiyerarşi ve Doğrulama

## 27.1 Hiyerarşik tasarım: N-bit toplayıcı

**Video:** https://www.youtube.com/watch?v=Vwq4C9wLrDo
**Dosya:** `ders6/` — `half_adder.vhd`, `full_adder.vhd`, `nbit_adder.vhd`, `top.vhd`

### Ne öğreniyorsun

Küçük modüllerden büyük modül kurmayı. Serinin en önemli yapısal dersi: buradaki `component` / `port map` kalıbını anladığın an geri kalan 40 dersin iskeletini anlamış olursun.

### Hiyerarşi

```
top                  ← karta bakan katman (switch'ler, LED'ler)
 └─ nbit_adder       ← N tane full_adder'ı zincirler
     └─ full_adder   ← 2 half_adder + 1 OR kapısı
         └─ half_adder  ← 1 XOR + 1 AND
```

### Katman 1 — `half_adder.vhd`

```vhdl
architecture Behavioral of half_adder is
begin
sum_o   <= A_i xor B_i;
carry_o <= A_i and B_i;
end Behavioral;
```

İki bit topla: toplam XOR, elde AND. `begin` ile `end` arasındaki iki satır **eşzamanlı** (concurrent) — sırayla çalışmıyorlar, ikisi de sürekli olarak devrede duran birer kapı. VHDL'de en temel zihinsel kaymayı burada yapman gerekiyor: bu satırlar komut değil, **kablo tarifi**.

Küçük bir not: portlar `a_i` küçük harfle tanımlı, gövdede `A_i` yazılmış. VHDL büyük/küçük harf duyarsızdır, sorun değil — ama tutarsızlık.

### Katman 2 — `full_adder.vhd`

```vhdl
architecture Behavioral of full_adder is

component half_adder is
port (
a_i : in std_logic;  b_i : in std_logic;
sum_o : out std_logic;  carry_o : out std_logic
);
end component half_adder;

signal first_sum    : std_logic := '0';
signal first_carry  : std_logic := '0';
signal second_carry : std_logic := '0';

begin

first_half_adder : half_adder
port map(
a_i => a_i,  b_i => b_i,
sum_o => first_sum,  carry_o => first_carry
);

second_half_adder : half_adder
port map(
a_i => first_sum,  b_i => carry_i,
sum_o => sum_o,  carry_o => second_carry
);

carry_o <= first_carry or second_carry;

end Behavioral;
```

**`component ... end component`** — "Böyle bir modül var, portları bunlar" beyanı. `half_adder`'ın port listesini **birebir** tekrar yazmak zorundasın. Bir harf tutmazsa hata alırsın ve mesaj genelde işaret etmez.

> Modern VHDL'de bu tekrara gerek yok. Doğrudan yazabilirsin:
> ```vhdl
> first_half_adder : entity work.half_adder
> port map( a_i => a_i, ... );
> ```
> Component bloğu tamamen düşer. Seride bu kullanılmıyor ama kendi kodunda tercih et.

**`first_half_adder : half_adder`** — Soldaki etiket **örnek adı** (instance name), sağdaki modül adı. İki farklı `half_adder` örneği = iki ayrı fiziksel devre. Yazılımdaki "fonksiyonu iki kez çağırmak" gibi değil; **iki kez lehimlemek** gibi.

**`port map`** — netlist. `=>` solunda modülün kendi port adı, sağında ona bağladığın sinyal. İlk half_adder `a_i` ve `b_i`'yi toplar; ikincisi bu sonucu gelen elde ile toplar. Klasik tam toplayıcı.

**`carry_o <= first_carry or second_carry;`** — İki eldeden herhangi biri varsa dışarı elde var. `or` doğru: ikisi aynı anda '1' olamaz.

### Katman 3 — `nbit_adder.vhd`

```vhdl
generic ( N : integer := 4 );

signal temp : std_logic_vector (N downto 0) := (others => '0');

begin

temp(0) <= carry_i;
carry_o <= temp(N);

FULL_ADDER_GEN: for k in 0 to N-1 generate
    full_adder_k : full_adder
    port map(
    a_i => a_i(k),  b_i => b_i(k),
    carry_i => temp(k),
    sum_o => sum_o(k),  carry_o => temp(k+1)
    );
end generate;
```

Serinin ilk gerçekten zarif kod parçası.

**`for ... generate`** — Bu bir döngü **değil**. Çalışma zamanında hiçbir şey dönmüyor. Sentez aracı bunu açıp N tane yan yana `full_adder` üretiyor. Fiziksel olarak N adet ayrı devre oluşuyor, hepsi aynı anda çalışıyor.

**`temp` neden N+1 bit?** Elde zinciri için. `temp(0)` dışarıdan gelen elde, `temp(k+1)` k'ıncı toplayıcının çıkardığı elde ve k+1'incinin girdisi, `temp(N)` en sondaki elde. N tane toplayıcı için N+1 elde noktası gerekir.

**`(others => '0')`** — "Kalan tüm bitlere 0". Genişlikten bağımsız yazmanın standart yolu; `N` değişince kod bozulmaz.

**Bu tasarımın zayıf noktası** — ismi *ripple carry* (dalgalanan elde). Elde en alt bitten en üst bite sırayla ilerlemek zorunda. N büyüdükçe gecikme doğrusal artar, maksimum saat frekansın düşer. Ders 34'te boru hattı ile bu sorunun çözümünü göreceksin. Şimdiden aklında tut; o dersi bu bilgiyle izlemek çok farklı.

### Katman 4 — `top.vhd`

```vhdl
port (
SW   : in  std_logic_vector (15 downto 0);
BTNL : in  std_logic;
LED  : out std_logic_vector (8 downto 0)
);
...
nbit_adder_i : nbit_adder
generic map( N => N )
port map(
a_i     => SW(7 downto 0),
b_i     => SW(15 downto 8),
carry_i => BTNL,
sum_o   => LED(7 downto 0),
carry_o => LED(8)
);
```

`top` katmanı hiç mantık içermiyor — sadece kart pinlerini tasarıma bağlıyor. `SW`, `BTNL`, `LED` isimleri `.xdc` dosyasındaki isimlerle eşleşmek zorunda; adlandırma özgür değil.

**Bu ayrım kartsız çalışırken senin lehine.** `nbit_adder` ve altı tamamen karttan bağımsız; `top` ise sadece bir bağlantı katmanı. Testbench'ini `top` yerine doğrudan `nbit_adder`'a yazabilirsin, hiçbir şey kaybetmezsin. Serideki neredeyse her derste bu ayrım korunmuş.

**`generic map( N => N )`** — Soldaki `nbit_adder`'ın generic'i, sağdaki `top`'un generic'i. `top`'ta N=8, dolayısıyla 8-bit toplayıcı üretilir; `nbit_adder.vhd` içindeki `:= 4` sadece varsayılan, override ediliyor.

---

## 27.2 Testbench ve simülasyon

**Video:** https://www.youtube.com/watch?v=L6oYg3yUfdk
**Dosya:** `ders7/tb_top.vhd`

### Ne öğreniyorsun

**Kartsız bir öğrenci için serinin en kritik dersi bu.** Buradan sonra her tasarımı kendi başına doğrulayabilirsin.

### Kod

```vhdl
entity tb_top is
generic ( N : integer := 8 );
end tb_top;

architecture Behavioral of tb_top is

component top is
generic ( N : integer := 8 );
port (
SW : in std_logic_vector (15 downto 0);
BTNL : in std_logic;
LED : out std_logic_vector (8 downto 0)
);
end component;

signal SW   : std_logic_vector (15 downto 0) := (others => '0');
signal BTNL : std_logic := '0';
signal LED  : std_logic_vector (8 downto 0);

begin

DUT : top
generic map ( N => N )
port map ( SW => SW, BTNL => BTNL, LED => LED );

STIMULI : process begin

SW   <= x"0000";
BTNL <= '0';
wait for 20 ns;

SW   <= x"1234";
BTNL <= '1';
wait for 20 ns;

for i in 0 to 255 loop
    SW(7 downto 0)  <= SW(7 downto 0) + 1;
    SW(15 downto 8) <= SW(15 downto 8) + 2;
    BTNL <= not BTNL;
    wait for 20 ns;
end loop;

-- (ikinci döngü: aynısı çıkarma ile)

assert false
report "SIM DONE"
severity failure;

end process;

end Behavioral;
```

### Açıklama

**`entity tb_top is ... end` — port yok.** Testbench'in dış dünyası yoktur; kendi kendine yeten kapalı bir sistemdir. Sinyalleri kendi üretir, sonucu kendi izler. Port listesi boş olan bir entity gördüğünde "bu bir testbench" diye düşünebilirsin.

**`DUT : top`** — DUT = Device Under Test. Evrensel bir isimlendirme geleneği; başkasının testbench'inde de bunu görürsün.

**Sinyallerin ilk değeri var, çıkışınki yok:**
```vhdl
signal SW   : ... := (others => '0');   -- giriş, sen süreceksin
signal LED  : std_logic_vector (8 downto 0);  -- çıkış, tasarım sürecek
```
Çıkışa ilk değer verirsen hem sen hem tasarım sürmüş olursun → multiple driven net. Girişlere ilk değer vermezsen dalga formunda `'U'` görürsün.

**`STIMULI : process begin` — duyarlılık listesi yok.** Ders 5'teki `process (s0, state, ...)` ile kıyasla. Duyarlılık listesi olmayan bir process **sürekli döner**; `wait` ifadeleriyle kontrol edilir. Bu yalnızca simülasyon için geçerli bir yazım, sentezlenmez.

**`wait for 20 ns;`** — Simülasyon zamanını 20 ns ilerlet. Testbench'in temposunu bu belirler.

**`for i in 0 to 255 loop`** — Buradaki döngü Ders 6'daki `generate` döngüsünden **tamamen farklı.** Bu gerçek bir döngü: simülasyonda 256 kez, sırayla çalışır ve her tur 20 ns ilerletir. `generate` donanım üretir, bu ise zaman içinde olay üretir. İkisini karıştırmak yaygın bir kafa karışıklığıdır.

**`assert false report "SIM DONE" severity failure;`** — Simülasyonu durdurma numarası. `assert false` her zaman başarısız olur, `severity failure` simülatöre "dur" der. Konsolda "SIM DONE" görürsün. Biraz kaba bir yöntem ama seride hep bu kullanılıyor.

> Modern alternatif (VHDL-2008): `use std.env.all;` ekleyip `finish;` çağırmak. Daha temiz, sahte bir hata mesajı üretmiyor.

**Bu testbench ne yapmıyor?** Sonucu **kontrol etmiyor.** Sadece giriş sürüyor; doğru mu yanlış mı diye bakan bir kod yok — dalga formuna gözünle bakman gerekiyor. Buna *directed test* denir ve öğrenirken tamamen normaldir. Endüstride sonucu otomatik doğrulayan **self-checking** testbench yazılır:

```vhdl
wait for 20 ns;
assert LED(7 downto 0) = beklenen_deger
report "HATA: toplama yanlis"
severity error;
```

`severity error` simülasyonu durdurmaz, sadece uyarı basar — böylece test devam eder ve sonunda tüm hataları görürsün. Kendi alıştırman olarak bu testbench'e bir self-check ekle; öğrendiğini en hızlı bu şekilde sağlamlaştırırsın.

### Kodda görünmeyen iki tavsiye

Hoca bu derste testbench dışında iki şey daha söylüyor; ikisi de kodda yok ama meslek bilgisi.

**FPGA'i doldurma.** Tasarımın çipin LUT ve flip-flop kapasitesinin %60-70'ini geçmemeli. %90'lara çıkarsan Vivado'nun yerleştirme ve yönlendirme aşaması devasa zorlanır — saatlerce çalışıp sonunda hata verir. Ayrıca proje bugün küçük olsa bile beş yıl sonra yeni özellik istenir; kapasiteyi sınırda doldurmak kötü bir mühendislik kararıdır.

**Pin uyumluluğu.** Kart tasarlarken bir çip seçtiğinde (örneğin Artix-7 15T), aynı fiziksel pakete sahip daha büyük bir model (35T, 50T) var mı diye Xilinx dokümanlarından bak. İleride alan yetmezse kartı baştan üretmek yerine sadece çipi söküp üst modeli takarsın.

Sentez yapmadığın için kullanım oranını göremeyeceksin, ama kural aklında dursun.

### Kartsız koşturma

```bash
cd ders6
ghdl -a -fsynopsys half_adder.vhd full_adder.vhd nbit_adder.vhd top.vhd
ghdl -a -fsynopsys ../ders7/tb_top.vhd
ghdl -e -fsynopsys tb_top
ghdl -r -fsynopsys tb_top --wave=tb_top.ghw
gtkwave tb_top.ghw
```

Dosya sırası önemli: alt modüller üst modüllerden **önce** analiz edilmeli. `ghdl -r` çalıştığında konsolda "SIM DONE" mesajını ve `failure` seviyesinde bir assertion görmen normaldir — testbench'in kendini böyle sonlandırıyor.

GTKWave'de `SW`, `BTNL`, `LED` sinyallerini ekle. `LED(7 downto 0)`'ın `SW(7:0) + SW(15:8) + BTNL` olup olmadığını birkaç noktada elle doğrula.

---
