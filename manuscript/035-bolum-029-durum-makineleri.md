# Bölüm 29 — Durum Makineleri

## 29.1 Debounce: ilk state machine

**Video:** https://www.youtube.com/watch?v=tVT7DAJUqFM

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders12/debounce.vhd` (Ders 11'in kodu depoda ders12 klasöründedir.)

### Çözülen problem

Mekanik bir anahtar konum değiştirirken sinyal temiz bir şekilde 0'dan 1'e geçmeyebilir. Metal temas ederken birkaç milisaniye boyunca sıçrayabilir: 0-1-0-1-0-1. Bu durumda dijital devre tek bir basışı üç ayrı basış (üç yükselen kenar) olarak görür; bir kez artması beklenen sayaç üç kez artar.

Çözüm sezgisel: sinyal değiştiğinde bu değişikliğe hemen güvenilmez, sinyalin belirli bir süre o seviyede kalması beklenir. Kaldıysa değişiklik kabul edilir; kalmadıysa gürültü sayılıp yok sayılır.

Bu bekleme mantığını iç içe `if`'lerle yazmak mümkündür, ancak okunması ve bakımı zorlaşır. State machine, adım adım ilerleyen bu tür bekleme mantığını düzenli biçimde ifade etmenin yaygın bir yoludur.

### Durumlar

```vhdl
type t_state is (S_INITIAL, S_ZERO, S_ZEROTOONE, S_ONE, S_ONETOZERO);
signal state : t_state := S_INITIAL;
```

- **S_ZERO** — sinyal kararlı şekilde 0
- **S_ZEROTOONE** — sinyal 1 oldu, sayaç çalışıyor, değişiklik henüz kabul edilmedi
- **S_ONE** — sinyal kararlı şekilde 1
- **S_ONETOZERO** — sinyal 0 oldu, sayaç çalışıyor
- **S_INITIAL** — sadece açılışta bir kez

Enumerated tip kullanmanın kazancı: sentez aracı durum kodlamasını kendisi seçer; elle `"000"`, `"001"` gibi bit kodu atamak gerekmez.

### S_INITIAL neden var

```vhdl
generic ( c_initval : std_logic := '0' );
...
when S_INITIAL =>
    if (c_initval = '0') then
        state <= S_ZERO;
    else
        state <= S_ONE;
    end if;
```

Tek çevrim yaşayan bir durum. Devre enerjilendiğinde `c_initval` generic'ine bakıp doğru başlangıç durumuna atlıyor.

Hocanın derste verdiği gerekçe güvenlik. Örnek olarak bir ateşleyici sistem ele alınsın: kart açıldığında anahtar zaten 1 konumundaysa ve devre bunu "0'dan 1'e geçiş" sanarsa, kimse butona basmadan tetikleme sinyali gider. `c_initval`, sonlu durum makinesinin (FSM, Finite State Machine) başlangıç durumunu seçer; böylece "bu sistem 1'de başlar, bu bir geçiş değil" denebilir. `c_initval` tasarım sırasında seçilen sabit bir değerdir ve girişin açılışta beklenen seviyesiyle eşleşmelidir; giriş açılışta öteki seviyedeyse devre bunu bekleme süresinin ardından bir geçiş olarak kabul eder. Açılışta sahte bir geçiş görülmemesi için çıkışın ve bu çıkışı izleyen kenar algılayıcıdaki önceki örneğin (Bölüm 29.2'deki `sw1_previus` gibi) ilk değerlerinin de aynı başlangıç değeriyle tutarlı olması gerekir.

Bu, kodda görünmeyen türden bir tasarım kararı. İlk bakışta beş durumdan biri gereksiz görünebilir; gerekçesi yukarıda açıklanan açılış güvenliğidir.

### Sayaç limiti — isimlendirme tuzağı

```vhdl
constant c_timerlim : integer := c_clkfreq/c_debtime;
```

`c_debtime` adı "debounce süresi" gibi okunuyor ama **bölen**. Varsayılan 1.000 ile: 100.000.000 / 1.000 = 100.000 tik. 10 ns periyotla bu 1 ms eder.

Yani `c_debtime = 1000` "1.000 milisaniye" değil, "saniyenin binde biri" demek. Değer **büyütüldükçe bekleme süresi kısalır.** Bölme tamsayı bölmesidir; `c_clkfreq/c_debtime` en az 1 olmalıdır. İsim tersini çağrıştırıyor; yeni yazılan kodda `c_debounce_divisor` gibi bir ad daha açıklayıcı olur.

### İki process, iki yön

Tasarımın omurgası burada. Ana FSM ve sayaç ayrı process'ler ve birbirlerine iki sinyalle bağlılar:

```
FSM ──── timer_en ────► P_TIMER      "saymaya başla / dur"
FSM ◄─── timer_tick ─── P_TIMER      "süre doldu"
```

```vhdl
P_TIMER : process (clk) begin
if (rising_edge(clk)) then
    if (timer_en = '1') then
        if (timer = c_timerlim-1) then
            timer_tick <= '1';
            timer      <= 0;
        else
            timer_tick <= '0';
            timer      <= timer + 1;
        end if;
    else
        timer      <= 0;
        timer_tick <= '0';
    end if;
