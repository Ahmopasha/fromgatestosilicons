# Bölüm 33 — Bellek

## 33.1 Block RAM ve Distributed RAM

**Video:** https://www.youtube.com/watch?v=xNqPPmFqzqM
**Dosya:** `ders20/` — `block_ram.vhd`, `tb_block_ram.vhd`
**Ekran:** Xilinx dokümanı + sentez raporu karşılaştırması + simülasyon (kart yok)

Şimdiye kadar veri tutmak için hep flip-flop kullandın. Ders 10'daki 28 bitlik sayaç 28 flip-flop demekti. Peki 128 adet 16 bitlik kelime saklaman gerekirse? 2048 flip-flop — devasa bir israf.

FPGA'nın silikonunda bunun için ayrılmış özel bloklar var.

### ⚠ Bu dersin kodu GHDL'de derlenmiyor

Repodaki ikinci uyumsuz dosya bu (birincisi Ders 23'ün LFSR'iydi). Hata:

```
error: body of function "clogb2" does not conform with specification
```

Sebep: paketin başında fonksiyon `function clogb2 (depth: in natural)` diye bildirilmiş, gövdesinde ise `function clogb2( depth : natural)` yazılmış — `in` kelimesi düşmüş. VHDL'de fonksiyon parametrelerinin varsayılan modu zaten `in`, dolayısıyla anlam aynı. Ama standart, bildirim ile gövdenin **birebir uyuşmasını** şart koşuyor. Vivado esnetiyor, GHDL uygulamıyor.

Bu kod Xilinx'in kendi şablonu (UG901 Language Templates), yani uyumsuzluk hocanın değil Xilinx'in.

**İki çözüm var:**

```bash
# 1) Bayrakla geç — hatayı uyarıya çevirir
ghdl -a --std=08 -fsynopsys -frelaxed block_ram.vhd tb_block_ram.vhd
```

```vhdl
-- 2) Kalıcı düzeltme — gövdedeki satıra "in" ekle
function clogb2( depth : in natural) return integer is
```

İkincisini tercih et, uyarı bile kalmıyor. Test ettim, ikisi de çalışıyor.

`-frelaxed` bayrağını aklında tut; başka Xilinx şablonlarında da işine yarayabilir.

### İki RAM türü

| | Block RAM | Distributed RAM |
|---|---|---|
| Nereden | Silikonda özel bloklar | Normal LUT'lardan |
| Kapasite | Büyük | Küçük |
| Maliyet | BRAM sayacından düşer | LUT harcar |

Hoca aynı kodu iki kez sentezleyip raporları karşılaştırıyor: BRAM olarak **0,5 BRAM modülü**, distributed olarak **0 BRAM ama 32 LUT**. Aynı hafıza, iki farklı kaynaktan.

Büyük veri için BRAM, küçük ve hızlı erişim için distributed. Kararı sen veriyorsun.

### IP Catalog değil, inference

Vivado'nun IP Catalog aracıyla sihirbaz üzerinden BRAM üretebilirsin. Hoca **bunu tavsiye etmiyor**: üretilen IP bloğu o cihaza bağlanır, kodun taşınabilirliği biter.

Doğru yöntem **inference**: VHDL'de iki boyutlu bir dizi tanımlarsın, sentez aracı kalıbı tanıyıp otomatik olarak BRAM'a çevirir.

```vhdl
type ram_type is array (C_RAM_DEPTH-1 downto 0)
                 of std_logic_vector (C_RAM_WIDTH-1 downto 0);

signal ram_name : ram_type := (others => (others => '0'));

attribute ram_style : string;
attribute ram_style of ram_name : signal is "block";
-- attribute ram_style of ram_name : signal is "distributed";
```

`(others => (others => '0'))` — iç içe iki `others`. Dıştaki tüm kelimeler, içteki her kelimenin tüm bitleri. Genişlikten ve derinlikten bağımsız yazmanın yolu.

**`attribute ram_style`** satırı sentez aracına ne istediğini söylüyor: `"block"`, `"distributed"` ya da `"registers"`. Bu satır olmadan araç kendi kararını verir ve bazen yanlış verir. Hoca "kesinlikle eklenmeli" diyor.

Ders 32'deki `attribute ASYNC_REG` ile aynı mekanizma. GHDL bu satırları yok sayar (sentez yapmadığı için zararsız), Vivado ciddiye alır.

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

