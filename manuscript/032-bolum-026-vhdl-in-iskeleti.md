# Bölüm 26 — VHDL'nin İskeleti

## 26.1 İlk proje

**Video:** https://www.youtube.com/watch?v=A4nKAHFT0RI

### Bu derste

Kodun Vivado'da sentezden bitstream üretimine uzanan yolu. Derste iki girişli bir AND kapısı yazılıp Vivado akışının aşamalarından geçiriliyor.

### Derste yazılan kod

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity and_gate is
Port (
i0 : in  std_logic;
i1 : in  std_logic;
o  : out std_logic
);
end and_gate;

architecture Behavioral of and_gate is
begin
o <= i0 and i1;
end Behavioral;
```

Tek kapıdan oluşan, serinin ilk tasarımlarından biri. Ders 6'daki (Bölüm 27) `half_adder` ile aynı iskelet.

### Vivado akışı ve karşılıkları

| Aşama | Ne yapar | GHDL karşılığı |
|---|---|---|
| **Synthesis** | VHDL'yi LUT ve flip-flop'lara çevirir | Bu bölümde kullanılmıyor (GHDL'nin `--synth` kipi vardır, ancak Vivado sentezinin yerini tutmaz; buradaki GHDL akışı yalnızca simülasyondur). |
| **Implementation** | Bu elemanları çipteki fiziksel slice'lara yerleştirir (placement) ve aralarını kablolar (routing) | Yok |
| **Generate Bitstream** | Çipe yüklenecek `.bit` dosyasını üretir | Yok (GHDL bitstream üretmez) |
| **Simulation** | Tasarımı testbench ile doğrular | **`ghdl -r`** |

Sentezde AND kapısı tek bir LUT'a eşlenir; çipteki yerleşimi implementation sonrasında Device görünümünde izlenebilir. Videodaki ekranda bu görünümde yeşil bloklar DSP, kırmızı bloklar Block RAM, mavi alanlar standart mantık (slice/LUT) olarak görünüyor. Ders 1'de (Bölüm 25.1) ele alınan LUT kavramının somut hali budur.

### Buradaki asıl ders: XDC hatası

Derste Generate Bitstream aşamasında kasten hata alınıyor: **`Unspecified I/O Standard`**.

Pin ve I/O standardı kısıtları olmadan sentez ve implementation tamamlanır; ancak Vivado bitstream üretimini varsayılan olarak DRC hatasıyla durdurur. Bu örnekteki hata, `i0`, `i1`, `o` portlarının IOSTANDARD özelliğinin (LVCMOS33 gibi) verilmemesinden kaynaklanır. Pin atamasının (PACKAGE_PIN) eksikliği de ayrı bir DRC denetimiyle bitstream üretimini varsayılan olarak durdurur. Bu nedenle XDC'de her port için hem PACKAGE_PIN hem IOSTANDARD verilir. Bu özellikleri vermenin olağan yolu `.xdc` dosyasıdır; XDC ayrıca zamanlama kısıtlarını (`create_clock` gibi) taşır.

Örnek olarak, depodaki `Nexys4_DDR_constraint/Nexys-4-DDR-Master.xdc` dosyasının SW0, SW1 ve LED0 satırları bu tasarımın portlarına şöyle uyarlanabilir (değerler bu master dosyadan alınmış bir örnektir, dersteki kısıtların aynısı olarak sunulmaz):

```tcl
set_property -dict { PACKAGE_PIN J15 IOSTANDARD LVCMOS33 } [get_ports { i0 }];
set_property -dict { PACKAGE_PIN L16 IOSTANDARD LVCMOS33 } [get_ports { i1 }];
set_property -dict { PACKAGE_PIN H17 IOSTANDARD LVCMOS33 } [get_ports { o }];
```

Master dosyada bu satırlar yorum olarak durur ve port adları `SW[0]`, `SW[1]`, `LED[0]`'dır; yorum işareti kaldırılır ve port adları tasarımdakilerle değiştirilir.

**Kısa hali: XDC'siz sentez yapılabilir; bitstream üretimi varsayılan ayarlarla durur.**

### GHDL ile doğrulama

Derste yazılan kod `and_gate.vhd` adıyla kaydedilir. Testbench ayrı bir dosyadadır:

```vhdl
-- tb_and.vhd
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_and is
end tb_and;

