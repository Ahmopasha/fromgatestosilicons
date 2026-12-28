# Bölüm 77 — Aşama 1: İşlemcisiz Tasarım (Saf PL)

Bölüm 76.9'da anlatılan üç aşamalı planın ilki. ZedBoard'un 8 anahtarı 8
LED'i sürecek, ama **ARM işlemcisi için hiçbir yazılım yazılmayacak, PS
yapılandırılmayacak.** Ne block design var, ne IP Integrator, ne C kodu.
Zynq bu derste sıradan bir FPGA gibi kullanılıyor.

Bu, serinin kolay derslerinden biri, ama önemli bir kavramsal noktayı
kuruyor: Zynq'te PL'yi kullanmak için PS'yi kullanmak zorunlu değildir;
bitstream JTAG'dan yüklendiğinde PL, PS yapılandırılmadan da çalışır
(77.5).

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
> yalnızca ders6, 9, 14, 15, 16, 17 ve 18 için yayımlanmış. Yukarıdaki
> kod videodaki tariften **yeniden kurulmuş** bir sürümdür, hocanın
> orijinal dosyası değildir; port adları ve yapı videodaki tarife uyar.
> Burada yalnızca süreç bloğu gösterilmiştir; tam dosya ve testbench
> Ek I'dedir (Bölüm 77 başlığı altında).

## 77.2 Asıl mesele: neden saat sinyali var?

Bu tasarımın işlevi için saate **gerek yok.** `led_o <= switch_i;`
diye tek satır yazılsa, anahtarlar LED'lere kabloyla bağlanır ve
görünürde aynı şey olur.

Hoca saati bilinçli olarak koyuyor ve gerekçesini de söylüyor:
sentezleyiciyi flip-flop kullanmaya zorlamak. Bu gerekçe iki sürümün
sentez sonucu karşılaştırılarak görülebilir. Aşağıdaki netlist parçaları
GHDL 4.1.0'ın sentez çıktısındandır (`ghdl --synth`; kod ve testbench
Ek I'de, Bölüm 77 başlığı altında).

**Senkron sürüm** — sentezleyici bir yazmaç çıkarsıyor:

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

`n6_q` adı kaynakta geçmez; sentezleyici, `rising_edge(clk)` içindeki
atamadan 8 bitlik bir yazmaç **çıkarsar** ve ona böyle bir ad verir.
`wrap_` önekli adlar modülün kendi portlarına karşılık gelir (`clk`,
`switch_i`, `led_o`). Bu adlar ve `n6_q`, netlist'i üreten araca
özgüdür; Vivado'da aynı yazmacın `led_o_reg` gibi bir adla görünmesi
beklenir.

**Kombinasyonel sürüm** — hiçbir yazmaç yok:

```
wrap_led_o <= wrap_switch_i;
```

Doğrudan tel. Ara sinyal bile üretilmiyor.

Fark simülasyonda da görünür. İki sürüm aynı testbench'e konup 100 MHz
saatle sürüldüğünde GHDL'in verdiği çıktı:

```
zaman     switch     led(senk)   led(komb)
 5 ns     00000001   UUUUUUUU    00000001
15 ns     10101010   00000001    10101010
25 ns     11111111   10101010    11111111
35 ns     00001111   11111111    00001111
45 ns     01010101   00001111    01010101
55 ns     00000000   01010101    00000000
```

Anahtar her yükselen kenardan 3 ns önce değişir; satırlar kenar anında,
yazmaç henüz güncellenmeden önceki değerlerle yazdırılır.

Senkron sürümün çıkışı sürekli **bir satır geride.** Anahtar değişimi
LED'e bir sonraki yükselen kenarda ulaşıyor. İlk satırdaki `UUUUUUUU`
simülasyona özgüdür: başlangıç değeri verilmemiş sinyal ilk saat
kenarına kadar "atanmamış" görünür. Gerçek FPGA'da flip-flop'lar
yapılandırma sonunda belirli bir başlangıç değeri (INIT; belirtilmemişse
genellikle 0) alır.

Gerçek kartta bu gecikme en çok bir saat çevrimi (100 MHz'de
**10 nanosaniye**) artı yol gecikmesidir — insan gözünün
göremeyeceği bir süre. Yani hocanın eklediği saat, işlevi değiştirmiyor,
**tasarımı senkron disipline sokuyor.** Buradaki flip-flop katmanı işlev
açısından "boş"tur; öğretim amacıyla konmuştur. Bu bilinçli bir
alışkanlıktır. Gerçek tasarımların çoğu senkrondur: kombinasyonel
mantığın sonuçları yazmaçlarda tutulur ve yazmaçlar arası yollar saat
periyoduna göre doğrudan analiz edilir. Kombinasyonel yollar için de
ayrıca kısıt (ör. `set_max_delay`) tanımlanabilir.

