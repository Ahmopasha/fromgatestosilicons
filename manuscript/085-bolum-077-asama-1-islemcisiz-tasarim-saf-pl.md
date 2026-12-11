# Bölüm 77 — Aşama 1: İşlemcisiz Tasarım (Saf PL)

Bölüm 76.9'da anlatılan üç aşamalı planın ilki. ZedBoard'un 8 anahtarı 8
LED'i sürecek, ama **ARM işlemcisi hiç uyandırılmayacak.** Ne block
design var, ne IP Integrator, ne C kodu. Zynq bu derste sıradan bir
FPGA gibi kullanılıyor.

Bu, serinin en kolay dersi ama en önemli kavramsal noktalarından birini
kuruyor: Zynq'te PS'yi kullanmak zorunlu değildir.

## 77.1 Tasarım

Modül arayüzü videodaki tarife göre şöyle:

| Port | Yön | Tip |
|---|---|---|
| `clk` | giriş | `STD_LOGIC` |
| `switch_i` | giriş | `STD_LOGIC_VECTOR(7 downto 0)` |
| `led_o` | çıkış | `STD_LOGIC_VECTOR(7 downto 0)` |

Ve gövde:

```vhdl
process (clk)
begin
    if rising_edge(clk) then
        led_o <= switch_i;
    end if;
end process;
```

> **Kaynak uyarısı.** Depoda `ders3` klasörü **yok**; bu seride kod
> yalnızca ders6, 9, 14, 15, 16, 17 ve 18 için yayınlanmış. Yukarıdaki
> kod videodaki tariften **yeniden kurulmuş** bir sürümdür, hocanın
> orijinal dosyası değildir. Sinyal adları ve yapı özette verildiği
> gibi; girinti, kütüphane satırları ve mimari adı bana ait. Kodun
> kendisi bu ortamda GHDL 4.1.0 ile derlendi, sentezlendi ve
> simüle edildi — yani çalıştığı doğrulandı, ama "hocanın yazdığı dosya
> budur" iddiası taşımıyor.

## 77.2 Asıl mesele: neden saat sinyali var?

Bu tasarımın işlevi için saate **gerek yok.** `led_o <= switch_i;`
diye tek satır yazılsa, anahtarlar LED'lere kabloyla bağlanır ve
görünürde aynı şey olur.

Hoca saati bilinçli olarak koyuyor ve gerekçesini de söylüyor:
sentezleyiciyi flip-flop kullanmaya zorlamak. Bu iddia doğrudan test
edilebilir. İki sürümü de yazıp GHDL'nin sentez kipinden geçirdim.

**Senkron sürüm** — sentezleyici bir yazmaç çıkarıyor:

```
signal n6_q : std_logic_vector (7 downto 0);
...
wrap_led_o <= n6_q;
process (wrap_clk)
begin
  if rising_edge (wrap_clk) then
    n6_q <= wrap_switch_i;
  end if;
end process;
```

`n6_q` sentezleyicinin ürettiği 8 bitlik yazmaç. Kaynakta olmayan,
sentez sırasında **çıkarsanan** bir donanım.

**Kombinasyonel sürüm** — hiçbir yazmaç yok:

```
wrap_led_o <= wrap_switch_i;
```

Doğrudan tel. Ara sinyal bile üretilmiyor.

Fark simülasyonda da görünür. İki sürümü aynı testbench'e koyup 100
MHz saatle sürdüğümde:

```
zaman     switch     led(senk)   led(komb)
 5 ns     00000001   UUUUUUUU    00000001
15 ns     10101010   00000001    10101010
25 ns     11111111   10101010    11111111
35 ns     00001111   11111111    00001111
45 ns     01010101   00001111    01010101
55 ns     00000000   01010101    00000000
```

Senkron sürümün çıkışı sürekli **bir satır geride.** Anahtar değişimi
LED'e bir saat çevrimi sonra ulaşıyor. İlk satırdaki `UUUUUUUU` da
öğretici: flip-flop'un ilk değeri tanımsızdır, reset yoksa ilk kenara
kadar öyle kalır.

Gerçek kartta bu gecikme 100 MHz'de **10 nanosaniye** — insan gözünün
göremeyeceği bir süre. Yani hocanın eklediği saat, işlevi değiştirmiyor,
**tasarımı senkron disipline sokuyor.** Bu bilinçli bir alışkanlık:
gerçek tasarımlarda her şey saatli olur, sinyaller yazmaçlarda durur,
zamanlama analizi ancak o zaman anlamlıdır. Öğretim amaçlı bir "boş"
flip-flop katmanı.

## 77.3 Kaynak kullanımı

Sentez raporunda hocanın gösterdiği rakamlar: 8 flip-flop, 17 I/O pini.

İkisi de aritmetikten doğrulanabiliyor:

| Kaynak | Hesap | Sonuç |
|---|---|---|
| Flip-flop | 8 bitlik `led_o` yazmacı | 8 |
| I/O pini | 8 anahtar + 8 LED + 1 saat | 17 |