architecture sim of tb_and is
    signal i0, i1, o : std_logic := '0';
begin
    DUT : entity work.and_gate port map (i0 => i0, i1 => i1, o => o);

    process
        variable expected : std_logic;
    begin
        for k in 0 to 3 loop
            i0 <= '1' when (k / 2) = 1 else '0';
            i1 <= '1' when (k mod 2) = 1 else '0';
            -- beklenen deger DUT ifadesinden degil k'dan turetilir
            if k = 3 then
                expected := '1';
            else
                expected := '0';
            end if;
            wait for 10 ns;
            assert o = expected
                report "HATA: dogruluk tablosu tutmadi"
                severity failure;
        end loop;
        report "SIM DONE" severity note;
        std.env.finish;
    end process;
end sim;
```

```bash
ghdl -a --std=08 and_gate.vhd tb_and.vhd
ghdl -e --std=08 tb_and
ghdl -r --std=08 tb_and
```

Burada `-fsynopsys` yok, çünkü bu iki dosya Synopsys paketlerini kullanmıyor. `--std=08` ise gereklidir: process içindeki `when/else` ataması ve `std.env` paketi VHDL-2008 özellikleridir. `entity work.and_gate` yazımı da önemlidir: Ders 6'daki (Bölüm 27) `component` bloğuna gerek kalmadan doğrudan bağlama. Testbench dört girdi kombinasyonunun hepsini uygulayıp sonucu `assert` ile doğruluyor — Ders 7'de (Bölüm 27) işlenen self-checking testbench'in en küçük hali.

GHDL 4.1.0 ile çalıştırıldığında 40 ns'de `SIM DONE` notu basılır ve simülasyon `std.env.finish` ile biter. Kapı kasten `or` yapıldığında ise testbench ikinci girişte, 20 ns'de `HATA: dogruluk tablosu tutmadi` iletisiyle durur; yani denetim gerçekten çalışır.

---

## 26.2 Kütüphaneler ve paketler

**Video:** https://www.youtube.com/watch?v=7wBPHrVxUoc
**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders4/packages.vhd` *(klasördeki diğer 5 dosya IEEE kütüphanesi altında derlenen paketlerin kaynak kodudur; yalnızca referans içindir, projeye eklenmez)*

### Bu derste

Her VHDL dosyasının tepesindeki `library` / `use` satırlarının ne işe yaradığı ve hangi paketi seçmenin ne sonuç doğurduğu. Burada seçilen paket, seri boyunca aritmetik kodun yazılış biçimini belirler; seri Synopsys paketlerini kullanır.

### Kod

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
    use IEEE.STD_LOGIC_ARITH.ALL;
    use IEEE.STD_LOGIC_UNSIGNED.ALL;
--  use IEEE.NUMERIC_STD.ALL;

-- FOR SIMULATION
--	use IEEE.STD_LOGIC_TEXTIO.ALL;

entity packages is
Port (
s0_i    : in std_logic_vector (7 downto 0);
s1_i    : in std_logic_vector (7 downto 0);
s_o     : out STD_LOGIC
);
end packages;

architecture Behavioral of packages is

signal s0   : std_logic_vector (7 downto 0) := x"00";

begin

s0  <= s0_i + s1_i;

process (s0) begin
    if (s0 > 20) then
        s_o <= '1';
    else
        s_o <= '0';
    end if;
end process;

