# Bölüm 33 — Bellek

## 33.1 Block RAM ve Distributed RAM

**Video:** https://www.youtube.com/watch?v=xNqPPmFqzqM

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders20/` — `block_ram.vhd`, `tb_block_ram.vhd`

Şimdiye kadar veri tutmak için hep flip-flop kullanıldı. Bölüm 28.2'deki (Ders 10) 28 bitlik sayaç 28 flip-flop demekti. Peki 128 adet 16 bitlik kelimenin saklanması gerekirse? 2.048 flip-flop ve bunları okumak için gereken geniş çoklayıcı — özel bellek bloklarına göre verimsiz bir çözüm.

FPGA'nın silikonunda bunun için ayrılmış özel bloklar var.

### ⚠ GHDL uyumluluğu: `clogb2` bildirimi

`block_ram.vhd` dosyası olduğu haliyle GHDL'de analiz edilemez. GHDL 4.1.0'ın hata iletisi:

```
block_ram.vhd:10:10:error: body of function "clogb2" does not conform with specification at line 5:14
block_ram.vhd:10:10:note: (you can use -frelaxed to turn this error into a warning)
```

Sebep: paketin başında fonksiyon `function clogb2 (depth: in natural)` diye bildirilmiş, gövdesinde ise `function clogb2( depth : natural)` yazılmış — `in` kelimesi düşmüş. VHDL'de fonksiyon parametrelerinin varsayılan modu zaten `in`, dolayısıyla anlam aynı. Ama standart, bildirim ile gövdenin **birebir uyuşmasını** şart koşuyor. Vivado bu kuralı esnetiyor; GHDL ise kurala sıkı biçimde uyup hata veriyor.

Bu kodda Xilinx'in Vivado dil şablonlarındaki (Language Templates) tek portlu blok RAM şablonu temel alınmış görünüyor.

**İki çözüm var:**

```bash
# 1) Bayrakla aşmak
ghdl -a --std=08 -frelaxed block_ram.vhd tb_block_ram.vhd
```

```vhdl
-- 2) Kalıcı düzeltme — gövdedeki satıra "in" eklenir
function clogb2( depth : in natural) return integer is
```

İkincisi tercih edilmeli: gövdeye `in` eklendiğinde gövde bildirime birebir uyar ve sorun kaynağında giderilir. `-frelaxed` hatayı uyarıya çevirir; iki yol da GHDL 4.1.0'da denendi ve çalıştı. Bayrak `--std`'den sonra yazılmalıdır; `--std` onu sıfırlar.

`-frelaxed` bayrağı akılda tutulmaya değer: GHDL'nin bazı kuralları başka araçlarla uyum için gevşetmesini sağlar ve benzer uyumsuzluklarda da işe yarayabilir.

### İki RAM türü

| | Block RAM | Distributed RAM |
|---|---|---|
| Nereden | Silikonda özel bloklar | Mantık dokusundaki, bellek olarak kullanılabilen LUT'lardan |
| Kapasite | Büyük | Küçük |
| Maliyet | Aygıttaki sınırlı sayıdaki BRAM bloklarından harcar | LUT harcar |

Derste aynı kod iki kez sentezlenip raporlar karşılaştırılır: bu boyuttaki bellek (128 × 16 = 2.048 bit) için raporda BRAM olarak **0,5 BRAM modülü**, distributed olarak **0 BRAM ama 32 LUT** görülür. Aynı hafıza, iki farklı kaynaktan. Vivado BRAM kullanımını 36 Kb'lik bloklar cinsinden raporlar; 0,5, bir adet 18 Kb'lik yarı bloğun (RAMB18) kullanıldığını gösterir. 128 derinlikli distributed RAM'da her bit için 2 LUT gerektiğinden 16 × 2 = 32 LUT değeri de bununla tutarlıdır. Aynı dosya kitap için GHDL ve Yosys 0.33 ile 7 serisi hedefine sentezlendiğinde de `"block"` seçimi bir RAMB18E1, `"distributed"` seçimi 16 adet RAM128X1S verdi (her biri 2 LUT, toplam 32). Seride kullanılan kart Nexys 4 DDR'dir (Artix-7 XC7A100T).

Büyük bellekler için BRAM, küçük bellekler (özellikle asenkron okuma gerektiğinde) için distributed RAM uygundur; seçim tasarımın gereksinimine göre yapılır.

### IP Catalog değil, inference

Vivado'nun IP Catalog aracıyla sihirbaz üzerinden BRAM üretilebilir. Ancak üretilen IP bloğu Xilinx araçlarına ve seçilen aygıt ailesine bağlıdır; başka bir üreticiye geçişte kod olduğu gibi taşınamaz. Derste bu nedenle **inference** (çıkarım: sentez aracının bellek yapısını HDL kod kalıbından kendisinin tanıması) tercih edilir.

Her elemanı bir kelime (`std_logic_vector`) olan bir dizi tanımlanır; sentez aracı bu kalıbı tanıyıp BRAM'a çevirir.

```vhdl
type ram_type is array (C_RAM_DEPTH-1 downto 0)
                 of std_logic_vector (C_RAM_WIDTH-1 downto 0);

