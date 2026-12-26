# Bölüm 35 — Protokoller: SPI ve I2C

Bu blok serinin karakterini kısmen değiştiriyor. Önceki bölümlerde modüller derste sıfırdan yazılmıştı. SPI master (`spi_master.vhd`) yine hocanın kendi kodudur; I2C'de ise **hazır bir açık kaynak kod kullanılır:** `i2c_master.vhd`, Digi-Key'in yayımladığı açık I2C master modülüdür ve başına derste Türkçe bir kullanım notu eklenmiştir.

Gerekçe: I2C'nin oturmuş, ayrıntılı bir belirtimi ve yaygın kullanılan açık kaynak uygulamaları vardır; aynı protokolü yeniden yazmak yerine mevcut bir kodu alıp doğrulamak çoğu zaman daha verimlidir. Tekerleği yeniden icat etmenin anlamı yok.

Ama hazır kod kullanımına dair derste şiddetli bir uyarı da yapılır ve bu bloğun en önemli dersi odur.

## 35.1 SPI Master

**Video:** https://www.youtube.com/watch?v=OQzZQXvtKmA

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders25/` — `spi_master.vhd`, `tb_spi_master.vhd`

Bu dersin tamamı simülasyonla izlenebilir; dosyalar GHDL 4.1.0'da değişiklik gerekmeden çalışır (aşağıda Çalıştırma).

### İndirilen koda güvenmemek

Depodaki SPI master ders için yazılmış olsa da derste hazır kod kullanımına dair bir meslek disiplini vurgulanır; bu uyarı 35.3'teki hazır I2C master için doğrudan geçerlidir: internetten indirilen hiçbir kod körü körüne projeye eklenmemelidir. Yazan kişi hata yapmış olabilir, hatta kasten bir arka kapı bırakmış olabilir.

**Pratik sonuç:** indirilen her kod, projeye eklenmeden önce okunarak incelenmeli ve ayrıca yazılmış bir testbench'le simülasyonda doğrulanmalıdır. Simülasyon işlevsel hataları yakalar; seyrek tetiklenen kasıtlı bir arka kapıyı tek başına yakalayamayabilir.

### CPOL ve CPHA

SPI'da dört mod var ve iki cihaz aynı modda değilse veri kaymış ya da hatalı okunur.

**CPOL** (Clock Polarity) — saat boştayken 0'da mı 1'de mi bekliyor.
**CPHA** (Clock Phase) — veri, saat darbesinin ilk kenarında mı (CPHA=0) ikinci kenarında mı (CPHA=1) örnekleniyor; bu kenarın yükselen mi düşen mi olduğu CPOL ile birlikte belirlenir.

Yaygın kullanım **Mode 0** (CPOL=0, CPHA=0): saat boştayken '0'; veri yükselen kenarda örneklenir, düşen kenarda değişir; örnekleme kenarı böylece kabaca bitin ortasına denk gelir. İlk bit bunun istisnasıdır: ondan önce düşen kenar olmadığı için ilk bit, SS etkinleştirildikten sonra ilk yükselen kenardan önce, setup süresini karşılayacak biçimde hatta hazır olmalıdır; sonraki bitler düşen kenarda hazırlanıp izleyen yükselen kenarda örneklenir.

Bölüm 31.3'teki UART alıcısının yarım bit numarasında ortadan örneklemek için sayaç kullanılıyordu. Saat hattı sayesinde alıcının bit sınırlarını kendi sayacıyla kestirmesi gerekmez; saat kenarını izler, verinin bu kenar çevresinde setup ve hold süreleri boyunca kararlı kalması yeterlidir. Bedeli fazladan bir hattır.

### SPI'nın dört hattı

| Hat | Anlamı |
|---|---|
| SCLK | Saat, master üretir |
| MOSI | Master Out, Slave In |
| MISO | Master In, Slave Out |
| SS / CS | Slave Select — genellikle her slave için ayrı pin |

Son satır önemli. **Yaygın bağlantı biçiminde her slave cihaz için ayrı bir seçim pini gerekir.** On sensör bağlanacaksa on pin harcanır. I2C bu pin maliyetini adreslemeyle ortadan kaldırır.

### Çalıştırma

Bu bölümdeki komut blokları deponun `VHDL_ile_FPGA_PROGRAMLAMA/` dizininden başlatılır.

```bash
cd ders25
ghdl -a --std=08 -fsynopsys spi_master.vhd tb_spi_master.vhd
ghdl -e --std=08 -fsynopsys tb_spi_master
ghdl -r --std=08 -fsynopsys tb_spi_master --wave=s.ghw
gtkwave s.ghw
```

Testbench, `assert false report "SIM DONE" severity failure;` satırıyla kendini 19,2 µs'de sonlandırır; `--stop-time` gerekmez. GHDL bu yüzden çalıştırmanın sonunda `SIM DONE` içeren bir assertion failure iletisi basar ve sıfırdan farklı çıkış koduyla döner. Bu beklenen bitiştir; tasarım ya da kurulum hatası değildir.

Testbench dışarıdan bir slave cihaz varmış gibi davranıp veri gönderiyor. Testbench'teki slave modeli Mode 0'da (CPOL=0, CPHA=0) çalışır; master `0xA7` yazarken `0xB2`, ardından `0xB8` yazarken `0xC3` döndürür. Simülasyonda `miso_data_o` önce `B2`, sonra `C3` oldu; MOSI hattında yükselen kenarlarda örneklenen baytlar da `A7` ve `B8` çıktı.

---

## 35.2 SPI + ADXL362 ivmeölçer

**Video:** https://www.youtube.com/watch?v=v8OiUdCiTMk

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders26/` — `ADXL362.vhd`, `spi_master.vhd`, `top.vhd`, `tb_ADXL362.vhd`, `adxl362.pdf`