end Behavioral;
```

### Açıklama

**`library IEEE;`** — IEEE kütüphanesini görünür kılar. Kütüphane bir klasöre, paket ise o klasördeki bir dosyaya benzetilebilir.

**`use IEEE.STD_LOGIC_1164.ALL;`** — Bu satır olmadan `std_logic` ve `std_logic_vector` adları doğrudan kullanılamaz. Pratikte her dosyada var. `std_logic`'in 9 değeri vardır (`'0'`, `'1'`, `'Z'`, `'X'`, `'U'`, `'L'`, `'H'`, `'W'`, `'-'`); `'0'` ve `'1'` dışında simülasyonda özellikle dikkat edilmesi gereken değerler `'U'` (başlatılmamış) ve `'X'` (belirsiz; çoğunlukla çakışan sürücülerden ya da belirsiz girişlerden) değerleridir. Başlangıçta ya da reset öncesinde `'U'` normaldir; sonrasında kalan `'U'` veya `'X'` genellikle bir hataya işaret eder. Birçok dalga formu görüntüleyicisi bu değerleri kırmızı gösterir.

**`use IEEE.STD_LOGIC_ARITH.ALL;` ve `STD_LOGIC_UNSIGNED`** — Kritik nokta burası. Bu iki paket **IEEE standardı değil.** Synopsys'in yazdığı ve araç üreticilerinin IEEE kütüphanesi altına yerleştirdiği, IEEE tarafından standartlaştırılmamış eklentiler. Ne yaparlar? `STD_LOGIC_ARITH` kendi `signed`/`unsigned` tiplerini ve bunların aritmetik işleçlerini tanımlar; `STD_LOGIC_UNSIGNED` ise `std_logic_vector` üzerinde doğrudan işaretsiz aritmetik ve karşılaştırma yapılmasına izin verir. Yani `s0 <= s0_i + s1_i;` ve `if (s0 > 20)` `STD_LOGIC_UNSIGNED` sayesinde çalışıyor.

**Bir aritmetik paketi olmadan** `s0_i + s1_i` derlenmez; `std_logic_vector` tek başına bir bit dizisidir, sayı değildir. VHDL-2008'de aynı işlevin standart karşılığı `ieee.numeric_std_unsigned` paketidir; yine de işaret bilgisini kodda açıkça belirten `numeric_std` önerilir.

**Standart yol ise `numeric_std`:**

```vhdl
-- STD_LOGIC_ARITH ve STD_LOGIC_UNSIGNED use satirlari cikarilir
use IEEE.NUMERIC_STD.ALL;
-- ...
s0 <= std_logic_vector(unsigned(s0_i) + unsigned(s1_i));
-- ...
if unsigned(s0) > 20 then
```

Daha uzun, ama sayının işaretli mi işaretsiz mi olduğu kodda açıkça belirtilir. `std_logic_unsigned` ile bu karar paketin adına gömülüdür: paketin görünür olduğu tasarım biriminde `std_logic_vector` üzerindeki bütün aritmetik işleçler işaretsiz yorum yapar; aynı vektörler üzerinde işaretli aritmetik bu paketle ifade edilemez.

> **Serinin kodları 2020–2021'de hazırlanmıştır ve aritmetik için Synopsys paketlerini kullanır.** Bu paketler Vivado'da ve `-fsynopsys` seçeneğiyle GHDL'de desteklenir; yeni kodda IEEE standardı olan ve işaret yorumunu açıkça belirten `numeric_std` tercih edilir.

GHDL'de Synopsys paketleri `-fsynopsys` seçeneğiyle etkinleştirilir; seçenek `-a` adımının yanı sıra `-e` ve `-r` adımlarında da verilmelidir:

```bash
ghdl -a --std=08 -fsynopsys packages.vhd
ghdl -e --std=08 -fsynopsys packages
```

Bu dosyanın depoda testbench'i yoktur; bir testbench eklendiğinde aynı seçenek `-r` adımında da verilir. Kitap için yazılan bir testbench 65.536 giriş çiftini denedi: dosyanın özgün hâli ile yukarıdaki `numeric_std` yazımı her girişte aynı sonucu verdi. `-fsynopsys` verilmeden yapılan analiz ise `use of synopsys package "std_logic_arith" needs the -fsynopsys option` hatasıyla durur.

**`use IEEE.STD_LOGIC_TEXTIO.ALL;`** — Kodda yorum satırı olarak duruyor. Synopsys kökenli bir pakettir; `std.textio` ile yapılan dosya okuma/yazmada `std_logic` ve `std_logic_vector` değerlerini okuyup yazan yordamları ekler ve çoğunlukla testbench'te kullanılır. VHDL-2008'de bu yordamlar `std_logic_1164` paketine katıldığından `--std=08` ile ayrıca eklenmesi gerekmez. Asıl kullanımı Ders 45'te (Bölüm 30) görülür.

**`signal s0 : ... := x"00";`** — `x"00"` onaltılık gösterim, `"00000000"` ile aynı. İlk değer donanımda yalnızca bellek elemanı (register ya da RAM) olarak sentezlenen sinyallerde karşılık bulur. Bu örnekte `s0` kombinasyonel olduğundan `x"00"` yalnızca simülasyonun başlangıcını etkiler. Xilinx gibi SRAM tabanlı FPGA'larda register'lar bitstream'deki ilk değerle başlar; ASIC'te belirli bir başlangıç durumu için genellikle reset kullanılır. Bu nedenle ASIC'e de taşınacak kodda başlangıç durumu ilk değerle değil reset ile verilir.

**`if (s0 > 20)`** — 8-bitlik bir vektörü tam sayıyla karşılaştırıyor. Yine `std_logic_unsigned` sayesinde. Karşılaştırma **işaretsiz** yapılır: `"11111111"` burada 255'tir, −1 değil. Toplam 8 bitte tutulduğundan karşılaştırma toplamın 256'ya göre kalanı üzerinde yapılır; örneğin 255 + 1 sonucu `s0` üzerinde 0'dır ve `s_o` `'0'` kalır.

### Tuzaklar

- `numeric_std` ile `std_logic_arith` aynı tasarım biriminde birlikte kullanılmaz. İkisi de `unsigned`/`signed` tanımladığından araç bu adları çözemez; hata iletisi araca göre değişir (GHDL 4.1.0: `no declaration for "unsigned" (due to conflicts)`). Bu hata iletisi ilk görüldüğünde çok kafa karıştırıcıdır.
- `numeric_std.vhd` ve `std_logic_1164.vhd` IEEE standart paketlerinin; `std_logic_arith.vhd`, `std_logic_unsigned.vhd` ve `std_logic_textio.vhd` ise Synopsys paketlerinin kaynak kodudur. Vivado gibi araçlar bu paketlerin hepsini IEEE kütüphanesi altında hazır sunar; GHDL'de Synopsys paketleri yalnızca `-fsynopsys` seçeneğiyle görünür olur. Bu dosyalar projeye eklenmez, yalnızca incelenir. Özellikle `numeric_std.vhd` içindeki `+` operatörünün nasıl tanımlandığına bakmak öğreticidir.

---

## 26.3 VHDL dosya iskeleti

**Video:** https://www.youtube.com/watch?v=zAXxeE61RMs
**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders5/vhdl_file_example.vhd`