## 77.3 Kaynak kullanımı

Raporda hocanın gösterdiği rakamlar: 8 flip-flop, 17 I/O pini. Bunlara bir de
saat tamponu (BUFG) ekleniyor.

İkisi de aritmetikten doğrulanabiliyor:

| Kaynak | Hesap | Sonuç |
|---|---|---|
| Flip-flop | 8 bitlik `led_o` yazmacı | 8 |
| I/O pini | 8 anahtar + 8 LED + 1 saat | 17 |

Aynı kod, bu kitap için Vivado yerine açık kaynak araçlarla (GHDL ve
Yosys 0.33, 7 serisi hücreleriyle) sentezlendiğinde de 8 flip-flop ve
17 I/O tamponu (9 giriş, 8 çıkış) çıkıyor.

Ölçek için: Bölüm 75.2'deki tabloya göre XC7Z020'de **106.400**
flip-flop var. Bu tasarım bunun **%0,0075**'ini kullanıyor — yüz binde
7,5'i. Hoca da toplamları (53.200 LUT, 106.400 flip-flop) gösterip bunun
ciddi bir sayı olduğunu söylüyor.

Bir not: kombinasyonel sürümde flip-flop sayısı 0'dır ve `clk` portu
hiçbir yere bağlanmaz. Yosys bu port için yine de bir giriş tamponu
koyar; Vivado'da bağlı I/O sayısının 16'ya inmesi ve kullanılmayan port
için uyarı verilmesi beklenir (bu, Vivado'da denenmedi).

## 77.4 Kısıt dosyası: pinler ve banklar

Tasarımın karta bağlanması için XDC gerekir. Avnet'in hazırladığı,
Digilent deposunda yayımlanan ZedBoard master XDC dosyasından ilgili
satırlar:

| Sinyal | Pin | Bank | I/O standardı |
|---|---|---|---|
| `GCLK` (100 MHz) | Y9 | 13 | LVCMOS33 (sabit 3,3 V) |
| `SW0`–`SW6` | F22, G22, H22, F21, H19, H18, H17 | 35 | VADJ (varsayılan LVCMOS18) |
| `SW7` | M15 | 34 | VADJ (varsayılan LVCMOS18) |
| `LD0`–`LD7` | T22, T21, U22, U21, V22, W22, U19, U14 | 33 | LVCMOS33 (sabit 3,3 V) |

Master XDC'deki adlar tasarımın port adlarıyla değiştirilir: `GCLK`
yerine `clk`, `SW0`–`SW7` yerine `switch_i[0]`–`switch_i[7]`,
`LD0`–`LD7` yerine `led_o[0]`–`led_o[7]`. Hoca derste pinleri Vivado'nun
arayüzünden tek tek atıyor, zamanlama kısıtı vermiyor ve bu tasarım için
önemli olmadığını söylüyor ○. Normalde pin atamalarının yanında saat
periyodu da kısıt dosyasında bildirilir:
`create_clock -period 10.000 [get_ports clk]`. Bu kısıt olmadan Vivado
saatin periyodunu bilemez ve yolları periyoda göre analiz etmez. Bu
tasarımda yazmaçlar arası yol yoktur; anahtar → flip-flop ve flip-flop →
LED yolları yalnızca `create_clock` ile periyoda göre denetlenmez, bu
yollar ancak ayrıca giriş/çıkış gecikme kısıtları (`set_input_delay`,
`set_output_delay`) verilirse analiz edilir.

Burada kolay gözden kaçan bir ayrıntı var: **anahtarlar ile LED'ler
farklı banklarda ve farklı gerilimlerde.** Bank 33 kartta 3,3 V'a
sabitlenmiş; Bank 34 ve 35 ise VADJ besleme hattında ve ayarlanabilir —
master XDC varsayılan olarak 1,8 V kabul ediyor, kart üzerindeki J18
jumper'ı 1,8 V (varsayılan) ile 2,5 V arasında seçim yapıyor; 3,3 V
konumu bilinçli olarak boş bırakılmış, ayrıca lehimleme istiyor.

Sonuç: anahtarların I/O standardı VADJ'nin gerçek değerine uymalıdır
(varsayılan 1,8 V için `LVCMOS18`). Hoca derste standardı elle `LVCMOS33`
olarak yazıyor; bozuk altyazıdan, anahtarlar için de aynı değeri yazdığı
anlaşılıyor, ama kesin değil ○. LED'ler için `LVCMOS33` yazılıp
anahtarlar için de aynısı yazılırsa Vivado hata vermez, çünkü jumper'ın
konumunu bilemez. Sorun kartta çıkar: Bank 34 ve 35 gerçekte 1,8 V ile
beslenirken giriş eşikleri uyuşmaz ve anahtarlar yanlış okunabilir.
Vivado yalnızca aynı bankta uyumsuz VCCO (bankın I/O besleme gerilimi)
isteyen standartlar (ör. `LVCMOS33` ile `LVCMOS18`) karıştırılırsa hata
verir.

SW7'nin pini için ayrı bir not: bu pin dosyanın sonraki bir sürümünde
M15 olarak düzeltilmiştir; düzeltme dosyanın kendi notlarında
kayıtlıdır. Eski XDC kopyalarında yanlış bir değer bulunabilir. Master
XDC bu pini "Bank 35" başlığı altında listeler; Xilinx'in xc7z020clg484
paket pin dosyasına göre ise M15, Bank 34'tedir ve tabloda bu esas
alınmıştır. İki bank da VADJ hattında olduğu için I/O standardı
değişmez.

## 77.5 ZedBoard'un iki osilatörü

Hocanın bu derste verdiği donanım notu, saf PL tasarımının neden mümkün
olduğunu açıklıyor. Kartta Zynq'i besleyen **iki ayrı osilatör** var:

| Osilatör | Frekans | Nereye bağlı |
|---|---|---|
| PS osilatörü | 33,333 MHz | Zynq PS girişi |
| PL osilatörü | 100 MHz | PL'ye doğrudan, Y9 pininden |

**PS tarafı.** 33,333 MHz doğrudan kullanılmaz; PS içindeki ARM PLL bu
saati daha yüksek bir frekansa çarpar, çıkış sonra bölünür. Hocanın
işlemci saati için verdiği 666 MHz rakamının hesabı şöyledir:

```
33,333 MHz × 40 / 2 = 666,67 MHz   (net çarpan 20)
```

Bu değer, DS190'ın -1 hız sınıfı (ZedBoard'daki çipin sınıfı) için
verdiği 667 MHz işlemci saati üst sınırıyla uyumludur. Serinin depoda bulunan sonraki tasarımlarında ise değer 650 MHz'dir
(33,333 × 39 / 2; Bölüm 78.4).