signal ram_name : ram_type := (others => (others => '0'));

attribute ram_style : string;
attribute ram_style of ram_name : signal is "block";
-- attribute ram_style of ram_name : signal is "distributed";
```

`(others => (others => '0'))` — iç içe iki `others`. Dıştaki tüm kelimeler, içteki her kelimenin tüm bitleri. Genişlikten ve derinlikten bağımsız yazmanın yolu.

**`attribute ram_style`** satırı sentez aracına hangi bellek türünün istendiğini söylüyor: `"block"`, `"distributed"` ya da `"registers"`. Bu satır olmadan araç kendi ölçütlerine göre seçim yapar; bu seçim tasarımcının istediği kaynak türü olmayabilir. Derste bu satırın kesinlikle eklenmesi önerilir.

İleride Bölüm 37'de (Ders 32) ele alınacak `attribute ASYNC_REG` de aynı mekanizmayı kullanır. GHDL bu öznitelikleri geçerli VHDL olarak derler; simülasyon davranışını etkilemedikleri için zararsızdır. Vivado ise sentez sırasında bunları dikkate alır; ancak kod kalıbı istenen bellek türüne uygun değilse (örneğin asenkron okumada `"block"`) öznitelik uygulanamaz.

### Okuma ve yazma

```vhdl
process(clka) begin
if(rising_edge(clka)) then
    if(wea = '1') then
        ram_name(to_integer(unsigned(addra))) <= dina;
    end if;
    ram_data <= ram_name(to_integer(unsigned(addra)));
end if;
end process;
```

`to_integer(unsigned(addra))` — `numeric_std`'nin standart dönüşümü. Adres bir bit vektörü, dizi indeksi ise tam sayı olmak zorunda. Bu dosya Synopsys paketleri yerine `numeric_std` kullanıyor; Bölüm 26.2'de (Ders 4) önerilen yol bu.

Okuma saat tetiklemeli olmalıdır; bu şablonda yazma ve okuma aynı saatli process içinde yapılıyor. Senkron okuma BRAM'ın donanımsal gerçeğidir: adres saatle kaydediliyor, veri bir sonraki çevrimde çıkıyor. Asenkron okuma yapan bir kod yazılırsa sentez aracı bunu BRAM'a çeviremez, LUT'lara döker.

### İki performans modu

```vhdl
no_output_register : if C_RAM_PERFORMANCE = "LOW_LATENCY" generate
    douta <= ram_data;
end generate;

output_register : if C_RAM_PERFORMANCE = "HIGH_PERFORMANCE" generate
    process(clka) begin
        if(rising_edge(clka)) then
            douta_reg <= ram_data;
        end if;
    end process;
    douta <= douta_reg;
