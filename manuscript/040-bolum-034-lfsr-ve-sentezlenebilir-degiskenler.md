# Bölüm 34 — LFSR ve Sentezlenebilir Değişkenler

## 34.1 Rastgele sayı üreteci

**Video:** https://www.youtube.com/watch?v=ZTCh8MI_Fno

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders24/lfsr.vhd`, `VHDL_ile_FPGA_PROGRAMLAMA/ders24/tb_lfsr.vhd`

### ⚠ GHDL uyumluluğu: aggregate başlangıç değeri

Bu bölümdeki iki dosyanın (`lfsr.vhd`, `tb_lfsr.vhd`) olduğu hâliyle GHDL'de analiz edilememesi beklenir. Hatanın nedeni aşağıda açıklanmıştır; düzeltmesi basittir, ancak önceden bilinmezse hata ayıklamak zaman alabilir. Burada adı geçen `polynomial`, `datareg` ve yükleme darbesi sonraki alt başlıklarda anlatılır.

```vhdl
signal polynomial : std_logic_vector (c_datawidth-1 downto 0)
                  := (c_datawidth-1 => '1', others => '0');
```

GHDL'nin, seçimin yerel olarak statik olmadığını ve `others` ile birlikte kullanılamayacağını belirten bir hata vermesi beklenir (iletinin tam metni sürüme göre değişebilir).

IEEE Std 1076-2008'e göre (madde 9.3.3.3, dizi aggregate'leri): bir aggregate içinde **yerel olarak statik olmayan**, yani değeri birim tek başına derlenirken hesaplanamayan bir seçim (burada `c_datawidth-1`; generic'in değeri ancak tasarım kurulurken, elaborasyon aşamasında belli olur) ancak tek başınaysa kullanılabilir; `others` ile birlikte kullanılamaz. Vivado bu kuralı esneterek yapıyı kabul eder, bu yüzden uyumsuzluk Vivado'da hata olarak ortaya çıkmaz; GHDL ise kuralı standarttaki biçimiyle uygular.

**Düzeltme:** `architecture`'ın bildirim bölgesine, `polynomial` ve `datareg` sinyallerinin bildiriminden önce aşağıdaki fonksiyon eklenir:

```vhdl
function f_seed (n : integer) return std_logic_vector is
    variable v : std_logic_vector (n-1 downto 0) := (others => '0');
begin
    v(n-1) := '1';
    return v;
