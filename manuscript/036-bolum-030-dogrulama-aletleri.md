# Bölüm 30 — Doğrulama Aletleri

> **Sıra notu:** Bu iki ders serinin sonunda, 45 ve 46 numarada duruyor. Buraya aldım. Ders 45 için gerekçe hocanın kendisinden: bu dersin *"seri numaralamasına girmediğini"* söylüyor, abonelere açtığı filtre yarışmasının kodlarını nasıl test ettiğini göstermek için çekilmiş bağımsız bir ders. Öğrettiği teknik ise senin en çok ihtiyacın olan şey — dosyadan veri okuyup sonucu dosyaya yazarak doğrulama. Bunu UART'a girmeden önce öğrenirsen kalan bütün dersler kolaylaşır. Ders 46 da örneğini Ders 14'ün kodundan aldığı için buraya oturuyor.

## 30.1 Dosyadan doğrulama

**Video:** https://www.youtube.com/watch?v=Fh9uWnYFyRo
**Dosya:** `ders45/` — `tb_FIR_LP_50_TAP.vhd`, `sin_noisy.txt`, MATLAB dosyaları
**Ekran:** Testbench kodu + MATLAB + doğrulama grafiği

### Problem

Şimdiye kadarki testbench'lerde çıkışa gözünle baktın. Dört girdi kombinasyonu için bu yeterli. Peki 50 katsayılı bir FIR filtreyi nasıl test edeceksin? Binlerce örnek, her biri 32 bit. Dalga formunda tek tek sayılara bakmak imkânsız.

Çözüm: test verisini bir dosyadan oku, sonucu başka bir dosyaya yaz, iki dosyayı dışarıda karşılaştır.

### Kütüphaneler

```vhdl
use std.textio.all;
use IEEE.STD_LOGIC_TEXTIO.ALL;
```

Ders 4'te bu ikinci satırı yorum içinde görüp "sadece simülasyonda anlamlı" demiştim. İşte kullanım yeri burası.

`std.textio` metin dosyası okuma/yazmanın temelini verir. `std_logic_textio` ise `std_logic_vector` tipleri için `hread`/`hwrite` gibi onaltılık fonksiyonları ekler.

### ⚠ İki tuzak

**VHDL-2008 gerekiyor.** Hoca `hread` fonksiyonunun VHDL-93'te sorun çıkardığını, Vivado'nun simülasyon ayarlarından standardın 2008'e çekilmesi gerektiğini tecrübesinden aktarıyor. Sende zaten `--std=08` kullanıyoruz, sorun yok — ama bayrağı düşürürsen bu ders çalışmaz.

**Dosya yolları sabit kodlanmış.** Repodaki testbench'te şu satırlar var:

```vhdl
constant C_FILE_NAME_RD : string := "C:\Users\ayken\OneDrive\Documents\...\sin_noisy.txt";
```

Hocanın kendi bilgisayarının Windows yolu. Kendi yoluna çevirmen gerekiyor — ya da daha iyisi, göreli yol kullan (`"sin_noisy.txt"`), böylece dosya nerede çalıştırıyorsan orada aranır.

**Ayrıca `FIR_LP_50_TAP.vhd` repoda yok.** Sadece iki testbench var, çünkü tasarım yarışma katılımcısının koduydu. Yani bu dersi orijinal haliyle çalıştıramazsın. Aşağıya kendi çalışan örneğimi yazdım.

### Çalışan şablon

Tasarım — girdiyi ikiye katlayan basit bir modül:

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

`dataready_o` için Ders 14'teki pulse kalıbı kullanılıyor — başta koşulsuz `'0'`, şart sağlanırsa `'1'`.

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
    assert false report "SIM DONE" severity failure;
end process;