GHDL'nin ürettiği netlist de tam olarak tek bir 8 bitlik yazmaç
(`n6_q`) gösteriyor, yani 8 flip-flop.

Ölçek için Bölüm 75.2'deki tabloya dönelim: XC7Z020'de **179.400**
flip-flop var. Bu tasarım bunun **%0,0075**'ini kullanıyor — on binde
yedisi. Hocanın "çok küçük bir kısmı" vurgusu fazlasıyla yerinde.

Bir not: kombinasyonel sürüm sentezlense flip-flop sayısı 0 olurdu ve
`clk` pini de kullanılmadığı için sentezleyici tarafından atılırdı —
I/O sayısı 17 değil 16 çıkardı.

## 77.4 Kısıt dosyası: pinler ve banklar

Tasarımın karta bağlanması için XDC gerekir. ZedBoard'un resmî Digilent
master XDC dosyasından ilgili satırlar:

| Sinyal | Pin | Bank | I/O standardı |
|---|---|---|---|
| `GCLK` (100 MHz) | Y9 | 13 | LVCMOS33 (sabit 3,3 V) |
| `SW0`–`SW7` | F22, G22, H22, F21, H19, H18, H17, M15 | 35 | VADJ (varsayılan LVCMOS18) |
| `LD0`–`LD7` | T22, T21, U22, U21, V22, W22, U19, U14 | 33 | LVCMOS33 (sabit 3,3 V) |

Burada gözden kaçan bir tuzak var ve tam olarak yeni başlayanların
takıldığı yer: **anahtarlar ile LED'ler farklı banklarda ve farklı
gerilimlerde.** Bank 33 kartta 3,3 V'a sabitlenmiş; Bank 35 ise VADJ
besleme hattında ve ayarlanabilir — master XDC varsayılan olarak 1,8 V
kabul ediyor, kart üzerindeki jumper 1,8 / 2,5 / 3,3 V arasında
değiştirilebiliyor.

Sonuç: LED'ler için `LVCMOS33` yazıp anahtarlar için de aynısını
yazarsanız, jumper 1,8 V'taysa Vivado implementation aşamasında hata
verir. Hata mesajı pin atamasını değil I/O standardını gösterir,
bu yüzden ilk bakışta kafa karıştırıcıdır.

SW7'nin pini için ayrı bir not: Digilent bu pini sonradan düzeltmiş
(M15). Eski XDC kopyalarında yanlış bir değer bulunabilir; dosyanın
kendi değişiklik günlüğünde bu düzeltme kayıtlı.

## 77.5 ZedBoard'un iki osilatörü

Hocanın bu derste verdiği donanım notu, saf PL tasarımının neden mümkün
olduğunu açıklıyor. Kartta **iki ayrı osilatör** var:

| Osilatör | Frekans | Nereye bağlı |
|---|---|---|
| PS osilatörü | 33,333 MHz | Zynq PS girişi |
| PL osilatörü | 100 MHz | PL'ye doğrudan, Y9 pininden |

**PS tarafı.** 33,333 MHz doğrudan kullanılmaz; PS içindeki PLL bunu
çarpar. Hocanın verdiği 666 MHz rakamı tam oturuyor:

```
33,333 MHz × 20 = 666,67 MHz
```

Ve bu, DS190'ın -1 hız sınıfı için verdiği 667 MHz üst sınırının hemen
altında. Yani ZedBoard'un varsayılan yapılandırması işlemciyi
mümkün olan en yüksek hızda çalıştırıyor.

**PL tarafı.** Normalde PL'nin saati PS'den gelir — Bölüm 76.4'teki dört
`FCLK_CLK` çıkışı bunun içindir. Ama ZedBoard'da PL'ye **bağımsız** bir
100 MHz osilatör bağlı. Bunun sonucu şudur: **PL, PS hiç
yapılandırılmadan çalışabilir.** Saat için işlemciye muhtaç değildir.

Bu bölümün tasarımı tam da bu imkânı kullanıyor. `FCLK_CLK0`
kullanılsaydı PS'yi yapılandırmak, bir block design kurmak ve işlemciyi
uyandırmak gerekirdi — yani dersin amacı bozulurdu.

Her kart böyle değil. PL'sine ayrı osilatör konmamış Zynq kartlarında
en basit FPGA tasarımı için bile PS'yi devreye almak zorunludur. Satın
alma kararı verirken bakılacak somut bir ayrıntı.

## 77.6 Videoda olmayan bir eksik: senkronizasyon ve sıçrama

Tasarım çalışıyor ve ders için yeterli. Ama gerçek bir projede iki
sorun var, ikisi de bu ölçekte zararsız oldukları için görünmüyorlar.

**Metastabilite.** `switch_i` saate göre tamamen asenkron bir sinyal —
insan parmağı flip-flop'un kurulum/tutma penceresini bilmez. Asenkron
bir sinyali tek flip-flop ile yakalamak metastabilite riskidir.
Standart çözüm **iki ardışık flip-flop**tan oluşan bir senkronizör
zinciridir:

