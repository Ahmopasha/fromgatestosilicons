# Bölüm 29 — Durum Makineleri

## 29.1 Debounce: ilk state machine

**Video:** https://www.youtube.com/watch?v=tVT7DAJUqFM
**Dosya:** `ders12/debounce.vhd` *(kod bu derste yazılıyor, klasör bir sonrakinde)*
**Ekran:** Vivado'da kod yazımı — takip edilebilir

### Çözülen problem

Mekanik bir anahtar konum değiştirirken sinyal temiz bir şekilde 0'dan 1'e geçmez. Metal temas ederken birkaç milisaniye boyunca zıplar: 0-1-0-1-0-1. Dijital devre bunu tek bir basış değil, altı ayrı basış olarak görür. Bir sayacı bir artırmak isterken altı artırırsın.

Çözüm sezgisel: sinyal değiştiğinde hemen inanma, belirli bir süre o seviyede kalmasını bekle. Kaldıysa gerçek, kalmadıysa gürültü.

Bu bekleme mantığını `if` yığınıyla yazmak mümkün ama okunmaz. State machine tam bu iş için var.

### Durumlar

```vhdl
type t_state is (S_INITIAL, S_ZERO, S_ZEROTOONE, S_ONE, S_ONETOZERO);
signal state : t_state := S_INITIAL;
```

- **S_ZERO** — sinyal kararlı şekilde 0
- **S_ZEROTOONE** — sinyal 1 oldu, sayaç çalışıyor, henüz inanmıyoruz
- **S_ONE** — sinyal kararlı şekilde 1
- **S_ONETOZERO** — sinyal 0 oldu, sayaç çalışıyor
- **S_INITIAL** — sadece açılışta bir kez

Enumerated tip kullanmanın kazancı: sentez aracı bu beş duruma bit kodlarını kendi atıyor ve genelde senin elle yapacağından iyi yapıyor. Sen `"00"`, `"01"` diye uğraşmıyorsun.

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

Hocanın gerekçesi güvenlik. Bir ateşleyici sistem düşün: kart açıldığında anahtar zaten 1 konumundaysa ve devre bunu "0'dan 1'e geçiş" sanarsa, kimse butona basmadan tetikleme sinyali gider. `c_initval` ile "bu sistem 1'de başlar, bu bir geçiş değil" diyebiliyorsun.

Bu, kodda görünmeyen türden bir tasarım kararı. Kodu okurken "beş durum var ama biri gereksiz gibi" diye düşünürsün; gerekçesi videoda.

### Sayaç limiti — isimlendirme tuzağı

```vhdl
constant c_timerlim : integer := c_clkfreq/c_debtime;
```

`c_debtime` adı "debounce süresi" gibi okunuyor ama **bölen**. Varsayılan 1000 ile: 100.000.000 / 1000 = 100.000 tik. 10 ns periyotla bu 1 ms eder.

Yani `c_debtime = 1000` "1000 milisaniye" değil, "saniyenin binde biri" demek. Değeri **büyütürsen bekleme süresi kısalır.** İsim tersini çağrıştırıyor; kendi kodunda `c_debounce_divisor` gibi bir ad kullan.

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

`timer_en = '0'` olduğunda sayaç sıfırlanıyor. Yani her geçiş denemesi temiz sayfadan başlıyor — gürültü yüzünden yarıda kesilen bir bekleme, sonraki denemeye devredilmiyor. Doğru davranış bu.

Bu handshake kalıbını (bir modül "başlat" der, öteki "bitti" der) serinin geri kalanında UART, SPI ve I2C modüllerinde tekrar tekrar göreceksin.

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