### Bu derste

Bir VHDL dosyasında bulunabilecek her yapının nerede durduğu. Bu dosya bir program değil, **kopya kâğıdı**.

> ⚠ **Bu dosya derlenmez ve derlenmemeli.** İçinde kasıtlı hatalar, eksik tanımlar ve yarım bırakılmış satırlar var. Dosya derste "şu yapı şuraya yazılır" demek için yazılmış. Derlenirken alınan hatalar kullanıcı hatası sanılmamalıdır. GHDL 4.1.0 ilk denemede 81–83, 118, 119, 157 ve 158. satırlarda hata verir; bunlar düzeltilince eksik paket ve iki kez tanımlanan port hatası çıkar. Aşağıdaki tabloda bilinen bozuk satırlar listelenmiştir.

### Dosyanın anatomisi

Tipik düzen aşağıdaki gibidir. Zorunlu olan kısım şudur: `library`/`use` en başta yer alır, `generic` `port`'tan önce gelir, bildirimler `begin`'den önce ve kullanılmadan önce yazılır. Deklarasyon bölgesindeki bildirimlerin sırası, kullanılmadan önce bildirilme koşulu dışında serbesttir; `begin`'den sonraki eş zamanlı deyimlerin sırası ise tamamen serbesttir.

```
library / use            → kütüphaneler
entity                   → dış dünyaya bakan yüz: generic + port
architecture ... is      → iç yapı başlangıcı
    constant             ┐
    component            │ DEKLARASYON BÖLGESİ
    type / subtype       │ (begin'den önce)
    signal               ┘
begin
    component instantiation  ┐
    concurrent assignment    │ GÖVDE
    process blokları         ┘
end
```

