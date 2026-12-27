# Bölüm 31 — UART: Dış Dünyaya Açılmak

Buraya kadar yapılan her şey kartın içine kapalıydı — LED, switch, 7-segment. UART, FPGA'nın bilgisayarla konuştuğu ilk köprü. Bu modül ilerideki Block RAM (Bölüm 33) ile SPI ve I2C (Bölüm 35) bölümlerinde yeniden kullanılır.

## 31.1 UART protokolü

**Video:** https://www.youtube.com/watch?v=5MzjKMZfLTk

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders16/uart_tx.vhd` *(kod bu derste yazılmaya başlanıyor, testi 31.2'de)*

### UART ile RS-232 farkı

Sıkça karıştırılan iki terim, hoca ayırıyor:

**UART**, asenkron seri çerçeveyi (start, veri ve stop bitleri) üreten ve çözen birimdir. **RS-232** ise bu çerçevenin hangi gerilimlerle taşınacağını tanımlayan elektriksel bir standarttır.

FPGA ya da işlemci pinindeki UART sinyali, aygıtın G/Ç standardındaki lojik seviyededir (ör. 3,3 V LVCMOS, 5 V TTL). RS-232 ise ters mantık kullanır: '1' için −3 V ile −15 V, '0' için +3 V ile +15 V arası. Lojik seviyeden bu seviyelere geçişi MAX232 gibi bir çevirici entegre yapar ve sinyali tersler.

Yani çerçeve aynı, elektriksel seviyeler farklı. Kod ikisinde de aynıdır; değişen yalnızca donanımdır.

### Neden "asenkron"

İki cihaz arasında ortak bir saat kablosu yok. SPI'da ve I2C'de (Bölüm 35) saat hattı vardır; UART'ta yoktur.

Bunun bedeli şu: iki taraf da veriyi **aynı hızda** okumak ve yazmak üzere önceden ayarlanmış olmalı. Bu hıza **baud rate** denir; sık kullanılan değerlerden biri 115.200 baud'dur (UART'ta her sembol bir bit taşıdığı için bu, 115.200 bit/s demektir).

Baud hızları belirgin biçimde farklıysa alıcı bitleri yanlış anlarda örnekler ve anlamsız karakterler okunur; birkaç yüzdelik küçük farklar ise tolere edilir. 31.3'teki alıcı bu gözle simüle edildi (100 çevrimlik bit süresi, her fark için 256 bayt): gönderenin bit süresi %5'e kadar sapınca bütün baytlar doğru alındı, %6 sapmada baytların yaklaşık yarısı bozuldu. Alıcı, stop bitini beklediği anda hattı '0' örneklerse buna framing error denir; baud uyuşmazlığı bunun yaygın nedenlerinden biridir. Terminalde anlamsız karakterler görülüyorsa ilk bakılacak yer baud ayarıdır.

### Frame yapısı

Hat boştayken **'1'** seviyesindedir. Bir bayt gönderilirken:

```
boşta   start   d0  d1  d2  d3  d4  d5  d6  d7   [parity]   stop
 '1'     '0'    ← LSB önce                       opsiyonel   '1'
```

**Start biti** hattı '0'a çeker — alıcı bu düşüşü görüp "veri geliyor" anlar.
**Veri bitleri** genelde 8 tane.
**Parity** opsiyonel hata kontrolü; bu seride kullanılmıyor.
**Stop biti** hattı tekrar '1'e çeker, bir veya iki bit süresince.

### ⚠ LSB önce

Protokolün en kolay unutulan kuralı: **ilk gönderilen bit en düşük anlamlı bittir.** `x"A3"` yani `10100011` gönderirken hatta çıkan sıra `1,1,0,0,0,1,0,1` olur.

Kod yazarken bu sıra hem verici hem alıcı tarafında doğru kurulmalı. Bu sıranın kodda nasıl kurulduğu 31.2'de vericinin döndürme satırlarında görülür; derste bulunan hatalardan biri de bu döndürmenin yönüyle ilgilidir.

### Zamanlamanın tamamı sayaçla

Saat kablosu olmadığına göre bit sınırları nasıl belirlenir? Sayarak.

```vhdl
constant c_bittimerlim : integer := c_clkfreq/c_baudrate;
```

100 MHz saat ve 115.200 baud için: 100.000.000 / 115.200 ≈ 868,06; tamsayı bölmesi kesri atar, `c_bittimerlim` = **868 çevrim** (8,68 µs). Yani her bit 868 saat vuruşu sürüyor. Verici her 868 çevrimde bir sonraki biti hatta koyuyor.

Bölüm 28.2'deki (Ders 10) timer mantığının aynısı — sadece amacı LED yakmak değil, bit sınırı belirlemek.

---

## 31.2 UART Transmitter: kod, simülasyon, hata ayıklama

**Video:** https://www.youtube.com/watch?v=yRymSelnMCE

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders17/` — `uart_tx.vhd`, `tb_uart_tx.vhd`, `top.vhd`, `debounce.vhd`

