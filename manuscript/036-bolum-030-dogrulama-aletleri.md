# Bölüm 30 — Doğrulama Aletleri

> **Sıra notu:** Bu iki ders serinin sonunda, 45 ve 46 numarada duruyor; bu kitapta burada ele alınıyor. Ders 45, oynatma listesinde 45 numarayı taşısa da serinin akışından bağımsızdır; derste hoca bu dersi serinin numaralı akışına saymadığını söylüyor: abonelere açılan filtre yarışmasının kodlarının nasıl test edildiğini göstermek için çekilmiş bir derstir. Öğrettiği teknik — dosyadan veri okuyup sonucu dosyaya yazarak doğrulama — sonraki derslerdeki testbench'leri izlemeyi kolaylaştırır; bu yüzden kitapta UART konusundan önce verilmiştir. Ders 46 da örneğini Bölüm 29.4'teki (Ders 14) koddan aldığı için buraya oturuyor.

## 30.1 Dosyadan doğrulama

**Video:** https://www.youtube.com/watch?v=Fh9uWnYFyRo

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders45/` — `tb_FIR_LP_50_TAP.vhd`, `tb_FIR_LP_50_TAP_2.vhd`, `sin_noisy.txt`, `filter_out_noisy.txt`, MATLAB dosyaları

### Problem

Şimdiye kadarki testbench'lerde çıkışlar dalga formu üzerinde gözle incelendi. Yalnızca birkaç girdi kombinasyonu olan küçük tasarımlarda bu yeterlidir. Peki 50 katsayılı bir FIR (finite impulse response, sonlu dürtü yanıtlı) filtre nasıl test edilir? Böyle bir filtrede her çıkış, son 50 giriş örneğinin sabit katsayılarla çarpılıp toplanmasıyla elde edilir. Dersteki `sin_noisy.txt` dosyasında 400 örnek var; her satır, IEEE-754 tek duyarlıklı (32 bit) bir kayan noktalı sayının sekiz haneli onaltılık gösterimidir (ör. `3f000000` = 0,5). Dalga formunda 400 sayıyı tek tek incelemek zahmetli ve hataya açıktır.

Çözüm: test verisi bir dosyadan okunur, sonuç başka bir dosyaya yazılır ve çıktı dosyası simülasyon dışında beklenen değerlerle (ör. bir yazılım referansının çıktısıyla) karşılaştırılır.

### Kütüphaneler

```vhdl
use std.textio.all;
use IEEE.STD_LOGIC_TEXTIO.ALL;
```

Bölüm 26.2'de (Ders 4) bu ikinci satır yorum içinde görülmüştü. Bu paketler esas olarak simülasyonda, testbench'lerde kullanılır; kullanım yeri burasıdır.

`std.textio` metin dosyası okuma/yazmanın temel procedure'lerini (`readline`, `writeline`, `read`, `write`) verir. `std_logic_vector` için onaltılık `hread`/`hwrite` procedure'leri VHDL-93 döneminde standart dışı `IEEE.STD_LOGIC_TEXTIO` paketiyle gelirdi; VHDL-2008'de `IEEE.STD_LOGIC_1164` içine alınmıştır. `use IEEE.STD_LOGIC_TEXTIO.ALL;` satırı eski araçlarla uyumluluk için durur.

### ⚠ Dikkat edilecek noktalar

**VHDL-2008 gerekebilir.** Dersi anlatan hocanın Vivado deneyimine göre VHDL-93 ayarında `hread` sorun çıkarabilir ve simülasyon ayarlarından standardın 2008'e çekilmesi gerekebilir. VHDL-93 desteği araca ve kullanılan kütüphaneye bağlıdır. Bu bölümdeki GHDL komutları bu nedenle `--std=08` bayrağıyla verilmiştir.

**Dosya yolları sabit kodlanmış.** Depodaki testbench'te şu satır var:

```vhdl
constant C_FILE_NAME_RD : string := "C:\Users\ayken\OneDrive\Documents\...\sin_noisy.txt";
```

Bu, hocanın kendi bilgisayarındaki bir Windows yoludur; yazma dosyasının sabiti (`C_FILE_NAME_WR`) de aynı biçimde tam yol içerir. İki yolun da değiştirilmesi gerekir; daha iyisi göreli yol kullanmaktır (`C_FILE_NAME_RD` için `"sin_noisy.txt"`, `C_FILE_NAME_WR` için `"filter_out_noisy.txt"`). Göreli yol simülatörün çalışma dizinine göre çözülür: GHDL'de bu, `ghdl -r` komutunun verildiği dizindir; Vivado'da ise simülasyonun çalıştırıldığı proje alt dizinidir (genellikle `<proje>.sim/sim_1/behav/xsim/`).

**`FIR_LP_50_TAP.vhd` depoda yok.** Klasörde iki testbench, veri ve MATLAB dosyaları, bir PDF belgesi ve iki grafik görüntüsü bulunur; filtre tasarımının kendisi yoktur. Bu nedenle ders orijinal haliyle çalıştırılamaz: iki testbench de GHDL'de analiz edilir, ama kurulumda filtre için `is not bound` uyarısı ve Windows yolundaki dosya için `cannot open file` hatası gelir. Aşağıda, depoda bulunmayan tasarımın yerine kullanılabilecek küçük bir örnek tasarım ve testbench verilmiştir.

### Örnek şablon

Tasarım — girdiyi bir bit sola kaydırarak ikiye katlayan basit bir modül (sonuç 32 bitte kalır; en üst bit taşarsa atılır):

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity dbl is
port (
clk         : in  std_logic;
datain_i    : in  std_logic_vector (31 downto 0);
datavalid_i : in  std_logic;
dataout_o   : out std_logic_vector (31 downto 0);
dataready_o : out std_logic
);
end dbl;

architecture Behavioral of dbl is
begin
process (clk) begin
if (rising_edge(clk)) then
    dataready_o <= '0';
    if (datavalid_i = '1') then
        dataout_o   <= std_logic_vector(unsigned(datain_i) sll 1);
        dataready_o <= '1';
    end if;
end if;
end process;
end Behavioral;
```

