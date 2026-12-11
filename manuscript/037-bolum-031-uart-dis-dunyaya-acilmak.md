# Bölüm 31 — UART: Dış Dünyaya Açılmak

Ders 15'e kadar yapılan her şey kartın içine kapalıydı — LED, switch, 7-segment. UART, FPGA'nın bilgisayarla konuştuğu ilk köprü. Serinin geri kalanında Block RAM, SPI ve I2C derslerinin hepsinde bu modül tekrar karşına çıkacak.

## 31.1 UART protokolü

**Video:** https://www.youtube.com/watch?v=fpaCG9Sqcmo
**Dosya:** `ders16/uart_tx.vhd` *(kod bu derste yazılmaya başlanıyor, testi Ders 17'de)*
**Ekran:** Ağırlıklı olarak slayt ve dalga formu çizimleri

### UART ile RS-232 farkı

Sıkça karıştırılan iki terim, hoca ayırıyor:

**UART** bir protokoldür — verinin nasıl paketleneceğinin mantığı. **RS-232** ise elektriksel bir standarttır.

FPGA veya işlemci pininden çıkan UART sinyali TTL seviyesindedir: 0-3.3V ya da 0-5V. RS-232 uzun mesafede sinyali korumak için aynı veriyi +15V / −15V seviyelerine taşır ve bunun için MAX232 gibi bir çevirici entegre gerekir.

Yani aynı veri, iki farklı voltaj dünyası. Kodun ikisinde de aynı, donanım farklı.

### Neden "asenkron"

İki cihaz arasında ortak bir saat kablosu yok. SPI'da (Ders 25) ve I2C'de (Ders 27) saat hattı vardır; UART'ta yoktur.

Bunun bedeli şu: iki taraf da veriyi **aynı hızda** okumak ve yazmak üzere önceden ayarlanmış olmalı. Bu hıza **baud rate** denir, tipik değeri 115200 bps.

Baud rate uyuşmazsa veri kısmen değil, **tamamen** çöp okunur. Buna framing error denir. Terminal programında anlamsız karakterler görüyorsan ilk bakacağın yer burasıdır.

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

Kod yazarken bu sıra hem verici hem alıcı tarafında doğru kurulmalı. Ders 17'de hocanın canlı yayında bulduğu hata tam olarak bu sıranın ters kurulmasıydı.

### Zamanlamanın tamamı sayaçla

Saat kablosu olmadığına göre bit sınırlarını nasıl bileceksin? Sayarak.

```vhdl
constant c_bittimerlim : integer := c_clkfreq/c_baudrate;
```

100 MHz saat ve 115200 baud için: 100.000.000 / 115.200 = **868 çevrim**. Yani her bit 868 saat vuruşu sürüyor. Verici her 868 çevrimde bir sonraki biti hatta koyuyor.

Ders 10'daki timer mantığının aynısı — sadece amacı LED yakmak değil, bit sınırı belirlemek.

---

## 31.2 UART Transmitter: kod, simülasyon, hata ayıklama

**Video:** https://www.youtube.com/watch?v=uh0nBQmhbDs
**Dosya:** `ders17/` — `uart_tx.vhd`, `tb_uart_tx.vhd`, `top.vhd`, `debounce.vhd`
**Ekran:** Testbench yazımı + canlı debugging + kart testi

Serinin senin açından en önemli derslerinden biri. Hoca burada canlı yayında hata yapıp buluyor, ve bir de doğrudan sana hitap eden bir tavsiye veriyor.

### Hocanın tavsiyesi

Öğrencilerin "hangi kartı almalıyım" sorusuna verdiği cevap:

> İlk aşamada kart almanıza hiç gerek yok. Simülasyon araçlarıyla, bu videodaki gibi dalga formu üzerinden tüm kodunuzu ücretsiz test edebilir ve kendinizi geliştirebilirsiniz.

Senin çalışma biçimini serinin sahibi onaylıyor. Bunu Ders 21'deki testbench yazmama hikâyesiyle birlikte oku.

### Durum makinesi

```vhdl
type states is (S_IDLE, S_START, S_DATA, S_STOP);

constant c_bittimerlim : integer := c_clkfreq/c_baudrate;
constant c_stopbitlim  : integer := (c_clkfreq/c_baudrate)*c_stopbit;

signal bittimer : integer range 0 to c_stopbitlim := 0;
signal bitcntr  : integer range 0 to 7 := 0;
signal shreg    : std_logic_vector (7 downto 0) := (others => '0');
```

Ders 11'deki debounce ile aynı iskelet: dört durum, bir sayaç. Ama burada sayaç bit sınırı ölçüyor.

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

Veri `din_i`'den `shreg`'e kopyalanıyor. Neden doğrudan `din_i` kullanılmıyor? Çünkü gönderim 868×11 çevrim sürüyor; bu süre boyunca `din_i` değişebilir. Kendi kopyanı al.

**S_DATA — kaydırma:**

```vhdl
shreg(7)          <= shreg(0);
shreg(6 downto 0) <= shreg(7 downto 1);
tx_o              <= shreg(0);
```

`shreg(0)` hatta veriliyor — LSB önce kuralı. Sonra yazmaç sağa **döndürülüyor** (rotate), kaydırılmıyor: en alttaki bit en üste gidiyor. 8 tur sonra yazmaç başlangıç haline dönüyor.

### Canlı bulunan iki hata

Hoca testbench'i çalıştırınca dalga formunda verinin 1 bit kaymış çıktığını ve sayacın sıfırlanmadığını görüyor. İki hata:

1. **Döndürme yönü ters** — sağa döndürmesi gerekirken sola döndürmüş
2. **Sayaç sıfırlama satırı unutulmuş**

**Bunun izi repoda duruyor.** `uart_tx.vhd`'yi açtığında yorum satırına alınmış şu satırları göreceksin:

```vhdl
-- shreg(7 downto 1) <= shreg(6 downto 0);
-- shreg(0)          <= shreg(7);
```

Bu, çalışmayan sola döndürme versiyonu. Hoca silmemiş. Yanlış ve doğru versiyonu yan yana görmek öğretici — ikisi de "mantıklı" görünüyor, biri çalışıyor.

**Alıştırma:** Doğru satırları yorumlayıp yanlış olanları aç, simülasyonu çalıştır, dalga formunda `tx_o`'yu incele. Hatanın nasıl göründüğünü kendi gözünle görmek, hocanın anlattığını dinlemekten daha kalıcı.

### `rising_edge` yine unutulmuş

Hoca simülasyonda her şeyin doğru çalıştığını görüyor, ama sentezlemek isteyince Vivado uyarı veriyor: process'e `rising_edge(clk)` yazmayı unutmuş.

Özeti şu: *simülasyonda yazılım mantığıyla doğru çalışan her şey donanımda doğru çalışacak diye bir kural yoktur.*

Aynı hatayı Ders 19'da bir kez daha yapıyor. Bölüm 32'de ayrıntısını yazdım; iki kez tekrarlanması bunun ne kadar kolay bir hata olduğunu gösteriyor.

### TX/RX pin karmaşası

Kart şematiğini okurken dikkat: Digilent ve Xilinx dokümanlarında UART pin isimleri **bilgisayar tarafına göre** verilmiş. Şemadaki `TXD_IN` pini aslında FPGA'nın *gönderdiği* pin. Yanlış bağlarsan haberleşme hiç çalışmaz.

Kartsız olduğun için bu seni etkilemiyor ama kural genel: bir arayüz belgesinde "TX" gördüğünde kimin perspektifinden yazıldığını sor.

### Testbench'teki hız numarası

`tb_uart_tx.vhd`'yi açtığında ilginç bir şey göreceksin:

```vhdl
generic (
c_clkfreq  : integer := 100_000_000;
c_baudrate : integer := 10_000_000;    -- 115_200 değil!
c_stopbit  : integer := 2
);
```

Baud rate simülasyon için 10 MHz'e çıkarılmış. Gerçek 115200'de bir bit 868 çevrim sürerken burada 10 çevrim sürüyor — **87 kat hızlanma.** Tüm bayt 3,4 mikrosaniyede bitiyor.

Ders 10'da anlattığım generic ezme kalıbının ta kendisi, ama bu sefer saat frekansı yerine baud rate ezilmiş. Hoca kendisi de yapıyor. Simülasyonda zaman pahalı; mantığı test etmek için gerçek hızlara gerek yok.

### Çalıştır

```bash
cd ders17
ghdl -a --std=08 -fsynopsys uart_tx.vhd debounce.vhd top.vhd tb_uart_tx.vhd
ghdl -e --std=08 -fsynopsys tb_uart_tx
ghdl -r --std=08 -fsynopsys tb_uart_tx --wave=t.ghw
gtkwave t.ghw
```

Test ettim, 3415 ns'de "SIM DONE" ile bitiyor.

GTKWave'de `tx_o`, `state` ve `shreg`'i yan yana koy. Testbench `x"A3"` gönderiyor — yani `10100011`. Hatta çıkması gereken sıra: start('0'), sonra `1,1,0,0,0,1,0,1`, sonra stop('1'). Bunu dalga formunda **elle say.** UART'ı gerçekten anlayıp anlamadığını ölçen tek test bu.

---

## 31.3 UART Receiver

**Video:** https://www.youtube.com/watch?v=Kn6bJ2ClbSg
**Dosya:** `ders18/` — `uart_rx.vhd`, `tb_uart_rx.vhd`
**Ekran:** Sıfırdan kod yazımı + simülasyon (kart yok)

Tam olarak yapabileceğin bir ders: kod yazımı ve simülasyon, kart gösterimi yok.

Alıcı vericiden daha zor. Verici zamanlamayı kendi belirler; alıcı ise karşı tarafın ne zaman ne göndereceğini bilmeden, sadece hattaki düşüşü izleyerek senkronize olmak zorunda.

### Yarım bit numarası

Dersin ve aslında tüm UART alıcı tasarımının kalbi burada:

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

Neden: alıcı start bitinin düştüğü anı yakalar, ama tam olarak hangi anda yakaladığı belirsizdir — hattaki geçiş bir saat çevrimi içinde herhangi bir yerde olabilir. Bit sınırında örnekleme yaparsan geçiş anına denk gelme riskin var, ve orada değer belirsizdir.

Yarım bit bekleyip sonra tam bit aralıklarıyla ilerlersen, her örneklemeyi **bitin tam ortasında** yapmış olursun. En güvenli nokta orası — sinyal en uzak olduğu iki kenardan.

```
hat:     ‾‾‾|___start___|__d0__|__d1__|__d2__
             ↑          ↑      ↑      ↑
          düşüşü      yarım   tam    tam
          gördü        bit    bit    bit
                        ↑
                   buradan sonra hep ortadan örnekler
```

Bu fikir UART'a özgü değil; saat hattı olmayan her asenkron protokolde aynı mantık kullanılır.

### Kaydırma yönü

```vhdl
shreg <= rx_i & (shreg(7 downto 1));
```

Gelen bit `rx_i` **en üste** ekleniyor, yazmaç sağa kayıyor.

Neden en üste: LSB önce geliyor. İlk gelen bit önce 7. pozisyona giriyor, sonraki 7 kaydırmayla 0. pozisyona iniyor. Son gelen bit (MSB) ise 7'de kalıyor. Sekiz kaydırma sonunda bayt doğru sırada.

Kâğıda çiz, bir kez izle. Vericideki döndürmeyle simetrik ama aynı değil — orada rotate, burada shift.

`&` operatörü birleştirme (concatenation). Tek satırda "yeni biti ekle ve kaydır" yapmanın standart yolu.

### Sayaç aralığı

```vhdl
signal bittimer : integer range 0 to c_bittimerlim*3/2 := 0;
```

`*3/2` neden? Ders 5'teki kural gereği `range` yazmak zorundasın ve üst sınır en büyük olası değeri kapsamalı. Yarım bit ve tam bit sayımlarının hepsini karşılamak için bu pay bırakılmış.

Sentez aracı bu aralığa bakıp bit genişliğini belirliyor. `range` yazmasaydın 32 bit olurdu.

### Bu tasarımın eksikleri

Öğrenme amaçlı sadeleştirilmiş bir alıcı. Üretim kodunda olması gerekenler yok:

- **Parity kontrolü yok** — hata tespiti yapılmıyor
- **Framing error tespiti yok** — stop biti '1' değilse fark edilmiyor
- **Senkronizatör yok** — `rx_i` başka bir saat alanından geliyor, aslında Ders 32'deki gibi bir senkronizatörden geçmeli

Üçüncüsü ciddi ve serinin ilerisinde düzeltiliyor: `ders32/top.vhd` içindeki `uart_rx` bir `synchronizer` modülüyle birlikte kullanılıyor. Ders 32'ye geldiğinde bu bağlantıyı hatırla.

### Çalıştır

```bash
cd ders18
ghdl -a --std=08 -fsynopsys uart_rx.vhd tb_uart_rx.vhd
ghdl -e --std=08 -fsynopsys tb_uart_rx
ghdl -r --std=08 -fsynopsys tb_uart_rx --wave=r.ghw
gtkwave r.ghw
```

Test ettim, çalışıyor.

**Alıştırma — ikisini birleştir.** Ders 17'nin `uart_tx`'i ile Ders 18'in `uart_rx`'ini aynı testbench'te yan yana koy, `tx_o`'yu doğrudan `rx_i`'ye bağla. Gönderdiğin baytın karşı tarafta aynen çıkması gerekiyor. `assert dout_o = gonderilen` ile otomatik doğrula.

Bu, kart olmadan yapabileceğin en tatmin edici deney: iki modülün gerçekten konuştuğunu kendi kurduğun döngüde görüyorsun. Ayrıca Ders 45'te öğrendiğin dosyadan okuma tekniğini buraya uygularsan, yüzlerce baytı tek seferde test edebilirsin.