**Deklarasyon bölgesi ile gövdeyi ayıran şey `begin`.** Yeni başlayanların sık yaptığı hatalardan biri, sinyali `begin`'den sonra tanımlamaya çalışmaktır.

### Öne çıkan yapılar

**`generic`** — Modülün parametreleri. Elaborasyon sırasında her örnek için sabitlenir: değer `generic map` ile verilir, verilmezse bildirimdeki varsayılan değer (aşağıdaki kodda `:= 100_000_000` gibi) kullanılır; çalışma anında değişen bir donanım ayarı değildir.

```vhdl
generic (
c_clkfreq   : integer := 100_000_000;
c_bitnum    : integer := 8;
c_is_sim    : boolean := false
);
```

`100_000_000` içindeki alt çizgiler sadece okunabilirlik için, VHDL bunları yok sayar. `c_is_sim` kalıbı sık kullanılır: simülasyonda sayaç limitlerini küçültmek için kullanılır; neden gerektiği Ders 10'da (Bölüm 28.2) ele alınır.

**`port` yönleri (kipleri)** — Bu bölümde ele alınanlar `in`, `out` ve `inout`'tur; dilde ayrıca `buffer` ve `linkage` kipleri vardır. Serideki isimlendirme kuralı: girişler `_i`, çıkışlar `_o`, çift yönlüler `_io` ekini alır. Zorunlu değildir; seride genellikle uygulanır, ancak 26.1'deki `and_gate` portları (`i0`, `i1`, `o`) bu ekleri taşımaz.

`inout`, çift yönlü fiziksel bir hatta (I2C'nin SDA'sı gibi) ulaşan portlar içindir. FPGA'da üç durumlu sürüş I/O pinlerinde gerçeklenir; bu nedenle fiziksel pine ulaşmayan iç bağlantılarda `in` ve `out` kullanılır.

**`type t_state is (S_START, S_OPERATION, S_TERMINATE, S_IDLE);`** — Enumerated tip; durum makinelerinin (FSM) temeli. Sentez aracı durumları, ayarlarına ve optimizasyon hedefine göre seçtiği bir kodlamaya (one-hot ya da ikili gibi) otomatik olarak çevirir. Ders 12'de (Bölüm 29) iş başında.

**Sentezlenemeyen tipler.** Derste bu tiplerin sentezde kullanımına dair bir uyarı yapılır. `time` ve `real` türünde sinyal ve portlar sentezlenemez; sinyal atamalarındaki `after` gecikmeleri ise sentez aracınca genellikle yok sayılır ve donanımda karşılığı yoktur. Bu türler tasarım dosyasında yalnızca elaborasyon sırasında tamsayıya indirgenen sabit ya da generic hesaplarında, araç desteğine bağlı olarak kullanılabilir. Kayan noktalı işlem gerektiğinde sabit noktalı aritmetik, kayan nokta IP çekirdeği, VHDL-2008 `float_pkg` ya da Ders 40'taki (Bölüm 39) gibi bir işlemci kullanılabilir.

**`downto` mu `to` mu?** İkisi de geçerlidir. `(7 downto 0)` yazımında i. bitin ağırlığı 2^i olur; bu, sayısal yorumu kolaylaştırır. Sayısal vektörlerde `downto` yaygındır; serideki kodlar da genellikle bu yönü kullanır. Dilimler vektörün yönüyle aynı yönde yazılır.

