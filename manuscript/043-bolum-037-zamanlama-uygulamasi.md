# Bölüm 37 — Zamanlama Uygulaması

> Bu bölüm Ders 30 ve 31'in (BÖLÜM 12) üstüne oturuyor. Setup/hold ve clock skew teorisini okumadan buraya girme.

Serinin en profesyonel bloğu. Buraya kadar "kod doğru çalışıyor mu" sorusunu sordun; bu blokta soru değişiyor: **"kod ne kadar hızlı çalışabilir?"**

Kartsız durumun burada belirginleşiyor. Kodların hepsi GHDL'de koşuyor — dördünü de test ettim. Ama Ders 35 ve 38'in konusu doğrudan Vivado timing raporu okumak, o kısmı göremeyeceksin. Teoriyi ve devreyi öğren, ölçümü kaçır.

## 37.1 Metastability ve senkronizatör

**Video:** https://www.youtube.com/watch?v=HpNXjcyF5cQ
**Dosya:** `ders32/` — `synchronizer.vhd`, `uart_rx.vhd`, `top.vhd`
**Ekran:** Vivado RTL şeması + kart

Ders 30-31'deki setup/hold ihlallerinin sonucunu ve çözümünü anlatan ders.

### Metastability nedir

Bir flip-flop'un girişi setup veya hold penceresi içinde değişirse, çıkış ne 0 ne 1 olur — **ikisinin arasında geçersiz bir voltajda takılır.** 3,3 V'luk bir sistemde 1,5 V gibi.

Bu değer bir süre sonra rastgele bir tarafa düşer, ama o süre boyunca ona bağlı bütün devreler saçmalar. Zincirleme reaksiyonla tüm çip çökebilir.

### ⚠ En büyük tuzak: simülasyonda görünmez

Hocanın bu derste yaptığı en önemli uyarı, ve seni doğrudan ilgilendiriyor:

> Metastability bir simülasyonda **asla** görünmez. Simülasyonlar her zaman dijital olarak doğru çalışır.

Simülatör için bir sinyal ya '0'dır ya '1'. "1,5 volt" diye bir kavram yok. Yani senin bütün doğrulama gücünün kör olduğu tek konu bu.

Pratik sonucu: **donanımda rastgele zamanlarda donan bir sistem varsa suçlu %90 senkronize edilmemiş asenkron girişlerdir.** Simülasyonda hata bulamadığın halde kart çöküyorsa, ilk bakacağın yer burasıdır.

Bu bilgi kartsız bir öğrenci için tuhaf biçimde daha da değerli: simülasyonunun neyi *göremediğini* bilmek, gördüklerine ne kadar güveneceğini belirliyor.

### MTBF hesabı

Hoca senkronizatör kullanmamanın maliyetini istatistikle veriyor:

- Senkronize edilmemiş **tek** bir asenkron giriş → sistem ortalama **40 mikrosaniyede bir** çöker
- Peş peşe 2-3 flip-flop eklenirse → çökme aralığı **milyar yıla** çıkar

İki üç flip-flop'luk bir yatırımın getirisi bu. MTBF (Mean Time Between Failures) mülakatlarda sorulan bir kavram, Ders 33'ün soru bankasında da var.

### Kod

```vhdl
signal sync_ff : std_logic_vector (c_ff_number-1 downto 0) := (others => '0');
attribute ASYNC_REG : string;
attribute ASYNC_REG of sync_ff : signal is "TRUE";

begin

process (clk) begin
if (rising_edge(clk)) then
    sync_ff <= sync_ff(sync_ff'left-1 downto 0) & data_i;
end if;
end process;

data_o <= sync_ff(sync_ff'left);
```

Tek satırlık bir kaydırmalı yazmaç. Asenkron sinyal `sync_ff(0)`'a giriyor, üç çevrim sonra `sync_ff(2)`'den temiz çıkıyor.

**Neden işe yarıyor:** ilk flip-flop metastable olabilir, ama bir çevrim içinde genelde toparlar. İkinci flip-flop toparlanmış değeri örnekler. Üçüncü, ikincinin de metastable olma ihtimaline karşı. Her ek flip-flop hata olasılığını üstel olarak düşürüyor — MTBF'nin 40 mikrosaniyeden milyar yıla çıkmasının sebebi bu.