Hoca bu derste canlı yayında hata yapıp buluyor ve kart seçimiyle ilgili bir tavsiye veriyor.

### Hocanın tavsiyesi

Hoca, öğrencilerin "hangi kartı almalıyım" sorusuna ilk aşamada kart almanın gerekmediği cevabını veriyor: kod, ücretsiz simülasyon araçlarıyla ve derste yapıldığı gibi dalga formuna bakılarak sınanabilir.

Bu tavsiye, Bölüm 32'deki (Ders 21) testbench yazmama hikâyesiyle birlikte okunabilir.

### Durum makinesi

```vhdl
type states is (S_IDLE, S_START, S_DATA, S_STOP);

constant c_bittimerlim : integer := c_clkfreq/c_baudrate;
constant c_stopbitlim  : integer := (c_clkfreq/c_baudrate)*c_stopbit;

signal bittimer : integer range 0 to c_stopbitlim := 0;
signal bitcntr  : integer range 0 to 7 := 0;
signal shreg    : std_logic_vector (7 downto 0) := (others => '0');
```

Bölüm 29.1'deki (Ders 11) debounce ile aynı iskelet; burada dört durum ve iki sayaç var: `bittimer` bir bit süresindeki saat çevrimlerini, `bitcntr` sekiz veri biti içindeki konumu sayar.

`c_stopbitlim` ayrı bir sabit çünkü stop biti bir veya iki bit süresi kadar uzun olabiliyor — `c_stopbit` generic'i belirliyor.

**S_IDLE:**

```vhdl
when S_IDLE =>
    tx_o           <= '1';        -- hat boştayken '1'
    tx_done_tick_o <= '0';
    bitcntr        <= 0;

    if (tx_start_i = '1') then
        state <= S_START;
        tx_o  <= '0';             -- start biti
        shreg <= din_i;           -- veriyi kaydediciye al
    end if;
```

Veri `din_i`'den `shreg`'e kopyalanıyor. Neden doğrudan `din_i` kullanılmıyor? Çünkü gönderim 868×11 çevrim (1 start + 8 veri + 2 stop = 11 bit, `c_stopbit = 2` için; tek stop bitiyle 868×10) sürüyor; bu süre boyunca `din_i` değişebilir. Bu yüzden verinin bir kopyası alınır.

**S_DATA — kaydırma:**

```vhdl
shreg(7)          <= shreg(0);
shreg(6 downto 0) <= shreg(7 downto 1);
tx_o              <= shreg(0);
```

