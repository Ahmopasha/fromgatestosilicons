# Bölüm 26 — VHDL'in İskeleti

## 26.1 İlk proje

**Video:** https://www.youtube.com/watch?v=A4nKAHFT0RI
**Ekran:** Vivado GUI + kod yazımı
⚠ Vivado kurmadığın için birebir takip edemezsin — aşağıda GHDL karşılığı var

### Ne öğreniyorsun

Kodun donanıma giden yolculuğunun tamamı. Hoca iki girişli bir AND kapısı yazıp Vivado'nun bütün aşamalarından geçiriyor.

### Yazdığı kod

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

Serideki en küçük tasarım. Ders 6'daki `half_adder` ile aynı iskelet.

### Vivado akışı ve karşılıkları

| Aşama | Ne yapar | Sende karşılığı |
|---|---|---|
| **Synthesis** | VHDL'i LUT ve flip-flop'lara çevirir | Yok — GHDL sentez yapmaz |
| **Implementation** | Bu elemanları çipteki fiziksel slice'lara yerleştirir (placement) ve aralarını kablolar (routing) | Yok |
| **Generate Bitstream** | Çipe yüklenecek `.bit` dosyasını üretir | Yok, gerekmiyor |
| **Simulation** | Tasarımı testbench ile doğrular | **`ghdl -r`** — senin ana aracın |

Sentez sonrası Vivado'nun Device görünümünde çipin fiziksel şeması açılıyor: yeşil bloklar DSP, kırmızı bloklar Block RAM, mavi alanlar standart mantık (slice/LUT). Bu AND kapısı tek bir LUT'a yerleşiyor. Ders 1'de anlattığım LUT kavramının somut hali bu — göremeyeceksin ama neyin olduğunu biliyorsun.

### Buradaki asıl ders: XDC hatası

Hoca Generate Bitstream'de kasten hata alıyor: **`Unspecified I/O Standard`**.

Sebep şu: sentez ve implementation kısıt dosyası olmadan sorunsuz tamamlanır, çünkü mantığı kurmak için pin bilgisi gerekmez. Ama bitstream fiziksel bir çipe yüklenecek bir dosyadır; `i0`, `i1`, `o` sinyallerinin hangi bacağa ve hangi voltaj standardında (LVCMOS33 gibi) bağlanacağı bilinmeden üretilemez. Bunun için `.xdc` dosyası gerekir.

**Kısa hali: XDC'siz sentez yapabilirsin, bitstream üretemezsin.** Sen bitstream üretmeyeceğin için bu hata seni hiç ilgilendirmeyecek — repodaki `.xdc` dosyalarını da bu yüzden görmezden gelebilirsin.

### GHDL'de kendi versiyonun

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

    process begin
        for k in 0 to 3 loop
            i0 <= '1' when (k / 2) = 1 else '0';
            i1 <= '1' when (k mod 2) = 1 else '0';
            wait for 10 ns;
            assert o = (i0 and i1)
                report "HATA: dogruluk tablosu tutmadi"
                severity error;
        end loop;
        assert false report "SIM DONE" severity failure;
    end process;