```vhdl
signal sw_meta, sw_sync : std_logic_vector(7 downto 0);
...
if rising_edge(clk) then
    sw_meta <= switch_i;      -- ilk yakalama (riskli)
    sw_sync <= sw_meta;       -- ikinci yakalama (güvenli)
    led_o   <= sw_sync;
end if;
```

**Sıçrama (bounce).** Mekanik bir anahtar konum değiştirirken
milisaniyeler boyunca onlarca kez açılıp kapanır. 100 MHz'de bu, yüz
binlerce saat çevrimi boyunca gürültü demektir.

Neden burada zararsız? Çünkü çıkış bir LED. Metastabilite bir çevrim
sürer, göz görmez. Sıçrama birkaç milisaniye sürer, göz yine görmez.
Ama aynı anahtar bir sayacı artırsaydı, bir basışta sayaç ellişer
atlardı — VHDL serisinde debounce dersinin varlık sebebi tam olarak
budur.

Bu bölümü, o dersin bu kitaptaki karşılığı olarak okumak yanlış olur:
burada anahtar okuma **gösteriliyor**, güvenli hale getirilmiyor.

## 77.7 Neden bu aşama önce geliyor

Dersin sonunda hoca bir sonraki dersin fragmanını çekiyor: Vivado'da
"Create Block Design" deyip ekrana ZYNQ7 Processing System ve AXI GPIO
IP'lerini sürüklüyor, "aynı işi bu sefer C kodu ile yapacağız" diyor.

İki aşama arasındaki fark, kitabın geri kalanının anlaşılması için
kritik:

| | Aşama 1 (bu bölüm) | Aşama 2 (Bölüm 78) |
|---|---|---|
| Anahtar → LED yolu | Doğrudan tel + 1 flip-flop | Anahtar → AXI GPIO → AXI → PS → C kodu → AXI → AXI GPIO → LED |
| Gecikme | 10 ns | Mikrosaniyeler |
| İşlemci | Kapalı | Çalışıyor |
| Esneklik | Yeniden sentez gerekir | C kodu değiştirilir, yeniden derlenir |

İkinci sütun her ölçüde daha kötü görünüyor — daha yavaş, daha karmaşık,
daha çok kaynak. Bu görünürdeki kötülük tesadüf değil, dersin bütün
noktası: **bu kadar basit bir iş için işlemci kullanmak gereksizdir.**
İşlemcinin değeri, işin karmaşıklaştığı yerde ortaya çıkar — karar
verme, protokol yönetimi, ağ, dosya sistemi. Serinin ilerleyen
derslerinde bu değer görünür hale gelecek.

Öğretim yöntemi olarak sıralama şu: önce en basit çözümü göster, sonra
üzerine karmaşıklık ekle ve her eklemenin bedelini bilerek öde.

---

## Bölüm 77 kaynak notu

- **77.1** — ○ Videoya özgü (port adları ve yapı) + **✔ Kodla
  doğrulandı** (yeniden kurulan sürüm GHDL 4.1.0 ile derlendi ve
  simüle edildi). Depoda `ders3` klasörü yok; kod hocanın orijinal
  dosyası değil, tariften yeniden kurulmuş bir eşdeğerdir.
- **77.2** — **✔ Kodla doğrulandı.** Netlist karşılaştırması
  `ghdl synth --std=08` çıktılarından; simülasyon tablosu gerçek koşum
  çıktısıdır (Ek I'de testbench ve komutlar var).
- **77.3** — ○ Videoya özgü (sentez raporundaki rakamlar) + ✔ Kodla
  doğrulandı (yazmaç sayısı GHDL netlist'inden). Vivado'nun kendi
  utilization raporu bu ortamda üretilemedi; rakamlar aritmetik ve
  GHDL netlist'i ile tutarlı.
- **77.4** — ◐ Belgeden doğrulandı. Pin ve bank bilgileri Digilent'in
  resmî `ZedBoard-Master.xdc` dosyasından okundu. SW7/M15 düzeltmesi
  dosyanın kendi değişiklik günlüğünde kayıtlı. Bank gerilim
  uyuşmazlığı tuzağı bana ait bir ekleme.
- **77.5** — ○ Videoya özgü + ◐ Belgeden doğrulandı. İki osilatörün
  frekansları ZedBoard Hardware User's Guide'dan; Y9 pini master
  XDC'den; 666 MHz hesabı 33,333 × 20 = 666,67 olarak doğrulandı ve
  DS190'ın -1 sınıfı için verdiği 667 MHz sınırıyla uyumlu.
- **77.6** — Videoda yok, kitaba eklendi. Senkronizör kalıbı ve sıçrama
  uyarısı benim eklediğim mühendislik notu.
- **77.7** — ○ Videoya özgü (fragman ve plan). Karşılaştırma tablosundaki
  değerlendirme bana ait.
