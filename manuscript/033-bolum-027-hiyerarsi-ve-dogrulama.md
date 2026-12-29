# Bölüm 27 — Hiyerarşi ve Doğrulama

## 27.1 Hiyerarşik tasarım: N-bit toplayıcı

**Video:** https://www.youtube.com/watch?v=Vwq4C9wLrDo

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders6/` — `half_adder.vhd`, `full_adder.vhd`, `nbit_adder.vhd`, `top.vhd`

### Bu derste

Bu bölüm küçük modüllerden büyük modül kurmayı ele alır; buradaki `component` / `port map` kalıbı serinin sonraki derslerinde sıkça kullanılır.

### Hiyerarşi

```
top                  ← karta bakan katman (switch'ler, LED'ler)
 └─ nbit_adder       ← N tane full_adder'ı zincirler
     └─ full_adder   ← 2 half_adder + 1 OR kapısı
         └─ half_adder  ← 1 XOR + 1 AND
```

### Katman 1 — `half_adder.vhd`

```vhdl
-- entity half_adder içinde
port (
a_i : in std_logic;
b_i : in std_logic;
sum_o : out std_logic;
carry_o : out std_logic
);
-- ...

architecture Behavioral of half_adder is
begin
sum_o   <= A_i xor B_i;
carry_o <= A_i and B_i;
end Behavioral;
```

İki bit toplanır: toplam XOR ile, elde AND ile üretilir. `begin` ile `end` arasındaki iki satır **eşzamanlı** (concurrent) — sırayla çalışmıyorlar, ikisi de sürekli olarak devrede duran birer kapı. VHDL'deki en temel zihinsel kayma burada yapılır: bu satırlar komut değil, **kablo tarifi**.

Küçük bir not: portlar `a_i` küçük harfle tanımlı, gövdede `A_i` yazılmış. VHDL büyük/küçük harfe duyarsız olduğundan bu bir hata değildir, ancak yazımda tutarsızlıktır.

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

**`component ... end component`** — "Böyle bir modül var, portları bunlar" beyanı. Component bildirimindeki port adları, yönleri ve türleri `half_adder` entity'siyle uyuşmalıdır (büyük/küçük harf farkı önemsizdir). Uyuşmazlık çoğunlukla analizde değil, bağlama ya da elaborasyon aşamasında ortaya çıkar.

> VHDL-93'ten beri bu tekrar zorunlu değildir; entity doğrudan örneklenebilir:
> ```vhdl
> first_half_adder : entity work.half_adder
> port map( a_i => a_i, ... );
> ```
> Component bloğu tamamen düşer. Seride bu yazım kullanılmaz; component bildirimine özel bir gerek yoksa doğrudan örnekleme tercih edilebilir.

**`first_half_adder : half_adder`** — Soldaki etiket **örnek adı** (instance name), sağdaki modül adı. İki farklı `half_adder` örneği iki ayrı donanım örneğidir (mantıksal örnek); her biri kendi mantığını oluşturur. Yazılımdaki "fonksiyonu iki kez çağırmak" gibi değil; kavramsal olarak **iki kez lehimlemek** gibidir. Örneklerin fiziksel kaynaklara nasıl eşlendiği sentez aracına ve hedef FPGA'ya bağlıdır.

**`port map`** — bağlantı listesi: `=>` solunda örneklenen modülün port adı, sağında bu porta bağlanan sinyal yer alır. İlk half_adder `a_i` ve `b_i`'yi toplar; ikincisi bu sonucu gelen elde ile toplar. Klasik tam toplayıcı.

**`carry_o <= first_carry or second_carry;`** — İki eldeden herhangi biri '1' ise çıkış eldesi '1' olur; bu nedenle `or` kullanılır. (Girişler kararlıyken iki elde aynı anda '1' olamaz; bu nedenle `xor` da aynı doğruluk tablosunu verirdi.)

### Katman 3 — `nbit_adder.vhd`

```vhdl
-- entity nbit_adder içinde
generic ( N : integer := 4 );
-- ... (port listesi)