end generate;
```

Buradaki `C_RAM_PERFORMANCE`, mimaride `RAM_PERFORMANCE` generic'inden türetilen bir iç sabittir (`constant C_RAM_PERFORMANCE : string := RAM_PERFORMANCE;`); generate koşulları bu sabiti kullanır. Mod seçimi `RAM_PERFORMANCE` generic'i üzerinden yapılır.

**LOW_LATENCY** — veri 1 çevrim sonra çıkar. Okuma bu modda da saat tetiklemelidir; ancak BRAM'ın çıkış yazmacı kullanılmadığından saat-çıkış gecikmesi uzundur, çıkışı izleyen yolun zamanlama payı daralır ve ulaşılabilir en yüksek frekans düşebilir.

**HIGH_PERFORMANCE** — veri genişliğinde bir çıkış yazmacı eklenir; sentez aracı bunu genellikle BRAM'ın dahili çıkış yazmacına yerleştirir. Veri 2 çevrim sonra çıkar ama devre daha yüksek frekansta çalışabilir.

Bu, ileride Bölüm 36'da (Ders 30) ele alınacak setup denklemi ile Bölüm 29.5'teki (Ders 15) "registered output" kuralının birleştiği yer. Gecikme ile hız arasındaki takas.

**`if ... generate` yapısına dikkat.** Bölüm 27'deki (Ders 6) `for ... generate` aynı yapının birden çok kopyasını üretiyordu; bu ise **koşullu** generate: şart sağlanan blok donanıma dahil edilir, öteki hiç üretilmez. Çalışma zamanında bir `if` değil; tasarımın elaborasyonu sırasında, yani simülasyon zamanı ilerlemeye başlamadan (GHDL'de `-e`/`-r` adımlarında, Vivado'da sentezin elaborasyon aşamasında) yapılan bir seçim.

### Çalıştırma

```bash
cd VHDL_ile_FPGA_PROGRAMLAMA/ders20
# önce clogb2 düzeltmesi uygulanmalı ya da -frelaxed eklenmeli
ghdl -a --std=08 block_ram.vhd tb_block_ram.vhd
ghdl -e --std=08 tb_block_ram
ghdl -r --std=08 tb_block_ram --wave=b.ghw
```

Testbench 330 ns'de `SIM DONE` iletisiyle (`severity failure`) kendini durdurur; bu, simülasyonu sonlandırmak için bilinçli olarak kullanılan bir yöntemdir, tasarım hatası göstermez. GHDL bu durumda iletiyi bir assertion hatası olarak raporlar ve sıfırdan farklı bir çıkış koduyla döner; ekrandaki hata görünümü de aynı bilinçli durdurmanın sonucudur.

**Alıştırma:** `tb_block_ram.vhd` içindeki `RAM_PERFORMANCE` generic'inin varsayılan değeri `"LOW_LATENCY"` ile `"HIGH_PERFORMANCE"` arasında değiştirilir (değer generic map ile DUT'a geçirilir) ve iki simülasyon karşılaştırılır. İki çalıştırmada ayrı dalga dosyası adı verilir (örneğin `--wave=ll.ghw` ve `--wave=hp.ghw`); aksi halde ikinci çalıştırma ilkinin üzerine yazar. `addra` değiştikten kaç çevrim sonra `douta`'nın güncellendiği sayılır. Birinde 1, ötekinde 2 saat kenarı görülür: `addra` 140 ns'de `02` olduğunda `douta`, `"LOW_LATENCY"` ile 145 ns'deki kenarda, `"HIGH_PERFORMANCE"` ile 155 ns'deki kenarda `x"ABCD"` oldu.

---

## 33.2 BRAM + UART, ve kilitlenen durum makinesi

**Video:** Ders 21: https://www.youtube.com/watch?v=T3Lg8Cn7fO0 — Ders 22: https://www.youtube.com/watch?v=YQEwqLQqLZo

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders22/` — `top.vhd`, `block_ram.vhd`, `uart_rx.vhd`, `uart_tx.vhd`

Testbench yazılmadan karta gömülen devrenin çalışmaması hikâyesi Bölüm 32.2'de (Ders 21) ayrıca anlatıldı. Ders 22 o hatanın düzeltilmesi.

### Sistem

PC'den UART ile 4 baytlık ikili bir komut gelir (aşağıda onaltılık gösterimle yazılmıştır); FPGA BRAM'a yazar ya da okuyup geri gönderir. Komut ASCII karakter dizisi değildir; baytlar ham olarak gönderilir ve seri terminal programında metin değil onaltılık (hex) gönderme kipi kullanılır.