`to_integer(unsigned(addra))` — `numeric_std`'nin standart dönüşümü. Adres bir bit vektörü, dizi indeksi ise tam sayı olmak zorunda. Bu dosya Synopsys paketleri yerine `numeric_std` kullanıyor; Ders 4'te önerdiğim yol.

Yazma ve okuma **aynı process içinde ve saat tetiklemeli.** BRAM'ın donanımsal gerçeği bu: adres saatle kaydediliyor, veri bir sonraki çevrimde çıkıyor. Asenkron okuma yapan bir kod yazarsan sentez aracı bunu BRAM'a çeviremez, LUT'lara döker.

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

**LOW_LATENCY** — veri 1 çevrim sonra çıkar. Hızlı cevap, ama çıkış kombinasyonel olduğu için `t_clk_to_q` uzar ve maksimum frekans düşer.

**HIGH_PERFORMANCE** — çıkışa bir flip-flop eklenir. Veri 2 çevrim sonra çıkar ama devre çok daha yüksek frekansta çalışabilir.

Bu, Ders 30'daki setup denklemi ile Ders 15'teki "registered output" kuralının birleştiği yer. Gecikme ile hız arasındaki takas.

**`if ... generate` yapısına dikkat.** Ders 6'daki `for ... generate` döngü açıyordu; bu ise **koşullu** generate: şart sağlanan blok donanıma dahil edilir, öteki hiç üretilmez. Çalışma zamanında bir `if` değil, derleme zamanında bir seçim.

### Çalıştır

```bash
cd ders20
# önce clogb2 düzeltmesini uygula ya da -frelaxed ekle
ghdl -a --std=08 -fsynopsys block_ram.vhd tb_block_ram.vhd
ghdl -e --std=08 -fsynopsys tb_block_ram
ghdl -r --std=08 -fsynopsys tb_block_ram --wave=b.ghw --stop-time=50us
```

**Alıştırma:** `RAM_PERFORMANCE` generic'ini `"LOW_LATENCY"` ve `"HIGH_PERFORMANCE"` arasında değiştirip iki simülasyonu karşılaştır. `addra` değiştikten kaç çevrim sonra `douta`'nın güncellendiğini say — birinde 1, ötekinde 2 olmalı. Hocanın Vivado'da gösterdiği farkı sen GHDL'de aynen görebilirsin.

---

## 33.2 BRAM + UART, ve kilitlenen durum makinesi

**Video:** Ders 21: https://www.youtube.com/watch?v=T3Lg8Cn7fO0 — Ders 22: https://www.youtube.com/watch?v=YQEwqLQqLZo
**Dosya:** `ders22/` — `top.vhd`, `block_ram.vhd`, `uart_rx.vhd`, `uart_tx.vhd`
**Ekran:** Ders 22'de kod yazımı yok, sadece anlatım ve kart

Ders 21'i Bölüm 32'de ayrıca yazdım — testbench yazmadan karta gömüp devrenin çalışmaması hikâyesi. Ders 22 o hatanın düzeltilmesi.

### Sistem

PC'den UART ile onaltılık komut geliyor, FPGA BRAM'a yazıyor veya okuyup geri gönderiyor:

- `0A001122` → yazma komutu (0A = yaz, 00 = adres, 1122 = veri)
- `0B000000` → okuma komutu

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

Komut tanındıktan sonra iş bitince `S_IDLE`'a dönülüyor. Ama tampon hâlâ eski komutu içeriyor — yani `S_IDLE`'a döner dönmez aynı `x"0A"` yeniden görülüyor ve makine aynı komutu sonsuza kadar tekrar işliyor. Sistem kilitleniyor.

Düzeltme, her durumdan çıkarken tamponu sıfırlamak:

```vhdl
when S_YAZ =>
    ...
    databuffer <= (others => '0');
    state      <= S_IDLE;
```

Repodaki `ders22/top.vhd` düzeltilmiş halidir; bu satırları 179-206 arasında göreceksin.

**Genel kural:** bir duruma girmeyi tetikleyen şart, o durumdan çıkarken ortadan kalkmalı. Kalkmıyorsa makine kendi kuyruğunu kovalar. Ders 11'deki debounce'da `timer_en <= '0'` satırlarının neden her geçişte tekrarlandığını hatırla — aynı disiplin.