`shreg(0)` hatta veriliyor — LSB önce kuralı. Sonra yazmaç sağa **döndürülüyor** (rotate), kaydırılmıyor: en alttaki bit en üste gidiyor. 8 tur sonra yazmaç başlangıç haline dönüyor. Saatli bir process içinde sinyal atamaları (`<=`) saat kenarında birlikte gerçekleşir ve sağ taraflarda sinyallerin güncellenmeden önceki değerleri okunur. Bu üç satır farklı hedeflere atama yaptığı için aralarındaki sıra sonucu değiştirmez ve `tx_o` döndürmeden önceki `shreg(0)` değerini alır. Aynı sinyale birden çok atama yapıldığında ise (`S_IDLE`'deki `tx_o` gibi) process içindeki son atama geçerli olur.

### Canlı bulunan iki hata

Hoca testbench'i çalıştırınca dalga formunda beklenmeyen bir çıktı görüyor. Derste iki hata bulunur: döndürme yönü ve bir sayaç sıfırlaması.

**Döndürme hatasının izi depoda duruyor.** `uart_tx.vhd` dosyasında yorum satırına alınmış şu satırlar görülür:

```vhdl
-- shreg(7 downto 1) <= shreg(6 downto 0);
-- shreg(0)          <= shreg(7);
```

Bu, çalışmayan sola döndürme versiyonu. Hoca silmemiş. Yanlış ve doğru versiyonu yan yana görmek öğretici — ikisi de "mantıklı" görünüyor, biri çalışıyor.

**Alıştırma:** Doğru satırlar yorum satırına alınıp yanlış olanlar açılır, simülasyon çalıştırılır ve dalga formunda `tx_o` incelenir. Hatanın nasıl göründüğünü dalga formunda doğrudan görmek, hocanın anlattığını dinlemekten daha kalıcıdır. (Kitap için yapılan denemede `x"51"` yerine hatta `x"15"`, `x"A3"` yerine `x"8B"` çıktı: ilk bit doğru, geri kalanı ters sıradaydı.)

### `rising_edge` unutulmuş

Derste `rising_edge(clk)` koşulunun unutulduğu bir durum gösterilir. Kenar koşulu olmadığında `process(clk)` simülasyonda saatin iki kenarında da çalışır; böyle bir process'teki sayaç her saat periyodunda iki kez ilerler. `if rising_edge(clk) then` güncellemeleri yükselen kenarla sınırlar ve sentez aracının flip-flop çıkarmasını sağlar.

Çıkarılacak ders şu: *simülasyonda yazılım mantığıyla doğru çalışan her şey donanımda doğru çalışacak diye bir kural yoktur.*

Bu hatanın ayrıntısı Bölüm 32'de anlatılır.

### TX/RX pin karmaşası

Kart şematiğini okurken dikkat: dersin kullandığı Nexys 4 DDR (Nexys A7-100T) kartının şematiğinde ve kısıt dosyasında (`Nexys-4-DDR-Master.xdc`) UART pin adları **USB–UART köprüsü (bilgisayar) tarafına göre** verilmiştir. Adında TXD geçen `UART_TXD_IN` hattı köprünün gönderdiği, dolayısıyla FPGA'nın *aldığı* hattır; `_IN`/`_OUT` eki ise yönü FPGA açısından gösterir. FPGA'nın `rx_i` girişi `UART_TXD_IN` hattına, `tx_o` çıkışı `UART_RXD_OUT` hattına bağlanır. Hatlar ters bağlanırsa haberleşme hiç çalışmaz.

Kural genel: bir arayüz belgesinde "TX" görüldüğünde kimin açısından yazıldığına bakılır.

### Testbench'teki hız numarası

`tb_uart_tx.vhd` dosyasında ilginç bir ayrıntı görülür:

```vhdl
generic (
c_clkfreq  : integer := 100_000_000;
c_baudrate : integer := 10_000_000;    -- 115_200 değil!
c_stopbit  : integer := 2
);
```

Baud rate simülasyon için 10 Mbaud'a (10.000.000 baud) çıkarılmış. Gerçek 115.200'de bir bit 868 çevrim sürerken burada 10 çevrim sürüyor — **yaklaşık 87 kat hızlanma.** Bir çerçeve (1 start + 8 veri + 2 stop = 11 bit) 11 × 100 ns = 1,1 µs sürer.

Bölüm 28.2'de (Ders 10) anlatılan generic ezme kalıbının ta kendisi, ama bu sefer saat frekansı yerine baud rate ezilmiş. Hoca kendisi de yapıyor. Simülasyonda zaman pahalı; mantığı test etmek için gerçek hızlara gerek yok.

### Çalıştırma

Komutlar deponun kök dizininden çalıştırılır; ilk komut `VHDL_ile_FPGA_PROGRAMLAMA/ders17` klasörüne geçer:

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders17
ghdl -a --std=08 -fsynopsys uart_tx.vhd debounce.vhd top.vhd tb_uart_tx.vhd
ghdl -e --std=08 -fsynopsys tb_uart_tx
ghdl -r --std=08 -fsynopsys tb_uart_tx --wave=t.ghw
gtkwave t.ghw
```

Simülasyon 3.415 ns'de "SIM DONE" mesajıyla sona erer: ilk çerçeve 105 ns'deki saat kenarında başlar ve 110 çevrim (1,1 µs) sonra, 1.205 ns'de biter; ikinci çerçeve 1.315 ns'deki kenarda başlar ve 2.415 ns'de biter; testbench `tx_done_tick_o`'nun bu yükselişinden sonra 1 µs daha bekler. Testbench "SIM DONE" mesajını `assert false … severity failure` ile verdiği için GHDL çıktısında bir assertion failure satırı görülür; bu, simülasyonu durdurma yöntemidir, tasarımda hata olduğunu göstermez.

GTKWave'de `tx_o`, `state` ve `shreg` yan yana izlenir. Testbench önce `x"51"`, ardından `x"A3"` gönderir. `x"A3"` yani `10100011` için hatta çıkması gereken sıra: start('0'), sonra `1,1,0,0,0,1,0,1`, sonra stop('1'). Bit sırasını denetlemenin en doğrudan yolu, dalga formunda `tx_o`'yu start bitinden başlayarak 100 ns'lik bit aralıklarıyla izlemektir. Art arda aynı değerli bitlerde geçiş olmadığı için kenarlar değil aralıklar sayılır; stop alanı iki bit (200 ns) sürer. Kitap için eklenen bir gözlemci hattı bu yolla okudu ve iki çerçevede beklenen sıraları gördü: `x"51"` için `0 10001010 11`, `x"A3"` için `0 11000101 11`.

---

## 31.3 UART Receiver

**Video:** https://www.youtube.com/watch?v=d7XPkZDWWQY

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders18/` — `uart_rx.vhd`, `tb_uart_rx.vhd`

Bu ders yalnızca kod yazımı ve simülasyondan oluşur; kart gerektirmez.

Alıcı vericiden daha zor. Verici zamanlamayı kendi belirler; alıcı ise karşı tarafın ne zaman ne göndereceğini bilmeden, sadece hattaki düşüşü izleyerek senkronize olmak zorunda.

### Yarım bit numarası

Dersin ve bu alıcı tasarımının kalbi burada:

```vhdl
when S_START =>
    if (bittimer = c_bittimerlim/2-1) then
        state    <= S_DATA;
        bittimer <= 0;
    else
        bittimer <= bittimer + 1;
    end if;
```

Start bitini görünce **tam bit değil, yarım bit** bekleniyor.

Neden: alıcı start bitinin düştüğü anı yakalar, ama tam olarak hangi anda yakaladığı belirsizdir — hattaki geçiş bir saat çevrimi içinde herhangi bir yerde olabilir. Bit sınırında örnekleme yapılırsa geçiş anına denk gelme riski vardır ve orada değer belirsizdir. Ayrıca bitin ortasında örneklemek, iki ucun baud hızları arasındaki küçük farkın çerçeve boyunca birikmesine ve kenar geçişlerindeki belirsizliğe karşı iki yönde de en geniş payı bırakır.

Yarım bit beklenip sonra tam bit aralıklarıyla ilerlenirse her örnekleme **bitin yaklaşık ortasında** yapılmış olur. En güvenli nokta orasıdır: bitin ortası, iki kenara da en uzak noktadır.

```
hat:  ‾‾‾‾|__start__|___d0____|___d1____|___d2____|
          ↑    ↑         ↑         ↑         ↑
        düşüş 0,5T      1,5T      2,5T      3,5T
```

Algılanan düşüşten yaklaşık 0,5T sonra (T: bir bit süresi) start bitinin ortasına gelinir ve kod burada `S_DATA` durumuna geçer; d0, d1, d2 sırasıyla yaklaşık 1,5T, 2,5T, 3,5T anlarında örneklenir.

Start kenarına hizalanıp bit ortasında örnekleme, bu UART alıcısının kullandığı yöntemdir; benzer bir fikir başka asenkron seri arayüzlerde de görülür.

### Kaydırma yönü

```vhdl
shreg <= rx_i & (shreg(7 downto 1));
```

Gelen bit `rx_i` **en üste** ekleniyor, yazmaç sağa kayıyor.

Neden en üste: LSB önce geliyor. İlk gelen bit önce 7. pozisyona giriyor, sonraki 7 kaydırmayla 0. pozisyona iniyor. Son gelen bit (MSB) ise 7'de kalıyor. Sekiz kaydırma sonunda bayt doğru sırada.

Kaydırmayı kâğıt üzerinde bir kez izlemek yararlıdır. Vericideki döndürmeyle simetrik ama aynı değil — orada rotate, burada shift.

`&` operatörü birleştirme (concatenation). Tek satırda "yeni biti ekle ve kaydır" yapmanın standart yolu.

### Sayaç aralığı

```vhdl
signal bittimer : integer range 0 to c_bittimerlim*3/2 := 0;
```

`*3/2` neden? `range` zorunlu değildir; senteze sayacın sınırlarını bildiren bir tasarım alışkanlığıdır (bkz. Bölüm 26.3). Üst sınır, sayacın herhangi bir durumda ulaştığı en büyük değeri kapsamalıdır. Bu alıcıda `bittimer` en çok `c_bittimerlim-1` olur (`S_START`'ta `c_bittimerlim/2-1`, `S_DATA` ve `S_STOP`'ta `c_bittimerlim-1`); `*3/2` üst sınırına hiç ulaşılmaz, kaynak kodda bırakılmış bir güvenlik payıdır.

Sentez aracı bu aralığa bakıp bit genişliğini belirliyor. `range` yazılmazsa sentez aracı genellikle 32 bitlik bir sayaç varsayar.

### Bu tasarımın eksikleri

Öğrenme amaçlı sadeleştirilmiş, paritesiz çerçeve için yazılmış bir alıcıdır; şunları yapmaz:

- **Parity desteği yok** — parity biti kullanılan bağlantılarda bu denetim gerekir
- **Framing error tespiti yok** — stop biti '1' değilse fark edilmiyor
- **Reset yok** — FPGA'da başlangıç değerleri bitstream ile yüklendiği için sorun çıkmaz; aynı kod çipe götürülünce alıcı ilk baytları yitirir (Bölüm 109.7)
- **Senkronizatör yok** — `rx_i` başka bir saat alanından geliyor, aslında Bölüm 37'deki (Ders 32) gibi bir senkronizatörden geçmeli

Sonuncusu ciddi ve serinin ilerisinde ele alınıyor: `ders32/top.vhd` içinde `uart_rx`'in senkronizatörlü ve senkronizatörsüz iki örneği yer alır; senkronizatör aynı klasördeki `synchonizer.vhd` dosyasındadır. Bu bağlantı Bölüm 37'de yeniden karşılaşılacak bir konudur.

### Çalıştırma

Komutlar deponun kök dizininden çalıştırılır; ilk komut `VHDL_ile_FPGA_PROGRAMLAMA/ders18` klasörüne geçer:

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders18
ghdl -a --std=08 -fsynopsys uart_rx.vhd tb_uart_rx.vhd
ghdl -e --std=08 -fsynopsys tb_uart_rx
ghdl -r --std=08 -fsynopsys tb_uart_rx --wave=r.ghw
gtkwave r.ghw
```

Testbench'in seri olarak gönderdiği baytlar (önce `x"43"`, sonra `x"A5"`) `dout_o` çıkışında görülür; `rx_done_tick_o` bunları yaklaşık 9,6 µs ve 29,6 µs'de bildirir. `tb_uart_rx.vhd` dosyasında baud hızı simülasyon için 1 Mbaud'a çekilmiştir (100 çevrim/bit, 1 µs); `c_baud115200` adlı sabit, adına rağmen 1 µs değerindedir. Simülasyon 50,1 µs'de "SIM DONE" mesajıyla sona erer. Bu testbench de mesajı `assert false … severity failure` ile verir; GHDL çıktısındaki assertion failure satırı, 31.2'de açıklandığı gibi simülasyonu durdurma yöntemidir, tasarımda hata olduğunu göstermez.

**Alıştırma — iki modülün birleştirilmesi.** 31.2'deki `uart_tx` ile 31.3'teki `uart_rx` aynı testbench'te yan yana örneklenir ve `tx_o` doğrudan `rx_i`'ye bağlanır. İki modül aynı `c_clkfreq` ve `c_baudrate` değerleriyle örneklenir. Alıcı `S_STOP`'ta tek bit süresi beklediği için vericinin `c_stopbit` değeri 1 ya da 2 olabilir; ikinci stop biti alıcı açısından boşta geçen süredir. Gönderilen baytın karşı tarafta aynen çıkması gerekir. Karşılaştırma, alıcının alımın tamamlandığını bildiren `rx_done_tick_o` çıkışı beklendikten sonra yapılır; sonuç `assert dout_o = gonderilen` ile doğrulanır.

Kart gerektirmeyen bu deneyde iki modülün gerçekten konuştuğu, kurulan döngüde doğrudan görülür. Kitap için yazılan çözümde 256 bayt değerinin hepsi, `c_stopbit` 1 ve 2 iken karşı tarafta aynen çıktı. Bölüm 30.1'de (Ders 45) anlatılan dosyadan okuma tekniğiyle bu test çok sayıda bayta genişletilebilir.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 16, 17 ve 18'ine dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders16, ders17 ve ders18 klasörlerindedir.*