`dataready_o` için Bölüm 29.4'teki (Ders 14) pulse kalıbı kullanılıyor — başta koşulsuz `'0'`, şart sağlanırsa `'1'`.

Testbench:

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use std.textio.all;
use IEEE.STD_LOGIC_TEXTIO.ALL;

entity tb_dbl is
end tb_dbl;

architecture sim of tb_dbl is

constant c_clkperiod : time   := 10 ns;
constant C_FILE_RD   : string := "girdi.txt";
constant C_FILE_WR   : string := "cikti.txt";

signal clk         : std_logic := '0';
signal datain_i    : std_logic_vector (31 downto 0) := (others => '0');
signal datavalid_i : std_logic := '0';
signal dataout_o   : std_logic_vector (31 downto 0);
signal dataready_o : std_logic;

begin

DUT : entity work.dbl
port map (clk => clk, datain_i => datain_i, datavalid_i => datavalid_i,
          dataout_o => dataout_o, dataready_o => dataready_o);

clk <= not clk after c_clkperiod/2;

P_STIMULI : process
    variable L_RD : line;
    variable V_RD : std_logic_vector (31 downto 0);
    file   F_RD   : text open read_mode  is C_FILE_RD;
    variable L_WR : line;
    file   F_WR   : text open write_mode is C_FILE_WR;
begin
    wait for 100 ns;
    while not endfile(F_RD) loop
        readline (F_RD, L_RD);
        hread    (L_RD, V_RD);
        wait until falling_edge(clk);
        datain_i    <= V_RD;
        datavalid_i <= '1';
        wait until falling_edge(clk);
        datavalid_i <= '0';
        hwrite    (L_WR, dataout_o);
        writeline (F_WR, L_WR);
    end loop;
    file_close(F_RD);
    file_close(F_WR);
    assert false report "SIM DONE" severity failure;
end process;