end sim;
```

```bash
ghdl -a --std=08 and_gate.vhd tb_and.vhd
ghdl -e --std=08 tb_and
ghdl -r --std=08 tb_and
```

Burada `-fsynopsys` yok, çünkü bu iki dosya Synopsys paketlerini kullanmıyor. `entity work.and_gate` yazımı da dikkatini çeksin: Ders 6'daki `component` bloğuna gerek kalmadan doğrudan bağlama. Dört girdi kombinasyonunun hepsini test edip sonucu `assert` ile doğruluyor — Ders 7'de anlatacağım self-checking testbench'in en küçük hali.

---

## 26.2 Kütüphaneler ve paketler

**Video:** https://www.youtube.com/watch?v=7wBPHrVxUoc
**Dosya:** `ders4/packages.vhd` *(diğer 5 dosya IEEE kütüphanelerinin kaynak kodu — referans, derlemeye çalışma)*

### Ne öğreniyorsun

Her VHDL dosyasının tepesindeki `library` / `use` satırlarının ne işe yaradığını ve hangi paketi seçmenin ne sonuç doğurduğunu. Bu ders kitabın en önemli derslerinden biri, çünkü burada verilen karar bütün seri boyunca kodun görünüşünü belirliyor.

### Kod

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
    use IEEE.STD_LOGIC_ARITH.ALL;
    use IEEE.STD_LOGIC_UNSIGNED.ALL;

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

**`library IEEE;`** — IEEE kütüphanesini görünür kılar. Kütüphane bir klasör, paket ise o klasördeki bir dosya gibi düşün.

**`use IEEE.STD_LOGIC_1164.ALL;`** — Bu satır olmadan `std_logic` ve `std_logic_vector` tiplerini kullanamazsın. Pratikte her dosyada var. `std_logic`'in 9 değeri vardır (`'0'`, `'1'`, `'Z'`, `'X'`, `'U'`, `'L'`, `'H'`, `'W'`, `'-'`); simülasyonda en çok `'U'` (initialized değil) ve `'X'` (çakışma) ile karşılaşırsın, ikisi de dalga formunda kırmızı görünür ve "bir yerde hata var" demektir.

**`use IEEE.STD_LOGIC_ARITH.ALL;` ve `STD_LOGIC_UNSIGNED`** — Kritik nokta burası. Bu iki paket **IEEE standardı değil.** Synopsys'in yazdığı, sonradan IEEE kütüphanesinin içine konmuş eklentiler. Ne yaparlar? `std_logic_vector` üzerinde doğrudan aritmetik yapmana izin verirler. Yani `s0 <= s0_i + s1_i;` ve `if (s0 > 20)` bu paketler sayesinde çalışıyor.

**Bunlar olmadan** `s0_i + s1_i` derlenmez — çünkü `std_logic_vector` standartta sadece bir bit dizisidir, sayı değildir. Toplama işleminin ne anlama geldiği tanımsızdır.

**Standart yol ise `numeric_std`:**

```vhdl
use IEEE.NUMERIC_STD.ALL;
-- ...
s0 <= std_logic_vector(unsigned(s0_i) + unsigned(s1_i));
```

Daha uzun, ama sayının işaretli mi işaretsiz mi olduğunu **sen** söylüyorsun. `std_logic_unsigned` ile bu karar paketin adına gömülü ve dosya çapında geçerli; aynı dosyada hem işaretli hem işaretsiz aritmetik yapmak isteyince duvara toslarsın.

> **Bu serinin kodları 2020-2021'de yazılmış ve Synopsys paketlerini kullanıyor. Bugünün endüstri pratiği `numeric_std`.** Serideki kodu olduğu gibi çalıştır, sorun yok — ama kendi projene başlarken `numeric_std` kullan. Bir iş görüşmesinde `std_logic_unsigned` kullandığını söylersen bu neredeyse kesin bir soru getirir.

**`use IEEE.STD_LOGIC_TEXTIO.ALL;`** — Kodda yorum satırı olarak duruyor. Dosya okuma/yazma için; sadece simülasyonda anlamlı, sentezlenmez. Ders 45'te asıl kullanımını göreceksin.

**`signal s0 : ... := x"00";`** — `x"00"` onaltılık gösterim, `"00000000"` ile aynı. Sinyale ilk değer atamak FPGA'de gerçekten çalışır (bitstream yüklenirken flip-flop'lar bu değerle başlar). ASIC'te çalışmaz; orada reset sinyali şarttır. Bu yüzden ASIC dünyasından gelenler bu alışkanlığı yadırgar.

**`if (s0 > 20)`** — 8-bitlik bir vektörü tam sayıyla karşılaştırıyor. Yine `std_logic_unsigned` sayesinde. Karşılaştırma **işaretsiz** yapılır: `"11111111"` burada 255'tir, −1 değil.

### Tuzaklar

- `numeric_std` ile `std_logic_arith`'i **aynı dosyada** kullanma. İkisi de `unsigned`/`signed` tanımlar, araç hangisini kastettiğini bilemez ve `ambiguous` hatası verir. Bu hata mesajı ilk gördüğünde çok kafa karıştırıcıdır; sebebi neredeyse her zaman budur.
- `ders4` klasöründeki `numeric_std.vhd`, `std_logic_arith.vhd`, `std_logic_1164.vhd` dosyaları IEEE'nin kendi kaynak kodları. Hoca "içinde ne var" diye göstermek için koymuş. Projene ekleme, sadece oku — özellikle `numeric_std.vhd` içindeki `+` operatörünün nasıl tanımlandığına bakmak öğretici.

---

## 26.3 VHDL dosya iskeleti

**Video:** https://www.youtube.com/watch?v=zAXxeE61RMs
**Dosya:** `ders5/vhdl_file_example.vhd`

### Ne öğreniyorsun

Bir VHDL dosyasında bulunabilecek her yapının nerede durduğu. Bu dosya bir program değil, **kopya kâğıdı**.

> ⚠ **Bu dosya derlenmez ve derlenmemeli.** İçinde kasıtlı hatalar, eksik tanımlar ve yarım bırakılmış satırlar var. Hoca "şu yapı şuraya yazılır" demek için yazmış. Vivado'ya atıp hata alınca "ben mi yanlış yaptım" diye düşünme. Aşağıda hangi satırların bozuk olduğunu tek tek işaretledim.

### Dosyanın anatomisi

Sıra **zorunlu**. Bu sırayı bozarsan derlenmez:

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

**Deklarasyon bölgesi ile gövdeyi ayıran şey `begin`.** Yeni başlayanların en sık hatası sinyali `begin`'den sonra tanımlamaya çalışmak.

### Öne çıkan yapılar

**`generic`** — Modülün parametreleri. Derleme zamanında sabitlenir, donanımda "ayar" değildir.

```vhdl
generic (
c_clkfreq   : integer := 100_000_000;
c_bitnum    : integer := 8;
c_is_sim    : boolean := false
);
```

`100_000_000` içindeki alt çizgiler sadece okunabilirlik için, VHDL bunları yok sayar. `c_is_sim` kalıbı çok işine yarayacak: simülasyonda sayaç limitlerini küçültmek için kullanılır (Ders 10'da neden gerektiğini göreceksin).

**`port` yön ekleri** — `in`, `out`, `inout`. Hocanın isimlendirme kuralı: girişler `_i`, çıkışlar `_o`, çift yönlüler `_io`. Zorunlu değil ama seri boyunca tutarlı, benimse.

`inout` yalnızca gerçekten çift yönlü fiziksel hat için (I2C'nin SDA'sı gibi). İç sinyallerde asla kullanma.

**`type t_state is (S_START, S_OPERATION, S_TERMINATE, S_IDLE);`** — Enumerated tip; durum makinelerinin (FSM) temeli. Sentez aracı bunları otomatik olarak bit kodlarına çevirir ve genelde senin elle yapacağından daha iyi kodlar. Ders 12'de iş başında.

**Sentezlenemeyen tipler.** Hoca bu derste kesin bir uyarı yapıyor: `time` ve `real` tipleri **yalnızca simülasyonda** kullanılabilir, sentezleyici bunları donanıma çeviremez. Testbench'inde `constant c_clkperiod : time := 10 ns;` yazabilirsin ama tasarım dosyanda yazamazsın. Kayan noktalı sayı gerekiyorsa sabit noktalı aritmetik tasarlaman ya da Ders 40'taki gibi bir işlemci koyman gerekir.

**`downto` mu `to` mu?** `(7 downto 0)` ile `(0 to 7)` arasındaki fark yalnızca indeksleme yönü. İkisi de geçerli, ama sektör alışkanlığı her zaman `downto`. Sebep okunabilirlik: en anlamlı bit solda durur, tıpkı normal sayı yazımındaki gibi. Serideki bütün kod `downto` kullanıyor, sen de kullan.

**Sinyal tanımlarında gizli ders:**

```vhdl
signal s2 : integer range 0 to 255 := 0;  -- 8 bit donanım
signal s3 : integer := 0;                 -- 32 bit donanım
```

`range` koymayı unutursan sentez aracı 32 bit üretir. Sadece 0-255 arası sayacaksan 24 biti boşa harcamış olursun. **Her `integer` sinyaline `range` yaz.** Bu, serideki en pratik tek kuraldır.

**Üç eşdeğer yazım biçimi.** Dosya aynı mantığı üç ayrı şekilde gösteriyor:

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
    elsif ...
end process P_COMBINATIONAL;
```