-- architecture içinde (full_adder component bildiriminden sonra)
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

**`for ... generate`** — Bu bir döngü **değil**. Çalışma zamanında hiçbir şey dönmüyor. Elaborasyon aşamasında (simülasyonda da sentezde de) bu yapı açılır ve N adet eşzamanlı `full_adder` örneği oluşur. Bunlar N ayrı mantıksal örnektir ve hepsi aynı anda çalışır; fiziksel kaynaklara nasıl eşlendikleri sentez aracına ve hedef FPGA'ya bağlıdır.

**`temp` neden N+1 bit?** Elde zinciri için. `temp(0)` dışarıdan gelen eldedir; `temp(k+1)` k'ıncı toplayıcının çıkardığı eldedir ve bir sonraki toplayıcının girdisi olur; son toplayıcının eldesi `temp(N)` ise `carry_o`ya bağlanır. N tane toplayıcı için N+1 elde noktası gerekir.

**`(others => '0')`** — "Kalan tüm bitlere 0". Genişlikten bağımsız yazmanın standart yolu; `N` değişince bu ilklendirme satırı değişmeden kalır.

**Bu tasarımın zayıf noktası** — ismi *ripple carry* (dalgalanan elde). Elde en alt bitten en üst bite sırayla ilerlemek zorunda. En kötü durumda elde N kademeyi sırayla geçer; gecikme N ile yaklaşık doğrusal artar. Toplayıcı iki yazmaç arasındaki kritik yol üzerindeyse bu, ulaşılabilecek en yüksek saat frekansını sınırlar. Uzun birleşimsel yolun saat frekansını sınırlaması sorunu, yolu yazmaçlarla bölen boru hattı yöntemiyle ilgili bölümde (Bölüm 37) ele alınır.

### Katman 4 — `top.vhd`

```vhdl
-- entity top içinde
generic ( N : integer := 8 );
port (
SW   : in  std_logic_vector (15 downto 0);
BTNL : in  std_logic;
LED  : out std_logic_vector (8 downto 0)
);
-- ... (architecture içinde nbit_adder component bildirimi ve begin)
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

`top` katmanı hiç mantık içermiyor — sadece kart pinlerini tasarıma bağlıyor. `SW`, `BTNL`, `LED` adları `.xdc` kısıt dosyasında pinlere atanan port adlarıyla aynı olmalıdır; port adı değiştirilirse `.xdc` dosyası da buna göre güncellenir.

**Bu ayrım, tasarımın kart olmadan simülasyonla sınanmasını kolaylaştırır.** `nbit_adder` ve altı tamamen karttan bağımsız; `top` ise sadece bir bağlantı katmanı. Testbench doğrudan `nbit_adder` için de yazılabilir; bu durumda toplama işlevi sınanır, `top` içindeki port bağlantıları (`SW` dilimleri → `a_i` / `b_i`, `BTNL` → `carry_i`, `carry_o` → `LED(8)`) ve `N` aktarımı sınanmamış olur. `.xdc` dosyasındaki fiziksel pin atamaları ise simülasyonla sınanmaz. Seride bu ayrım sıkça korunur.

**`generic map( N => N )`** — Soldaki `nbit_adder`'ın generic'i, sağdaki `top`'un generic'i. `top`'ta N=8, dolayısıyla 8-bit toplayıcı üretilir; `nbit_adder.vhd` içindeki `:= 4` yalnızca varsayılan değerdir; `generic map` ile verilen değer bunun yerine geçer. Gösterilen kart bağlantıları sabit 8 bitlik dilimler (`SW(7 downto 0)`, `SW(15 downto 8)`, `LED(7 downto 0)`) kullandığından `top` düzeyinde N = 8 olmalıdır.

### Derste kartta gösterilenler

Derste simülasyon yapılmaz (o, bir sonraki dersin konusudur, 27.2); tasarım doğrudan Nexys 4 DDR kartına yüklenir ve anahtarlarla denenir. Aşağıdaki sonuçlar 9 bitlik toplamdan da hesaplanabilir:

| Anahtarlar | `BTNL` (elde girişi) | Toplam | Yanan LED'ler |
|---|---|---|---|
| Hepsi aşağıda | 1 | 0 + 0 + 1 = 1 | Yalnızca `LED(0)` |
| `10101010` ve `01010101` | 0 | 170 + 85 = 255 | `LED(7..0)`'ın sekizi |
| `10101010` ve `01010101` | 1 | 256 | Yalnızca `LED(8)` |
| Hepsi yukarıda | 0 | 255 + 255 = 510 | `LED(0)` dışında hepsi |
| Hepsi yukarıda | 1 | 511 | Dokuzu da |

Üçüncü satır elde zincirinin en uzun yolunu gösterir: en alttan giren tek bir elde, sekiz toplayıcının hepsinden geçip `LED(8)`'e ulaşır.

---

## 27.2 Testbench ve simülasyon

**Video:** https://www.youtube.com/watch?v=L6oYg3yUfdk

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders7/tb_top.vhd`