- `0A001122` → yazma komutu (0A = yaz, 00 = adres, 1122 = veri)
- `0B000000` → okuma komutu (0B = oku, 00 = adres; son iki bayt komutu dört bayta tamamlar)

Adres baytının alt 7 biti kullanılır (`RAM_DEPTH` = 128).

Dört durumlu bir makine: `S_IDLE`, `S_YAZ`, `S_OKU`, `S_TRANSMIT`.

### Hata: tampon temizlenmemiş

`top.vhd`'de gelen baytlar 32 bitlik bir kaydırmalı tampona birikiyor:

```vhdl
signal databuffer : std_logic_vector (4*8-1 downto 0) := (others => '0');
...
when S_IDLE =>
    if (rx_done_tick = '1') then
        databuffer(7 downto 0)        <= dout_o;
        databuffer(4*8-1 downto 1*8)  <= databuffer(3*8-1 downto 0*8);
    end if;

    if (databuffer(4*8-1 downto 3*8) = x"0A") then   -- yaz komutu
        state <= S_YAZ;
    end if;
```

Komut tanındıktan sonra iş bitince `S_IDLE`'a dönülüyor. Ama tampon hâlâ eski komutu içeriyor — yani `S_IDLE`'a döner dönmez aynı `x"0A"` yeniden görülüyor ve tampona yeni bir bayt kaydırılmadıkça makine aynı komutu tekrar tekrar işliyor. Gösterilen koda göre baytlar yalnızca `S_IDLE` durumunda tampona alındığından öteki durumlarda gelen baytlar yakalanmıyor; sistem pratikte kilitleniyor.

Düzeltme, komut işlendikten sonra `S_IDLE`'a dönülürken tamponu sıfırlamak:

```vhdl
when S_YAZ =>
    ...
    databuffer <= (others => '0');
    state      <= S_IDLE;
```

Repodaki `ders22/top.vhd` düzeltilmiş halidir; ilgili satırlar, komutu işleyen durum dallarındaki `databuffer <= (others => '0');` satırlarıdır.

Bu açıklama simülasyonla da sınandı: temizleme satırları çıkarılınca UART'tan gönderilen komutların hiçbirine yanıt gelmedi.

### ⚠ Depodaki kodda kalan hata: okuma bir çevrim erken

Düzeltilmiş `top.vhd` ilk denemelerde doğru çalışır görünür, ama okunan adres bellekte en son işlem yapılan adresten farklıysa **eski adresin verisini** döndürür. Kitap için yazılan testbench'te `0A001122` ve `0A013344` ile iki adrese yazıldıktan sonra:

| Komut | Beklenen yanıt | Gelen yanıt |
|---|---|---|
| `0B010000` | `0B 01 33 44` | `0B 01 33 44` |
| `0B000000` | `0B 00 11 22` | `0B 00 33 44` (yanlış) |
| `0B000000` (yinelendi) | `0B 00 11 22` | `0B 00 11 22` |
| `0B010000` | `0B 01 33 44` | `0B 01 11 22` (yanlış) |

Neden `S_OKU` durumundadır:

```vhdl
when S_OKU =>
    addra <= databuffer(3*8-2 downto 2*8);
    cntr  <= cntr + 1;
    if (cntr = 1) then
        databuffer(2*8-1 downto 0*8) <= douta;
```

İlk kenarda `addra` yeni adresi alır; block RAM bu adresi ikinci kenarda örnekler ve veriyi o kenardan *sonra* çıkışa verir. Kod ise `douta`'yı tam o ikinci kenarda, yani bir çevrim erken okur. Koşul `cntr = 2` yapıldığında testbench'teki beş okumanın beşi de doğru çıkar. (`"HIGH_PERFORMANCE"` seçilirse çıkış yazmacı için bir çevrim daha gerekir.) Aynı adresi yazıp hemen okuyan bir deneme bu hatayı göstermez; bu da Bölüm 32'nin konusunun bir başka örneğidir.

