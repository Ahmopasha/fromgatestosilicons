# Bölüm 37 — Zamanlama Uygulaması

> Bu bölüm Bölüm 36'nın (Ders 30–31) üstüne kurulur. Bu bölümden önce setup süresi / hold süresi ve clock skew teorisinin okunmuş olması gerekir.

Buraya kadar sorulan soru "kod doğru çalışıyor mu" idi; bu blokta soru değişiyor: **"kod ne kadar hızlı çalışabilir?"**

37.3 ve 37.6'daki kodlar ile 37.7'deki `tb_cdc_flag` depodaki testbench'leriyle GHDL'de çalıştırılabilir; komutlar ilgili alt bölümlerdedir. Ancak 37.4 (Ders 35) ve 37.7'nin (Ders 38) konusu doğrudan Vivado zamanlama raporunu okumaktır; GHDL ile bu derslerin yalnızca işlevsel kısmı izlenebilir.

## 37.1 Metastability ve senkronizatör

**Video:** https://www.youtube.com/watch?v=Kx3H21turYc

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders32/` — `synchonizer.vhd`, `uart_rx.vhd`, `top.vhd`, `Nexys-4-DDR-Master.xdc`

Bölüm 36'daki (Ders 30–31) setup süresi / hold süresi ihlallerinin sonucunu ve çözümünü anlatan ders.

### Metastability nedir

Bir flip-flop'un girişi setup süresi / hold süresi penceresi içinde değişirse çıkış bir süre ne 0 ne 1 olan ara bir düzeyde kalabilir — **ikisinin arasında geçersiz bir voltajda takılabilir.** 3,3 V'luk bir sistemde 1,5 V gibi.

Bu değer bir süre sonra rastgele bir tarafa düşer, ama o süre boyunca ona bağlı devreler farklı değerler görebilir. Bu tutarsızlık yayılarak sistemi hatalı bir duruma sokabilir; örneğin bir FSM geçersiz bir duruma geçebilir.

### ⚠ En büyük tuzak: RTL simülasyonunda görünmez

Hoca uyarısını başından geçenlerle anlatır: tasarım simülasyonda doğru çalışır, kartta da çoğu zaman doğru çalışır, sonra bir anda donar ve nedeni bilinmiyorsa bulunması çok zordur.

RTL simülasyonu devreyi yalnızca dijital düzeyde modeller. Analog voltaj düzeylerini ve gerçek gecikme pencerelerini modellemez, bu yüzden metastability burada görünmez. `std_logic` değerlerinin hiçbiri ara voltajı modellemez; "1,5 volt" diye bir kavram yoktur. Zamanlamalı kapı düzeyi simülasyonu ise bir setup süresi / hold süresi ihlalini çıkışta `'X'` olarak gösterebilir. Metastability, RTL simülasyonunun göremediği en önemli konulardan biridir.

Pratik sonucu: **donanımda rastgele ve tekrarlanması güç donmaların en sık rastlanan nedenlerinden biri senkronize edilmemiş asenkron girişlerdir.** Simülasyonda hata bulunamadığı halde kart çöküyorsa ilk bakılacak yerlerden biri burasıdır.

Simülasyonun neyi *göremediğini* bilmek, gördüklerine ne kadar güvenilebileceğini belirler.

### MTBF hesabı

Hoca senkronizatör kullanmamanın maliyetini derste, Pong P. Chu'nun *RTL Hardware Design Using VHDL* kitabından aldığı bir örnekle veriyor. Sayılar genel bir olgu değildir; 50 MHz'lik saat ve örnekteki flip-flop varsayımları için geçerlidir:

| Yapı | İki hata arasındaki ortalama süre |
|---|---|
| Senkronizatör yok | 40 mikrosaniye |
| Bir flip-flop, ardında 1 ns'lik kombinasyonel mantık | 272 yıl |
| Bir flip-flop, ardında 12,5 ns'lik kombinasyonel mantık | 0,88 saniye |
| İki flip-flop | binlerce yıl |
| Üç flip-flop | milyarlarca yılın çok üstü |

Hesap `MTBF = e^(Tr/τ) / (w · f_clk · f_d)` bağıntısıyla yapılır. `Tr` toparlanmaya kalan süre, `τ` ve `w` flip-flop'un parametreleri, `f_clk` saat frekansı, `f_d` girişin değişme sıklığıdır. Tablonun ilk üç satırı `τ` = 0,5 ns, `w` = 0,1 ns, `f_d` = 5 MHz ve 2,5 ns setup süresi alınarak kitap için yeniden hesaplandı ve aynı sonuçlar çıktı. İkinci ve üçüncü satır arasındaki fark, tek flip-flop'un neden yetmediğini gösterir: ardındaki mantık uzadıkça toparlanmaya süre kalmaz. Frekans artınca da aynı şey olur; hoca, frekans yükseltildiğinde iki flip-flop'lu örneğin 3,33 güne indiğini okuyor ve bu yüzden üç flip-flop kullanıyor.

MTBF saat frekansına, veri değişim hızına, flip-flop'un teknolojiye bağlı parametrelerine ve metastability'nin toparlanması için tanınan süreye bağlıdır; bu süre başlıca zincirdeki flip-flop sayısına ve saat periyoduna bağlıdır, flip-flop'lar arasındaki yönlendirme gecikmesi ve setup süresi bu süreden düşer. MTBF bu süreye üstel olarak bağlı olduğu için birkaç flip-flop eklemek onu çok büyük oranda artırır.

İki üç flip-flop'luk bir yatırımın getirisi budur; bedeli iki üç çevrimlik gecikmedir. MTBF (Mean Time Between Failures) mülakatlarda sorulan bir kavramdır.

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

Tek satırlık bir kaydırmalı yazmaç. `c_ff_number` = 3 için asenkron sinyal ilk saat kenarında `sync_ff(0)`'a girer ve üçüncü saat kenarında `sync_ff(2)`'ye (`data_o`) ulaşır; buradan büyük olasılıkla kararlı çıkar.

**Neden işe yarıyor:** ilk flip-flop metastable olabilir, ama bir çevrim içinde genelde toparlar. İkinci flip-flop toparlanmış değeri örnekler. Üçüncü, ikincinin de metastable olma ihtimaline karşı. Her ek flip-flop hata olasılığını üstel olarak düşürüyor — örnekte MTBF'nin 40 mikrosaniyeden milyarlarca yıla çıkmasının sebebi budur.

**`attribute ASYNC_REG`** sentez aracına "bu flip-flop'lar bir senkronizatör, birbirlerinden ayırma, çipte olabildiğince yakın yerleştir" diyor. Aralarındaki kablo uzarsa gecikme artar ve toparlanma süresi yetmeyebilir. Bölüm 33'teki (Ders 20) `attribute ram_style` ile aynı mekanizma. GHDL yok sayar, Vivado ciddiye alır.

`sync_ff'left` yazımı vektörün en soldaki indisini veriyor — `c_ff_number` değişse de kod bozulmuyor.