**`attribute ASYNC_REG`** sentez aracına "bu flip-flop'lar bir senkronizatör, birbirlerinden ayırma, çipte olabildiğince yakın yerleştir" diyor. Aralarındaki kablo uzarsa gecikme artar ve toparlanma süresi yetmeyebilir. Ders 20'deki `attribute ram_style` ile aynı mekanizma. GHDL yok sayar, Vivado ciddiye alır.

`sync_ff'left` yazımı vektörün en soldaki indisini veriyor — `c_ff_number` değişse de kod bozulmuyor.

### Nerede kullanılır

Asenkron gelen her sinyal: butonlar, switch'ler, `uart_rx`'in `rx_i` girişi, harici sensör hatları. Ders 18'de UART alıcısının senkronizatörü olmadığını söylemiştim; `ders32/top.vhd` bu eksiği kapatıyor — `uart_rx` orada bir `synchronizer` ile birlikte kullanılıyor.

---

## 37.2 Mülakat soruları

**Video:** https://www.youtube.com/watch?v=EJDfVIHTdSw
**Dosya:** `ders33/FPGA_Digital_Design_Interview_QA.docx`
**Ekran:** Sadece Word belgesi

Kod yok, teknik anlatım yok. Bir kendini sınama molası.

Bölüm 24'te not düşmüştüm: belgede dört kategoride **41 soru** var (FPGA Timing Closure, FPGA Communication Interface, Avionics & Space, VHDL – Digital Design – Misc) ama **34'ünün cevabı boş.** Cevaplar videoda sözlü veriliyor. Soru bankası olarak kullan.

### Üç tuzak sorusu

**"Boru Hattı latency'yi azaltır mı?"** — Hayır. Araya giren yazmaçlar yüzünden gecikmeyi **artırır**. Artırdığı şey throughput (veri debisi) ve maksimum frekans. Bu ayrımı karıştırmak klasik bir eleme sorusu. Ders 34'te ayrıntısı var.

**"Bu algoritmayı neden FPGA'da yaptın?"** — Hocanın verdiği taktik: algoritma çok `if-else` ve sıralı matematik içeriyorsa yazılımda yapılmalı; paralel işlem gerektiriyorsa (görüntü işleme, şifreleme) FPGA'da. Ders 1'deki paralellik anlatımının mülakat hali.

**"SEU nedir, nasıl önlenir?"** — Single Event Upset: uzayda radyasyonun çipteki bir biti çevirmesi. Çözüm TMR (Triple Modular Redundancy) — aynı devreyi üç kez kur, çıkışları oyla. Belgede cevaplı olan yedi sorudan biri.

Bir de sektör notu: Türkiye'de savunma ve havacılıkta çalışacaksan (DO-254 standardı) kod yazmaktan çok **izlenebilirlik** ve dokümantasyon süreçlerine hakim olman bekleniyor.

**Kendini şöyle sına:** belgeyi aç, Timing Closure kategorisindeki ilk beş soruyu cevaplamaya çalış. Setup/hold, clock skew, senkron tasarım, metastability ve CDC — beşi de bu kitapta yazılı. Cevaplayamadığın soru varsa ilgili bölüme dön.

---

## 37.3 Boru hattı

**Video:** https://www.youtube.com/watch?v=iTFSJPKBBBA
**Dosya:** `ders34/` — `adder_comb.vhd`, `adder_seq.vhd`, `adder_pip.vhd` + üç testbench
**Ekran:** Kod + RTL şema + simülasyon

Aynı işi yapan üç devre, üç farklı zamanlama karakteri. Üçü de GHDL'de koşuyor — test ettim.

Problem: 8 adet 8-bitlik sayıyı toplamak. Üç aşamalı bir ağaç: 4 toplayıcı → 2 toplayıcı → 1 toplayıcı.

### Kombinasyonel