Kart üzerindeki ivmeölçerden veri okuma. Donanım gösterimi kart gerektirir; SPI tarafındaki akış simülasyonla izlenebilir. **Depoda bir testbench vardır ve GHDL ile çalışır** — testbench, okuma çerçevesine sabit baytlarla yanıt veren bir SPI slave modeli içerir.

Klasörde sensörün datasheet'i de var (`adxl362.pdf`). Bu dersin asıl konusu o PDF'yi okumak.

### Stand-by tuzağı

Hocanın canlı yaşadığı sorun: sensörden ivme verisi okumaya çalışıyor, beklenen ölçüm gelmiyor. Datasheet'i tararken şu cümleyi buluyor — *sensöre güç verildiğinde varsayılan olarak stand-by modunda başlar.*

Yani sensör açılışta uyuyor. Sensörün ivme ölçümü üretmesi için önce Power Control yazmacına (adres `0x2D`) yazılıp ölçüm moduna alınması gerekiyor.

**Genel kural:** Birçok çevre birimi açılışta kullanıma hazır değildir (ADXL362 stand-by modunda başlar). Bir cihazın açılış durumu, datasheet'in initialization ya da power-up sequence bölümünden doğrulanmadan kod yazılmamalıdır. Bu, Bölüm 29.5'te LED akım sınırının datasheet'ten belirlenmesiyle aynı alışkanlığın daha ciddi hali.

### 2'ye tümleyen

İvmeölçer negatif değer üretebiliyor — kart yatayken ters çevrildiğinde Z ekseninde yaklaşık −1 g okunur. Bu değerler **2'ye tümleyen** (two's complement) formatında geliyor.

Hoca veriyi UART'tan PC'ye gönderip Excel'de grafik çizmek isteyince sorun çıkıyor: `FFFF` ham değeri Excel'de 65.535 olarak görünüyor, oysa işaretli karşılığı −1'dir (ham sayım; g cinsinden değer değil).

Düzeltme kuralı:

```
Eğer sayı > 32767 ise:  sayı − 65536
```

Excel'de bu, A2 hücresinde 0–65.535 aralığında işaretsiz bir sayı varken `=EĞER(A2>32767; A2-65536; A2)` formülüyle uygulanır (İngilizce Excel'de işlev adı `IF`'tir; bağımsız değişken ayırıcısı bölge ayarına göre `;` ya da `,` olur). Örnek: `FFFF` → 65.535 → −1.

16 bitlik 2'ye tümleyende en anlamlı biti 1 olan desenler (işaretsiz okunduğunda 32.768–65.535) negatif sayıları temsil eder. Bu, işaretli tamsayılar için dijital tasarımda yaygın kullanılan gösterimdir ve Bölüm 26.2'deki `signed`/`unsigned` ayrımının pratikteki karşılığı. `std_logic_unsigned` kullanılıp negatif sayı beklenirse tam bu hataya düşülür.