end sim;
```

Son satır simülasyonu bilinçli olarak durdurur: GHDL'nin bastığı "assertion failure" iletisi ve sıfır olmayan çıkış kodu beklenen davranıştır, testin başarısız olduğunu göstermez. VHDL-2008'de `std.env.finish;` çağrısı temiz bir bitiş seçeneğidir.

`girdi.txt` dosyası — her satırda bir onaltılık değer (buradaki değerler işaretsiz tam sayıdır; `hread` yalnızca bit desenini aktarır, yorum tasarıma aittir):

```
00000001
0000000A
000000FF
12345678
```

Çalıştırma komutları:

```bash
ghdl -a --std=08 dbl.vhd tb_dbl.vhd
ghdl -e --std=08 tb_dbl
ghdl -r --std=08 tb_dbl
cat cikti.txt
```

GHDL 4.1.0 ile çalıştırıldığında `cikti.txt` şu olur:

```
00000002
00000014
000001FE
2468ACF0
```

Her değer bir bit sola kaydırılmış, yani ikiye katlanmış olmalıdır. Bu dört satır ayrı bir dosyaya kaydedilirse `cikti.txt` dosyası onunla `diff` komutuyla karşılaştırılabilir.

### Nasıl çalışıyor

**`file F_RD : text open read_mode is C_FILE_RD;`** — Dosya nesnesi, process'in bildirim bölgesinde tanımlanıyor. `read_mode` okuma, `write_mode` yazma için.

**`line` tipi** — Bir metin satırının işaretçisi. Dosyadan doğrudan sayı okunmaz; önce satır `line` değişkenine alınır, sonra değer o satırdan ayrıştırılır. İşlem iki aşamalıdır.

```vhdl
readline (F_RD, L_RD);   -- satırı oku
hread    (L_RD, V_RD);   -- satırdan onaltılık değeri çek
```

Yazarken ters sırayla:

```vhdl
hwrite    (L_WR, dataout_o);   -- değeri satıra yaz
writeline (F_WR, L_WR);        -- satırı dosyaya bas
```

**`hread`/`hwrite` yerine `read`/`write`** kullanıldığında biçim değişkenin tipine bağlıdır: `read`/`write` `integer` için onluk tam sayı biçiminde çalışır; `std_logic_vector` için her biti bir karakterle (`'0'`, `'1'`; atanmamış ya da belirsiz değerlerde `'U'`, `'X'` gibi) okur ve yazar. `std_logic_vector` sürümleri de `hread`/`hwrite` gibi VHDL-93'te `IEEE.STD_LOGIC_TEXTIO`, VHDL-2008'de `IEEE.STD_LOGIC_1164` ile gelir. `hread`/`hwrite` ise `std_logic_vector` değerlerini onaltılık okur ve yazar. Dosya içeriğinin seçilen biçime uyması gerekir. Onaltılık genelde daha okunaklı.

**`endfile(F_RD)`** — Dosya sonu kontrolü. `while not endfile(...) loop` kalıbı, satır sayısı bilinmeden tüm dosyanın işlenmesini sağlar.

### Bu şablondaki tuzak

Şablonda kenarlar şöyle sıralanır: veri ve `datavalid_i` düşen kenarda sürülür; `dbl` sonraki yükselen kenarda sonucu ve `dataready_o` sinyalini üretir; testbench bir sonraki düşen kenarda `dataout_o` değerini yazar.

Bu şablonda ikinci düşen kenardan sonra `wait until rising_edge(dataready_o);` kullanılsaydı `dataready_o` sinyalinin yükselişi bekleme başlamadan gerçekleşmiş olurdu; testbench bir daha gelmeyecek bir kenarı bekleyerek asılı kalırdı. (Bu satır eklenerek denendi: `--stop-time=1ms` ile durdurulan simülasyonun sonunda `cikti.txt` boştu.)

Depodaki orijinal testbench'te (`tb_FIR_LP_50_TAP.vhd`) sıra `datavalid_i <= '1'; wait for c_clkperiod; datavalid_i <= '0'; wait until rising_edge(dataready_o);` biçimindedir. Orada bu satırın işe yaraması, tasarımın `dataready_o` sinyalini bekleme başladıktan sonra yükseltmesine bağlıdır: tasarımın gecikmesi bir çevrimden uzunsa bu sıra çalışır. FIR tasarımı depoda olmadığından bu doğrulanamaz.

**Genel ders:** el sıkışma sinyali `wait until rising_edge(...)` ile beklenecekse beklemenin olası yükselişten önce başlaması gerekir; aksi hâlde sinyal bekleme başlamadan gelip geçmiş olabilir. Sabit sayıda çevrim beklemek ise sonucun örnekleme anında geçerli ve kararlı olduğu bilinen arayüzlerde güvenlidir; `dbl` sonucu tek çevrimde üretir ve bir sonraki geçerli girdiye kadar tutar. Yukarıdaki şablon bu nedenle sabit bir çevrim bekler.

### İki uyarı

**Grup gecikmesi (group delay).** Bir FIR filtre her giriş örneği için bir çıkış üretir; ancak çıkış başlangıçta bir geçici yanıt içerir ve girişi gecikmeli izler. N katsayılı bir filtrede, sıfır başlangıç durumundan başlandığında ilk N−1 çıkış bu geçici yanıta aittir. Bundan ayrı olarak, doğrusal fazlı (simetrik katsayılı) bir FIR filtrede çıkıştaki sinyal bileşenleri girişe göre (N−1)/2 örnek gecikir; 50 katsayıda bu 24,5 örnektir. Donanımın sonucu kaç saat çevrimi sonra verdiği ise ayrı bir konudur ve gerçeklemeye bağlıdır. Çıkış, aynı katsayıları ve sıfır başlangıç durumunu kullanan bir yazılım modeliyle karşılaştırılıyorsa geçici bölge de eşleşmelidir (sayı biçimi ve yuvarlama aynı değilse son basamaklarda küçük farklar olabilir). Çıkış, girişin bozucu içermeyen kısmıyla (dersteki sinyalde 0,5'lik DC bileşen ile 50 Hz'lik sinüs) karşılaştırılıyorsa ilk N−1 örnek atılır ve çıkış ile referans grup gecikmesi kadar hizalanır; bu, bit bit eşitlik değil, yaklaşık bir karşılaştırmadır. Gecikme tam sayı olmadığında (50 katsayıda 24,5 örnek) çıkış dizisi kaydırılmaz, referans gecikmeli zamanda hesaplanır (dersteki 10 kHz örnekleme hızında t − 2,45 ms).

**Kayan noktalı sayılar.** FIR filtre katsayıları genellikle küsuratlıdır. FPGA'da bu tür sayılar çoğunlukla sabit noktalı aritmetikle temsil edilir; IEEE-754 kayan nokta da kullanılabilir, ancak genellikle ayrı aritmetik blokları ve sabit noktaya göre daha fazla kaynak gerektirir. Bölüm 26.3'te (Ders 5) belirtildiği gibi `real` tipiyle çalışma anında aritmetik yapan bir veri yolu sentezlenemez. Dersteki testbench filtreye tek duyarlıklı kayan noktalı veri besler; filtrenin içeride hangi aritmetiği kullandığı, tasarım depoda olmadığından bilinmez.

### MATLAB döngüsü

Derste hocanın kurduğu akış, veri üretiminden çizime uzanan bir döngüdür. `data_creation_reading.m` betiği 10 kHz örnekleme hızıyla 400 örnek (40 ms) üretir: birim genlikli 50 Hz'lik sinüs, 0,5 genlikli 1 kHz'lik bozucu sinüs ve 0,5'lik DC bileşen. Betik sonucu `sin_noisy.txt` dosyasına yazar. Testbench bu dosyayı okuyup filtreye besler ve çıktıyı `filter_out_noisy.txt` dosyasına yazar. Betik bu dosyayı geri okur, giriş ile çıkışı aynı grafikte üst üste çizer; bu, görsel bir denetimdir.

MATLAB yoksa aynı iş Python + NumPy + matplotlib ile yapılabilir. Depodaki `data_creation_reading.m` ve `hexsingle2num.m` dosyaları ne yapıldığını gösteriyor.

Bu döngü, FPGA kartı gerektirmeden simülasyon çıktısını görsel olarak denetlemenin pratik bir yoludur.

---

## 30.2 Package ve function

**Video:** https://www.youtube.com/watch?v=IqYQvOnn0EY

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders46/` — `pck_bcd_2_7segment.vhd`, `top.vhd` ve Bölüm 29.4'teki (Ders 14) modüller