end if;
end process;
```

`timer_en = '0'` olduğunda sayaç sıfırlanıyor. Yani her geçiş denemesi temiz sayfadan başlıyor — gürültü yüzünden yarıda kesilen bir bekleme, sonraki denemeye devredilmiyor. Bu, sinyalin bekleme süresi boyunca kesintisiz aynı seviyede kalması koşulunun gereğidir.

Bu handshake kalıbına (bir modül "başlat" der, öteki "bitti" der) benzer başlat ve bitti sinyalleri, sonraki bölümlerdeki UART (Bölüm 31) ve SPI/I2C (Bölüm 35) modüllerinde de kullanılır.

### Geçiş durumundaki iki `if` — `elsif` değil

```vhdl
when S_ZEROTOONE =>

    signal_o <= '0';
    timer_en <= '1';

    if (timer_tick = '1') then
        state    <= S_ONE;
        timer_en <= '0';
    end if;

    if (signal_i = '0') then
        state    <= S_ZERO;
        timer_en <= '0';
    end if;
```

İki ayrı `if`, `elsif` değil. Sonuç şu: ikisi de aynı çevrimde doğruysa **ikincisi kazanır**, çünkü bir process'in aynı çalıştırılmasında aynı sinyale yapılan gecikmesiz atamalardan sonuncusu geçerlidir; bu kural Bölüm 26.3'te (Ders 5) anlatılmıştı.

Bu sıralama tutucu bir sonuç verir: FSM aynı saat kenarında hem `timer_tick = '1'` hem `signal_i = '0'` görürse ikinci `if`'teki atama geçerli olur; "süre doldu, kabul et" yerine "sinyal düştü, iptal et" davranışı ortaya çıkar. Şüphe durumunda geri dönülür.

`signal_o <= '0'` satırına da dikkat: geçiş durumu boyunca çıkış eski değerinde kalıyor. Debounce'un tanımı bu — çıkış ancak giriş, bekleme süresi boyunca her saat kenarında yeni seviyede örneklendikten sonra değişir.

`signal_i` saate göre asenkron bir giriştir; pratikte FSM'ye verilmeden önce iki flip-flop'lu bir eşzamanlayıcıdan geçirilir. Amaç, giriş saat kenarına çok yakın değiştiğinde ilk yazmaçta oluşabilecek kararsız (metastabil) değerin FSM'ye ulaşma olasılığını azaltmaktır (Bölüm 38). Depodaki `ders12/top.vhd`'de `debounce_i` örneğinin girişi doğrudan `sw_i(0)`'dır; bu bölümdeki kesitler ve depo örneği ayrı bir eşzamanlayıcı içermez.

### Uygulama

Bu modül için klasörde hazır bir testbench bulunur (`ders12/tb_debounce.vhd`; içeriği Bölüm 29.2'de açıklanır). Aşağıdaki komutlar deponun kök klasöründen başlanarak çalıştırılır:

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders12
ghdl -a --std=08 -fsynopsys debounce.vhd tb_debounce.vhd
ghdl -e --std=08 -fsynopsys tb_debounce
ghdl -r --std=08 -fsynopsys tb_debounce --wave=w.ghw
gtkwave w.ghw
```

Simülasyon 9.750 µs'de "SIM DONE" iletisiyle sonlanır. Testbench simülasyonu `severity failure` düzeyinde bir `assert` ile bilerek durdurur; GHDL bunu bir assertion hatası olarak bildirir ve sıfırdan farklı çıkış koduyla döner. Bu, testin başarısız olduğu anlamına gelmez: ileti yalnızca uyaran dizisinin sonuna gelindiğini bildirir, işlevsel kontrol dalga biçimi üzerinden yapılır. Testbench saati 10 ns periyotla çalıştığı için 9.750 µs boyunca yaklaşık bir milyon (975.000) saat çevrimi kaydedilir; dalga dosyası yaklaşık 15 MB tutar. GTKWave'de `signal_i`, `signal_o` ve `state` sinyalleri yan yana incelenir. Görülmesi gereken şey: `signal_i` sıçrarken `signal_o`'nun kıpırdamaması. Kitap için yapılan çalıştırmada `signal_i` 13 kez değişti, `signal_o` yalnızca iki kez: girişin 1'de kaldığı 3.350 µs'den 1 ms 35 ns sonra 1'e, 0'da kaldığı 7.750 µs'den 1 ms 35 ns sonra 0'a geçti.