**Sinyal tanımlarında gizli ders:**

```vhdl
signal s2 : integer range 0 to 255 := 0;  -- 8 bitle temsil edilir
signal s3 : integer := 0;                 -- aralık verilmemiş: en az 32 bit kabul edilir
```

`range` verilmezse `integer` en az 32 bit kabul edilir ve araç kullanılmayan bitleri her zaman budayamaz; `range` amaçlanan genişliği açıkça belirtir. **Bu nedenle `integer` sinyallere `range` yazılması önerilir.** `range` dışına çıkan değer simülasyonda hata verir; sayaçlarda sarma açıkça kodlanmalıdır.

**Üç yazım biçimi.** Dosya, kombinasyonel mantığın üç yazım biçimini gösteriyor. Aşağıda 1. ve 3. örnek `s1`'i, 2. örnek `s0`'ı sürer; dosyada 3. örnekteki process'in burada kısaltılan `case` bloğu da `s0`'ı sürer. Aynı sinyali süren bir eş zamanlı atama ile bir process aynı mimaride birlikte yer aldığında çoklu sürücü oluşur (bkz. aşağıdaki tablo ve `s4` açıklaması):

```vhdl
-- 1) koşullu atama
s1 <= x"01" when s0 < 30 else
      x"02" when s0 < 40 else
      x"03";

-- 2) seçmeli atama
with state select
s0 <= x"01" when S_START,
      x"02" when S_OPERATION,
      x"03" when S_TERMINATE,
      x"04" when others;

-- 3) process içinde if/case
P_COMBINATIONAL : process (s0, state, input1_i, input2_i) begin
    if (s0 < 30) then
        s1 <= x"01";
    -- ... (kalan elsif/else dalları kısaltılmıştır)
    end if;
    -- ... (case bloğu kısaltılmıştır)
end process P_COMBINATIONAL;
```

Aynı fonksiyon tanımlandığında sentez genellikle eşdeğer devre üretir; `when/else` ve `if/elsif` öncelikli seçim, `with/select` ve `case` paralel seçim ifade eder. `with/select`, seçicinin alabileceği bütün değerleri kapsamak zorundadır. Değerlerin hepsi tek tek yazılmamışsa `when others` gerekir, yoksa derlenmez. Bu örnekte `when others` yerine `when S_IDLE` yazmak da kapsamı tamamlar; `std_logic_vector` seçicilerde ise `'U'`, `'X'`, `'Z'` gibi değerler yüzünden `when others` pratikte hep gerekir.

**`'Z'` — yüksek empedans:**

```vhdl
input2_io <= '0' when sda_ena_n = '0' else 'Z';
```

Açık kollektör kalıbı: hat ya aşağı çekilir ya da bırakılır, asla yukarı sürülmez. Hat bırakıldığında onu `'1'` seviyesine harici bir pull-up direnci çeker. I2C'nin çalışma prensibi budur; Ders 27'de (Bölüm 35) yeniden ele alınır.

### Dosyadaki kasıtlı/hatalı satırlar

Bu satırlar başka koda kopyalandığında anlaşılması güç hatalara yol açar. Tabloda geçen iki alt tip dosyada şöyle tanımlanmıştır:

```vhdl
subtype t_byte is bit_vector (7 downto 0);
subtype t_decimal_digit is integer range 0 to 9;
```