end function;
```

Özgün kodda `datareg` de aynı kalıpla başlatılır ve bu bildirimin de aynı hatayı vermesi beklenir; bu yüzden iki sinyal de bu fonksiyonla başlatılır:

```vhdl
signal polynomial : std_logic_vector (c_datawidth-1 downto 0) := f_seed(c_datawidth);
signal datareg    : std_logic_vector (c_datawidth-1 downto 0) := f_seed(c_datawidth);
```

`f_seed`, `datareg`'e sıfır olmayan bir başlangıç durumu verir (sıfır kilitlenmesini önler; bu durum aşağıda "LFSR nedir" başlığında açıklanır), `polynomial` için de özgün koddaki başlangıç desenini korur.

`tb_lfsr.vhd`'de de `c_datawidth` bir generic olduğundan `poly_i` sinyalinin başlangıç değerindeki aynı kalıbın aynı hatayı vermesi, dolayısıyla GHDL'nin iki dosyayı da reddetmesi beklenir. Testbench, yükleme darbesinden önce `poly_i`'ye değer atadığı için başlangıç değeri önemsizdir; `(others => '0')` yeterlidir.

Bu düzeltmeler uygulandığında, koda göre simülasyonun yaklaşık 11.210 ns'de (testbench'te saat periyodu 10 ns; 20 çevrim bekleme + 1 çevrim yükleme darbesi + 1100 çevrim bekleme = 1.121 çevrim) testbench'teki "SIM DONE" iletisiyle bitmesi beklenir. İleti `severity failure` ile verildiği için GHDL bunu hata olarak bildirir; bu beklenen bir durumdur.

### LFSR nedir

LFSR (Linear Feedback Shift Register, doğrusal geri beslemeli kaydırmalı yazmaç) bir kaydırmalı yazmaçtır; "doğrusal" niteliği geri beslemenin XOR ile kurulmasından gelir. Her adımda içerik bir bit kayar ve en alta, seçilmiş bitlerin XOR'u geri beslenir. Ortaya çıkan dizi gürültüye benzer, ancak tamamen deterministiktir: aynı polinom ve aynı başlangıç durumuyla her seferinde aynı diziyi üretir. Bu yüzden dizi gerçek rastgele değil, **sözde rastgele** (pseudo-random) bir dizidir.

Kullanım alanları: sözde rastgele gürültü üretimi, akış şifrelerinde yapı taşı (tek başına kriptografik açıdan güvenli değildir), telekomünikasyonda veri karıştırma (scrambling) ve yayılı spektrum, CRC hesaplama.

**Polinom**, hangi bitlerden geri besleme alınacağını belirleyen seçimdir. n bitlik bir LFSR en fazla 2ⁿ−1 farklı durum üretir; sıfır durumu hariçtir çünkü hepsi sıfırken XOR sonsuza kadar sıfır üretir ve sistem kilitlenir. 10 bit için bu üst sınır 1.023'tür.

Ama **her polinom bu döngüyü vermez.** Bu azami uzunluğu veren polinomlara ilkel (primitive) polinom denir. 10 bit için derste x¹⁰ + x⁷ + 1 kullanılır: 1 tabanlı sayımla 7. ve 10. bitler, koddaki 0 tabanlı vektörde `polynomial(6)` ve `polynomial(9)`. Genel olarak xᵏ terimi `polynomial(k-1)` bitine karşılık gelir; polinomdaki +1 teriminin vektörde karşılığı yoktur, `polynomial(0)` x¹ terimidir. Derste ilkel olmayan bir polinom yüklendiğinde dizinin 1.023 yerine 31 adımda tekrar ettiği gösterilir. Bu deney, polinom seçiminin önemini açıkça gösterir.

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

`timer`, kaydırmayı `c_timerlim` saat çevriminde bire yavaşlatır (`c_timerlim = c_clkfreq/c_shiftfreq`; varsayılan değerlerle 100 MHz / 100 Hz = 1.000.000, testbench'in geçirdiği `c_shiftfreq = 100_000_000` ile 1, yani her saat çevriminde bir kaydırma); `enable_i = '0'` iken `timer` saymaz ve LFSR durur. `number_o`, mimarinin sonundaki eş zamanlı `number_o <= datareg;` atamasıyla `datareg`'in çıkışa verilmiş hâlidir. Bölüm sonundaki alıştırmada geçen "adım", saat çevrimi değil kaydırma sayısıdır. Bu modülün kart üzerinde çekiliş için kullanımı Bölüm 33.3'te anlatılmıştır.

### `variable` ve `for` döngüsü

Derste, anlatıcının kendi sentezlenebilir RTL tasarımlarında `variable` ve düz bir `for` döngüsünü ilk kez burada kullandığı söylenir. Nedeni aşağıda açıklanır.

**Signal ile variable arasındaki fark:**

| | Atama | Ne zaman etkili olur |
|---|---|---|
| `signal` | `<=` | Process askıya alındıktan sonra; aynı process'teki sonraki satırlar eski değeri okur |
| `variable` | `:=` | **Hemen**, o satırda |

Döngüde `tmp := (datareg(i) and polynomial(i)) xor tmp;` satırı her turda bir önceki turun sonucunu kullanır. Bu, birikimli bir işlemdir.

`tmp` bir *signal* olsaydı, döngünün 10 turu da aynı eski değeri okurdu ve sadece son atama geçerli olurdu. Bu durumda döngü işlevini yerine getirmezdi. Tek bir process içindeki böyle bir döngüde birikim için variable gerekir.

**Peki bu ne üretir?** Döngü donanımda dönmez. Sentez aracı döngüyü açar: `c_datawidth = 10` için 10 AND (maske) kapısı ve bunların çıkışlarını birleştiren bir XOR yapısı; tümü kombinasyoneldir ve sonuç tek çevrimde hazırdır. Kod bir zincir tarif eder; araç bunu daha dengeli bir yapıya indirgeyebilir. Bölüm 27'deki (Ders 6) `generate` yapısına benzer; ancak orada modül kopyalanırken burada kapılar art arda bağlanır.

**`and polynomial(i)` ne işe yarar?** Maske görevi görür. Polinomun 1 olduğu konumlardaki `datareg` bitleri XOR'a girer; 0 olan konumlarda `and` sonucu 0 olur ve XOR'da etkisiz kalır (`0 xor x = x`). Böylece hangi bitlerden geri besleme alınacağı çalışma zamanında değiştirilebilir — polinom sabit değildir, `poly_i` portundan yüklenebilir.

**`tmp := '0';` neden en başta?** Process içindeki variable'lar, process'in bir etkinleşmesinden ötekine değerini korur. `tmp` başlangıç değeri olmadan bildirildiği için ilk değeri `'U'`dur. Bu satır olmazsa simülasyonda ilk kaydırmada XOR sonucu `'U'` olur ve `datareg`'e yayılır. Sentezde ise `tmp`'nin, önceki hesabın sonucunu tutan fazladan bir yazmaç olarak çıkarılması ve bu değerin sonraki XOR'a karışması beklenir.

### Yükleme kenarı yakalama

```vhdl
load_next <= load_i;