**PL tarafı.** İşlemcili Zynq tasarımlarında PL saati çoğunlukla PS'den
alınır — Bölüm 76.4'teki dört `FCLK_CLK` çıkışı bunun içindir. Ama
ZedBoard'da PL'ye **bağımsız** bir 100 MHz osilatör bağlı. Bunun sonucu
şudur: **PL, PS hiç yapılandırılmadan çalışabilir**; saat için PS'ye
muhtaç değildir. Bu, bitstream JTAG'dan yüklendiğinde geçerlidir; karttan
kalıcı açılışta bitstream'i PL'ye yine PS yükler.

Bu bölümün tasarımı tam da bu imkânı kullanıyor. `FCLK_CLK0`
kullanılsaydı PS'yi yapılandırmak ve bir block design kurmak
gerekirdi — yani dersin amacı bozulurdu.

Her kart böyle değil. PL'sine ayrı osilatör konmamış Zynq kartlarında,
dışarıdan bir pinle saat verilmiyorsa, saatli bir tasarım için saat
PS'den (`FCLK_CLK`) alınır; bu da PS'nin yapılandırılmasını gerektirir.
Satın alma kararı verirken bakılacak somut bir ayrıntı.

## 77.6 Videoda değinilmeyen iki sorun: senkronizasyon ve sıçrama

Tasarım amaçlanan işi yapar ve ders için yeterlidir. Ama gerçek bir projede iki
sorun var, ikisi de bu ölçekte zararsız oldukları için görünmüyorlar.

**Metastabilite.** `switch_i` saate göre tamamen asenkron bir sinyal —
insan parmağı flip-flop'un setup ve hold sürelerinin belirlediği
pencereyi bilmez. Asenkron bir sinyali tek flip-flop ile yakalamak
metastabilite riskidir. Standart çözüm **iki ardışık flip-flop**tan
oluşan bir senkronizatör zinciridir (Bölüm 38):

```vhdl
signal sw_meta, sw_sync : std_logic_vector(7 downto 0);
attribute ASYNC_REG : string;
attribute ASYNC_REG of sw_meta, sw_sync : signal is "TRUE";
...
if rising_edge(clk) then
    sw_meta <= switch_i;      -- ilk yakalama (riskli)
    sw_sync <= sw_meta;       -- ikinci yakalama (risk çok küçülür)
    led_o   <= sw_sync;       -- çıkış yazmacı (senkronizatöre dahil değil)
end if;
```