```vhdl
-- L1
sum1_L1 <= ('0' & A) + ('0' & B);
sum2_L1 <= ('0' & C) + ('0' & D);
sum3_L1 <= ('0' & E) + ('0' & F);
sum4_L1 <= ('0' & G) + ('0' & H);
-- L2
sum1_L2 <= ('0' & sum1_L1) + ('0' & sum2_L1);
sum2_L2 <= ('0' & sum3_L1) + ('0' & sum4_L1);
-- L3
sum     <= ('0' & sum1_L2) + ('0' & sum2_L2);
```

Saat yok, hepsi eşzamanlı atama. Sonuç anında çıkıyor — ama "anında" derken kastedilen üç toplayıcı katmanının gecikmesi kadar sonra.

**`'0' &` neden var?** İki 8 bitlik sayının toplamı 9 bit olabilir (taşma). Sola bir sıfır ekleyip genişliği artırmadan toplarsan en üst bit kaybolur. Her katmanda bir bit büyüyor: 8 → 9 → 10 → 11.

**Ders 30'daki denklemle bağlantısı:** üç katman `t_next_max` teriminin tamamı. Bu değer büyüdükçe minimum saat periyodu büyür, maksimum frekans düşer.

### Boru hattı

```vhdl
process (clk) begin
if (rising_edge(clk)) then
    sum1_L1 <= ('0' & A) + ('0' & B);
    ...
    sum1_L2 <= ('0' & sum1_L1) + ('0' & sum2_L1);
    ...
    sum     <= ('0' & sum1_L2) + ('0' & sum2_L2);
end if;
end process;
```

**Kod neredeyse aynı.** Tek fark: hepsi `rising_edge(clk)` içine alınmış.

Ama donanımsal sonuç bambaşka. Her ara sinyal artık bir yazmaç. Sinyal bir çevrimde sadece **bir** toplayıcıdan geçiyor, üçünden değil. `t_next_max` üçte birine iniyor, maksimum frekans üçe katlanıyor.

Bu, boru hattının özü: uzun bir kombinasyonel yolu yazmaçlarla parçalara bölmek.

### Takas

| | Kombinasyonel | Boru hattı |
|---|---|---|
| Latency | 1 çevrimden az | **3 çevrim** |
| Throughput | 1 sonuç / çevrim | 1 sonuç / çevrim |
| Maksimum frekans | Düşük | **Yüksek** |

Latency artıyor — ilk sonuç 3 çevrim sonra çıkıyor. Ama boru hattı dolduktan sonra **her çevrimde** yeni bir sonuç geliyor, üstelik çok daha yüksek frekansta.

Ders 33'teki tuzak sorusu tam burada: boru hattı latency'yi azaltmaz, artırır. Kazandırdığı şey throughput ve frekans.

Ders 6'daki ripple carry toplayıcıyı hatırla — N büyüdükçe elde zinciri uzuyor demiştim. Çözümü bu.

### Kısıt olmadan analiz yok