end sim;
```

`girdi.txt` dosyası — her satırda bir onaltılık değer:

```
00000001
0000000A
000000FF
12345678
```

Çalıştır:

```bash
ghdl -a --std=08 dbl.vhd tb_dbl.vhd
ghdl -e --std=08 tb_dbl
ghdl -r --std=08 tb_dbl
cat cikti.txt
```

Beklenen `cikti.txt`:

```
00000002
00000014
000001FE
2468ACF0
```

Test ettim, bu çıktıyı veriyor. Her değer ikiye katlanmış.

### Nasıl çalışıyor

**`file F_RD : text open read_mode is C_FILE_RD;`** — Dosya nesnesi, process'in deklarasyon bölgesinde tanımlanıyor. `read_mode` okuma, `write_mode` yazma için.

**`line` tipi** — Bir metin satırının işaretçisi. Dosyadan doğrudan sayı okumuyorsun; önce satırı `line`'a alıyorsun, sonra o satırdan değeri ayrıştırıyorsun. İki aşamalı.

```vhdl
readline (F_RD, L_RD);   -- satırı oku
hread    (L_RD, V_RD);   -- satırdan onaltılık değeri çek
```

Yazarken ters sırayla:

```vhdl
hwrite    (L_WR, dataout_o);   -- değeri satıra yaz
writeline (F_WR, L_WR);        -- satırı dosyaya bas
```

**`hread`/`hwrite` yerine `read`/`write`** kullanırsan ikilik veya tam sayı biçiminde okur/yazar. Onaltılık genelde daha okunaklı.

**`endfile(F_RD)`** — Dosya sonu kontrolü. `while not endfile(...) loop` kalıbı, kaç satır olduğunu bilmeden tüm dosyayı işlemeni sağlıyor.

### Buradaki tuzağı kendim yedim

İlk yazdığımda testbench asıldı, çıktı dosyası boş kaldı. Sebep: `wait until rising_edge(dataready_o);` satırı. Tasarımım tek çevrimde sonuç ürettiği için `dataready_o` daha o satıra gelmeden yükselip düşmüştü; testbench bir daha asla gelmeyecek bir kenarı bekledi.

Hocanın orijinal testbench'inde bu satır var ve orada çalışıyor — çünkü 50 katsayılı FIR filtrenin gecikmesi uzun, `dataready_o` çok sonra geliyor.

**Genel ders:** el sıkışma sinyalini `wait until rising_edge(...)` ile beklerken, sinyalin sen beklemeye başlamadan önce gelip geçmiş olabileceğini hesaba kat. Deterministik gecikmeli tasarımlarda kenar beklemek yerine sabit sayıda çevrim beklemek daha güvenli. Yukarıdaki şablonda öyle yaptım.

### Hocanın iki uyarısı

**Group delay.** FIR filtreler anında sonuç vermez. İçine veri dolana kadar (50 katsayılı bir filtrede ilk 50 çevrim) çıkışta çöp üretir, ve çıkan sinyal girişe göre zamanda kaymış olur. Simülasyon sonucunu yorumlarken ilk N örneği atman gerekiyor.

**Kayan noktalı sayılar.** Filtre katsayıları küsuratlı. FPGA'da bunlar için IEEE-754 formatında 32/64 bitlik donanım modülleri gerekiyor — ya da sabit noktalı aritmetiğe geçmen. Ders 5'te `real` tipinin sentezlenemediğini söylemiştim; pratikteki karşılığı bu.

### MATLAB döngüsü

Hocanın kurduğu akış tam bir doğrulama zinciri: MATLAB'da 50 Hz'lik temiz bir sinüsün üzerine 1 kHz gürültü bindirip `sin_noisy.txt` üretiyor → testbench bunu okuyup filtreye besliyor → çıktıyı `filter_out.txt`'ye yazıyor → MATLAB'a geri alıp çiziyor. Gürültülü kırmızı sinyalin pürüzsüz maviye dönüştüğünü grafikte gösteriyor.

MATLAB'ın yoksa aynı işi Python + NumPy + matplotlib ile yaparsın. Repodaki `data_creation_reading.m` ve `hexsingle2num.m` dosyaları ne yapıldığını gösteriyor.

**Bu döngüyü kur.** Kartın olmadığı için elindeki en güçlü doğrulama aracı bu.

---

## 30.2 Package ve function

**Video:** https://www.youtube.com/watch?v=IqYQvOnn0EY
**Dosya:** `ders46/` — `pck_bcd_2_7segment.vhd`, `top.vhd` ve Ders 14'ün modülleri
**Ekran:** Kod yazımı + Vivado sentezi (kart testi yok)

### Problem

Ders 14'ün `top.vhd` dosyasında altı tane `bcd_to_sevenseg` örneği var, her biri altı satırlık `port map`. Artı her modülün `component` bloğu. Dosya, asıl mantıktan çok bildirimlerle dolu.

Package bunu çözüyor: tekrar eden sabitleri, component bildirimlerini ve matematiksel işlemleri tek bir dosyada topluyorsun.

### Package'ın yapısı

Hoca C diline benzetiyor: package **declaration** kısmı `.h` başlık dosyası gibi, **body** kısmı `.c` gibi.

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

    -- sabitler
    constant c_clkfreq     : integer := 100_000_000;
    constant c_timer1mslim : integer := c_clkfreq/1000;

    -- fonksiyon bildirimi (sadece imza)
    function bcd_2_7segment (bcd : std_logic_vector(3 downto 0))
             return std_logic_vector;

end package;

package body pck_bcd_2_7segment is

    function bcd_2_7segment (bcd : std_logic_vector(3 downto 0))
             return std_logic_vector is
        variable sevenseg : std_logic_vector(7 downto 0);
    begin
        case bcd is
            when x"0"   => sevenseg := "11000000";
            when x"1"   => sevenseg := "11111001";
            ...
            when others => sevenseg := "11111111";
        end case;
        return sevenseg;
    end function;

end package body;
```