### Bu derste

Bu bölümden sonra tasarımlar kart olmadan simülasyonla sınanabilir; sonuçların otomatik denetimi için self-checking testbench gerekir.

### Kod

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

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

**`entity tb_top is ... end` — port yok.** Testbench'in dış dünyası yoktur; kendi kendine yeten kapalı bir sistemdir. Uyarıcıları kendi üretir; DUT'un çıkışı testbench içindeki sinyallerde gözlenir. Port listesi boş olan bir entity görüldüğünde bunun bir testbench olduğu düşünülebilir.

**`DUT : top`** — DUT (Device/Design Under Test) yaygın bir adlandırmadır; başka testbench'lerde de sıkça görülür.

**Sinyallerin ilk değeri var, çıkışınki yok:**
```vhdl
signal SW   : ... := (others => '0');   -- giriş, testbench tarafından sürülür
signal LED  : std_logic_vector (8 downto 0);  -- çıkış, tasarım tarafından sürülür
```
Sinyal bildirimindeki ilk değer (`:=`) bir sürücü oluşturmaz; yalnızca simülasyon başlangıcındaki değeri belirler. Çıkış sinyaline ilk değer vermek hata değildir ama gereksizdir, çünkü değeri DUT belirler; ilk değersiz bırakılan çıkışta `'U'` görülmesi, DUT'un o çıkışa henüz belirli bir değer sürmediğini gösterir. Çoklu sürücü, örneğin testbench içinde `LED`'e ayrıca `<=` ile atama yapılırsa oluşur. Girişlerdeki ilk değer ise sürecin ilk atamasına kadarki başlangıç değerini belirler; bu testbench'te ilk atama 0 ns'de yapıldığından fark görülmez. Girişe ilk değer verilmez ve ilk atama bir `wait` sonrasına kalırsa o süre boyunca dalga formunda `'U'` görülür; ilk değer verilmişse aynı sürede verilen değer (`'0'`) görülür.

**`STIMULI : process begin` — duyarlılık listesi yok.** Bölüm 26.3'teki `process (s0, state, ...)` ile karşılaştırılabilir. Duyarlılık listesi olmayan bir process **sürekli döner**; `wait` ifadeleriyle kontrol edilir. Bu süreçteki `wait for` ifadeleri simülasyon zamanına dayanır ve sentezlenmez; bu yüzden bu yazım yalnızca simülasyon içindir. (`wait until rising_edge(clk)` kullanan duyarlılık listesiz süreçler ise sentezlenebilir.)

**`wait for 20 ns;`** — Simülasyon zamanı 20 ns ilerletilir. Testbench'in temposunu bu belirler.

**`for i in 0 to 255 loop`** — Buradaki döngü 27.1'deki `generate` yapısından **tamamen farklıdır.** Bu gerçek bir döngüdür: simülasyonda 256 kez, sırayla çalışır ve her tur 20 ns ilerletir. Bu döngünün zaman içinde ilerlemesini sağlayan, içindeki `wait for` ifadesidir; sentezlenecek bir process'teki `for loop` ise `generate` gibi açılarak donanıma dönüşür. `generate` elaborasyonda eşzamanlı örnekler kurar; bu döngü ise süreç içinde sıralı çalışır ve her turda `wait for` ile 20 ns bekler. İkisini karıştırmak yaygın bir kafa karışıklığıdır.