### Problem

Bölüm 29.4'teki (Ders 14) `top.vhd` dosyasında altı tane `bcd_to_sevenseg` örneği var, her biri altı satırlık `port map`. Artı her modülün `component` bloğu. Dosya, asıl mantıktan çok bildirimlerle dolu.

Package, tekrar eden sabitleri, component bildirimlerini ve fonksiyonları tek bir ad altında toplar; bu örnekte paketin bildirimi ve gövdesi aynı dosyadadır (`pck_bcd_2_7segment.vhd`).

### Package'ın yapısı

Derste hoca bu yapıyı C diline benzetiyor: package **declaration** kısmı `.h` başlık dosyası gibi, **body** kısmı `.c` gibi.

```vhdl
library ieee;
use ieee.std_logic_1164.all;

package pck_bcd_2_7segment is

    -- component bildirimleri
    component debounce is
        generic (...);
        port (...);
    end component;

    component bcd_incrementor is
        ...
    end component;

    -- component bcd_to_sevenseg is   (package içinde yorum satırı)
    --     ...
    -- end component;

    -- sabitler
    constant c_salise_counter_lim : integer := ...;
    constant c_saniye_counter_lim : integer := ...;
    constant c_dakika_counter_lim : integer := ...;

    -- fonksiyon bildirimi (sadece imza)
    function bcd_2_7segment (bcd : std_logic_vector(3 downto 0))
             return std_logic_vector;

end package;

package body pck_bcd_2_7segment is

    function bcd_2_7segment (bcd : std_logic_vector(3 downto 0))
             return std_logic_vector is
        variable seven_segment : std_logic_vector(7 downto 0);
    begin
        -- bit sırası: CA CB CC CD CE CF CG DP
        case bcd is
            when "0000" => seven_segment := "00000011";
            when "0001" => seven_segment := "10011111";
            ...
            when "1001" => seven_segment := "00001001";
            when others => seven_segment := "11111111";
        end case;
        return seven_segment;
    end function;

end package body;
```