**Alıştırma:** `tb_debounce.vhd`'deki generic'ler (`c_clkfreq`, `c_debtime`, `c_initval`) generic map ile DUT'a geçer. `c_clkfreq` 100_000 yapılırken testbench'teki saat periyodu da 10 ns'den 10 µs'ye çıkarılır; `c_timerlim` 100 tike iner, ama 100 tik 10 µs periyotla yine 1 ms ettiği için 1 ms'lik pencere korunur ve aynı 9.750 µs yaklaşık 975 çevrime iner. Yalnızca `c_clkfreq` değiştirilip saat periyodu bırakılırsa bekleme 1 µs'ye iner, 50–200 µs'lik gürültü darbeleri de kabul edilir ve test anlamını yitirir. Ölçeklemeden sonra testbench'teki uyaran süreleri ayrıca kontrol edilmelidir: gürültü darbeleri yeni saat periyodundan (10 µs) uzun olmalı, kabul edilmesi beklenen kararlı seviyeler de 1 ms'lik sayaç süresi ile FSM'nin birkaç çevrimlik tepki gecikmesinin toplamından uzun sürmelidir; bu gecikme 10 µs'lik periyotla onlarca mikrosaniyeye çıkar. Bu ölçekli hâl çalıştırıldığında da `signal_o` aynı iki geçişi kabul etti (gecikme 1 ms 35 µs), kaydedilen çevrim sayısı ise yaklaşık 975.000'den 975'e indi.

---

## 29.2 Debounce: doğrulama ve kenar yakalama

**Video:** https://www.youtube.com/watch?v=uVZPFG6Vlt4

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders12/` — `debounce.vhd`, `tb_debounce.vhd`, `top.vhd`

Bölüm 29.1'de yazılan modülün önce simüle edilip sonra karta gömüldüğü ders. Dersteki kart gözlemi de ayrıca önemli.

### Testbench ne yapıyor

Derste hoca `signal_i` girişine kasten kısa süreli (milisaniyenin altında) 0-1-0-1 gürültüsü basıyor, sonra sinyali 1 ms'den uzun süre sabit tutuyor. Beklenen davranış: devre kısa dalgalanmaları yok sayacak, uzun kararlılığı kabul edecek.

Saat üretimi Bölüm 28.2'de (Ders 10) anlatılan kalıpla aynı — 10 ns periyot, 100 MHz. Kombinasyonel devrelerde gerekmeyen bu adım, saat kenarıyla tetiklenen devrelerin testbench'inde gereklidir.

### Rising edge detection

Dersin asıl yeni konusu bu. Debounce çıkışı temiz ama hâlâ bir *seviye*: buton basılı kaldığı sürece `signal_o` 1'de kalır. Bu sinyalle doğrudan sayaç artırılırsa, butonu yarım saniye basılı tutmak sayacı elli milyon kez artırır.

İstenen şey seviye değil, **an**. Sinyalin 0'dan 1'e geçtiği tek çevrim.

Aşağıdaki kesit `ders12/top.vhd`'den basitleştirilmiştir: `sw1_deb`, `sw_i(0)` girişini filtreleyen debounce örneğinin (`debounce_i`) `signal_o` çıkışına bağlı sinyaldir; depodaki kodda kenar önce `rise_edge_sw1` yazmacına alınır ve `counter_sw1` bir çevrim sonra artar.

```vhdl
signal sw1_deb     : std_logic := '0';
signal sw1_previus : std_logic := '0';
...
process (clk) begin
if (rising_edge(clk)) then
    sw1_previus <= sw1_deb;

    if (sw1_deb = '1' and sw1_previus = '0') then
        counter_sw1 <= counter_sw1 + 1;
    end if;