**`assert false report "SIM DONE" severity failure;`** — Simülasyonu durdurma numarası. `assert false` her zaman başarısız olur; `severity failure` düzeyi GHDL'nin varsayılan ayarında simülasyonu durdurur. Konsolda "SIM DONE" mesajı görülür. Biraz kaba bir yöntemdir; Ders 7'deki testbench bu yolla sonlandırılır.

> Modern alternatif (VHDL-2008): `use std.env.all;` ekleyip `finish;` çağırmak. Daha temiz, sahte bir hata mesajı üretmiyor.

**Bu testbench ne yapmıyor?** Sonucu **kontrol etmiyor.** Bu testbench'te uyarıcılar elle belirlenmiştir (directed test) ve sonuçlar dalga formunda gözle incelenir; yani kendi kendini denetleyen (self-checking) bir testbench değildir. Self-checking bir eklenti, aynı girdiler için çıkışın beklenen değerle karşılaştırılmasını otomatikleştirir. Öğrenirken elle inceleme tamamen normaldir; endüstride sonucu otomatik doğrulayan **self-checking** testbench'ler yazılır:

```vhdl
wait for 20 ns;
assert LED = beklenen_deger   -- ikisi de 9 bit: LED(8 downto 0)
report "HATA: toplama yanlis"
severity error;
```

`beklenen_deger` 9 bitlik toplamdır ve 8 bitlik dilimler genişletilmeden toplanırsa elde kaybolur; vektör karşılaştırmasındaki belirsizlik riskinden kaçınmak için karşılaştırma tamsayıyla yapılabilir: süreçte `variable c : integer;` bildirilir, `if BTNL = '1' then c := 1; else c := 0; end if;` ile eldenin değeri alınır ve girişler değiştikten sonra `wait for` ile yerleşmeleri beklenip `assert conv_integer(LED) = conv_integer(SW(7 downto 0)) + conv_integer(SW(15 downto 8)) + c` yazılır (`conv_integer`, `STD_LOGIC_UNSIGNED` paketindendir). Bu denetim testbench'e eklenip çalıştırıldı: 514 girdinin hepsi geçti. `nbit_adder` ayrıca N = 8 için bütün girişlerle (131.072 birleşim) sınandı, hata çıkmadı.

Bütün girişleri denemek genişlik arttıkça olanaksızlaşır. N = 32 olduğunda iki sayı ile elde girişi 2⁶⁵ birleşim oluşturur; saniyede bir milyar birleşim denense bile bu yaklaşık 1.170 yıl sürer. Büyük tasarımlarda bu yüzden köşe durumları ile rastgele girdiler seçilir ve çıkış, aynı işi daha yalın biçimde yapan bir **referans modelle** (golden model) karşılaştırılır; yukarıdaki `assert` satırındaki toplama böyle bir modeldir. Seçilen girdilerle yapılan sınama hatasızlığı kanıtlamaz. Kanıt istenen bloklarda biçimsel denklik denetimi kullanılabilir (Bölüm 53.2).

`severity error` GHDL'nin varsayılan ayarında simülasyonu durdurmaz, yalnızca hata mesajı basar; böylece test sürer ve tüm hatalar görülür. Durma düzeyi simülatör ayarıyla değiştirilebilir (GHDL'de `--assert-level`). Bu testbench'e bir self-check eklemek, alıştırma olarak denenebilir.

### Kodda görünmeyen iki tavsiye

Derste testbench dışında iki tavsiye daha verilir; ikisi de kodda yer almaz ama meslek bilgisidir.