Bit sırası Bölüm 29.4'teki `bcd_to_sevenseg` ile aynıdır.

**Body ne zaman gerekli?** Yalnızca değerleri bildirimde verilen sabitler ve component bildirimleri varsa body gerekmez; declaration yeter. Bir fonksiyon bildirilmişse gövdesi body kısmına yazılır.

### Kullanımı

`top.vhd`'nin tepesine tek satır:

```vhdl
use work.pck_bcd_2_7segment.all;
```

`work`, tasarım biriminin analiz edildiği geçerli çalışma kütüphanesini gösterir; paket de aynı kütüphaneye analiz edildiği için `use work.pck_bcd_2_7segment.all;` yazılır.

`use` satırı paketteki fonksiyonu görünür kılar; altı `bcd_to_sevenseg` örneğinin altı satırlık `port map` blokları, bu fonksiyonu çağıran tek satırlık eşzamanlı atamalara dönüşür:

```vhdl
salise_birler_7seg <= bcd_2_7segment(salise_birler);
salise_onlar_7seg  <= bcd_2_7segment(salise_onlar);
saniye_birler_7seg <= bcd_2_7segment(saniye_birler);
-- ... (kalan üç basamak için aynı biçimde)
```

Depodaki `ders46/top.vhd` dosyasında eski `component` ve `port map` blokları yorum satırı olarak duruyor; iki yazım biçimi bu dosyada yan yana karşılaştırılabilir. Kitap için iki sürüm de simüle edildi: `bcd_to_sevenseg` ile paketteki fonksiyon 16 girişin hepsinde aynı kalıbı verdi, paketli kronometre de Bölüm 29.3'teki sınamada `ders14` sürümüyle aynı haneleri gösterdi.

### Function kuralları

**Tek dönüş değeri.** Fonksiyon sıfır ya da daha fazla girdi alır ve tek değer döndürür. İçinde `wait` kullanılamaz, yani zaman tüketmez. `bcd_2_7segment` gibi bir fonksiyon eşzamanlı atamada çağrıldığında kombinasyonel mantığa karşılık gelir.

**Procedure diye bir şey de var** — procedure değer döndürmez, ama `out`/`inout` parametreleri üzerinden birden fazla sonuç verebilir; 30.1'de kullanılan `readline`, `hread`, `hwrite` ve `writeline` birer procedure'dür. Bu dersteki gibi tek girdiden tek sonuç hesaplanan dönüşümlerde function daha yalındır.

**İçeride `signal` bildirilemez.** Fonksiyonun içinde sinyal ataması ve `wait` de kullanılamaz; ara değerler `variable` (ya da `constant`) ile tutulur ve variable ataması `:=` ile yapılır. Yukarıdaki `seven_segment` değişkeni, `case` sonucunu tutan böyle bir ara değerdir. Variable kullanımı Bölüm 34'te (Ders 23) LFSR örneği üzerinde ayrıca ele alınır.

### İleride görülecek bir örnek

Bölüm 34'te (Ders 23) LFSR'nin GHDL uyarlamasında kullanılan `f_seed` fonksiyonu aynı yapıdadır; orada architecture bildirim bölgesinde bir fonksiyon olarak tanımlanır:

```vhdl
function f_seed (n : integer) return std_logic_vector is
    variable v : std_logic_vector (n-1 downto 0) := (others => '0');
begin
    v(n-1) := '1';
    return v;
end function;
```

Bu dersin anlattığı yapının aynısı: tek dönüş değeri, yerel `variable`, `:=` ile atama. Fonksiyonlar architecture ya da process bildirim bölgesinde de tanımlanabilir; package, aynı fonksiyonu birden çok tasarım biriminde paylaşmak için kullanılır.

### Alıştırma

Bölüm 29.4'teki (Ders 14) `bcd_to_sevenseg.vhd` dosyasının `case` bloğu bir package fonksiyonuna taşınır, `top.vhd` buna göre sadeleştirilir ve GHDL'de derlenir (paket dosyası `top.vhd`'den önce analiz edilmelidir). Ardından kod satır sayısı önceki hâliyle karşılaştırılır.

*Kaynak: VHDL ile FPGA Programlama Dersleri, Ders 45 ve Ders 46. Kodlar: github.com/mbaykenar/apis_anatolia deposu, VHDL_ile_FPGA_PROGRAMLAMA/ders45/ ve ders46/ klasörleri.*
