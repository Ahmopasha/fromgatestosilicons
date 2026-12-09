# Bölüm 34 — LFSR ve Sentezlenebilir Değişkenler

## 34.1 Rastgele sayı üreteci

**Video:** https://www.youtube.com/watch?v=ZTCh8MI_Fno
**Dosya:** `ders24/lfsr.vhd`, `ders24/tb_lfsr.vhd`
**Ekran:** Vivado'da kod + simülasyon + slayt — tam takip edilebilir

### ⚠ Bu dersin kodu GHDL'de derlenmiyor

Repodaki tüm dosyalar arasında **sadece bu ikisi** GHDL'de hata veriyor. Sebebini buldum, düzeltmesi basit ama önceden bilmezsen bir akşamını yersin.

```vhdl
signal polynomial : std_logic_vector (c_datawidth-1 downto 0)
                  := (c_datawidth-1 => '1', others => '0');
```

GHDL'in verdiği hata:

```
error: not static choice exclude others choice
error: non-locally static choice for an aggregate is allowed only if only choice
```

VHDL standardı şunu söylüyor: bir aggregate içinde **yerel olarak statik olmayan** bir seçim (burada `c_datawidth-1`, çünkü bir generic'e bağlı) ancak tek başınaysa kullanılabilir; `others` ile birlikte kullanılamaz. Vivado bu kuralı esnetiyor ve kabul ediyor, GHDL standarda harfiyen uyuyor. Kod Vivado'da çalıştığı için hoca farkında değil.

**Düzeltme** — bir fonksiyon ekle, `architecture`'ın deklarasyon bölgesine:

```vhdl
function f_seed (n : integer) return std_logic_vector is
    variable v : std_logic_vector (n-1 downto 0) := (others => '0');
begin
    v(n-1) := '1';
    return v;
end function;
```

Sonra iki sinyali de bununla başlat:

```vhdl
signal polynomial : std_logic_vector (c_datawidth-1 downto 0) := f_seed(c_datawidth);
signal datareg    : std_logic_vector (c_datawidth-1 downto 0) := f_seed(c_datawidth);
```

`tb_lfsr.vhd`'de de aynı kalıp var (`poly_i` sinyali). Orada seed'in içeriği önemli değil, `(others => '0')` yeterli.

Bu düzeltmelerle test ettim: simülasyon 11210 ns'de "SIM DONE" ile bitiyor.

### LFSR nedir

Kaydırmalı bir yazmaç. Her adımda içerik bir bit kayar ve en alta, seçilmiş bitlerin XOR'u geri beslenir. Ortaya çıkan dizi gürültüye benziyor ama tamamen deterministik — aynı başlangıçtan aynı diziyi üretir. Bu yüzden **pseudo-random**, gerçek rastgele değil.

Kullanım alanları: beyaz gürültü üretimi, kriptografi, telekomünikasyonda veri yayını, CRC doğrulaması.

**Polinom**, hangi bitlerden geri besleme alınacağını belirleyen seçim. N bitlik bir LFSR en fazla 2ⁿ−1 farklı durum üretir; sıfır durumu hariçtir çünkü hepsi sıfırken XOR sonsuza kadar sıfır üretir ve sistem kilitlenir. 10 bit için maksimum 1023.

Ama **her polinom bu döngüyü vermez.** Hoca 10 bit için 7. ve 10. bitleri Vikipedi'den buluyor. Sonra deney yapıyor: kasten yanlış bir polinom giriyor ve dizi 1023 yerine sadece 31 adımda kendini tekrar ediyor. Polinom seçiminin neden önemli olduğunu bundan iyi anlatan bir gösteri yok.

### Kodun kalbi

```vhdl
P_MAIN : process (clk) is
    variable tmp : std_logic;
begin
if (rising_edge(clk)) then

    tmp := '0';

    load_next <= load_i;

    if (load_i = '1' and load_next = '0') then
        polynomial <= poly_i;
    end if;

    if (enable_i = '1') then
        if (timer = c_timerlim-1) then

            datareg(c_datawidth-1 downto 1) <= datareg(c_datawidth-2 downto 0);

            for i in 0 to c_datawidth-1 loop
                tmp := (datareg(i) and polynomial(i)) xor tmp;
            end loop;
            datareg(0) <= tmp;

            timer <= 0;
        else
            timer <= timer + 1;
        end if;
    end if;

end if;
end process;
```

### `variable` — serinin ilk kez kullandığı yapı

Hoca burada kariyerinde ilk kez sentezlenebilir bir RTL tasarımında `variable` ve düz bir `for` döngüsü kullandığını söylüyor. Sebebi öğretici.

**Signal ile variable arasındaki fark:**

| | Atama | Ne zaman etkili olur |
|---|---|---|
| `signal` | `<=` | Process askıya alındığında |
| `variable` | `:=` | **Hemen**, o satırda |

Döngüye bak: `tmp := (datareg(i) and polynomial(i)) xor tmp;` — her tur bir önceki turun sonucunu kullanıyor. Bu birikimli bir işlem.

`tmp` bir *signal* olsaydı, döngünün 10 turu da aynı eski değeri okurdu ve sadece son atama geçerli olurdu. Döngü işe yaramazdı. Birikim gerektiren yerde variable zorunlu.

**Peki bu ne üretir?** Döngü donanımda dönmüyor. Sentez aracı bunu 10 girişli bir XOR ağacına açıyor — kombinasyonel bir kapı yığını, tek çevrimde sonuç veriyor. Ders 6'daki `generate` gibi düşün, ama orada modül kopyalanıyordu, burada kapı zinciri kuruluyor.

**`and polynomial(i)` ne işe yarıyor?** Maske. Polinomda 1 olan bitler XOR'a girer, 0 olanlar `and` sonucu 0 olur ve XOR'da etkisiz kalır (`0 xor x = x`). Böylece hangi bitlerden geri besleme alınacağını çalışma zamanında değiştirebiliyorsun — polinom sabit değil, `poly_i` portundan yüklenebiliyor.

**`tmp := '0';` neden en başta?** Variable'lar process çağrıları arasında değerini korur. Sıfırlamazsan bir önceki çevrimin kalıntısı XOR'a karışır. Bu satır unutulursa devre sessizce yanlış çalışır.

### Yükleme kenarı yakalama

```vhdl
load_next <= load_i;

if (load_i = '1' and load_next = '0') then
    polynomial <= poly_i;
end if;
```

Klasik bir **rising edge detector**. `load_next` bir çevrim gecikmiş `load_i`. İkisi karşılaştırıldığında `load_i`'nin tam da bu çevrimde 0'dan 1'e geçtiği anlaşılıyor.

Neden gerekli: `load_i` birden fazla çevrim boyunca 1 kalabilir. Bu kalıp olmasaydı polinom her çevrimde yeniden yüklenirdi. Bu iki satırlık kalıbı UART ve SPI modüllerinde de göreceksin.

### Koştur

```bash
cd ders24
# önce yukarıdaki f_seed düzeltmesini uygula
ghdl -a --std=08 -fsynopsys lfsr.vhd tb_lfsr.vhd
ghdl -e --std=08 -fsynopsys tb_lfsr
ghdl -r --std=08 -fsynopsys tb_lfsr --wave=l.ghw --stop-time=3ms
gtkwave l.ghw
```

**Alıştırma:** Polinomu kasten boz (`poly_i`'ye rastgele bir değer ver) ve `number_o`'nun kaç adımda tekrar etmeye başladığını dalga formundan say. Hocanın 31 adımda gösterdiği şeyi kendi gözünle doğrula.

---