### Hocanın üç uyarısı

**Timeout yok.** Bu tasarım 4 bayt bekliyor. Bağlantı koparsa ve 3 bayt gelirse sistem son baytı sonsuza kadar bekler. Profesyonel projede mutlaka bir zaman aşımı sayacı olmalı.

**Veri bütünlüğü kontrolü yok.** Verinin yolda bozulup bozulmadığını anlamanın yolu CRC gibi bir hata denetim algoritması. Endüstride şart.

**JTAG/UART port karmaşası.** Nexys4'teki FTDI entegresi bilgisayarda **iki** sanal COM portu açıyor: biri programlama (JTAG), öteki seri haberleşme. Seri porta bağlanırken "port meşgul" hatası alıyorsan yanlış porta bağlanmışsındır, ötekini dene. (Kartsız çalıştığın için bu seni etkilemiyor, ama kart alırsan ilk günü kurtarır.)

### Sana düşen

Bu iki dersin donanım kısmını yapamazsın, ama **bu tasarım tamamen simüle edilebilir.** `ders22` klasöründe dört dosya da var: `top.vhd`, `block_ram.vhd`, `uart_rx.vhd`, `uart_tx.vhd`. Testbench yok.

**Alıştırma — serinin en iyi projesi:** Bu dört modülü birleştiren bir testbench yaz. `rx_i` girişine `0A001122` komutunu UART formatında bit bit sür (Ders 18'deki frame yapısını kullan), sonra `0B000000` gönder ve `tx_o`'dan `1122` çıktığını doğrula.

Kolay değil, ama yapabilirsen UART, BRAM ve durum makinesini birlikte anlamışsın demektir. Ders 45'te öğrendiğin dosyadan okuma tekniğini burada kullanabilirsin: komut dizisini bir `.txt` dosyasına yaz, testbench oradan okusun.

---

## 33.3 LFSR'nin meyvesi

**Video:** https://www.youtube.com/watch?v=CvbBGGxvhIA
**Dosya:** `ders24/` — `lfsr.vhd`, `tb_lfsr.vhd` *(Ders 23'te işledik)*
**Ekran:** Kart üzerinde çekiliş

Kısa ve eğlenceli bir ders. Hoca Ders 23'te tasarladığı LFSR'yi gerçek bir işe koşuyor: kanal aboneleri arasında Arty A7 kartı çekilişi yapıyor.

Enable butonuna basılı tutarken 10 LED rastgele yanıp sönüyor, bıraktığı anda duran değer ikilik olarak okunup Excel listesindeki kazanana çevriliyor.

### İki teknik nokta

**Neden 10 bit.** Toplam 556 yorum var. Bunu kapsayacak en küçük LFSR 10 bit — 2¹⁰ = 1024 kapasite. 9 bit olsaydı 512 yeterli olmazdı.

**Sıfır tuzağı, bir kez daha.** LFSR asla 0 değerini üretemez ve sisteme 0 seed verilirse sonsuza dek 0 üretir. Bu yüzden hoca kura listesini 1'den başlatıyor — "0. yoruma haksızlık olmasın" diyor. Ders 23'te teorik olarak konuştuğumuz kural, burada pratik bir karara dönüşüyor.

**Bir de zamanlayıcı meselesi:** LFSR 100 MHz'de dönerse hiçbir insan onu "durduramaz" — her saniye yüz milyon değer geçer, bırakma anın tamamen rastgele olur ki zaten istenen budur, ama LED'lerde bir şey göremezsin. Hoca sayacın dönüş hızını gözle takip edilebilir seviyeye indiren bir timer ekliyor. `lfsr.vhd`'deki `c_shiftfreq` generic'i (varsayılan 100 Hz) tam bunun için.

### Hocanın tavsiyesi, ikinci kez

Ders 17'de söylediğini burada tekrarlıyor:

> İlk aşamada kart almanıza kesinlikle gerek yok. Vivado veya Intel Quartus gibi devasa araçlar ücretsiz; simülasyon ve testbench yazarak FPGA'nın %90'ı bedavaya öğrenilebilir.

Serinin sahibi bunu iki ayrı derste söylüyor. Kartsız yolun geçerli bir yol olduğuna dair daha net bir onay olmaz.