**Body ne zaman gerekli?** Sadece sabit ve component tanımlayacaksan gerekmiyor — declaration yeter. İçine çalışan bir fonksiyon koyacaksan, fonksiyonun gövdesi mutlaka body kısmına yazılmalı.

### Kullanımı

`top.vhd`'nin tepesine tek satır:

```vhdl
use work.pck_bcd_2_7segment.all;
```

`work`, kendi projenin varsayılan kütüphanesi. `IEEE` yerine `work` yazıyorsun çünkü paket senin.

Sonra altı satırlık `port map` blokları tek satıra iniyor:

```vhdl
salise_birler_7seg <= bcd_2_7segment(salise_birler);
salise_onlar_7seg  <= bcd_2_7segment(salise_onlar);
saniye_birler_7seg <= bcd_2_7segment(saniye_birler);
```

Repodaki `ders46/top.vhd`'de eski `component` blokları yorum satırı olarak duruyor — hoca silmemiş, karşılaştırabilesin diye bırakmış. Açıp bak, farkı görmek öğretici.

### Function kuralları

**Tek dönüş değeri.** Fonksiyon birden fazla girdi alır, tek değer döndürür. Kombinasyonel çalışır, saati yoktur.

**Procedure diye bir şey de var** — birden fazla değer döndürebilir. Ama hoca donanım tasarımcılarının (Xilinx dahil) karmaşıklığı yüzünden neredeyse hiç kullanmadığını, standardın fonksiyon olduğunu söylüyor. Sen de fonksiyonda kal.

**İçeride `signal` tanımlayamazsın.** Sadece `variable`, ve atama `:=` ile. Ders 23'teki LFSR'de variable'ın neden gerekli olduğunu konuşmuştuk; burada seçenek bile değil, zorunlu.

### Zaten kullandın

Ders 23'ün GHDL düzeltmesinde yazdığım `f_seed` fonksiyonunu hatırla:

```vhdl
function f_seed (n : integer) return std_logic_vector is
    variable v : std_logic_vector (n-1 downto 0) := (others => '0');
begin
    v(n-1) := '1';
    return v;
end function;
```

Tam olarak bu dersin anlattığı yapı: tek dönüş değeri, içeride sadece `variable`, `:=` ile atama. O düzeltmeyi uygularken farkında olmadan bu dersi yapmış oldun.

### Alıştırma

Ders 14'ün `bcd_to_sevenseg.vhd` dosyasını al, içindeki `case` bloğunu bir package fonksiyonuna taşı, `top.vhd`'yi buna göre sadeleştir ve GHDL'de derle. Kod satır sayısının ne kadar düştüğünü say.