Bu yapı metastabilite riskini sıfırlamaz, pratikte ihmal edilebilir
düzeye indirir. Burada her anahtar bağımsız bir bit olduğu için yapı bit
bit uygulanabilir; bitleri birlikte anlam taşıyan çok bitli veride tek
başına yeterli değildir (Bölüm 38). `ASYNC_REG` özniteliği Vivado'ya bu
flip-flop'ların bir senkronizatör zinciri olduğunu bildirir (Bölüm 38).
Bu sürümde anahtardan LED'e gecikme en çok üç saat çevrimi artı yol
gecikmesidir.

**Sıçrama (bounce).** Mekanik bir anahtar konum değiştirirken
milisaniyeler boyunca defalarca açılıp kapanabilir. 100 MHz'de bu, yüz
binlerce saat çevrimi boyunca gürültü demektir.

Neden burada zararsız? Çünkü çıkış bir LED. Metastabilite olasılıksal
bir sürede, çoğunlukla bir saat çevriminden çok daha kısa sürede
çözülür; LED'de oluşabilecek anlık yanlış değer gözle görülmez. Sıçrama
birkaç milisaniye sürer, göz yine görmez. Ama aynı anahtarın her
yükselen kenarı bir sayacı artırsaydı, tek bir konum değişikliğinde
sayaç birden çok kez artabilirdi — Bölüm 29'daki debounce devresinin
varlık sebebi tam olarak budur.

Bu bölüm, Bölüm 29 ve Bölüm 38'in yerini tutmaz: 77.1'deki tasarımda
anahtar okuma **gösteriliyor**, sıçramaya ve metastabiliteye karşı önlem
alınmıyor.

## 77.7 Neden bu aşama önce geliyor

Dersin sonunda hoca bir sonraki dersin fragmanını çekiyor: Vivado'da
"Create Block Design" deyip ekrana ZYNQ7 Processing System IP'sini
sürüklüyor, yanına bir AXI GPIO ekleneceğini ve aynı işin bu kez C
koduyla yapılacağını söylüyor.

İki aşama arasındaki fark, Kısım IV'ün sonraki bölümlerini izlemek için
önemlidir:

| | Aşama 1 (bu bölüm) | Aşama 2 (Bölüm 78) |
|---|---|---|
| Anahtar → LED yolu | Doğrudan tel + bit başına 1 flip-flop | Anahtar → AXI GPIO → AXI → PS → C kodu → AXI → AXI GPIO → LED |
| Gecikme | En çok bir çevrim (10 ns) + yol gecikmesi | Daha uzun; yazılım döngüsüne ve AXI erişimlerine bağlı (ölçülmedi) |
| İşlemci | Kullanılmıyor | C kodunu çalıştırıyor |
| Esneklik | Yeniden sentez gerekir | C kodu değiştirilir, yeniden derlenir |

Aşama 2, esneklik dışındaki ölçülerde daha kötü görünüyor — daha yavaş,
daha karmaşık, daha çok kaynak (8 flip-flop yerine 415 LUT ve 625
flip-flop; Bölüm 78.1). İki dersin sayılarından çıkan sonuç şudur: **bu kadar basit bir iş için işlemci kullanmak gereksizdir.**
İşlemcinin değeri, işin karmaşıklaştığı yerde ortaya çıkar — karar
verme, protokol yönetimi, ağ, dosya sistemi. Serinin ilerleyen
derslerinde bu değer görünür hale gelecek.

Öğretim yöntemi olarak sıralama şu: önce en basit çözüm gösterilir,
sonra üzerine karmaşıklık eklenir ve her eklemenin bedeli bilerek ödenir.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 3. dersine dayanır; bu ders
için depoda kod yoktur, 77.1'deki kod videodaki tariften yeniden
kurulmuştur (Ek I). ✔ Çalıştırılarak doğrulandı (GHDL, Yosys): simülasyon
tablosu, netlist, flip-flop ve I/O sayısı. ◐ Belgeden doğrulandı: pin ve bank bilgileri
(ZedBoard master XDC; SW7'nin bankı için Xilinx xc7z020clg484 paket pin
dosyası), osilatör frekansları ve VADJ seçenekleri
(ZedBoard Hardware User's Guide), flip-flop sayısı ve hız sınırı
(DS190), 650 MHz değeri (depodaki betikler). ○ Videoya özgü: modül arayüzü, sentez raporundaki rakamlar,
666 MHz değeri ve sonraki derse ilişkin plan.*