### Komut baytları

Datasheet'ten okunan iki değer:

- `0x0B` — okuma komutu
- `0x0A` — yazma komutu

`ADXL362.vhd` bu komutları SPI master'a besleyen durum makinesi. Kodu okurken yazmaç haritası PDF'den takip edilmeli — hangi adresten ne okunduğu ancak öyle anlam kazanıyor.

### Çalıştırma

```bash
cd ders26
ghdl -a --std=08 -fsynopsys spi_master.vhd ADXL362.vhd tb_ADXL362.vhd
ghdl -e --std=08 -fsynopsys tb_adxl362
ghdl -r --std=08 -fsynopsys tb_adxl362 --wave=a.ghw
gtkwave a.ghw
```

Testbench, `assert false report "SIM DONE" severity failure;` satırıyla kendini yaklaşık 2,08 ms'de sonlandırır; `--stop-time` gerekmez. Dalga formunda önce `0x0A` komutu, `0x2D` (POWER_CTL) adresi ve `0x02` değeriyle ölçüm moduna alma yazması, ardından `0x0B` komutu ve `0x0E` (XDATA_L) adresiyle başlayan okuma çerçevesi görülür; slave modeli bu çerçeveye sırayla `A1`, `A2`, `A3`, `A4`, `A5`, `A6` baytlarıyla (X_L, X_H, Y_L, Y_H, Z_L, Z_H) yanıt verir. Çalıştırmada `ready_o` geldiğinde çıkışlar `ax_o = A2A1`, `ay_o = A4A3` ve `az_o = A6A5` oldu.

---

## 35.3 I2C Master

**Video:** https://www.youtube.com/watch?v=ZaOCpXhSGTk

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders27/` — `i2c_master.vhd`, `ADT7420.vhd`, `tb_ADT7420.vhd` + üç PDF

Klasörde Philips'in 1995 tarihli I2C belgesi, TI'nın uygulama notu ve hocanın kendi hazırladığı I2C PDF'si var. Bu üç belge dersten bağımsız olarak da değerli.

### ⚠ GHDL uyumluluğu: `case` seçimleri

`i2c_master.vhd` dosyası (ve `ders28` klasöründeki özdeş kopyası) olduğu hâliyle GHDL'de analiz edilemez: GHDL 4.1.0, `WHEN 0 TO divider-1 =>` ve izleyen iki seçim için `choice is not locally static` hatası verir. Benzer uyumluluk notları Bölüm 33.1'de (`clogb2`) ve Bölüm 34'te (aggregate başlangıç değeri) yer alır.

Sebep: `case` ifadesinin seçim değerleri `divider` sabitine bağlı, o da generic'lerden türetiliyor (`(input_clk/bus_clk)/4`). VHDL standardı `case` seçimlerinin **yerel olarak statik** olmasını şart koşuyor — yani değerleri, generic'ler bilinmeden, yalnızca o tasarım biriminin analizinde hesaplanabilmelidir; generic'ten türetilen bir sabit bu koşulu sağlamaz, çünkü değeri ancak elaborasyonda belli olur. Vivado bu kuralı esnek uygular; GHDL standarda sıkı uyar ve hata verir.

**Çözüm: `case`'i `if/elsif`'e çevirmek.** `CASE count IS` satırıyla başlayıp `END CASE;` satırıyla biten blok (özgün dosyada yaklaşık 112–130. satırlar) şununla değiştirilir:

```vhdl
      IF (count <= divider-1) THEN             -- ilk 1/4 çevrim
          scl_clk  <= '0';
          data_clk <= '0';
      ELSIF (count <= divider*2-1) THEN        -- ikinci 1/4 çevrim
          scl_clk  <= '0';
          data_clk <= '1';
      ELSIF (count <= divider*3-1) THEN        -- üçüncü 1/4 çevrim
          scl_clk  <= '1';                     -- scl'yi serbest bırak
          IF(scl = '0') THEN                   -- slave saati geriyor mu
            stretch <= '1';
          ELSE
            stretch <= '0';
          END IF;
          data_clk <= '1';
      ELSE                                     -- son 1/4 çevrim
          scl_clk  <= '1';
          data_clk <= '0';
      END IF;