end if;
end process;
```

`sw1_previus`, `sw1_deb`'in bir çevrim gecikmiş kopyası. `sw1_previus <= sw1_deb;` ataması `if`'ten önce yazılmış olsa da sinyal process çalışırken güncellenmez (Bölüm 26.3); `if` koşulu `sw1_previus`'un bir önceki saat kenarında aldığı değeri okur. İkisi karşılaştırıldığında geçişin tam bu çevrimde olduğu anlaşılıyor.

Bu kalıp Bölüm 29.4'teki kronometrede (`start_deb_prev`), Bölüm 34'te (Ders 23) LFSR modülünde ve Bölüm 35'teki SPI modülünde de görülür. **VHDL'de sık kullanılan bir kalıptır** — saat tetiklemeli process ve iki-process handshake de bu türden kalıplardır.

Neden doğrudan `rising_edge(sw1_deb)` yazılmıyor? `rising_edge(sw1_deb)` dil açısından yazılabilir; ancak bir process'i bu kenarla tetiklemek sentezde `sw1_deb`'i saat girişine bağlar ve tasarıma ikinci bir saat alanı ekler; bu alanın saat dağıtımı ve zamanlama kısıtları ayrıca ele alınmak zorundadır. Bu örnekte kenar, sinyal `clk` ile örneklenip önceki örnekle karşılaştırılarak yakalanır; sayaç böylece `clk` saat alanında kalır. Senkron tasarımın temel ilkelerinden biri budur: **bir saat alanındaki yazmaçlar aynı saatle tetiklenir; veri sinyalleri saat girişine bağlanmaz, o saatle örneklenir.**

### Karttaki gözlem

Derste kart üzerinde yapılan testin sonucu da bilinmeye değer.

Hoca iki sayaç kuruyor: biri debounce'lu, biri doğrudan bağlı. Beklentisi filtresiz olanın rastgele 3-5-8 artması. Ama switch'lerle test edince filtresiz devre de çoğunlukla düzgün sayıyor — bu karttaki anahtarlar denemede pek sıçramıyor. Butonlara geçince (derste denenen kartta daha çok sıçradıkları görülen bileşenler) filtresiz devrenin ara sıra 1 yerine 2-3 arttığı derste gözlemleniyor. Depodaki `top.vhd`'de sayaçları anahtarlar sürer (`sw_i(0)` debounce'lu, `sw_i(1)` debounce'suz), `button_i` ise iki sayacı da sıfırlar; derste butonla yapılan deneme depodaki koda doğrudan karşılık gelmez.

Yorumu şu: bileşen iyi olsa bile ara sıra oluşan hatalar profesyonel bir sistemde kabul edilemez. Uygulamada tek basıştan tek olay beklenen her mekanik girişte debounce kullanılır.

Bu sonuç yalnızca donanım üzerinde gözlenebilir: simülasyon, filtrenin testbench'te uygulanan gürültü desenlerine beklenen tepkiyi verdiğini gösterir; gerçek bileşenin ne sıklıkla ve ne kadar süre sıçradığını göstermez. Testbench'teki gürültüyü tasarımcı kendisi üretir; gerçek sıçrama davranışını görmek için donanımda deneme gerekir.

### Çalıştırma

Komutlar Bölüm 29.1'deki Uygulama alt bölümündekilerle aynıdır ve yalnızca `debounce.vhd` ile testbench'ini simüle eder; `top.vhd` derste kart üzerinde gözlenir. GTKWave'de testbench'in uyguladığı kısa darbeler `signal_o`'yu değiştirmez; yaklaşık 1 ms'lik bekleme süresi (100.000 tiklik sayaç süresi ve FSM'nin birkaç çevrimlik tepki gecikmesi) boyunca kararlı kalan seviye kabul edilir. `top.vhd` için depoda testbench yoktur; kitap için yazılan bir testbench iki girişe aynı sıçramalı sinyali (her basışta üç yükselen kenar) beş kez uyguladığında debounce'lu sayaç 5, debounce'suz sayaç 15 gösterdi.

---

## 29.3 Mimari tasarım

**Video:** https://www.youtube.com/watch?v=_YIf8i4LPD0

Kod içermeyen bir ders.

### Ana tez

Derste savunulan görüş şu: tasarıma doğrudan kod yazarak değil, önce kâğıda kutular çizerek başlanır.

Gerekçesi maliyet. Mimari yanlış kurulup binlerce satır yazıldıktan, kart üretildikten ve ürün sahaya indirildikten sonra fark edilen bir hatanın bedeli çok yüksek olabilir: hatanın kapsamına göre PCB'nin yeniden tasarlanması ya da seri üretimdeyse geri çağırma gerekebilir, takvim kayabilir. Aynı hata blok şema aşamasında fark edilirse düzeltmenin bedeli çok daha düşüktür; modül sınırları ve arayüzler henüz koda dökülmemiştir.

### Örnek: kronometre

Hoca derste 7-segment kronometreyi kodlamadan önce modüllerine ayırıyor. Aşağıdaki ağaçta adlar Bölüm 29.4'te incelenen koddan alınmıştır:

```
top
 ├─ debounce ×2          (start/pause ve reset butonları)
 ├─ bcd_incrementor ×3   (salise, saniye, dakika)
 ├─ P_MAIN               (10 ms zamanlayıcı ve salise/saniye/dakika artırma darbeleri; top içinde process)
 ├─ bcd_to_sevenseg ×6   (her hane için bir çözücü)
 └─ anot/katot sürücü    (multiplexing; top içindeki process'ler)
```

Altı hane: iki salise (burada saniyenin yüzde biri, 10 ms), iki saniye, iki dakika.

### Neden BCD, neden binary değil

Sistem ikilik tabanda değil **BCD** (Binary Coded Decimal) sayıyor. Her hane 4 bit ile 0-9 arası.

Sebep pratik: ekranda ondalık rakam gösterilecek. İkili sayan bir sayacın değerini ondalık hanelere çevirmek ek dönüşüm mantığı (bölme ya da kaydır-topla tabanlı bir dönüştürücü) gerektirir. BCD sayaç her haneyi doğrudan ondalık tuttuğu için bu adıma gerek kalmaz.

Zincir ayrı bir modül (entity) değildir; ağaçta görülen, `top` içindeki `P_MAIN` process'inde kurulur. `P_MAIN`, `continue` sinyali 1 iken 100 MHz saati sayarak her 10 ms'de bir (1.000.000 saat çevriminde bir), tek çevrim süren bir salise artırma darbesi üretir (Bölüm 29.4'teki pulse kalıbı). Aynı process bu darbeleri kendi sayaçlarıyla sayar: her 100 salisede bir saniye, her 60 saniyede bir dakika artırma darbesi üretir. Üç darbe, üç `bcd_incrementor` örneğinin `increment_i` girişine ayrı ayrı gider. `bcd_incrementor`'ın taşıma çıkışı yoktur; örnekler birbirini tetiklemez. Salise hanelerinin 99'dan 00'a, saniye ve dakika hanelerinin 59'dan 00'a dönmesi her örneğin kendi sınır değerlerinden gelir (Bölüm 29.4). `continue`'yu başlat/durdur butonu değiştirir: butonun debounce çıkışındaki (`start_deb`) kenar, Bölüm 29.2'deki kalıpla (`start_deb_prev`) yakalanır ve `continue` terslenir; `continue` 0 iken `P_MAIN` saymaz. Reset butonunun debounce çıkışı (`reset_deb`) sayaçları sıfırlar.

### Common anode ve multiplexing

İki donanım kısıtı kodun şeklini belirliyor:

**Ortak anot.** Nexys 4 DDR'deki göstergeler ortak anotlu. Anot tarafında hane seçme hatları, sinyali tersleyen transistörlü sürücüler üzerinden geçtiği için bir haneyi seçmek üzere **0** yazılır; katot tarafında ortak anot bağlantısı nedeniyle bir segment, katodu **0**'a çekilerek yakılır. Kodda mantık ters çalışıyor; katoda `'1'` yazıldığında segment söner.

**Multiplexing.** Karttaki sekiz hane (kronometre bunlardan altısını kullanır) aynı segment katot hatlarını paylaşır; bu yüzden hanelere aynı anda farklı rakamlar verilemez. Çözüm: her hanenin anodu sırayla, milisaniyelik aralıklarla etkinleştirilir; o an etkin olan hanenin rakamı katotlara basılır. Yeterince hızlı taranırsa göz hepsini sürekli yanıyor sanır.

Derste bu iş iki ayrı process'e bölünür: biri anotları döndürür, öteki o an etkin olan hanenin verisini katotlara basar. Bu process'ler `ders14/top.vhd`'dedir ve Bölüm 29.4'te kısaca ele alınır.

### Simülasyonla doğrulama

Kronometrenin ekrandaki görünümü yalnızca kart üzerinde gözlenebilir. Modüllerin mantığı ise simülasyonla ayrı ayrı sınanabilir: `bcd_incrementor` için sayma, birlerden onlara geçiş ve sınırdan sıfırlanma (Bölüm 29.4'teki alıştırma), `bcd_to_sevenseg` için her BCD girişine karşılık gelen katot kalıbı. Kitap için üst modül de simüle edildi: saat 100 kHz'e ölçeklenip anot ve katot çıkışlarını okuyan bir gözlemci eklendiğinde 62,36 saniyelik sayımın sonunda haneler 01.02.36 gösterdi, durdurulunca bu değerde kaldı ve reset ile 00.00.00'a döndü. Pin atamaları ve taramanın göze nasıl göründüğü simülasyonla sınanamaz.

---

## 29.4 Kronometrenin kodu

**Video:** https://www.youtube.com/watch?v=EOfLZLNzHUw

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders14/` — `bcd_incrementor.vhd`, `bcd_to_sevenseg.vhd`, `debounce.vhd`, `top.vhd`

Bölüm 29.3'te çizilen blok şemanın içinin doldurulduğu ders.

Testbench yok — bu bölümün alıştırması onu yazmak.

### BCD sayacı

```vhdl
generic (
c_birlerlim : integer := 9;
c_onlarlim  : integer := 5
);
...
if (increment_i = '1') then
    if (birler = c_birlerlim) then
        if (onlar = c_onlarlim) then
            birler <= x"0";
            onlar  <= x"0";
        else
            birler <= x"0";
            onlar  <= onlar + 1;
        end if;
    else
        birler <= birler + 1;
    end if;
end if;

if (reset_i = '1') then
    birler <= x"0";
    onlar  <= x"0";
end if;
```

İki haneli bir BCD sayacı. Artırma darbesi geldiğinde birler zaten 9 ise sıfırlanır ve onlar bir artar; onlar da sınırdaysa aynı darbeyle ikisi birden sıfırlanır (59'dan 00'a ya da 99'dan 00'a).

**Generic'lerin zarafeti.** Aynı modül hem saniye/dakika (`c_onlarlim = 5`, yani 59'a kadar) hem salise (`c_onlarlim = 9`, 99'a kadar) için kullanılıyor. Tek dosya, üç örnek, farklı limitler. Bölüm 27.1'deki (Ders 6) `nbit_adder`'ın `N` generic'iyle aynı fikir.

**Reset neden en sonda ve ayrı bir `if`?** Bölüm 26.3'te (Ders 5) anlatılan kural burada da geçerli: aynı process çalıştırmasında aynı sinyale yapılan gecikmesiz atamalardan sonuncusu kazanır. Reset `if`'i sayma mantığından *sonra* geldiği için, ikisi aynı çevrimde çakışırsa reset kazanıyor. Reset ilk `if` dalında, sayma mantığı `elsif`/`else` dalında yazılsaydı da reset öncelikli olurdu; sayma koşulu önce, reset `elsif` dalında yazılsaydı öncelik tersine dönerdi. Burada kullanılan, sona eklenen ayrı `if`, son atamanın geçerli olmasına dayanan bir başka geçerli yazımdır.

### Pulse üretme kalıbı

Hocanın bu derste gösterdiği kullanışlı bir teknik:

Aşağıdaki kesit `ders14/top.vhd`'deki `P_MAIN` process'inden kısaltılmıştır; dakika darbesini üreten satırlar gösterilmez.

```vhdl
-- ...
salise_increment <= '0';
saniye_increment <= '0';
dakika_increment <= '0';

if (continue = '1') then
    if (salise_counter = c_salise_counter_lim-1) then
        salise_counter   <= 0;
        salise_increment <= '1';
        saniye_counter   <= saniye_counter + 1;
    else
        salise_counter <= salise_counter + 1;
    end if;

    if (saniye_counter = c_saniye_counter_lim) then
        -- ...
    end if;
    -- ...
end if;
-- ...
```

Process'in başında `salise_increment`'e (öteki iki darbeye de) koşulsuz `'0'` atanıyor, sonra şart sağlanırsa `'1'`. Sonuç: koşul sonraki kenarda sağlanmadığı sürece (`c_salise_counter_lim` 1'den büyükken) sinyal tam olarak bir saat çevrimi boyunca 1 kalıyor, sonra kendiliğinden düşüyor. `else` yazmaya gerek yok.

Neden çalışıyor: Bölüm 26.3'te (Ders 5) anlatılan kural gereği, bir process'in aynı çalıştırılmasında aynı sinyale yapılan gecikmesiz atamalar yalnızca planlanır; sonraki atama öncekinin planladığı değerin yerini alır. Sinyal yeni değerini process çalışırken değil, o anda çalışan bütün process'ler askıya alındıktan sonraki güncelleme adımında alır.

Tek saat çevrimi süren böyle bir sinyale **pulse** ya da **tick** denir; modüller arası tetiklemede yaygın kullanılır. Bölüm 29.1'deki `timer_tick` de (`c_timerlim` 1'den büyükken) bir tick'tir; orada sıfırlama varsayılan atamayla değil, açık `else` dallarıyla yazılmıştır.

### Anot/katot yine ters

`bcd_to_sevenseg.vhd` açıldığında segment kalıplarının ters göründüğü fark edilir. Bölüm 29.3'te açıklandığı gibi göstergeler ortak anotlu olduğundan bir segment, katodu `'0'` yapılarak yakılır. Kodda `'1'` görülen yer sönük segment demektir.

Taramayı `top.vhd`'deki iki process yapar. `P_ANODES`, `c_timer1mslim = c_clkfreq/1000` tiklik bir sayaçla 1 ms'de bir `anodes` sinyalinin alt altı bitini (5–0) döndürerek sıradaki haneyi seçer; kullanılmayan iki hanenin anotları `anodes(7 downto 6)` üzerinden "11" ile kapalı tutulur. `P_CATHODES`, o an etkin olan anoda göre ilgili hanenin 7-segment kalıbını `seven_seg_o` çıkışına yazar; saniye ve dakikanın birler hanelerinde nokta `seven_seg_o(0) <= '0'` ile yakılır.

```vhdl
signal anodes : std_logic_vector (7 downto 0) := "11111110";
...
P_ANODES : process (clk) begin
if (rising_edge(clk)) then
    anodes(7 downto 6) <= "11";
    if (timer1ms = c_timer1mslim-1) then
        timer1ms           <= 0;
        anodes(5 downto 1) <= anodes(4 downto 0);
        anodes(0)          <= anodes(5);
    else
        timer1ms           <= timer1ms + 1;
    end if;
end if;
end process;

P_CATHODES : process (clk) begin
if (rising_edge(clk)) then
    if (anodes(0) = '0') then
        seven_seg_o <= salise_birler_7seg;
    elsif (anodes(1) = '0') then
        seven_seg_o <= salise_onlar_7seg;
    elsif (anodes(2) = '0') then
        seven_seg_o    <= saniye_birler_7seg;
        seven_seg_o(0) <= '0';
    elsif (anodes(3) = '0') then
        seven_seg_o <= saniye_onlar_7seg;
    elsif (anodes(4) = '0') then
        seven_seg_o    <= dakika_birler_7seg;
        seven_seg_o(0) <= '0';
    elsif (anodes(5) = '0') then
        seven_seg_o <= dakika_onlar_7seg;
    else
        seven_seg_o <= (others => '1');
    end if;
end if;
end process;
...
anodes_o <= anodes;
```

`P_CATHODES`, `anodes`'un saat kenarından önceki değerini okur (Bölüm 29.2'deki `sw1_previus` örneğindeki kural). Bu yüzden anot değiştikten sonraki bir saat çevrimi (10 ns) boyunca `seven_seg_o` önceki hanenin kalıbını taşır; yeni hanenin kalıbı bir sonraki kenarda yazılır. Bu süre 1 ms'lik hane süresinin yüz binde biridir.