if (load_i = '1' and load_next = '0') then
    polynomial <= poly_i;
end if;
```

Klasik bir **yükselen kenar algılayıcı** (rising edge detector); saat için kullanılan `rising_edge(clk)` fonksiyonundan farklı olarak burada bir veri sinyalinin kenarı yakalanır. `load_next`, adına karşın `load_i`'nin bir önceki çevrimdeki değerini tutar. İkisi karşılaştırıldığında `load_i`'nin tam da bu çevrimde 0'dan 1'e geçtiği anlaşılır.

Neden kullanılır: `load_i` birden fazla çevrim boyunca 1 kalabilir. Kenar yakalama sayesinde `poly_i` yalnızca `load_i`'nin 0'dan 1'e geçtiği çevrimde örneklenir; `load_i` 1 kaldığı sürece `poly_i`'deki değişiklikler polinomu etkilemez. Aynı kalıp Bölüm 31.2'deki UART üst modülünde (buton) ve Bölüm 35'teki SPI ve I2C ana modüllerinde de kullanılır.

### Çalıştırma

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders24
# önce yukarıdaki iki düzeltme (lfsr.vhd'de f_seed, tb_lfsr.vhd'de poly_i) uygulanmalıdır
ghdl -a --std=08 -fsynopsys lfsr.vhd tb_lfsr.vhd
ghdl -e --std=08 -fsynopsys tb_lfsr
# simülasyon testbench'teki SIM DONE (severity failure) ile kendiliğinden biter; --stop-time yalnızca üst sınırdır
ghdl -r --std=08 -fsynopsys tb_lfsr --wave=l.ghw --stop-time=3ms
gtkwave l.ghw
```

**Alıştırma:** `tb_lfsr.vhd`'deki `poly_i <= "1001000000";` satırı, dosyada yorum satırı olarak duran `"1001100001"` değeriyle (bitler 9, 6, 5 ve 0; x¹⁰ + x⁷ + x⁶ + x + 1) değiştirilir ve `number_o`'nun kaç adımda tekrar ettiği dalga formundan sayılır; koda göre beklenen değer 31'dir. Sayım `load_i` darbesinden sonraki kaydırmalardan başlatılır; darbeden önceki 20 çevrimde LFSR kendi başlangıç polinomu `"1000000000"` ile çalışır (yalnızca bit 9 geri beslenir) ve yazmaç içeriği yalnızca döner. 1.023 yerine 31 adım görülmesi, bu polinomun ilkel olmamasından kaynaklanır; derste kullanılan ilkel polinom `"1001000000"` ile koda göre 1.023 adım beklenir. Tekrar uzunluğu polinoma bağlıdır: başka ilkel polinomlar da 1.023 adım verir, ilkel olmayanlarda periyot daha kısadır ve başlangıç durumuna göre değişebilir; en üst biti 0 olan polinomlarda dizi başlangıç durumuna dönmeyebilir.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 23'üne dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders24 klasöründedir.*