İki ayrı `if`, `elsif` değil. Sonuç şu: ikisi de aynı çevrimde doğruysa **ikincisi kazanır**, çünkü aynı process içinde son atama geçerlidir (Ders 5'teki kural).

Bu kasıtlı ve doğru. Süre tam dolduğu anda sinyal düşmüşse, "süre doldu, kabul et" değil "sinyal düştü, iptal et" davranışı istiyoruz. Şüphe durumunda geri dön.

`signal_o <= '0'` satırına da dikkat: geçiş durumu boyunca çıkış eski değerinde kalıyor. Debounce'un tanımı bu — çıkış ancak giriş kararlılığı kanıtlandıktan sonra değişir.

### Sen ne yapacaksın

Bu modülün testbench'i `ders12/tb_debounce.vhd`'de hazır ve GHDL'de çalışıyor (denedim):

```bash
cd ders12
ghdl -a --std=08 -fsynopsys debounce.vhd tb_debounce.vhd
ghdl -e --std=08 -fsynopsys tb_debounce
ghdl -r --std=08 -fsynopsys tb_debounce --wave=w.ghw
gtkwave w.ghw
```

Simülasyon 9750 µs'de "SIM DONE" ile bitiyor ve 15 MB'lık bir dalga dosyası üretiyor — büyüklüğü seni şaşırtmasın, `c_clkfreq` ezilmediği için milyonlarca çevrim kaydediliyor. GTKWave'de `signal_i`, `signal_o` ve `state` sinyallerini yan yana koy. Görmen gereken şey: `signal_i` zıplarken `signal_o`'nun kıpırdamaması.

**Alıştırma:** `tb_debounce.vhd`'ye generic ezmesi ekleyip `c_clkfreq`'i 100_000 yap. Simülasyon saniyeler yerine anında bitecek ve dalga dosyası okunabilir boyuta inecek.

---

## 29.2 Debounce: doğrulama ve kenar yakalama

**Video:** https://www.youtube.com/watch?v=uVZPFG6Vlt4
**Dosya:** `ders12/` — `debounce.vhd`, `tb_debounce.vhd`, `top.vhd`
**Ekran:** Simülasyon + kod + kart

Ders 11'de yazılan modülün önce simüle edilip sonra karta gömüldüğü ders. Simülasyon kısmı senin, kart kısmı değil — ama kart kısmındaki gözlem yine de önemli.

### Testbench ne yapıyor

Hoca `signal_i` girişine kasten kısa süreli (milisaniyenin altında) 0-1-0-1 gürültüsü basıyor, sonra sinyali 1 ms'den uzun süre sabit tutuyor. Beklenen davranış: devre kısa dalgalanmaları yok sayacak, uzun kararlılığı kabul edecek.

Saat üretimi Ders 10'da anlattığım kalıpla aynı — 10 ns periyot, 100 MHz. Kombinasyonel devrelerde gerekmeyen bu adım ardışıl her devrede zorunlu.

### Rising edge detection

Dersin asıl yeni konusu bu. Debounce çıkışı temiz ama hâlâ bir *seviye*: buton basılı kaldığı sürece `signal_o` 1'de kalır. Bu sinyalle doğrudan sayaç artırırsan, butonu yarım saniye basılı tutmak sayacı elli milyon kez artırır.

İstediğin şey seviye değil, **an**. Sinyalin 0'dan 1'e geçtiği tek çevrim.

```vhdl
signal switch1      : std_logic := '0';
signal switch1_prev : std_logic := '0';
...
process (clk) begin
if (rising_edge(clk)) then
    switch1_prev <= switch1;

    if (switch1 = '1' and switch1_prev = '0') then
        counter <= counter + 1;
    end if;
end if;
end process;
```

`switch1_prev`, `switch1`'in bir çevrim gecikmiş kopyası. İkisi karşılaştırıldığında geçişin tam bu çevrimde olduğu anlaşılıyor.

Bu kalıbı Ders 23'te LFSR'nin `load_i` girişinde de göreceksin, UART ve SPI modüllerinde de. **VHDL'de en sık kullandığın üç kalıptan biri bu** — ötekiler saat tetiklemeli process ve iki-process handshake.

Neden `rising_edge(signal_o)` yazamıyorsun? Çünkü `rising_edge` yalnızca saat sinyalleri için kullanılır. Veri sinyalinin kenarını yakalamak için saat alanında örnekleyip karşılaştırman gerekir. Bu, senkron tasarım metodolojisinin temel kuralı: **tek saat, her şey o saate göre.**

### Karttaki gözlem

Kartsız olduğun için kaçıracağın ama bilmen gereken bir sonuç var.

Hoca iki sayaç kuruyor: biri debounce'lu, biri doğrudan bağlı. Beklentisi filtresiz olanın rastgele 3-5-8 artması. Ama switch'lerle test edince filtresiz devre de çoğunlukla düzgün sayıyor — anahtarlar kaliteli üretilmiş, pek zıplamıyorlar. Butonlara geçince (daha çok zıplayan komponentler) filtresiz devrenin ara sıra 1 yerine 2-3 arttığını canlı yakalıyor.

Yorumu şu: komponent iyi olsa bile %3-5 hata profesyonel sistemde kabul edilemez. Hiçbir mekanik girişe güvenme, debounce'u her zaman koy.

Bu, simülasyonun *gösteremeyeceği* türden bir bilgi. Testbench'te gürültüyü sen üretiyorsun, yani filtre çalışıyor mu onu görürsün; gerçek dünyada gürültünün ne sıklıkta olduğunu göremezsin. Kartsız çalışmanın gerçek kaybı burada — devrenin doğruluğunda değil, fiziksel dünyanın istatistiğinde.

### Çalıştır

```bash
cd ders12
ghdl -a --std=08 -fsynopsys debounce.vhd tb_debounce.vhd
ghdl -e --std=08 -fsynopsys tb_debounce
ghdl -r --std=08 -fsynopsys tb_debounce --wave=w.ghw
```

---

## 29.3 Mimari tasarım

**Video:** https://www.youtube.com/watch?v=_YIf8i4LPD0
**Ekran:** Sadece slayt ve blok şema — bu derste hiç kod yok

Kod içermeyen bir ders ama serinin en çok atıf yapılan dersi. Ders 21'de hoca bu dersteki tavsiyeyi kendisi tutmayıp cezasını çekiyor.

### Ana tez

Tasarıma doğrudan kod yazarak başlamak tecrübesizliktir. Önce kâğıda kutu çiz.

Gerekçesi maliyet. Mimariyi yanlış kurup binlerce satır yazdıktan, kartı ürettikten ve ürünü sahaya indirdikten sonra fark ettiğin bir hatanın bedeli devasadır — PCB yeniden döner, zaman gider, seri üretimdeyse geri çağırma yaparsın. Aynı hatayı blok şema aşamasında fark etmenin bedeli neredeyse sıfırdır.

### Örnek: kronometre

Hoca 7-segment kronometreyi kodlamadan önce modüllerine ayırıyor:

```
top
 ├─ debounce ×2          (start/pause ve reset butonları)
 ├─ bcd_incrementor      (salise → saniye → dakika zinciri)
 ├─ bcd_to_sevenseg ×6   (her hane için bir çözücü)
 └─ anot/katot süricü    (multiplexing)
```

Altı hane: iki salise, iki saniye, iki dakika.

### Neden BCD, neden binary değil

Sistem ikilik tabanda değil **BCD** (Binary Coded Decimal) sayıyor. Her hane 4 bit ile 0-9 arası.

Sebep pratik: ekranda ondalık rakam göstereceksin. Binary sayan bir sayacı ondalık hanelere çevirmek bölme işlemi gerektirir ve bölme donanımda pahalıdır. BCD zaten ondalık saydığı için her hane doğrudan bir rakam — çevirme yok.

Zincir şöyle: salise sayacı 100 MHz'den 10 ms'lik artırma sinyali üretir, 99'a varınca sıfırlanıp saniyeyi tetikler; saniye 59'da dakikayı tetikler.

### Common anode ve multiplexing

İki donanım kısıtı kodun şeklini belirliyor:

**Ortak anot.** Nexys4'teki göstergeler ortak anotlu. Transistör terslemesi yüzünden bir segmenti yakmak için koda **0** yazman gerekiyor — hem anot hem katot tarafında. Kodda mantık ters çalışıyor; `'1'` yaz dediğinde segment söner.

**Multiplexing.** Sekiz hane veri yolunu paylaşıyor, hepsini aynı anda süremezsin. Çözüm: her hanenin anodunu sırayla, milisaniyelik aralıklarla aktif et; o an aktif olan hanenin rakamını katotlara bas. Yeterince hızlı tararsan göz hepsini sürekli yanıyor sanır.

Bu yüzden tasarımda iki ayrı process var — biri anotları döndürür, öteki o anki hanenin verisini basar. Kodu Ders 14'te (`ders14/`) göreceksin; oraya geldiğinde bu iki process'in neden var olduğunu zaten bileceksin.

### Kartsız okuma notu

Kronometreyi ekranda çalışırken göremeyeceksin. Ama `bcd_incrementor` ve `bcd_to_sevenseg` modülleri saf mantık — testbench yazıp katot çıkışlarının doğru segment kalıplarını verdiğini doğrulayabilirsin. Görsel sonuç kaybı var, tasarım kaybı yok.

---

## 29.4 Kronometrenin kodu

**Video:** https://www.youtube.com/watch?v=EOfLZLNzHUw
**Dosya:** `ders14/` — `bcd_incrementor.vhd`, `bcd_to_sevenseg.vhd`, `debounce.vhd`, `top.vhd`
**Ekran:** Kod okuma + kart testi

Ders 13'te çizilen blok şemanın içinin doldurulduğu ders. Hoca canlı kod yazmıyor, önceden hazırladığı dosyaları satır satır okuyor.

Dört dosyanın hepsi GHDL'de sorunsuz derleniyor (denedim). Testbench yok — bu bölümün alıştırması onu yazmak.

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

İki haneli bir BCD sayacı. Birler 9'a varınca sıfırlanıp onlara taşıyor, onlar da limitine varınca ikisi birden sıfırlanıyor.

**Generic'lerin zarafeti.** Aynı modül hem saniye/dakika (`c_onlarlim = 5`, yani 59'a kadar) hem salise (`c_onlarlim = 9`, 99'a kadar) için kullanılıyor. Tek dosya, üç örnek, farklı limitler. Ders 6'daki `nbit_adder`'ın `N` generic'iyle aynı fikir.

**Reset neden en sonda ve ayrı bir `if`?** Ders 5'teki kuralı hatırla: aynı process içinde son atama kazanır. Reset `if`'i sayma mantığından *sonra* geldiği için, ikisi aynı çevrimde çakışırsa reset kazanıyor. `elsif` ile yazsaydın öncelik ters olurdu. Bu, senkron reset'in standart yazımı.

### Pulse üretme tuzağı

Hocanın bu derste paylaştığı en kullanışlı teknik:

```vhdl
process (clk) begin
if (rising_edge(clk)) then
    increment <= '0';              -- her çevrim sıfırla

    if (timer = c_limit-1) then
        increment <= '1';          -- sadece bu çevrimde 1
        timer     <= 0;
    else
        timer <= timer + 1;
    end if;
end if;
end process;
```

Process'in başında sinyale koşulsuz `'0'` atanıyor, sonra şart sağlanırsa `'1'`. Sonuç: sinyal tam olarak bir saat çevrimi boyunca 1 kalıyor, sonra kendiliğinden düşüyor. `else` yazmaya gerek yok.

Neden çalışıyor: aynı process içinde son atama kazanır (yine Ders 5'in kuralı), ama `<=` ataması process bitene kadar etkili olmaz. Yani her iki satır da "planlanıyor", process sonunda hangisi son yazıldıysa o uygulanıyor.

Bu kalıba **pulse** ya da **tick** denir ve modüller arası tetikleme için standart yoldur. Ders 11'deki `timer_tick` de aynı fikir.

### Anot/katot yine ters

`bcd_to_sevenseg.vhd`'yi açtığında segment kalıplarının ters göründüğünü fark edeceksin. Ders 13'te anlattım: PNP transistör yapısı yüzünden LED'i yakmak için `'0'` göndermen gerekiyor. Kodda `'1'` gördüğün yer sönük segment demek.

### `out` portunu okuyamama

Hoca burada Ders 10'daki kuralı tekrarlıyor: `out` olarak tanımlı bir portu process içinde okuyamazsın. Bu yüzden `birler` ve `onlar` iç sinyal olarak tutulup en sonda porta atanıyor:

```vhdl
birler_o <= birler;
onlar_o  <= onlar;
```

### Alıştırma

`bcd_incrementor` için testbench yaz. `increment_i`'yi sürekli 1 yapıp yeterince çevrim çalıştır, sonra dalga formunda `onlar` ve `birler`'in 59'dan 00'a döndüğünü doğrula. Sonra `c_onlarlim`'i 9 yapıp 99'dan döndüğünü gör. Bu, generic'in gücünü elinle hissetmenin en kısa yolu.

---

## 29.5 PWM

**Video:** https://www.youtube.com/watch?v=oGDvzMbF0Ac
**Dosya:** `ders15/` — `pwm.vhd`, `tb_pwm.vhd`, `top.vhd`
**Ekran:** Kod okuma + RTL şeması + kart testi

Hazır testbench var ve GHDL'de çalışıyor.

### Fikir

Dijital bir pin ya 0'dır ya 1, arası yoktur. Bir LED'i yarı parlaklıkta yakmak istiyorsan tek yol onu **çok hızlı yakıp söndürmek**. Zamanın %50'sinde açıksa göz yarı parlak görür, %10'unda açıksa sönük. Açık kalma oranına **duty cycle** denir.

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

`timer` 0'dan `c_timerlim`'e kadar sürekli döner. `hightime`'ın altındayken çıkış 1, üstündeyken 0. `duty_cycle_i` yüzde cinsinden geliyor, `(c_timerlim/100)*duty` ile tik sayısına çevriliyor.

### Kodun içindeki yorum satırı

Hoca dosyaya kendi hatasını not düşmüş:

```vhdl
-- asagidaki gibi yazinca * operatoru tanimiyorum diye hata verdi
-- o yuzden STD_LOGIC_ARITH package ekledim ve CONV_INTEGER fonksiyonunu kullandim
-- hightime <= (c_timerlim/100)*duty_cycle_i;   -- hatali kod
```

Ders 4'te konuştuğumuz şeyin canlı örneği. `c_timerlim` bir `integer`, `duty_cycle_i` bir `std_logic_vector`. VHDL katı tipli bir dil; bu ikisini doğrudan çarpamazsın. `CONV_INTEGER` ile açık dönüşüm gerekiyor.

`numeric_std` kullansaydın `to_integer(unsigned(duty_cycle_i))` yazacaktın. Aynı iş, standart yol.

### Üç mesleki uyarı

**LED akım sınırı.** Hoca kartın kılavuzunu okuyup RGB LED'lerin %50'den fazla duty cycle ile sürülmemesi gerektiğini öğreniyor — aşırı akım çekip zarar görebiliyorlar. Kodu buna göre sınırlıyor. Kartın yok ama ders evrensel: **çevre birimini sürmeden önce datasheet'ini oku.**

**Çarpma pahalıdır.** `(c_timerlim/100)*CONV_INTEGER(duty_cycle_i)` satırındaki çarpma donanımda ucuz değil. Vivado bunun için LUT yerine özel **DSP bloklarını** tahsis ediyor — Ders 3'te bahsettiğim, Device görünümünde yeşil görünen bloklar. FPGA'da her çarpma bir DSP yer; sayıları sınırlı.

**Registered output.** Hocanın "best practice" olarak vurguladığı kural: bir modülden dışarı ya da başka bir modüle giden çıkış sinyalini asla kombinasyonel bırakma, mutlaka bir flip-flop üzerinden geçir. Kombinasyonel çıkış LUT'un doğrudan pine gitmesi demek — glitch üretir ve zamanlama analizi zorlaşır.

Bu koddaki `pwm_o` zaten `rising_edge` içinde atandığı için registered. Hoca Vivado'nun RTL şemasını açıp registered olan ve olmayan versiyonların farkını gösteriyor: birinde çıkışta LUT var, ötekinde flip-flop. **Sen bu şemayı göremeyeceksin**, ama kuralı uygula — `process (clk)` içinde atadığın her çıkış zaten registered'dır.

### Çalıştır

```bash
cd ders15
ghdl -a --std=08 -fsynopsys pwm.vhd tb_pwm.vhd
ghdl -e --std=08 -fsynopsys tb_pwm
ghdl -r --std=08 -fsynopsys tb_pwm --wave=p.ghw --stop-time=5ms
gtkwave p.ghw
```

`--stop-time` bayrağına dikkat: bu testbench kendini `assert failure` ile sonlandırmıyor, sonsuza kadar koşar. Simülasyonu sen durdurmalısın.

GTKWave'de `pwm_o` ve `duty_cycle_i`'yi yan yana koy. Görmen gereken: duty cycle arttıkça `pwm_o`'nun 1'de geçirdiği sürenin oranla uzaması. Periyot sabit kalıyor, sadece doluluk değişiyor — PWM'nin tanımı bu.