**Genel kural:** bir kez işlenmesi gereken bir olay (burada tamponda bekleyen komut) bir duruma girişi tetikliyorsa, o durumdan çıkılırken tetikleyen şart temizlenmelidir; temizlenmezse makine kendi kuyruğunu kovalar. Bölüm 29.1'deki (Ders 11) debounce'da `timer_en <= '0'` satırlarının her geçişte tekrarlanmasının nedeni de aynı disiplindir.

### Hocanın üç uyarısı

**Timeout yok.** Bu tasarım 4 baytlık komutları kayan bir tamponda topluyor. Bağlantı yarıda kesilir ve yalnızca 3 bayt gelirse, kayan tampon bir sonraki komutun ilk baytını eksik komutun parçası sayar ve yanlış bir komut işlenir. Bu yüzden belirli bir süre bayt gelmediğinde tamponu temizleyen bir zaman aşımı sayacı gerekir.

**Veri bütünlüğü kontrolü yok.** Verinin yolda bozulup bozulmadığını anlamak için eşlik biti, sağlama toplamı ya da CRC gibi bir hata denetimi gerekir; güvenilirlik isteyen uygulamalarda bu yaygın bir uygulamadır.

**JTAG/UART port karmaşası.** Nexys 4 DDR'nin USB köprüsünde (FTDI entegresi) JTAG ve UART için iki ayrı kanal bulunur; işletim sistemine ve sürücüye bağlı olarak bilgisayarda iki seri port görünebilir. Seri porta bağlanırken "port meşgul" hatası alınırsa öteki portun denenmesi önerilir.

### Simülasyonla çalışma

Tasarımın tamamı kart olmadan da simülasyonla incelenebilir. `ders22` klasöründe dört dosya da var: `top.vhd`, `block_ram.vhd`, `uart_rx.vhd`, `uart_tx.vhd`. Testbench yok.

**Alıştırma — kapsamlı bir bütünleştirme projesi:** `top.vhd` için bir testbench yazılır ve yazma–okuma zinciri simülasyonda doğrulanır.