### `out` portunu okuyamama

Hoca burada Bölüm 28.2'de (Ders 10) geçen kuralı hatırlatıyor; bu kural sürüme bağlıdır. VHDL-93/2002'de `out` kipindeki bir port mimari içinde okunamaz; VHDL-2008 bu kısıtı kaldırmıştır. Kod eski sürümlerle uyumlu kalsın diye `birler` ve `onlar` iç sinyalde tutulur ve ayrı atamalarla porta aktarılır:

```vhdl
birler_o <= birler;
onlar_o  <= onlar;
```

Bu atamalar process dışındaki eşzamanlı atamalardır; mimarideki yerleri davranışı etkilemez.

### Alıştırma

`bcd_incrementor` için bir testbench yazılır. Saat Bölüm 28.2'deki (Ders 10) kalıpla üretilir; başta bir çevrimlik reset verilir, sonra `reset_i` 0'da tutulur. `increment_i` sürekli 1 yapılıp en az 60 saat çevrimi çalıştırılır ve dalga biçiminde `onlar_o` ile `birler_o`'nun 59'dan 00'a döndüğü doğrulanır. Ardından `c_onlarlim` 9 yapılarak en az 100 çevrimde 99'dan dönüş gözlenir. Bu, generic'in etkisini uygulamada görmenin pratik bir yoludur. (Kitap için çalıştırılan çözümde 60. ve 100. darbelerde 00'a dönüldü; `increment_i` ile `reset_i` aynı anda 1 iken reset kazandı.)