Hocanın önemli bir uyarısı: Vivado sentezden sonra otomatik olarak zamanlama analizi **yapmaz**. Yapabilmesi için XDC dosyasında (ya da Tcl'de `create_clock` ile) hedef saat frekansını açıkça söylemen gerekiyor.

Hedef frekansı girmezsen devrenin ne kadar hızlı çalışabildiğini asla öğrenemezsin. `ders34/constr.xdc` bu satırı içeriyor.

### Çalıştır

```bash
cd ders34
for m in comb seq pip; do
  ghdl -a --std=08 -fsynopsys adder_$m.vhd tb_adder_$m.vhd
  ghdl -e --std=08 -fsynopsys tb_adder_$m
  ghdl -r --std=08 -fsynopsys tb_adder_$m --wave=$m.ghw
done
```

Üçü de "SIM DONE" ile bitiyor — comb 20 ns'de, pip 63 ns'de. **Bu fark tesadüf değil, latency'nin ta kendisi.** Kombinasyonel devre sonucu hemen veriyor, boru hattı üç çevrim bekletiyor.

**Alıştırma:** `comb.ghw` ve `pip.ghw`'yi ayrı ayrı aç. Girdiler değiştikten kaç çevrim sonra `sum`'ın güncellendiğini say. Kombinasyonelde 0, boru hattında 3 olmalı. Vivado'nun timing raporunu göremesen de boru hattının bedelini burada gözünle görüyorsun.

---

## 37.4 Timing failure

**Video:** https://www.youtube.com/watch?v=SU2iOKNJdvE
**Dosya:** `ders35/` — `adder_pip.vhd`, `adder_seq.vhd`, `top.vhd`, `top.xdc`
**Ekran:** Vivado Timing Analyzer + Device planı
⚠ Dersin tamamı Vivado raporu okumak — yapamazsın

Ders 34'ün ölçüm dersi. Kodu simüle edebilirsin ama dersin kendisi rapor okumak.

### Slack

Vivado'nun timing raporundaki tek kritik sayı bu: **slack**, yani zaman payı.

- **Pozitif slack** — sinyal hedef sürede yetişiyor, pay var
- **Negatif slack** — yetişmiyor, devre o frekansta **asla** düzgün çalışmaz

Negatif slack kırmızı görünür ve devrenin kararsız kalacağı (metastability) anlamına gelir. İki çözüm var: kodu değiştirip yolu kısaltmak (pipeline) ya da frekansı düşürmek.

Hocanın gösterdiği sonuç net: **boru hattı olmadan kod 200 MHz'de çöküyor, boru hattına ayrılmış kod rahatça çalışıyor.**

### Critical path

Raporun gösterdiği şey **en uzun yol** — sinyalin bir flip-flop'tan çıkıp LUT'lardan geçip öteki flip-flop'a varana kadar geçen toplam süre. Devrenin hızını bu tek yol belirliyor.

Süre iki parçadan oluşuyor:
- **Logic delay** — LUT'ların gecikmesi
- **Routing delay** — aradaki kabloların gecikmesi

Hoca ikincisini çarpıcı biçimde gösteriyor: Device görünümünde LUT ve flip-flop'ları elle sürükleyip çipin uzak köşelerine sabitliyor. Mantık aynı, kablo uzadı — ve timing hatası ortaya çıkıyor.

**Ders 32'deki `ASYNC_REG` attribute'unun neden var olduğu burada anlaşılıyor.** Yerleşim gerçekten önemli.

### Analiz için yazmaç şartı

Teknik bir ayrıntı ama işine yarar: Vivado bir yolun analizini yapabilmek için sinyalin **iki flip-flop arasında** yol alması gerekiyor. Dışarıdan gelen bir pin doğrudan mantığa bağlanırsa araç o yolu tam analiz edemiyor.

Hoca bu yüzden giriş pinlerini doğrudan kullanmak yerine araya bir giriş yazmacı ekliyor. Ders 15'teki "registered output" kuralının giriş tarafındaki karşılığı.

---

## 37.5 Kod incelemesi

**Video:** https://www.youtube.com/watch?v=BdMc1lFYbFg
**Dosya:** `ders36/` — öğrenci projeleri + `tb_1531.vhd`
**Ekran:** Vivado editöründe canlı kod gözden geçirme

Hoca abonelerin gönderdiği ödev kodlarını (UART + BRAM + checksum) tek tek açıp inceliyor. Yeni bir tasarım yok ama üç somut VHDL bilgisi çıkıyor.

### `mod` operatörü tuzağı

Bir öğrenci checksum hesabında `mod 256` yazmış ve Vivado hata vermiş.

Hocanın öğrettiği: donanımda 2ⁿ katları için matematiksel mod almak yerine **sinyalin alt bitlerini kesmek** (slicing) kullanılır.

```vhdl
-- yerine:  sonuc <= toplam mod 256;
sonuc <= toplam(7 downto 0);
```

İkisi birebir aynı anlama geliyor — ama biri bedava (sadece kablolama), öteki bölme donanımı gerektiriyor. Genel kural: **2'nin kuvvetleriyle yapılan çarpma, bölme ve mod işlemleri kaydırma veya dilimleme ile yapılır.** Ders 28'deki 1/16 ölçekleme katsayısı da 4 bit sağa kaydırmaktan ibaretti.

### Kullanılmayan portlar

`port map` içinde bir portu boş bırakacaksan öylece silemezsin, açıkça belirtmen gerekiyor:

```vhdl
port map (
    clk    => clk,
    data_i => data,
    led_o  => open      -- kullanılmıyor
);
```

`open` anahtar kelimesi. Yazmazsan derleme hatası alırsın.

### Müşteri gereksinimleri

Hoca bir öğrencinin istenmediği halde koruma amaçlı timeout sayacı eklediğini görüyor. Mühendislik olarak tebrik ediyor ama sektör uyarısı yapıyor: **kurumsal projede müşterinin istemediği hiçbir ekstra özellik kafaya göre eklenemez.**

İlk bakışta katı görünüyor, ama mantığı var: her ekstra özellik test edilmesi, dokümante edilmesi ve bakımı yapılması gereken bir yüzey. Havacılıkta (DO-254) izlenebilirlik bu yüzden kod kalitesinden önce geliyor.

---

## 37.6 Clock Domain Crossing

**Video:** https://www.youtube.com/watch?v=hHYaLvOTbLQ
**Dosya:** `ders37/` — `cdc_flag.vhd`, `tb_cdc_flag.vhd`, `tb_clks.vhd`
**Ekran:** Teori + literatür + simülasyon (kart yok)

Tam yapabileceğin bir ders. Test ettim, GHDL'de koşuyor.

Ders 32'de dışarıdan gelen asenkron sinyalle savaşıyordun. Burada savaş çipin **içinde**: farklı frekanslarda çalışan iki modül arasında.

### Neden tek saat kullanmıyoruz

Makul bir soru ve hocanın iki cevabı var:

**Dış çevre birimleri kendi frekanslarını dayatıyor.** Gigabit Ethernet, HDMI, DDR RAM — her biri kendi standardında (133 MHz, 1066 MHz gibi) çalışıyor. Onlara uymak zorundasın.

**Güç tüketimi.** Çipin tamamını en hızlı modülün hızına (500 MHz diyelim) zorlarsan güç tüketimi patlar ve çip ısınır. Doğru yaklaşım: küçük hızlı kısmı hızlı saate, geri kalanı yavaş saate bağlamak.

İki farklı saat alanı birbirine göre **asenkron** — aralarında sabit bir faz ilişkisi yok. Yani Ders 32'deki metastability problemi aynen geçerli.

### Toggle numarası

Dersin en zekice fikri ve senkronizatörden farklı olan tarafı.

**Problem:** 300 MHz'lik bir devre 100 MHz'lik bir devreye tek çevrimlik (3,3 ns) bir bayrak gönderirse, yavaş devre (10 ns periyot) o sinyali **tamamen kaçırabilir.** Örnekleme anları arasına düşer ve hiç görülmez.

Sadece flip-flop eklemek bunu çözmüyor — çünkü problem kararsızlık değil, **görülememe**.

**Çözüm:** bayrağı darbe olarak değil, **durum değişimi** olarak gönder.

```vhdl
P_CLKA : process (clka) begin
if (rising_edge(clka)) then
    flaga_toggle <= flaga_i xor flaga_toggle;
end if;
end process;
```

`flaga_i` her geldiğinde `flaga_toggle` seviye değiştiriyor ve orada kalıyor. 0'dan 1'e, sonraki seferde 1'den 0'a. Sinyal artık kalıcı bir seviye, dolayısıyla yavaş saat onu ne zaman örneklerse örneklesin görüyor.

`x xor y` ile toggle yapmak klasik bir kalıp: `y` 1 ise `x` tersleniyor, 0 ise aynı kalıyor.

### Alıcı taraf

```vhdl
P_CLKB : process (clkb) begin
if (rising_edge(clkb)) then
    shreg(0)            <= flaga_toggle;
    shreg(N-1 downto 1) <= shreg(N-2 downto 0);
    flagb_o             <= shreg(N-1) xor shreg(N-2);
end if;
end process;
```

İki iş birden yapıyor.

**Senkronizasyon:** `shreg` bir kaydırmalı yazmaç — Ders 32'deki senkronizatörün aynısı. Toggle sinyali metastability riskine karşı N flip-flop'tan geçiyor.

**Kenar tespiti:** `shreg(N-1) xor shreg(N-2)` — art arda iki değer farklıysa toggle olmuş demektir, çıkışa tek çevrimlik bir darbe basılıyor. Ders 12'deki rising edge detector'ın `xor` ile yazılmış hali.

Yani devre kalıcı seviyeyi karşı tarafta tekrar darbeye çeviriyor. Gönderen tarafta darbe → toggle, alan tarafta toggle → darbe.

`attribute ASYNC_REG` yine burada, aynı sebeple.

### Çalıştır

```bash
cd ders37
ghdl -a --std=08 -fsynopsys cdc_flag.vhd tb_cdc_flag.vhd
ghdl -e --std=08 -fsynopsys tb_cdc_flag
ghdl -r --std=08 -fsynopsys tb_cdc_flag --wave=c.ghw --stop-time=20us
gtkwave c.ghw
```

`tb_clks.vhd` ayrı bir testbench: 100 MHz ve 133 MHz saatleri yan yana koyup kenarlarının nasıl kaydığını gösteriyor. Kısa ama öğretici, onu da çalıştır.

GTKWave'de `flaga_i`, `flaga_toggle`, `shreg` ve `flagb_o`'yu alt alta koy. Darbenin toggle'a, toggle'ın tekrar darbeye dönüşmesini izle.

---

## 37.7 CDC'nin bedeli

**Video:** https://www.youtube.com/watch?v=6kOZSPKKQVI
**Dosya:** `ders38/` — `cdc_flag.vhd`, `sys1.vhd`, `sys2.vhd`, `top.vhd`, `tb_cdc_flag.vhd`
**Ekran:** Vivado timing raporu + Clock Interaction
⚠ Kodu simüle edilir, timing analizi görülemez

Ders 37'nin devresi gerçek bir sisteme yerleştiriliyor: 100 MHz'de `sys1`, 133 MHz'de `sys2`, aralarında `cdc_flag`.

### Burst tuzağı

Hocanın gösterdiği kurnaz tehlike ve simülasyonda görebileceğin bir şey:

Yavaş saatten hızlı saate bayrak göndermek güvenli. Ama **hızlı saatten yavaş saate arka arkaya, aralıksız** bayrak gönderirsen (her 3-4 çevrimde bir), yavaş taraftaki senkronizatör yetişemiyor. Bayraklar birbirine karışıyor ve sistem çöküyor.

Sebep matematiksel: toggle sinyalinin karşı tarafta güvenle örneklenmesi için N çevrim gerekiyor. İki bayrak arasındaki mesafe bundan kısaysa ikincisi birincinin üstüne biniyor.

**Sonuç: CDC tasarımında bayrak gönderme sıklığının hesaplanması şart.** Sadece devreyi doğru kurmak yetmiyor.

**Bunu simüle edebilirsin.** `tb_cdc_flag.vhd`'yi değiştirip `flaga_i`'yi çok sık sür, `flagb_o`'da kaç darbe kaybolduğunu say. Ders 38'in en öğretici deneyi ve Vivado gerektirmiyor.

### Vivado'nun "yalancı" hatası

Devreyi doğru kursan bile Vivado timing hatası veriyor. Sebebi şu: araç iki saat arasındaki en kötü senaryoyu hesaplıyor — 100 MHz ve 133 MHz kenarlarının çakışmasına 2,5 ns kaldığı anı buluyor ve "bu sürede sinyali taşıyamazsın" diyor.

Oysa sen zaten taşımaya çalışmıyorsun; senkronizatör tam olarak bunun için var. Vivado bunu bilmiyor.

Çözüm Ders 39'da: `set_false_path` veya `set_max_delay -datapath_only` ile araca "bu yolu farklı analiz et" demek. O bölümü BÖLÜM 14'te yazdım.

**Buradaki asıl ders şu:** araç doğru devreye yanlış hata verebiliyor. Timing raporunu okumayı bilmek, kod yazmayı bilmek kadar mesleki bir beceri.