### Nerede kullanılır

Asenkron gelen tek bitlik sinyaller: butonlar, switch'ler, `uart_rx`'in `rx_i` girişi, harici sensör hatları. Çok bitli bir değer bu yapıdan bit bit geçirilirse bitler farklı çevrimlerde yakalanabilir ve tutarsız bir değer oluşabilir; böyle veriler için başka yöntemler gerekir. Bölüm 31'de (Ders 18) UART alıcısının senkronizatörü olmadığı belirtilmişti; `ders32/top.vhd` bu eksiği ele alıyor: `uart_rx` orada iki kez örneklenir; biri `rx_i`'yi doğrudan, öteki üç katlı bir senkronizatörün çıkışını alır, böylece iki yol karşılaştırılabilir (depodaki dosya ve entity adı yazım hatasıyla `synchonizer`'dır). Yalnız LED sayacına güvenilmemelidir: `leds` yalnızca iki alıcının `rx_done_tick_o` darbeleri *aynı* çevrimde geldiğinde değişir, oysa senkronizatörlü yolun darbesi üç çevrim sonra gelir. Simülasyonda beş bayt gönderildikten sonra `leds_o` hâlâ 0'dı.

Hoca senkronizatörsüz hâli kartta da deniyor: bilgisayardan kesintisiz UART verisi gönderirken butona sürekli basarak sistemi dondurmaya çalışıyor. Daha önceki denemelerinde tasarım 10–15 saniyede donmuş, ama kayıt sırasında donmuyor. Bu, sorunun olmadığını göstermez; metastability olasılıksaldır ve tam da bu yüzden sınamayla güvence altına alınamaz.

---

## 37.2 Mülakat soruları

**Video:** https://www.youtube.com/watch?v=w8sf3LgevtQ

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders33/` — `FPGA_Digital_Design_Interview_QA.docx`

Kod yok. Hoca hazırladığı soruları tek tek okuyup kısaca yanıtlıyor; yanıtlarında yanılmış olabileceğini, soruların ayrıca araştırılması gerektiğini söylüyor.

Belgede beş kategoride **41 soru** var (FPGA Timing Closure, FPGA Communication Interface, Avionics & Space, System-on-Chip (SoC), VHDL – Digital Design – Misc) ama **36'sının cevabı boş**; çoğunun kısa yanıtı yalnızca videodadır. Belge soru bankası olarak kullanılabilir.

### Üç tuzak sorusu

**"Boru Hattı latency'yi azaltır mı?"** — Hayır. Araya giren yazmaçlar yüzünden gecikmeyi **artırır**. Artırdığı şey throughput (veri debisi) ve maksimum frekans. Bu ayrımı karıştırmak klasik bir eleme sorusu. 37.3'te (Ders 34) ayrıntısı var.

**"Bu algoritmayı neden FPGA'da yaptın?"** — Hocanın verdiği taktik: algoritma çok `if-else` ve sıralı matematik içeriyorsa yazılımda yapılmalı; paralel işlem gerektiriyorsa (görüntü işleme, şifreleme) FPGA'da. Bölüm 25'teki (Ders 1) paralellik anlatımının mülakat hali.

**"SEU nedir, nasıl önlenir?"** — Single Event Upset: radyasyonun (en çok uzayda; havacılık irtifasında ve daha düşük oranda yer seviyesinde de) çipteki bir biti çevirmesi. En bilinen önlem TMR (Triple Modular Redundancy): aynı devre üç kez kurulur, çıkışlar oylanır; scrubbing ve ECC de kullanılır. Belgede cevabı dolu olan beş sorudan biri.

Bir de sektör notu: havacılık elektroniğinde (RTCA DO-254) **izlenebilirlik** ve dokümantasyon süreçleri kod yazmak kadar önemlidir. Hocanın kabaca tahmini, aynı tasarımın DO-254'e uygun yapılmasının üç dört kat süre tuttuğudur.

**Kendini sınama:** belge açılır ve Timing Closure kategorisindeki ilk beş soru cevaplanmaya çalışılır. Setup süresi / hold süresi, clock skew, senkron tasarım, metastability ve CDC — beşi de bu kitapta yazılı. Cevaplanamayan soru varsa ilgili bölüme dönülür.

---

## 37.3 Boru hattı

**Video:** https://www.youtube.com/watch?v=Qy3AoHlUJyI

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders34/` — `adder_comb.vhd`, `adder_seq.vhd`, `adder_pip.vhd`, `tb_adder_comb.vhd`, `tb_adder_seq.vhd`, `tb_adder_pip.vhd`, `constr.xdc`

Aynı işi yapan üç devre, üç farklı zamanlama karakteri. Üçü de GHDL ile çalıştırılabilir.

Problem: 8 adet 8 bitlik sayıyı toplamak. Üç aşamalı bir ağaç: 4 toplayıcı → 2 toplayıcı → 1 toplayıcı.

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

**`'0' &` neden var?** İki 8 bitlik sayının toplamı 9 bit olabilir (taşma). Sola bir sıfır eklenip genişlik artırılmadan toplanırsa en üst bit kaybolur. Her katmanda bir bit büyüyor: 8 → 9 → 10 → 11.

**Bölüm 36'daki (Ders 30) denklemle bağlantısı:** blok iki yazmaç arasına konduğunda üç toplayıcı katmanı (ve aralarındaki yönlendirme) `t_next_max` terimini oluşturur. Bu değer büyüdükçe minimum saat periyodu büyür, maksimum frekans düşer.

**İkinci devre, `adder_seq`:** L1 ve L2 toplayıcıları yine eşzamanlı atamayla kombinasyonel yazılır; yalnızca son toplama `sum`, `rising_edge(clk)` içinde yazmaçlanır. Yani kombinasyonel ağacın çıkışı tek bir yazmaçla yakalanır ve latency 1 çevrimdir. 37.4'te (Ders 35) giriş yazmaçları eklendiğinde (`ders35/top.vhd`) yazmaçtan yazmaça yol yine üç toplayıcı katmanından geçer; bu yüzden `adder_seq`'in maksimum frekansı boru hattındaki gibi artmaz.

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

Ama donanımsal sonuç bambaşka. Her ara sinyal artık bir yazmaç. Sinyal bir çevrimde sadece **bir** toplayıcıdan geçiyor, üçünden değil. Kombinasyonel gecikme (`t_next_max`) ideal durumda yaklaşık üçte birine iner; yazmaç ek yükü, katmanların eşit olmaması ve yönlendirme nedeniyle frekans artışı üç kattan azdır ama belirgindir.

Bu, boru hattının özü: uzun bir kombinasyonel yolu yazmaçlarla parçalara bölmek.

### Takas

| | Kombinasyonel | `adder_seq` | Boru hattı |
|---|---|---|---|
| Latency | Kombinasyonel yayılım gecikmesi (0 çevrim) | 1 çevrim | **3 çevrim** |
| Throughput (sonuç / çevrim) | 1 | 1 | 1 |
| Throughput (sonuç / saniye) | Düşük frekansla sınırlı | Düşük frekansla sınırlı | **Yüksek** |
| Maksimum frekans | Düşük | Düşük | **Yüksek** |

Kombinasyonel sütundaki frekans ve throughput değerleri, bloğun yazmaçlar arasına konduğu durum içindir.

Çevrim başına sonuç aynıdır, çevrim kısaldığı için saniyedeki sonuç sayısı artar.

Latency artıyor — ilk sonuç 3 çevrim sonra çıkıyor. Ama boru hattı dolduktan sonra **her çevrimde** yeni bir sonuç geliyor, üstelik daha kısa bir çevrimle.

37.2'deki (Ders 33) tuzak sorusu tam burada: boru hattı latency'yi azaltmaz, artırır. Kazandırdığı şey maksimum frekans ve dolayısıyla saniye başına throughput.

Bölüm 27'deki (Ders 6) ripple carry toplayıcıda N büyüdükçe uzayan elde zinciri de aynı fikirle yazmaçlarla bölünebilir; böylece bir çevrimde geçilen elde yolu kısalır (latency artar); elde gecikmesinin kendisini azaltan çözümler ise carry-lookahead gibi yapılardır.

### Kısıt olmadan analiz yok

Hocanın önemli bir uyarısı: saat kısıtı tanımlanmadan Vivado yolları kısıtsız sayar ve slack hesaplamaz; anlamlı bir zamanlama analizi yapılamaz. Bu yüzden XDC dosyasında `create_clock` ile hedef periyot verilir.

`ders34/constr.xdc` bu satırı içerir: `create_clock -period 10.000 -name sys_clk_pin -waveform {0.000 5.000} [get_ports clk]` (100 MHz); dosyada ayrıca pin atamaları vardır.

### Çalıştırma

Komutlar depo kökünden çalıştırılır.

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders34
for m in comb seq pip; do
  ghdl -a --std=08 -fsynopsys adder_$m.vhd tb_adder_$m.vhd
  ghdl -e --std=08 -fsynopsys tb_adder_$m
  ghdl -r --std=08 -fsynopsys tb_adder_$m --wave=$m.ghw
done
```

Testbench'ler SIM DONE iletisiyle biter (comb 20 ns'de, seq 23 ns'de, pip 63 ns'de). Bitiş `report … severity failure` ile yapıldığı için GHDL simülasyonu hata bildirerek ve sıfırdan farklı çıkış koduyla sonlandırır; bu beklenen durumdur, SIM DONE iletisi testbench'in sonuna gelindiğini gösterir. `std_logic_unsigned` kullanıldığı için `-fsynopsys` seçeneği gerekir.

Çalıştırmada görülen değerler: comb'da girişler 10 ns'de `x"11"` olduğunda `sum` doğrudan 8 × 0x11 = 0x088 olur. seq'te girişler 3 ns'de gelir ve 5 ns'deki ilk saat kenarında `sum` = 0x088 olur. pip'te saat periyodu 10 ns'dir (kenarlar 5, 15, 25… ns); girişler 3 ns'de `x"11"`, 13 ns'de `x"10"`, 23 ns'de A–D için `x"11"` ve E–H için `x"10"` olur; `sum` 25 ns'de 0x088, 35 ns'de 0x080, 45 ns'de 0x084 olur, yani her giriş üç kenar sonra çıkışa yansır.

Bitiş süresini testbench belirler; latency dalga formunda giriş değişimi ile `sum` güncellenmesi arasındaki çevrimler sayılarak ölçülür. Boru hattının yazmaç bedeli de sayılabilir: GHDL ve Yosys 0.33 ile 7 serisi sentezinde `adder_seq` 11, `adder_pip` 67 flip-flop tuttu (4×9 + 2×10 + 11).

**Alıştırma:** `comb.ghw`'de saat yoktur; `sum` girişlerle aynı simülasyon anında değişir (RTL simülasyonu kapı gecikmelerini modellemez). `seq.ghw` ve `pip.ghw` açılır; girişler değiştikten kaç saat kenarı sonra `sum`'ın güncellendiği sayılır. `adder_seq`'te 1, boru hattında 3 olmalıdır. Vivado'nun zamanlama raporu olmadan da boru hattının latency bedeli dalga formunda görülebilir.

---

## 37.4 Timing failure

**Video:** https://www.youtube.com/watch?v=9svUFEUsT-I

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders35/` — `adder_pip.vhd`, `adder_seq.vhd`, `top.vhd`, `top.xdc`

37.3'ün (Ders 34) ölçüm dersi. Bu dersin ana konusu Vivado zamanlama raporudur; GHDL ile yalnızca işlevsel kısım izlenebilir; `adder_seq` ve `adder_pip`'in işlevsel davranışı 37.3'teki `tb_adder_seq` ve `tb_adder_pip` ile izlenebilir.

### Slack

Vivado'nun timing raporundaki en önemli sayılardan biri: **slack**, yani zaman payı.

- **Pozitif slack** — sinyal hedef sürede yetişiyor, pay var
- **Negatif slack** — en kötü koşullarda veri zamanında yetişmiyor; devrenin o frekansta güvenilir çalışması garanti edilemez

Bu alt bölümdeki slack, hedef frekansla ilgili olan setup slack'idir; hold kontrolünde negatif slack verinin fazla erken değiştiğini gösterir ve frekans düşürülerek giderilemez.

Negatif slack kırmızı görünür; böyle bir yolda yanlış değer yakalanabilir, metastability de oluşabilir. Setup ihlallerinde en yaygın iki çözüm: kodu değiştirip yolu kısaltmak (pipeline) ya da frekansı düşürmek.

**Derste gösterilen sonuç: `ders35/top.xdc`'deki 5 ns'lik (200 MHz) saat kısıtıyla boru hattı olmayan tasarım (`adder_seq`) negatif slack verdi, yani zamanlama karşılanmadı; boru hattına ayrılmış tasarım (`adder_pip`) kısıtı pozitif slack'le karşıladı.**

Aynı iki tasarım, aynı `top.xdc` ve aynı aygıtla (`xc7a100tcsg324-1`) Bölüm 17.5'teki açık kaynak akıştan da geçirildi. Sonuç hocanınkiyle aynı yöndedir; süreler sekiz yerleştirmeden alınmıştır:

| Tasarım | LUT | Flip-flop | En uzun yol (en iyi / ortanca / en kötü) | 5 ns'ye göre slack | Hedefi tutan |
|---|---|---|---|---|---|
| `adder_seq` | 88 | 75 | 6,72 / 6,95 / 7,47 ns | −1,72 ile −2,47 ns arası | 0 / 8 |
| `adder_pip` | 68 | 131 | 2,76 / 2,90 / 3,07 ns | +1,93 ile +2,24 ns arası | 8 / 8 |

Boru hattı en uzun yolu 2,4 kat kısaltır. 37.3'te üç toplayıcı katmanının üçe bölünmesiyle ideal kazancın üç kat olduğu, yazmaç ek yükünün bunu düşürdüğü söylenmişti; ölçüm bununla uyuşur. Sayılar Vivado'nunkiler değildir; karşılaştırma aynı araç içindir.

### Critical path

Raporun gösterdiği şey **en kötü slack'e sahip yol (çoğunlukla en uzun yol)** — sinyalin bir flip-flop'tan çıkıp LUT'lardan geçip öteki flip-flop'a varana kadar geçen toplam süre. Devrenin hızını bu tek yol belirliyor.

Süre iki parçadan oluşuyor:

- **Logic delay** — flip-flop çıkış gecikmesi, LUT'lar ve carry zinciri gibi mantık elemanlarının gecikmesi
- **Routing delay** — aradaki kabloların gecikmesi

Hoca ikincisini derste çarpıcı biçimde gösteriyor: Device görünümünde LUT ve flip-flop'ları elle sürükleyip çipin uzak köşelerine sabitliyor. Mantık aynı, kablo uzadı — ve timing hatası ortaya çıkıyor.

**37.1'deki (Ders 32) `ASYNC_REG` attribute'unun neden var olduğu burada anlaşılıyor.** Yerleşim gerçekten önemli.

### Analiz için yazmaç şartı

Teknik ama yararlı bir ayrıntı: bir giriş pininden mantığa giden yol ancak `set_input_delay` ile dış zamanlama tanımlanırsa analiz edilir; aksi halde kısıtsız kalır. Girişe bir yazmaç eklemek, ölçülmek istenen kombinasyonel mantığı iki iç yazmaç arasına alır; bu yol yalnızca saat kısıtıyla analiz edilir. Pinden giriş yazmacına giden yol ise `set_input_delay` verilmedikçe yine kısıtsız kalır.

Hoca bu yüzden giriş pinlerini doğrudan kullanmak yerine araya bir giriş yazmacı ekliyor. Bölüm 29.5'teki (Ders 15) "registered output" kuralının giriş tarafındaki karşılığı.

---

## 37.5 Kod incelemesi

**Video:** https://www.youtube.com/watch?v=VGkZO4So1Yk

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders36/` — öğrenci projeleri: `top_1531.vhd`, `top_1818.vhd`, `tb_1531.vhd`

Hoca abonelerin gönderdiği ödev kodlarını (UART + BRAM + checksum) tek tek açıp inceliyor. Yeni bir tasarım yok ama üç somut VHDL bilgisi çıkıyor.

### `mod` operatörü tuzağı

Bir öğrenci checksum hesabında `mod 256` yazmış ve derste Vivado hata vermiş. Olası bir neden, `mod`'un yaygın kullanılan paketlerde (`std_logic_unsigned`, `numeric_std`) `std_logic_vector` için tanımlı olmaması ve `integer`, `natural` ya da `unsigned` gibi bir tür gerektirmesidir.

Derste öğretilen: donanımda 2'nin kuvvetleri (2ⁿ) için matematiksel mod almak yerine **sinyalin alt bitlerini kesmek** (slicing) kullanılır.

```vhdl
-- yerine:  sonuc <= toplam mod 256;
sonuc <= toplam(7 downto 0);
```

İşaretsiz bir değerde sabit 2ⁿ ile mod almak alt bitleri almakla aynı sonucu verir ve sentezde zaten dilimlemeye dönüşür; ancak `mod` her tür için tanımlı değildir ve sonucun genişliği kullanılan pakete ve işlenenlere bağlıdır; dilimleme ise hedef genişliği açıkça verir ve niyeti açık gösterir. Genel kural: **işaretsiz sayılarda 2'nin kuvvetleriyle çarpma, bölme ve mod işlemleri kaydırma ve dilimlemeye karşılık gelir**; işaretli sayılarda bölme ile aritmetik sağa kaydırma negatif değerlerde farklı yuvarlar. Bölüm 35'teki (Ders 28) 1/16 ölçekleme katsayısı da 4 bit sağa kaydırmaktan ibaretti.

### Kullanılmayan portlar

`port map` içinde varsayılan değeri olmayan `in` portları mutlaka bağlanır. `out` kipindeki bir port ise port map'ten çıkarılabilir ve bu derleme hatası vermez; yine de portu `open` ile açıkça yazmak iyi bir alışkanlıktır:

```vhdl
port map (
    clk    => clk,
    data_i => data,
    led_o  => open      -- kullanılmıyor
);
```

`open` anahtar kelimesi, portun bilerek boş bırakıldığını belgeler. Depodaki `ders32/top.vhd`'de ikinci `uart_rx` örneği de `dout_o => open` kullanır.

### Müşteri gereksinimleri

Hoca bir öğrencinin istenmediği halde koruma amaçlı timeout sayacı eklediğini görüyor (depodaki `top_1818.vhd`'de `timeout_timer` ve `C_TIMEOUTLIM` olarak duruyor). Mühendislik olarak tebrik ediyor ama sektör uyarısı yapıyor: **kurumsal projede müşterinin istemediği hiçbir ekstra özellik kafaya göre eklenemez.**

İlk bakışta katı görünüyor, ama mantığı var: her ekstra özellik test edilmesi, dokümante edilmesi ve bakımı yapılması gereken bir yüzey. Havacılıkta (DO-254) izlenebilirlik bu yüzden kod kalitesi kadar önemsenir.

---

## 37.6 Clock Domain Crossing

**Video:** https://www.youtube.com/watch?v=DSgnE5JFazs

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders37/` — `cdc_flag.vhd`, `tb_cdc_flag.vhd`, `tb_clks.vhd`

Bu dersin tamamı simülasyonla izlenebilir; kodlar GHDL ile çalıştırılabilir.

37.1'deki (Ders 32) sorun dışarıdan gelen asenkron sinyaldi. Burada sorun çipin **içinde**: farklı frekanslarda çalışan iki modül arasında.

### Neden tek saat kullanılmıyor

Makul bir soru ve hocanın iki cevabı var:

**Dış çevre birimleri kendi frekanslarını dayatıyor.** Gigabit Ethernet, HDMI, DDR RAM — her biri kendi standardının belirlediği saat frekansında çalışır. Tasarımın bunlara uyması gerekir.

**Güç tüketimi.** Çipin tamamı en hızlı modülün hızına (örneğin 500 MHz) zorlanırsa dinamik güç tüketimi frekansla birlikte artar ve çip daha çok ısınır. Doğru yaklaşım: küçük hızlı kısmı hızlı saate, geri kalanı yavaş saate bağlamak.

Bağımsız kaynaklardan gelen saat alanları birbirine göre **asenkrondur** — aralarında sabit bir faz ilişkisi yoktur; aynı kaynaktan türetilen saatler ise birbiriyle ilişkilidir. Asenkron saat alanları arasında 37.1'deki (Ders 32) metastability problemi aynen geçerlidir.

### Toggle numarası

Dersin ana fikri ve senkronizatörden farklı olan tarafı.

**Problem:** 300 MHz'lik bir devre 100 MHz'lik bir devreye tek çevrimlik (3,3 ns) bir bayrak gönderirse, yavaş devre (10 ns periyot) o sinyali **tamamen kaçırabilir.** Örnekleme anları arasına düşer ve hiç görülmez.

Sadece flip-flop eklemek bunu çözmüyor — çünkü buradaki sorun yalnızca kararsızlık değil, **görülememe**; kararsızlık için alıcı tarafta yine senkronizatör kullanılır.

**Çözüm:** bayrak darbe olarak değil, **durum değişimi** olarak gönderilir.

```vhdl
P_CLKA : process (clka) begin
if (rising_edge(clka)) then
    flaga_toggle <= flaga_i xor flaga_toggle;
end if;
end process;
```

`flaga_i` her geldiğinde `flaga_toggle` seviye değiştiriyor ve orada kalıyor. 0'dan 1'e, sonraki seferde 1'den 0'a. Sinyal artık bir sonraki bayrağa kadar kalıcı bir seviye; bayraklar arasında yeterli süre olduğu sürece yavaş saat onu örnekleme anından bağımsız olarak görür (bu sürenin ne kadar olması gerektiği 37.7'de ele alınır).

`x xor y` ile toggle yapmak klasik bir kalıp: `flaga_i` 1 ise `flaga_toggle` tersine döner, 0 ise aynı kalır.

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

**Senkronizasyon:** `shreg` bir kaydırmalı yazmaç — 37.1'deki (Ders 32) senkronizatörle aynı yapı. Toggle sinyali kenar tespitine girmeden önce N-1 flip-flop'tan geçer (`shreg(N-2)`); son flip-flop `shreg(N-1)` önceki değeri tutar. XOR'a giren iki bitin de en az iki kattan geçmiş olması için N en az 3 olmalıdır. Kodda varsayılan değer `N : integer := 2`'dir: bu durumda `shreg(0)` ilk senkronizasyon katı, `shreg(1)` ikinci kattır ve `flagb_o` bu ikisinin XOR'u olarak yazmaçlanır. Bu varsayılan değer yukarıdaki koşulu karşılamaz: N = 2'de ilk senkronizasyon katı `shreg(0)` doğrudan XOR'a girer. Gerçek bir tasarımda N en az 3 seçilmelidir. N generic olduğu için artırılabilir; `tb_cdc_flag.vhd` kendi generic'inde N = 3 tanımlayıp `cdc_flag`'a geçirir, yani simülasyonda N = 3'tür.

**Kenar tespiti:** `shreg(N-1) xor shreg(N-2)` — art arda iki değer farklıysa toggle olmuş demektir, çıkışa tek çevrimlik bir darbe basılıyor. Bu, Bölüm 29.2'deki (Ders 12) kenar dedektörünün iki kenarı birden yakalayan `xor` biçimidir; toggle iki yönde de değiştiği için bu gereklidir.

Yani devre kalıcı seviyeyi karşı tarafta tekrar darbeye çeviriyor. Gönderen tarafta darbe → toggle, alan tarafta toggle → darbe.

`attribute ASYNC_REG` yine burada, aynı sebeple.

### Çalıştırma

Komutlar depo kökünden çalıştırılır.

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders37
ghdl -a --std=08 -fsynopsys cdc_flag.vhd tb_cdc_flag.vhd
ghdl -e --std=08 -fsynopsys tb_cdc_flag
ghdl -r --std=08 -fsynopsys tb_cdc_flag --wave=c.ghw
gtkwave c.ghw
```

`tb_cdc_flag` SIM DONE iletisiyle kendini sonlandırır (37.3'teki gibi GHDL bunu hata olarak bildirir); `--stop-time` gerekmez.

`tb_clks.vhd` ayrı bir testbench: 100 MHz (10 ns) ve 133,33 MHz (7,5 ns) saatleri yan yana koyup kenarlarının nasıl kaydığını gösteriyor. Kısa ama öğretici; o da aynı biçimde çalıştırılabilir ve SIM DONE iletisiyle kendini sonlandırır (298,75 ns'de); `--stop-time` gerekmez.

GTKWave'de `flaga_i`, `flaga_toggle`, `shreg` ve `flagb_o` alt alta konduğunda darbenin toggle'a, toggle'ın tekrar darbeye dönüşmesi izlenebilir.

---

## 37.7 CDC'nin bedeli

**Video:** https://www.youtube.com/watch?v=LIW549Sf3kI

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders38/` — `cdc_flag.vhd`, `sys1.vhd`, `sys2.vhd`, `top.vhd`, `top.xdc`, `tb_cdc_flag.vhd`

37.6'nın (Ders 37) devresi gerçek bir sisteme yerleştiriliyor: 100 MHz'de `sys1`, 133,33 MHz'de `sys2`, aralarında `cdc_flag`.

### Burst tuzağı

Hocanın gösterdiği kurnaz tehlike, simülasyonda da görülebilir:

Yavaş saatten hızlı saate bayrak göndermek, senkronizatör kullanıldığında görece kolaydır; asıl risk ters yöndedir. **Hızlı saatten yavaş saate arka arkaya, kısa aralıklarla** bayrak gönderildiğinde yavaş taraf bayrakları ayrı ayrı göremeyebilir; derste gösterilen örnekte bayraklar kayboluyor.

N, bayraklar arasında gereken en küçük aralığı değiştirmez; gecikmeyi ve metastability'ye karşı dayanıklılığı belirler. İki bayrak arasındaki süre alıcı saatin bir periyodundan kısaysa iki toggle ardışık iki `clkb` kenarı arasına düşebilir; seviye hiç örneklenmeden eski değerine döner ve bayraklar kaybolabilir. Süre bir periyodun yalnızca biraz üstündeyse seviye tek bir `clkb` kenarına denk gelebilir; bu kenar geçişe çok yakın (setup süresi / hold süresi penceresine) düşerse seviye yine kaçabilir. Süre uzadıkça en az bir örneklemenin geçişlerden uzak düşmesi güvence altına girer. İki periyottan kısa aralıklarda `flagb_o` darbeleri arada boş çevrim olmadan bitişik çıkabilir. Bu yüzden pratik kural olarak ardışık bayraklar arasında en az yaklaşık iki, tercihen birkaç alıcı çevrimi bırakılır. Örneğin 133,33 MHz'den 100 MHz'e her 3 kaynak çevriminde bir gönderilen bayraklar arasında 22,5 ns vardır; bu aralık iki alıcı periyodundan (20 ns) uzundur, yani bu kuralı karşılar.

**Sonuç: CDC tasarımında bayrak gönderme sıklığının hesaplanması şart.** Sadece devreyi doğru kurmak yetmiyor.

**Bu simülasyonla izlenebilir.** 37.6'daki (Ders 37) `ders37/tb_cdc_flag.vhd` varsayılan hâliyle yavaştan hızlıya gönderir (`clka` 10 ns, `clkb` 7,5 ns; ters yönün satırları yorum olarak durur) ve beş `flaga_i` darbesinin arasında 3, 5, 8 ve 7 boş `clka` çevrimi bırakır. Ters yönü denemek için önce yorumdaki satırlar açılır (`clka` 7,5 ns, `clkb` 10 ns). Bu hâliyle ardışık iki bayrak arasında en az 30 ns (4 `clka` çevrimi) vardır ve kayıp olmaz: iki yönde de gönderilen beş bayrağın beşi alındı. Kayıp görmek için aralık alıcı periyodunun altına çekilmelidir. Kitap için yazılan bir testbench 133,33 MHz'den 100 MHz'e, her aralık için 1.000 bayrak gönderdi: her `clka` çevriminde bir bayrakta (7,5 ns) 500'ü kayboldu; iki, üç, dört ve beş çevrimde bir bayrakta (15 ns ve üzeri) hepsi alındı. Kaybın kaç bayrak olduğu iki saatin fazına bağlıdır. Hızlıdan yavaşa yönde bayrak gönderen hazır testbench ise `ders38/tb_cdc_flag.vhd`'dir (`clka` 4 ns, `clkb` 10 ns); orada gönderen periyodu ve bayraklar arasındaki bekleme çarpanı değiştirilerek `flagb_o`'nun '1' olduğu `clkb` çevrimlerinin sayısı gönderilen bayrak sayısıyla karşılaştırılabilir; bitişik çıkan darbeler ayrı bayraklardır. Bu testbench 37.6'daki komutlarla, klasör adı `ders38` yapılarak çalıştırılır; o da SIM DONE iletisiyle kendini sonlandırır; varsayılan hâliyle (20 ns'de bir bayrak) beş bayrağın beşi alınır.

> **`ders38/top.vhd` simülasyonda takılır.** Üst modül olduğu gibi simüle edildiğinde yanıt hiç gelmez: `sys1` ve `sys2`'nin bayrak çıkışlarının ilk değeri yoktur, ilk saat kenarında `cdc_flag` bu `'U'` değerini `flaga_toggle`'a alır ve `'U' xor x` hep `'U'` olduğu için devre bir daha çıkamaz. Kartta yazmaçlar 0 ile başladığından bu sorun görülmez. `flaga_o` ve `flagb_o` portlarına `:= '0'` ilk değeri verildiğinde 200 toplamanın hepsi doğru döndü (N = 2 ve N = 3 ile).

RTL simülasyonu metastability'yi modellemediği için kayıp yalnızca aralık bir alıcı periyodundan kısa tutulduğunda görülür. Bu deney Vivado gerektirmez.

### Vivado'nun "yalancı" hatası

Devre doğru kurulsa bile Vivado bu yolu senkron yol gibi zamanlar ve derste olduğu gibi zamanlama hatası raporlayabilir. Sebebi şu: araç, aksi kısıtlanmadıkça saatleri ilişkili varsayar ve 10 ns ile 7,5 ns periyotlu (100 MHz ve 133,33 MHz) kenarlar arasındaki en küçük 2,5 ns aralığına (30 ns'lik ortak periyot içinde) göre yolu senkron yol gibi zamanlar. `ders38/top.xdc` dosyasında yalnızca iki `create_clock` satırı vardır; `set_false_path` ya da `set_max_delay` olmadığı için Vivado saatler arası yolu raporlar.

Oysa bu yolda veri tek çevrimde taşınmaya çalışılmıyor; senkronizatör tam olarak bunun için var. Vivado bunu bilmez; bu yol kısıtla açıkça belirtilmelidir.

Çözüm, bu yolu `set_false_path` ile zamanlama analizinin dışında bırakmak ya da `set_max_delay -datapath_only` ile yalnızca veri yolu gecikmesini sınırlamaktır; bu konu Bölüm 38'de (Ders 39) ele alınır.

**Buradaki asıl ders şu:** araç tasarımcının niyetini bilmez; raporu okuyup hangi yolun gerçek sorun, hangisinin kısıt eksiği olduğunu ayırt etmek gerekir. Timing raporunu okumayı bilmek, kod yazmayı bilmek kadar mesleki bir beceri.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 32–38'ine dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders32–ders38 klasörlerindedir; Ders 33 klasöründe yalnızca soru belgesi vardır.*