1. **Hazırlık:** `ders22/block_ram.vhd` de aynı `clogb2` bildirimini içerir; 33.1'deki `clogb2` düzeltmesi (ya da `-frelaxed`) burada da gerekir. `ram_pkg` paketi hem `block_ram.vhd`'de hem `top.vhd`'de tanımlıdır; ikinci tanım analiz edildiğinde GHDL birinciye bağlı `block_ram`'i geçersiz sayar ve kurulumda `instance "ram128x16" ... is not bound` uyarısı verir, okunan veri de `X` olur. Bu yüzden `top.vhd`'nin başındaki paket kopyası (`end package body ram_pkg;` satırına kadar) silinir. Dosyalar `--std=08` ile analiz edilir: önce `block_ram.vhd`, `uart_rx.vhd` ve `uart_tx.vhd`, sonra `top.vhd` ve testbench.
2. **Testbench yapısı:** `top.vhd` (öteki üç modülü örnekleyen üst modül) DUT olarak örneklenir; `tx_o`'dan çıkan baytları çözmek için testbench içinde ayrı bir `uart_rx` örneği kullanılabilir.
3. **Zamanlama:** Baud hızı, saat frekansı ve stop biti sayısı `top.vhd`'deki `c_baudrate` (115.200), `c_clkfreq` (100.000.000) ve `c_stopbit` (2) generic'lerinden okunur; bu değerlerle bir bit 868 saat çevrimi sürer. Simülasyonu kısaltmak için bu generic'ler testbench'te ezilerek daha yüksek bir baud hızı seçilebilir.
4. **Uyarı ve beklenen yanıt:** `rx_i` girişine `0A001122` komutu UART formatında bit bit sürülür (Bölüm 31.3'teki (Ders 18) frame yapısı kullanılarak), ardından `0B000000` gönderilir. Yanıt `S_TRANSMIT` durumunda dört bayt olarak üretilir: `0B` (komut baytı), `00` (adres), `11` ve `22` (verinin yüksek ve düşük baytı); `tx_o`'dan bu sıranın çıktığı doğrulanır. Ardından ikinci bir adrese yazılıp birinci adres okunur; yukarıdaki okuma hatası bu adımda ortaya çıkar.

Kolay değil, ama bu başarıldığında UART, BRAM ve durum makinesinin birlikte nasıl çalıştığı anlaşılmış olur. Bölüm 30.1'de (Ders 45) anlatılan dosyadan okuma tekniği burada kullanılabilir: komut dizisi bir `.txt` dosyasına yazılır, testbench oradan okur.

---

## 33.3 LFSR'nin meyvesi

**Video:** https://www.youtube.com/watch?v=CvbBGGxvhIA

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders24/` — `lfsr.vhd`, `tb_lfsr.vhd`

Kısa ve eğlenceli bir ders. Derste, ileride Bölüm 34'te (Ders 23) ayrıntısıyla ele alınacak LFSR gerçek bir işte kullanılır: yorum yapan izleyiciler arasında bir Arty A7 kartı çekilişi yapılır. LFSR (doğrusal geri beslemeli kaydırmalı yazmaç), bazı bitlerinin XOR'u girişe geri beslenen ve sözde rastgele bir değer dizisi üreten bir kaydırmalı yazmaçtır; başlangıç değerine seed denir.

Derste enable butonu basılı tutulurken 10 LED sözde rastgele bir düzende yanıp söner; buton bırakıldığı anda duran değer ikilik olarak okunup Excel listesindeki kazanana çevrilir.

33.1'deki `clogb2` uyumsuzluğu gibi, bu dersin `lfsr.vhd` ve `tb_lfsr.vhd` dosyalarında da GHDL'nin standarda sıkı bağlılığı nedeniyle reddettiği bir yapı vardır; ayrıntısı Bölüm 34'te ele alınır.

### Üç teknik nokta

**Neden 10 bit.** Derste toplam 556 yorum olduğu belirtilir. Maksimum uzunluklu 10 bitlik LFSR sıfır dışındaki 2¹⁰−1 = 1.023 değeri dolaşır; 9 bitte bu sayı 2⁹−1 = 511'dir ve 556'yı karşılamaz. LFSR listede karşılığı olmayan bir değerde durursa çekilişin yinelenmesi gerekir.

**Sıfır tuzağı.** Sıfırdan farklı bir seed ile başlatılan bu LFSR 0 değerine hiç ulaşmaz; seed olarak 0 verilirse de sonsuza dek 0'da kalır. Bu yüzden derste kura listesi, sıfırıncı yoruma haksızlık olmaması için 1'den başlatılır. İleride Bölüm 34'te (Ders 23) teorik olarak ele alınacak kural, burada pratik bir karara dönüşüyor.

**Zamanlayıcı.** LFSR 100 MHz'de dönerse hiçbir insan onu "durduramaz" — her saniye yüz milyon değer geçer, bırakma anındaki LFSR değeri pratikte öngörülemez olur; istenen de budur, ama LED'lerde bir şey görülemez. Derste LFSR'nin kaydırma hızını LED'lerdeki değişimin fark edilebileceği bir hıza indiren bir zamanlayıcı eklenir. `lfsr.vhd`'deki `c_shiftfreq` generic'i (koda göre varsayılan 100 Hz; `c_clkfreq/c_shiftfreq` = 1.000.000 çevrimde bir kaydırma) tam bunun için. `tb_lfsr.vhd`'de ise simülasyon hızı için `c_shiftfreq` = 100.000.000 seçilmiştir; yani her saat çevriminde kaydırma yapılır.

### Hocanın tavsiyesi, ikinci kez

Derste, Bölüm 31.2'de (Ders 17) aktarılan tavsiye yinelenir: ilk aşamada kart almak gerekmez; simülasyon ve testbench yazarak FPGA tasarımına kartsız başlanabilir. Vivado ve Quartus Prime gibi araçların ücretsiz sürümleri bulunur; ancak bu araçların tüm sürümleri ücretsiz değildir.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 20, 21, 22 ve 24'üne dayanır. Kodlar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders20, ders22 ve ders24 klasörlerindedir.*