---

## 29.5 PWM

**Video:** https://www.youtube.com/watch?v=oGDvzMbF0Ac

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders15/` — `pwm.vhd`, `tb_pwm.vhd`, `top.vhd`

Klasörde hazır bir testbench bulunur.

### Fikir

Dijital bir pin ya 0'dır ya 1, arası yoktur. Bir LED'i daha düşük parlaklıkta yakmanın yaygın yolu onu **çok hızlı yakıp söndürmektir**. Zamanın %50'sinde açıksa LED'in ortalama akımı yaklaşık yarıya iner ve LED daha sönük görünür; %10'unda açıksa daha da sönük. Açık kalma oranına **duty cycle** denir.

### Kod

```vhdl
constant c_timerlim : integer := c_clkfreq/c_pwmfreq;

signal hightime : integer range 0 to c_timerlim := c_timerlim/2;
signal timer    : integer range 0 to c_timerlim := 0;

begin

hightime <= (c_timerlim/100)*CONV_INTEGER(duty_cycle_i);

process (clk) begin
if (rising_edge(clk)) then
    if (timer = c_timerlim-1) then
        timer <= 0;
    elsif (timer < hightime) then
        pwm_o <= '1';
        timer <= timer + 1;
    else
        pwm_o <= '0';
        timer <= timer + 1;
    end if;