```

Düzeltmede özgün `case` dallarındaki atama değerleri aynen korunur; yalnızca seçim yapısı değişir. `scl_clk` iç bir sinyaldir; pine doğrudan bağlanmaz. Pin, dosyadaki `scl <= '0' WHEN (scl_ena = '1' AND scl_clk = '0') ELSE 'Z';` atamasıyla yalnızca 0'a çekilir ya da serbest bırakılır. Slave, SCL'yi 0'da tutarak master'ı bekletebilir (saat germe; aşağıda "SPI'dan farkı: adresleme"). Koddaki `stretch` sinyali bunun denetimidir: çevrimin üçüncü çeyreğinde SCL pini 0 okunursa `stretch` '1' olur ve master hattın yükselmesini bekler; slave hattı 0'da tuttukça bu bekleme uzar.

Bu düzeltmeyle GHDL analizi hatasız tamamlanır; aşağıdaki sonuçlar yukarıdaki blok dosyaya aynen konarak alındı.

**Not:** dosya UTF-8 değil, Windows-1254 (Türkçe) kodlamasındadır. Metin editörü Türkçe karakterleri bozuk gösterirse dosya bu kodlamayla yeniden açılır.

**Genel kural:** `case` seçimleri yerel olarak statik olmak zorundadır; `if/elsif` koşullarında böyle bir kısıt yoktur. Generic'e bağlı bir aralık denetimi için `if` kullanılır.

### SPI'dan farkı: adresleme

I2C'nin SPI'dan ayrıldığı temel fikir şu: her slave için ayrı seçim pini yerine, **iki kablo** üzerinden cihazlara adres göndermek.

- **SCL** — saat; master üretir, ancak slave hattı 0'da tutarak saati gerebilir (clock stretching)
- **SDA** — veri (çift yönlü)

Cihaz sayısı arttıkça kablo sayısı artmaz; üst sınırı adres alanı (7 bit adreslemede en fazla 112 kullanılabilir adres) ve hattın toplam kapasitansı belirler. Master hatta önce cihaz adresini yayınlıyor, adresi tutan cihaz cevap veriyor, ötekiler susuyor.

Bedeli: protokol daha karmaşık. Start/stop koşulları, ACK/NACK yanıtları, çakışma yönetimi.

### Açık kollektör ve `'Z'`

I2C donanımının en önemli kuralı, ve Bölüm 26.3'te `'Z'` anlatılırken değinilen konunun gerçek kullanımı:

**Bu tasarımda FPGA, SDA ve SCL'yi hiçbir zaman doğrudan 1 sürmez:** hattı ya 0'a çeker ya da serbest bırakır. Serbest bırakılan hattı pull-up direnci 1 seviyesine çeker; hat ancak bağlı bütün cihazlar bıraktığında yükselir. Bu çıkış türüne açık kollektör (CMOS'ta açık drenaj) denir: çıkış hattı yalnızca 0'a çekebilir, 1'e süremez. FPGA pininde bu davranış üç durumlu çıkışla (`'0'` ya da `'Z'`) elde edilir. FPGA'nın yapabileceği iki şey var:

- Hatta 0 yazmak → pin doğrudan 0'a çekilir
- Hatta 1 yazmak → pin `'Z'` (yüksek empedans) yapılarak hat **serbest bırakılır**; hattı direnç yukarı çeker

```vhdl
sda <= '0' when sda_ena_n = '0' else 'Z';
```

Bölüm 26.3'teki `vhdl_file_example.vhd` dosyasında aynı kalıp görülmüştü (`input2_io <= '0' when sda_ena_n = '0' else 'Z';`). İşte sebebi.

Neden böyle: birden fazla cihaz aynı hatta bağlı. İkisi aynı anda sürerse (biri 1 biri 0) kısa devre olur. Kimse aktif olarak 1 sürmezse bu asla olmaz — en kötü ihtimalle birden fazla cihaz 0'a çeker, o da zararsız.

### ⚠ Testbench'te `'1'` yerine `'H'`

Hocanın tecrübeye dayalı uyarısı ve GHDL'de de birebir geçerli.

Pull-up direncinin ürettiği 1, **kuvvetli** bir 1 değil, **zayıf** bir 1'dir. `std_logic`'in dokuz değerinden `'H'` tam olarak bunu ifade eder (weak high).

Pull-up modeli kullanan bir testbench'te böyle yazılırsa koşul hiç sağlanmaz ve bu `wait` deyimini yürüten process o satırda takılı kalır:

```vhdl
wait until SCL = '1';    -- pull-up modeliyle hat 'H' olur; bu koşul sağlanmaz
```

Doğrusu:

```vhdl
wait until SCL = 'H';    -- pull-up modeli kullanan bu testbench için doğru
```

`=` işleci `std_logic` değerlerini kuvvetiyle birlikte karşılaştırır; kuvvetten bağımsız karşılaştırma için `to_X01(SCL) = '1'` kullanılabilir.

Depodaki `tb_ADT7420.vhd`'de bu kalıp görülür:

```vhdl
signal SCL : std_logic := 'H';
signal SDA : std_logic := 'H';
...
-- slave modelini oynayan process
SCL <= 'H';
...
wait until (SCL = 'H') and (SDA'event and SDA='0');   -- start koşulu
...
SDA <= '0';
...
SDA <= 'H';
...
wait until (SCL = 'H') and (SDA'event and SDA='H');   -- stop koşulu
```

İlk değer tek başına bir pull-up modeli değildir; hattı `'H'` seviyesinde tutan, slave modelini oynayan process'in sürücüsüdür. Bu process SCL ve SDA'ya atama içerdiği için elaborasyondan itibaren ikisinin de sürücüsüdür ve sürücüler bildirimdeki `'H'` ilk değeriyle başlar; start koşulu beklenirken SDA bu yüzden `'H'` seviyesindedir. Process başta `SCL <= 'H';` atayarak SCL'yi sürekli zayıf `'H'` ile sürer; SDA'yı slave yanıtı için `'0'`, bırakırken `'H'` ile sürer. Master hatları yalnızca `'0'` ya da `'Z'` sürdüğü için çözümlenmiş değer `'H'` ya da `'0'` olur: zayıf `'H'`, `'0'` sürücüsüyle birleşince `'0'`, `'Z'` ile birleşince `'H'` verir. Bu yüzden serbest bırakılan hat `'1'` değil `'H'` görünür.

Bölüm 26.2'de `std_logic`'in dokuz değeri olduğu ve pratikte çoğunun görülmediği belirtilmişti. `'H'` ilk kez burada görülür — ve gerçek bir donanım gerçeğini modelliyor.

### `buffer` portundan kaçınmak

İndirilen kodda bir çıkış portunu içeride okuyabilmek için `out` yerine `buffer` modu kullanılmıştır; derste bu tavsiye edilmez.

Önerilen kalıp içeride bir sinyal tutup sonunda çıkışa atamaktır (Bölüm 28.2). Bu kısıt VHDL-2008 öncesi sürümlerden kalır; VHDL-2008'de `out` portları da içeride okunabilir, kalıp eski sürümler ve araçlarla uyumluluk için tercih edilir.

### Çalıştırma

```bash
cd ders27
# önce yukarıdaki case -> if/elsif düzeltmesi uygulanmış olmalı
ghdl -a --std=08 -fsynopsys i2c_master.vhd ADT7420.vhd tb_ADT7420.vhd
ghdl -e --std=08 -fsynopsys tb_ADT7420
ghdl -r --std=08 -fsynopsys tb_ADT7420 --wave=i.ghw
gtkwave i.ghw
```

Testbench, stop koşulundan 1,5 ms sonra `assert false report "sim done" severity failure;` satırıyla kendini yaklaşık 2,63 ms'de sonlandırır; `--stop-time` gerekmez.

Dalga formunda önce bir yazma işlemi (start koşulu, cihaz adresi ve yazma biti, slave'in ACK yanıtı, master'ın yazdığı veri baytı, yani sıcaklık MSB yazmacını gösteren `0x00`; testbench bu baytın dokuzuncu darbesinde SDA'yı 0'a çekmediği için hat `'H'` kalır ve bit NACK görünür, `i2c_master.vhd` bu yüzden `ack_error` sinyalini `'1'` yapar; bu testbench'in sınırlılığıdır, tasarım hatası değildir; işlem stop koşuluyla biter), ardından bir okuma işlemi sırayla görülür: start koşulu, cihaz adresi ve okuma biti, slave'in ACK yanıtı, slave'in gönderdiği `0x34` baytı, master'ın ACK biti, `0x1E` baytı, master'ın NACK biti ve stop koşulu. Okuma sonunda `ADT7420.vhd`'deki `TEMP` sinyali `0x34` baytının tamamını ve `0x1E` baytının üst beş bitini taşır: `0011010000011` (`0x0683`). Simülasyonda 1'ler `'H'` olarak görünür (`00HH0H00000HH`), çünkü master SDA'daki zayıf 1'i dönüştürmeden kaydeder. Testbench bitmeden, 2 ms'de `ADT7420.vhd` ikinci bir ölçüm başlatır; slave modeli artık yanıt vermediği için bu işlemin bütün ACK bitleri 1, okunan baytlar da `FF` görünür. Start, SCL yüksekken SDA'nın düşmesi; stop, SCL yüksekken SDA'nın yükselmesidir (testbench'teki iki `wait until` koşulu bunları bekler). Start'tan sonra 7 bit adres ve R/W biti gelir; dokuzuncu saat darbesinde alıcı ACK için SDA'yı 0'a çeker, NACK'te serbest bırakır. I2C'yi kavramanın en etkili yollarından biri bu dizilimi dalga formunda adım adım izlemektir.

---

## 35.4 I2C + ADT7420 sıcaklık sensörü

**Video:** https://www.youtube.com/watch?v=vTFVSZGiWTk

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders28/` — `ADT7420.vhd`, `i2c_master.vhd`, `UART_TX.vhd`, `top.vhd`

I2C ile UART'ın birleştiği ders: sensörden sıcaklık okunur, UART ile PC'ye gönderilir, Excel'de grafiği çizilir. Hoca karta üfleyip grafiğin tepki verdiğini gösteriyor.

Donanım gösterimi kart gerektirir. FPGA tarafındaki akış (I2C okuma ve UART gönderimi) simüle edilebilir; ancak depoda testbench yoktur, yazılması gerekir (aşağıdaki alıştırma). `ders28/i2c_master.vhd` de aynı `case` yapısını içerir; GHDL ile analizden önce 35.3'teki düzeltme bu kopyaya da uygulanır.

### Bit genişliği uyumsuzluğu

Bu dersteki asıl teknik problem, sistem tasarımında sık karşılaşılan türden:

Sensör varsayılan modunda **13 bit** veri üretir; bu değer, okunan iki baytlık (16 bit) sözcüğün üst 13 bitindedir. Bu dersteki UART vericisi (`UART_TX.vhd`) çerçeve başına **8 bit** veri gönderir. İkisi uyuşmuyor.

Hocanın çözümü iki adımlı:

**1. İşaret genişletme (sign extension).** Sözcükten alınan bu 13 bitlik değeri 16 bite çıkarmak için başına 3 bit ekliyor — sayı pozitifse `000`, negatifse `111`.

Neden sıfır değil de negatifte bir? Çünkü 2'ye tümleyende işaret biti tekrarlanarak genişletilir. `000` eklenirse negatif sayı devasa bir pozitife dönüşür. Bu, 35.2'deki Excel probleminin donanım tarafındaki hali.

**2. İki bayta bölme.** 16 bit veriyi UART'a önce üst bayt, sonra alt bayt olarak, iki seferde besliyor.

### Ölçekleme katsayısı

PC'de iki UART baytı üst bayt önce olacak biçimde birleştirilir ve 16 bitlik 2'ye tümleyen sayı olarak yorumlanır (35.2'deki düzeltme). Bu işaretli sayı doğrudan santigrat değildir; datasheet'e göre **0,0625** (yani 1/16) ile çarpılması gerekir; bu katsayı 13 bit moda aittir. Örneğin `FF F0` baytları −16'ya, o da −1 °C'ye karşılık gelir.

Hoca bunu Excel'de yapıyor. Donanımda da yapılabilirdi: işaret genişletilmiş 16 bitlik değer, 4 kesir bitli sabit noktalı bir sayı olarak yorumlanırsa 1/16 ölçeklemesi hiçbir donanım gerektirmez. Yalnızca tam derece isteniyorsa 4 bit aritmetik (işaret korumalı) sağa kaydırma yeterlidir, ama bu durumda 0,0625 °C'lik adımlar kaybolur. Kaydırma aşağı, yani −∞ yönüne yuvarlar; örneğin −0,5 °C, −1 °C olur. Yine de ölçeklenmemiş değeri gönderip ölçeklemeyi PC'de yapmak genelde daha esnek: kalibrasyon değiştiğinde FPGA'yı yeniden sentezlemek gerekmiyor.

**Bu bir tasarım kararı ve sorulmaya değer:** işlemi donanımda mı yazılımda mı yapmalı? Bu örnekte yanıt yazılımdır: kalibrasyon gibi değişme olasılığı yüksek bir işlem PC'de bırakılırsa FPGA'ya dokunmadan güncellenebilir.

### Alıştırma

`ders28/top.vhd` için bir testbench yazılır. Bu testbench, `ADT7420.vhd` durum makinesinin I2C master'a doğru komut dizisini gönderdiğini ve UART çıkışının iki baytı doğru değer ve sırayla ürettiğini doğrular. Sensör modeli negatif bir değer döndürürse işaret genişletme de sınanmış olur: bölümdeki −1 °C örneğinde (13 bitlik −16; bölümdeki yerleşime göre, sözcüğün sıcaklık dışındaki alt üç biti 0 alındığında okunan sözcük `FF 80`) UART'ta önce `FF`, sonra `F0` beklenir. Sensörün yerine sabit bir değer döndüren basit bir model konur — `ders27/` klasöründeki `tb_ADT7420.vhd` (35.3) bu modelin nasıl yazıldığını gösteriyor. (Kitap için yazılan çözümde sensör modeli sırayla `FF 80`, `1A 38` ve `E6 40` döndürdü; UART'tan `FF F0`, `03 47` ve `FC C8`, yani −16, 839 ve −824 çıktı: −1 °C, 52,4375 °C ve −51,5 °C.)

---

## 35.5 QSPI Flash

**Video:** https://www.youtube.com/watch?v=1BvKQIQpVvo

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders29/` — S25FL128S flash veri sayfası (PDF), `ug470_7Series_Config.pdf`, `ug908-vivado-programming-debugging.pdf`, `xapp586-spi-flash.pdf`, `fast_boot.mcs`, `slow_boot.mcs`, `Nexys-4-DDR-Master_fast.xdc`, `Nexys-4-DDR-Master_slow.xdc`

Bu dersin VHDL kodu yoktur; içerik araç ve donanım odaklıdır. Bu kısım kısadır; kavramın bilinmesi yeterlidir.

**Problem:** Xilinx FPGA'ları SRAM tabanlı. Elektrik kesilince içindeki tasarımı unutuyorlar. JTAG ile karta yüklenen bitstream, kart kapatılınca uçuyor.

**Çözüm:** Bitstream'i kartın üzerindeki QSPI Flash belleğe yazmak. FPGA her açılışta konfigürasyonunu oradan yükleyip kendini programlıyor. Bunun için kartın mod jumper'ı QSPI konumunda olmalıdır; mod pinleri böylece Master SPI modunu seçer (Bölüm 25).

Bölüm 25'te anlatılan konfigürasyon modlarının pratiği bu. `.bit` dosyası FPGA'ya JTAG ile doğrudan yüklenen bitstream'dir; `.mcs` dosyası flash'a yazılacak adresli imajdır — klasördeki `fast_boot.mcs` ve `slow_boot.mcs` bu formatın örnekleri.

İki `.xdc` dosyasının farkı flash okuma hızı: `fast` ve `slow`. Dosyalar yalnızca iki satırda ayrışır: `slow` dosyasında `set_property BITSTREAM.CONFIG.CONFIGRATE 3 [current_design]` ve `set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 1 [current_design]`, `fast` dosyasında ise `CONFIGRATE 40` ve `SPI_BUSWIDTH 4` vardır. Yani hızlı yükleme hem konfigürasyon saat hızını (3 → 40 MHz) hem veri yolu genişliğini (1 → 4 hat, quad SPI) artırır; bu ayarlar bitstream'e işlenir. `fast_boot.mcs` ve `slow_boot.mcs` dosyalarının bu iki ayara karşılık geldiği adlarından anlaşılır; ancak nasıl üretildikleri depoda belgelenmemiştir. Seçilen hız, konfigürasyon saatinin toleransı hesaba katılarak flash'ın (kartta Spansion S25FL128S) desteklediği en yüksek okuma frekansını aşmamalıdır.

Klasördeki `ug470_7Series_Config.pdf` ve `xapp586-spi-flash.pdf` Xilinx'in resmi belgeleri. Bu iki belge, flash'tan konfigürasyon konusunda ilk başvurulacak kaynaklardır.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 25, 26, 27, 28 ve 29'una dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders25–ders29 klasörlerindedir.*
