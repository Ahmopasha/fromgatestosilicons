# Bölüm 35 — Protokoller: SPI ve I2C

Bu blok serinin karakterini değiştiriyor. Buraya kadar her modülü hoca sıfırdan yazdı. SPI ve I2C'de yazmıyor — **OpenCores.org'dan hazır kod indiriyor.**

Gerekçesi net: bu protokoller oturmuş, karmaşık ve binlerce projede test edilmiş. Tekerleği yeniden icat etmenin anlamı yok.

Ama hemen ardından şiddetli bir uyarı geliyor ve bu blokta öğreneceğin en önemli şey o.

## 35.1 SPI Master

**Video:** https://www.youtube.com/watch?v=OQzZQXvtKmA
**Dosya:** `ders25/` — `spi_master.vhd`, `tb_spi_master.vhd`
**Ekran:** Tarayıcı (OpenCores) + kod inceleme + simülasyon (kart yok)

Tamamen yapabileceğin bir ders. Test ettim, GHDL'de sorunsuz koşuyor.

### İndirdiğin koda güvenme

Hocanın bu derste verdiği asıl ders protokol değil, **meslek disiplini**:

> İnternetten indirdiğin hiçbir kodu körü körüne projene ekleme. Yazan kişi hata yapmış olabilir, hatta kasten bir arka kapı bırakmış olabilir. Her kodu kendi yazdığın testbench ile doğrula.

Bunu söyledikten sonra kendi tavsiyesini uyguluyor: indirdiği kodu satır satır okuyor ve bir sorun buluyor. Kodun yazarı "bir sonraki saat vuruşundaki değer" için `prev` (önceki) kelimesini değişken adı olarak kullanmış. Hoca canlı yayında hepsini `next` ile değiştiriyor — "mantık olarak yanlış, okuyanın kafasını karıştırır" diyerek.

İşlevsel bir hata değil, isimlendirme hatası. Ama kodu okunmaz yapan şey genelde bu tür şeylerdir.

**Senin için pratik sonuç:** kartın olmadığı için zaten her şeyi simülasyonla doğrulamak zorundasın. Hocanın "mutlaka doğrula" dediği disiplin senin varsayılan çalışma biçimin.

### CPOL ve CPHA

SPI'da dört mod var ve iki cihaz aynı modda değilse hiç anlaşamazlar.

**CPOL** (Clock Polarity) — saat boştayken 0'da mı 1'de mi bekliyor.
**CPHA** (Clock Phase) — veri saatin hangi kenarında örnekleniyor.

Yaygın kullanım **Mode 0** (CPOL=0, CPHA=0): saat boştayken '0', veri yükselen kenarda ve bitin tam ortasından okunuyor.

Ders 18'deki UART alıcısının yarım bit numarasını hatırla — orada ortadan örneklemek için sayaç kullanıyordun. SPI'da saat hattı olduğu için bu iş bedava; kenarı takip etmen yeterli. Saat hattının bedeli fazladan bir kablo, kazancı zamanlama derdinin bitmesi.

### SPI'nın dört hattı

| Hat | Anlamı |
|---|---|
| SCLK | Saat, master üretir |
| MOSI | Master Out, Slave In |
| MISO | Master In, Slave Out |
| SS / CS | Slave Select — her slave için ayrı pin |

Son satır önemli: **her slave cihaz için ayrı bir seçim pini gerekiyor.** On sensör bağlayacaksan on pin harcarsın. I2C'nin çözdüğü problem tam bu.

### Çalıştır

```bash
cd ders25
ghdl -a --std=08 -fsynopsys spi_master.vhd tb_spi_master.vhd
ghdl -e --std=08 -fsynopsys tb_spi_master
ghdl -r --std=08 -fsynopsys tb_spi_master --wave=s.ghw
gtkwave s.ghw
```

Testbench dışarıdan bir slave cihaz varmış gibi davranıp veri gönderiyor. Dalga formunda gönderilen onaltılık değerlerin master'a doğru ulaştığını göreceksin.

---

## 35.2 SPI + ADXL362 ivmeölçer

**Video:** https://www.youtube.com/watch?v=v8OiUdCiTMk
**Dosya:** `ders26/` — `ADXL362.vhd`, `spi_master.vhd`, `tb_ADXL362.vhd`, `adxl362.pdf`
**Ekran:** Datasheet + kart + Excel analizi