end if;
end process;
```

`timer` 0'dan `c_timerlim-1`'e kadar sayıp başa döner. `timer < hightime` iken çıkışa 1, değilken 0 yazılır; çıkış saat kenarında güncellendiği için bir çevrim gecikmeyle görünür. Son tikte `pwm_o` atanmadığı için önceki değerini korur; `hightime` en az `c_timerlim-1` ise çıkış hiç 0'a inmez. `duty_cycle_i` yüzde cinsinden geliyor, `(c_timerlim/100)*duty` ile tik sayısına çevriliyor. Bölme tamsayı bölmesidir ve önce yapılır; sonuç `c_timerlim` 100'ün katı olduğunda tamdır, aksi hâlde kesirli kısım atılır (ör. 150 tikte %50 için 75 yerine 50); `c_timerlim` 100'den küçükse sonuç her yüzde için 0 olur; bu yüzden generic'ler `c_clkfreq/c_pwmfreq` en az 100 olacak biçimde seçilmelidir. `duty_cycle_i` 0–100 aralığında tutulmalıdır: 7 bitlik giriş 127'ye kadar değer alabilir ve `c_timerlim` 100'ün katıyken 100'ün üzerindeki bir giriş `hightime`'ı tanımlı aralığının dışına çıkarır; 120 verildiğinde GHDL simülasyonu `bound check failure at pwm.vhd:32` hatasıyla durdurdu. Depodaki `top.vhd` (en fazla 50) ve `tb_pwm.vhd` (en fazla 90) bu aralığın içinde kalır.

### Kodun içindeki yorum satırı

Hoca dosyaya kendi hatasını not düşmüş:

```vhdl
-- asagidaki gibi yazinca * operatoru tanimiyorum diye hata verdi
-- o yuzden STD_LOGIC_ARITH package ekledim ve CONV_INTEGER fonksiyonunu kullandim
-- hightime <= (c_timerlim/100)*duty_cycle_i;   -- hatali kod
```

Bölüm 26.2'de (Ders 4) anlatılan konunun canlı örneği. `c_timerlim` bir `integer`, `duty_cycle_i` bir `std_logic_vector`. VHDL katı tipli bir dil; bu ikisi doğrudan çarpılamaz. `CONV_INTEGER` ile açık dönüşüm gerekiyor. Bu çarpımda `duty_cycle_i` işaretsiz yorumlanmalıdır; `std_logic_vector` için bunu yapan `CONV_INTEGER` işlevi Synopsys'in `std_logic_unsigned` paketinden gelir. Aynı adlı işlev `std_logic_signed` paketinde de vardır, ama girişi işaretli yorumlar: 7 bitlik 90 değeri −38 olur. Kaynak yorumda yalnızca STD_LOGIC_ARITH anılır; bu paketteki `CONV_INTEGER` ise `std_logic_vector` argümanı kabul etmez, bu yüzden `std_logic_vector` için `std_logic_unsigned` paketi de gerekir. Bu paketler IEEE standardının parçası değildir; GHDL'de `-fsynopsys` bayrağı bu yüzden gerekir.

`numeric_std` kullanılsaydı `to_integer(unsigned(duty_cycle_i))` yazılırdı. Aynı iş, standart yol.

### Üç mesleki uyarı

**LED parlaklık sınırı.** Nexys 4 DDR başvuru kılavuzu, RGB LED'lerin sürekli 1 ile sürüldüğünde rahatsız edici derecede parlak yandığını belirtir ve %50'nin üzerinde duty cycle kullanılmamasını önerir. Bu sınır `ders15/top.vhd`'de uygulanır: `duty_cycle_ld17` 0'dan 50'ye çıkıp geri iner, `duty_cycle_ld16` ise `50 - duty_cycle_ld17` olarak hesaplanır; böylece iki LED de en fazla %50 ile sürülür. Buradan çıkan genel ders: **bir çevre birimi sürülmeden önce kartın kılavuzu ya da bileşenin datasheet'i okunmalıdır.**

**Çarpmanın maliyeti.** Genel amaçlı bir çarpma, toplama ya da karşılaştırmaya göre donanımda daha fazla kaynak kullanır. Sentez aracı çarpmayı operand genişliğine ve ayarlara göre LUT'larla ya da DSP bloklarıyla gerçekler; DSP blokları sınırlı sayıdadır. Bu satırdaki çarpanlardan biri sabit (`c_timerlim/100`) olduğu için çarpma LUT'larla da gerçekleştirilebilir. DSP blokları, Bölüm 26.1'de (Ders 3) anlatılan Device görünümünde yeşil görünen bloklardır.

**Registered output.** Önerilen uygulama, modül çıkışlarını bir flip-flop üzerinden vermektir. Kombinasyonel bir çıkış glitch (kısa, istenmeyen darbe) üretebilir; çıkış doğrudan bir pine gidiyorsa dış zamanlamanın öngörülmesini de zorlaştırır.

Bu koddaki `pwm_o` zaten `rising_edge` içinde atandığı için registered. Derste Vivado'nun şema görünümünde iki sürüm karşılaştırılır: birinde çıkış doğrudan kombinasyonel mantıktan, ötekinde bir flip-flop'tan gelir. Yalnızca `rising_edge(clk)` koşulu içinde atanan bir çıkış saat kenarında güncellenir, kenarlar arasında değerini tutar ve sentezde yazmaç (flip-flop) olarak çıkarsanır.

### Çalıştırma

Aşağıdaki komutlar deponun kök klasöründen başlanarak çalıştırılır:

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders15
ghdl -a --std=08 -fsynopsys pwm.vhd tb_pwm.vhd
ghdl -e --std=08 -fsynopsys tb_pwm
ghdl -r --std=08 -fsynopsys tb_pwm --wave=p.ghw
gtkwave p.ghw
```