Üçü de **aynı donanımı** üretir. Seçim tamamen okunabilirlik meselesi. `with select` her ihtimali kapsamak zorundadır — `when others` yoksa derlenmez.

**`'Z'` — yüksek empedans:**

```vhdl
input2_io <= '0' when sda_ena_n = '0' else 'Z';
```

Açık kollektör kalıbı: hattı ya aşağı çek ya da bırak, asla yukarı sürme. I2C'nin çalışma prensibi budur, Ders 27'de tekrar karşına çıkacak.

### Dosyadaki kasıtlı/hatalı satırlar

Bunları bilerek listeliyorum, çünkü kopyalayıp kendi kodunda kullanırsan saatini yersin:

| Satır | Sorun |
|---|---|
| `inout1_io` iki kez tanımlı | Aynı port adı iki kez — derleme hatası |
| `signal state : t_state : S_START;` | `:` yerine `:=` olmalı |
| `signal bcd : t_decimal_digit : 0;` | Aynı hata |
| `signal opcode : t_byte : x"BA";` | Aynı hata; ayrıca `t_byte` bir `bit_vector`, `x"BA"` gösterimiyle uyuşmaz |
| `s4 <= ...` | Yorumda "multiple driven net eror" yazıyor — **kasıtlı**, iki ayrı yerden sürülen sinyalin hata verdiğini göstermek için |
| `input2_io <= ...` | Böyle bir port yok, `inout1_io` var |
| `clk`, `sda_ena_n` | Hiç tanımlanmamış, sadece örnek olsun diye yazılmış |

**Buradaki asıl ders (`s4` satırı):** Bir sinyale **iki farklı concurrent atama** ya da **iki farklı process içinden atama** yaparsan araç `multiple driven net` hatası verir. Sebebi fiziksel: iki kapı çıkışını birbirine bağlamış olursun. Ama **aynı process içinde** iki kez atamak serbesttir — orada son atama kazanır, tıpkı sıradan bir programlama dilindeki gibi. Dosyadaki şu iki satır tam olarak bunu gösteriyor:

```vhdl
s4 <= input1_i(1) and input1_i(2) xor input2_i;
s4 <= input1_i(1) or  input1_i(2) xnor input2_i;  -- NOT multiple driven net
```

---