Kart üzerindeki ivmeölçerden veri okuma. Fiziksel gösterimi kaçıracaksın ama **testbench repoda var ve GHDL'de koşuyor** — sensör modelini simüle edebiliyorsun.

Klasörde sensörün datasheet'i de var (`adxl362.pdf`). Bu dersin asıl konusu o PDF'yi okumak.

### Stand-by tuzağı

Hocanın canlı yaşadığı sorun: sensörden veri okumaya çalışıyor, hiçbir şey gelmiyor. Datasheet'i tararken şu cümleyi buluyor — *sensöre güç verildiğinde varsayılan olarak stand-by modunda başlar.*

Yani sensör açılışta uyuyor. Veri okumadan önce Power Control yazmacına (adres `0x2D`) yazıp ölçüm moduna almak gerekiyor.

**Genel kural:** hiçbir çevre birimi kullanıma hazır halde açılmaz. Datasheet'in "initialization" veya "power-up sequence" bölümünü okumadan kod yazmaya başlama. Bu, Ders 15'teki "LED akım sınırını datasheet'ten öğrendim" hikâyesinin daha ciddi hali.

### İkiye tümleyen

İvmeölçer negatif değer üretebiliyor — kartı ters çevirdiğinde −1G okuyorsun. Bu değerler **ikiye tümleyen** (two's complement) formatında geliyor.

Hoca veriyi UART'tan PC'ye gönderip Excel'de grafik çizmek isteyince sorun çıkıyor: `FFFF` değeri Excel'de 65535 olarak görünüyor, oysa −1 olmalı.

Excel'deki düzeltme formülü:

```
Eğer sayı > 32767 ise:  sayı − 65536
```

16 bitlik ikiye tümleyende üst yarı negatif sayıları temsil ediyor. Bu, dijital tasarımın en temel sayı gösterimi ve Ders 4'teki `signed`/`unsigned` ayrımının pratikteki karşılığı. `std_logic_unsigned` kullanıp negatif sayı beklersen tam bu hataya düşersin.

### Komut baytları

Datasheet'ten okunan iki değer:

- `0x0B` — okuma komutu
- `0x0A` — yazma komutu

`ADXL362.vhd` bu komutları SPI master'a besleyen durum makinesi. Kodu okurken yazmaç haritasını PDF'den takip et — hangi adresten ne okuduğu ancak öyle anlam kazanıyor.

### Çalıştır

```bash
cd ders26
ghdl -a --std=08 -fsynopsys spi_master.vhd ADXL362.vhd tb_ADXL362.vhd
ghdl -e --std=08 -fsynopsys tb_adxl362
ghdl -r --std=08 -fsynopsys tb_adxl362 --wave=a.ghw --stop-time=2ms
```

Bu testbench kendini sonlandırmıyor, `--stop-time` vermen gerekiyor.

---

## 35.3 I2C Master

**Video:** https://www.youtube.com/watch?v=ZaOCpXhSGTk
**Dosya:** `ders27/` — `i2c_master.vhd`, `ADT7420.vhd`, `tb_ADT7420.vhd` + üç PDF
**Ekran:** Slayt + datasheet + simülasyon (kart yok)

Klasörde I2C'nin 1995 tarihli orijinal spesifikasyonu, TI'nın uygulama notu ve hocanın kendi hazırladığı I2C PDF'si var. Bu üç belge dersten bağımsız olarak da değerli.

### ⚠ Bu dersin kodu GHDL'de derlenmiyor

Repodaki **üçüncü** uyumsuz dosya (öncekiler: Ders 23 LFSR, Ders 20 block_ram). Hata:

```
i2c_master.vhd:113:9:error: choice is not locally static
    WHEN 0 TO divider-1 =>
```

Sebep: `case` ifadesinin seçim değerleri `divider` sabitine bağlı, o da generic'lerden türetiliyor (`(input_clk/bus_clk)/4`). VHDL standardı `case` seçimlerinin **yerel olarak statik** olmasını şart koşuyor — yani derleme anında sabit bilinmeli. Vivado esnetiyor, GHDL uygulamıyor.

**Çözüm: `case`'i `if/elsif`'e çevir.** 113-130 satırları arasındaki bloğu şununla değiştir:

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

Test ettim, bu düzeltmeyle simülasyon çalışıyor ve 4,7 MB'lık dalga dosyası üretiyor.

**Not:** dosya UTF-8 değil Latin-1 kodlamasında. Metin editörün Türkçe karakterleri bozuk gösterirse sebebi bu.

**Genel kural olarak aklında kalsın:** `case` seçimleri sabit olmak zorunda, `if/elsif` koşulları değil. Generic'e bağlı bir aralık kontrolü yapacaksan `if` kullan.

### SPI'dan farkı: adresleme

I2C'nin tek büyük fikri şu: her slave için ayrı seçim pini yerine, **iki kablo** üzerinden cihazlara adres göndermek.

- **SCL** — saat
- **SDA** — veri (çift yönlü)

Yüz cihaz bağlasan da iki kablo. Master hatta önce cihaz adresini yayınlıyor, adresi tutan cihaz cevap veriyor, ötekiler susuyor.

Bedeli: protokol daha karmaşık. Start/stop koşulları, ACK/NACK yanıtları, çakışma yönetimi.

### Açık kollektör ve `'Z'`

I2C donanımının en önemli kuralı, ve Ders 5'te `'Z'`yi anlatırken bahsettiğim şeyin gerçek kullanımı:

**FPGA hattı asla doğrudan 1 yapmaz.** Hatlar fiziksel bir pull-up direnciyle zaten 1 seviyesinde tutuluyor. FPGA'nın yapabileceği iki şey var:

- Hatta 0 yazmak → pini doğrudan `'0'`a çek
- Hatta 1 yazmak → pini `'Z'` (yüksek empedans) yapıp hattı **serbest bırak**, direnç yukarı çeksin

```vhdl
sda <= '0' when sda_ena_n = '0' else 'Z';
```

Ders 5'teki `vhdl_file_example.vhd` dosyasında bu satırı görmüştük. İşte sebebi.

Neden böyle: birden fazla cihaz aynı hatta bağlı. İkisi aynı anda sürerse (biri 1 biri 0) kısa devre olur. Kimse aktif olarak 1 sürmezse bu asla olmaz — en kötü ihtimalle birden fazla cihaz 0'a çeker, o da zararsız.

### ⚠ Testbench'te `'H'` kullan, `'1'` değil

Hocanın tecrübeye dayalı uyarısı ve GHDL'de de birebir geçerli.

Pull-up direncinin ürettiği 1, **kuvvetli** bir 1 değil, **zayıf** bir 1'dir. `std_logic`'in dokuz değerinden `'H'` tam olarak bunu ifade eder (weak high).

Testbench'te böyle yazarsan simülasyon ilerlemez:

```vhdl
wait until SCL = '1';    -- YANLIŞ, asla gerçekleşmez
```

Doğrusu:

```vhdl
wait until SCL = 'H';    -- DOĞRU
```

Repodaki `tb_ADT7420.vhd`'de bunu göreceksin:

```vhdl
signal SCL : std_logic := 'H';
signal SDA : std_logic := 'H';
...
wait until (SCL = 'H') and (SDA'event and SDA='0');   -- start koşulu
wait until (SCL = 'H') and (SDA'event and SDA='H');   -- stop koşulu
```

Ders 4'te `std_logic`'in dokuz değeri olduğunu söylemiştim ve pratikte çoğunu görmezsin demiştim. `'H'` gördüğün ilk yer burası — ve gerçek bir donanım gerçeğini modelliyor.

### `buffer` portu kullanma

Hoca indirdiği kodda yazarın `inout` portlarını içeride okuyabilmek için `buffer` modu kullandığını fark ediyor ve bunu tavsiye etmiyor.

Doğrusu Ders 10'da anlattığım kalıp: içeride bir sinyal tut, sonunda çıkışa ata.

### Çalıştır

```bash
cd ders27
# önce yukarıdaki case -> if/elsif düzeltmesini uygula
ghdl -a --std=08 -fsynopsys i2c_master.vhd ADT7420.vhd tb_ADT7420.vhd
ghdl -e --std=08 -fsynopsys tb_ADT7420
ghdl -r --std=08 -fsynopsys tb_ADT7420 --wave=i.ghw --stop-time=3ms
gtkwave i.ghw
```

Dalga formunda start koşulunu, cihaz adresini, slave'in ACK yanıtını ve stop koşulunu sırayla takip et. I2C'yi anlamanın tek yolu bu dizilimi bir kez gözle izlemek.

---

## 35.4 I2C + ADT7420 sıcaklık sensörü

**Video:** https://www.youtube.com/watch?v=vTFVSZGiWTk
**Dosya:** `ders28/` — `ADT7420.vhd`, `i2c_master.vhd`, `UART_TX.vhd`, `top.vhd`
**Ekran:** Vivado + kart + Excel

I2C ile UART'ın birleştiği ders: sensörden sıcaklık oku, UART ile PC'ye gönder, Excel'de grafik çiz. Hoca karta üfleyip grafiğin tepki verdiğini gösteriyor.

Kart kısmını yapamazsın ama `top.vhd` tamamen simüle edilebilir — testbench yok, yazman gerekiyor.

### Bit genişliği uyumsuzluğu

Bu dersteki asıl teknik problem, sistem tasarımında sürekli karşına çıkacak türden:

Sensör **13 bit** veri üretiyor. UART **8 bit** paketler gönderiyor. İkisi uyuşmuyor.

Hocanın çözümü iki adımlı:

**1. İşaret genişletme (sign extension).** 13 biti 16 bite çıkarmak için başına 3 bit ekliyor — sayı pozitifse `000`, negatifse `111`.

Neden sıfır değil de negatifte bir? Çünkü ikiye tümleyende işaret biti tekrarlanarak genişletilir. `000` eklersen negatif sayı devasa bir pozitife dönüşür. Bu, Ders 26'daki Excel probleminin donanım tarafındaki hali.

**2. İki bayta bölme.** 16 bit veriyi UART'a önce MSB sonra LSB olarak, iki seferde besliyor.

### Ölçekleme katsayısı

Sensörden gelen ham değer doğrudan santigrat değil. Datasheet'e göre **0,0625** (yani 1/16) ile çarpılması gerekiyor.

Hoca bunu Excel'de yapıyor. Donanımda da yapılabilirdi — 1/16 ile çarpmak 4 bit sağa kaydırmak demek, bedava bir işlem. Ama ham veriyi gönderip ölçeklemeyi PC'de yapmak genelde daha esnek: kalibrasyon değiştiğinde FPGA'yı yeniden sentezlemen gerekmiyor.

**Bu bir tasarım kararı ve sorulmaya değer:** işlemi donanımda mı yazılımda mı yapmalı? Cevap çoğu zaman "değişme ihtimali olan her şeyi yazılıma bırak" oluyor.

### Alıştırma

`ders28/top.vhd` için bir testbench yaz. `ADT7420.vhd` durum makinesinin I2C master'a doğru komut dizisini gönderdiğini ve UART çıkışının iki bayt ürettiğini doğrula. Sensörün yerine sabit bir değer döndüren basit bir model koy — Ders 27'nin `tb_ADT7420.vhd`'si sana bu modelin nasıl yazıldığını gösteriyor.

---

## 35.5 QSPI Flash

**Video:** https://www.youtube.com/watch?v=1BvKQIQpVvo
**Dosya:** `ders29/` — beş PDF, iki `.mcs` dosyası, iki `.xdc`
**Ekran:** Vivado + kart
⚠ Senin için kapalı — VHDL kodu yok, tamamen araç ve donanım işi

Kısa tutuyorum çünkü yapabileceğin bir tarafı yok, ama kavramı bilmen gerekiyor.

**Problem:** Xilinx FPGA'ları SRAM tabanlı. Elektrik kesilince içindeki tasarımı unutuyorlar. JTAG ile karta gömdüğün bitstream, kartı kapatınca uçuyor.

**Çözüm:** Bitstream'i kartın üzerindeki QSPI Flash belleğe yazmak. FPGA her açılışta konfigürasyonunu oradan yükleyip kendini programlıyor.

Ders 8'de bahsettiğim configuration modlarının pratiği bu. `.bit` dosyası JTAG için, `.mcs` dosyası flash için — klasördeki `fast_boot.mcs` ve `slow_boot.mcs` bu formatın örnekleri.

İki `.xdc` dosyasının farkı flash okuma hızı: `fast` ve `slow`. Hızlı boot için kısıt dosyasında SPI saat frekansını yükseltiyorsun, bunun karşılığında sinyal bütünlüğü riski artıyor.

Klasördeki `ug470_7Series_Config.pdf` ve `xapp586-spi-flash.pdf` Xilinx'in resmi belgeleri. Bir gün kart alırsan bu iki PDF ilk okuyacakların arasında olacak.