Testbench duty cycle'ı sırasıyla 0, 10, 20, 30, 40, 50 ve 90 yapar, her birinde 5 ms bekler ve 35 ms'de `assert false report "SIM DONE" severity failure` ile kendini sonlandırır. Testbench kendini sonlandırdığı için `--stop-time` bayrağı gerekmez; örneğin 5 ms verilirse simülasyon duty=0 bölümünde kesilir ve PWM hiç görünmez. Bölüm 29.1'de açıklandığı gibi GHDL bu sonlanmayı assertion hatası olarak bildirir.

GTKWave'de `pwm_o` ve `duty_cycle_i` yan yana incelenir: duty cycle arttıkça `pwm_o`'nun 1'de geçirdiği süre aynı oranla uzar. Çalıştırmada 100.000 çevrimlik bir periyotta `pwm_o` sırasıyla 0, 10.000, 20.000, 30.000, 40.000, 50.000 ve 90.000 çevrim boyunca 1'de kaldı. Oran, `duty_cycle_i`'nin bir tam sayaç periyodu boyunca sabit kaldığı periyotlarda ölçülür; değerin değiştiği periyot geçiş periyodudur; bu periyotta dalga biçimi iki ayarın karışımı olabilir. Sayaç periyodu sabit kalıyor, sadece doluluk değişiyor — PWM'nin tanımı bu.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 11–15'ine dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders12, ders14 ve ders15 klasörlerindedir.*