**FPGA'yı doldurmamak.** Derste pratik bir kural olarak verildiği üzere, LUT ve flip-flop kullanımı yaygın bir yaklaşımla çip kapasitesinin %60-70'i civarında tutulur. Kullanım %90'lara yaklaştıkça yerleştirme ve yönlendirmede tıkanıklık artar, zamanlama kısıtlarını karşılamak zorlaşır, araç çalışma süresi uzar ve yönlendirme başarısız olabilir. Sonuç tasarıma ve cihaza bağlıdır; yine de sonradan eklenecek özellikler için pay bırakmak iyi bir alışkanlıktır. LUT ve flip-flop kullanım oranı kaynak kullanım (utilization) raporunda görülür; sentez sonrası rapor tahmini, uygulama (implementation) sonrası rapor kesinleşmiş değerleri verir.

**Pin uyumluluğu.** Kart tasarlanırken bir çip seçildiğinde (örneğin Artix-7 15T), aynı pakette pin uyumlu (footprint-compatible) daha büyük bir model (35T, 50T) olup olmadığı üretici (AMD/Xilinx) belgelerinden denetlenir; AMD'nin 7 serisi genel bakış belgesine (DS180) göre XC7A15T, XC7A35T ve XC7A50T, CPG236, CSG324 ve FGG484 gibi aynı kılıflarda pin uyumludur. Böylece ileride kaynak yetmezse kart yeniden tasarlanmadan sonraki üretimde üst modele geçilebilir; tasarım yeni cihaz için yeniden derlenir, pin ve besleme uyumu belgelerden doğrulanır.

### Kartsız çalıştırma

Komutlar deponun kök klasöründen başlanarak çalıştırılır.

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders6
ghdl -a -fsynopsys half_adder.vhd full_adder.vhd nbit_adder.vhd top.vhd
ghdl -a -fsynopsys ../ders7/tb_top.vhd
ghdl -e -fsynopsys tb_top
ghdl -r -fsynopsys tb_top --wave=tb_top.ghw
gtkwave tb_top.ghw
```

Komuttaki sıra (alt modüller önce) güvenli bir analiz sırasıdır. `entity work.x` ile doğrudan örnekleme kullanıldığında alt birimin önce analiz edilmesi zorunludur; component bildiriminde ise birimlerin elaborasyon sırasında kütüphanede bulunması yeterlidir. GHDL 4.1.0'ın `ghdl -r` çıktısı şudur; testbench kendini bu yolla, 10.280 ns'de sonlandırır:

```
tb_top.vhd:68:1:@10280ns:(assertion failure): SIM DONE
ghdl:error: assertion failed
ghdl:error: simulation failed
```


`-fsynopsys` bayrağı, testbench'in içe aktardığı standart dışı Synopsys paketleri (`STD_LOGIC_ARITH`, `STD_LOGIC_UNSIGNED`) nedeniyle gereklidir; `std_logic_vector` üzerindeki `SW(7 downto 0) + 1` toplamı bunlardan `STD_LOGIC_UNSIGNED` sayesinde derlenir. Standart yol `ieee.numeric_std` paketi ve `unsigned` türüdür. `ders6` dosyaları yalnızca `STD_LOGIC_1164` kullandığından bayrak aslında yalnızca testbench için gerekir, ama aynı `work` kütüphanesinde tutarlılık için tüm adımlarda verilmesi zararsızdır. `std.env.finish` alternatifi kullanılırsa tüm `ghdl` komutlarına `--std=08` eklenmelidir.

GTKWave'de `SW`, `BTNL`, `LED` sinyalleri dalga penceresine eklenir. Birkaç noktada 9 bitlik `LED(8 downto 0)` değerinin `SW(7 downto 0) + SW(15 downto 8) + BTNL` toplamına eşit olduğu elle denetlenir. Örneğin döngüde `SW = x"9274"`, `BTNL = '1'` iken toplam 263'tür; `LED(8) = '1'` ve `LED(7 downto 0) = x"07"` görülür.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 6 ve Ders 7'sine dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders6/ ve ders7/ klasörlerindedir. Bütün girişleri denemenin sınırı ve referans model açıklaması bu kitabın eklemesidir; konu Onur Mutlu'nun Digital Design and Computer Architecture dersinin (Bahar 2026) 6. ders slaytlarında da (s. 120–125) vardır.*