| Satır | Sorun |
|---|---|
| `inout1_io` iki kez tanımlı | Aynı port adı iki kez — derleme hatası |
| `signal state : t_state : S_START;` | `:` yerine `:=` olmalı |
| `signal bcd : t_decimal_digit : 0;` | Aynı hata |
| `signal opcode : t_byte : x"BA";` | Aynı hata; doğrusu: `signal opcode : t_byte := x"BA";` |
| `use work.PCK_MYPACKAGE.ALL;` | Böyle bir paket tanımlı değil — derleme hatası |
| `my_component` | Yalnızca `component` olarak bildirilmiş; karşılık gelen tanımı dosyada yok |
| `s4 <= input1_i(1) and input1_i(2) xor input2_i;` (satır 118 ve 157), `s4 <= input1_i(1) or  input1_i(2) xnor input2_i;` (satır 158) | Farklı mantıksal işleçler parantezsiz karıştırılamaz — derleme hatası |
| `s4 <= ...  -- multiple driven net eror` (satır 119) | **Kasıtlı**; `...` sözdizimi olarak da geçersiz. `s4` hem eş zamanlı bölgedeki atamalarla (satır 118–119) hem `P_COMBINATIONAL` process'i içinden (satır 157–158) sürüldüğü için çoklu sürücü oluşur |
| `s0` atamaları | Hem eş zamanlı `with/select` atamasıyla (satır 111–115) hem `P_COMBINATIONAL` içindeki `case` ile (satır 144–155) sürülüyor — çoklu sürücü |
| `s1` atamaları | Hem eş zamanlı `when/else` atamasıyla (satır 107–109) hem `P_COMBINATIONAL` içindeki `if` ile (satır 135–141) sürülüyor — çoklu sürücü |
| `input2_io <= ...` | Böyle bir port yok, `inout1_io` var |
| `clk`, `sda_ena_n` | Hiç tanımlanmamış, sadece örnek olsun diye yazılmış |

**Buradaki asıl ders (`s4` satırı):** `s4` dosyada dört yerde atanır: eş zamanlı bölgede iki atama (satır 118 ve 119) ve `P_COMBINATIONAL` process'i içinde ardışık iki atama (satır 157–158). Bir sinyal iki farklı concurrent atamayla, iki farklı process içinden ya da bir concurrent atama ile bir process içinden sürüldüğünde Vivado bu durumu çoklu sürücülü ağ (multi-driven net) olarak bildirir; bildirim sürüme ve duruma göre sentezde kritik uyarı ya da hata, implementation'daki DRC denetiminde hata olarak gelebilir. Sentez kritik uyarıyla tamamlansa bile bu uyarı göz ardı edilmemelidir. Sebebi fiziksel: iki kapı çıkışı birbirine bağlanmış olur. `std_logic` çözümlenmiş bir tip olduğundan simülatör (GHDL) hata vermez; sürücüler çakıştığında sinyal dalga formunda `'X'` olur. `std_ulogic`, `bit`, `integer` gibi çözümlenmemiş tiplerde çoklu sürücü elaborasyonda hata olarak yakalanır (GHDL 4.1.0: `too many drivers for signal`). İki davranış da küçük birer örnekle çalıştırılarak görüldü. Bu dosyada satır 118 ve 119 iki ayrı eş zamanlı atama olarak kendi aralarında çoklu sürücü oluşturur; `P_COMBINATIONAL` içindeki atamalar `s4`'e bir sürücü daha ekler. Satır 119'daki `-- multiple driven net eror` yorumu bu çoklu sürücüye işaret eder. Bu yorum derste yazılmış bir açıklamadır, Vivado'nun birebir iletisi değildir. **Aynı process içinde** iki kez atamak ise serbesttir ve tek sürücü sayılır — orada son atama kazanır; ancak sinyal ataması process askıya alındığında uygulanır, bu yüzden aradaki okumalar eski değeri görür. Satır 158'deki `-- NOT multiple driven net` yorumu bu duruma aittir. Dosyadaki process içi iki satır bunu göstermek için yazılmıştır, ancak özgün halleri farklı mantıksal işleçleri parantezsiz karıştırdığı için derlenmez. Düzeltilmiş hali:

```vhdl
P_COMBINATIONAL : process (s0, state, input1_i, input2_i) begin
    -- ...
    s4 <= (input1_i(1) and input1_i(2)) xor input2_i;
    s4 <= (input1_i(1) or  input1_i(2)) xnor input2_i;  -- NOT multiple driven net
end process P_COMBINATIONAL;
```

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 3, 4 ve 5'ine dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders4 ve ders5 klasörlerindedir.*
