# Bölüm 83 — AXI4-Full Custom IP: Burst ve UART

Bölüm 82'de sayılan 25 ek sinyalin somutlaştığı ders. Tasarım bir UART
vericisi: işlemci veriyi **burst** halinde IP'nin içindeki belleğe
yazabiliyor, IP de o veriyi bayt bayt seri hatta yolluyor.

Tasarımın tamamı ders deposunun `ders9` klasöründe, hocanın UVVM
testbench'i ise ayrı bir depodadır
(`apis_anatolia/website/axifull_uvvm/tb_axifull.vhd`). Testbench'in
adımları ve GHDL ile çalıştırıldığında ortaya çıkan bir başlangıç değeri
sorunu 83.6 ve 83.7'de ele alınır.

> **Ad notu.** IP'nin depodaki adı `uart_axifull`'dur; dosya adları da bu
> adla başlar.

## 83.1 Neden bu ders var: bir boşluk doldurma iddiası

Hocanın belirttiği gerekçe: internette AXI4-Lite ile ilgili epey örnek
var, ama AXI4-Full için, en azından tasarımı yaptığı dönemde, örnek
bulamamış. Bu yüzden iskeleti kendisi değiştirmiş; kodu GitHub'da, yazılı
anlatımını da kişisel sitesinde paylaşmış. AXI4-Lite tarafında yararlandığı
kaynak olarak Adam Taylor'ın *MicroZed Chronicles* yazılarını öneriyor.

Bu, hocanın kendi gözlemidir.

## 83.2 Mimari: iki arayüz, tek IP

Bölüm 82.7'de "kontrol Lite'tan, veri Full'den" kalıbı sinyal
listelerinden görülmüştü. Burada o kalıp somut bir tasarıma uygulanıyor:

| Arayüz | Tür | Sinyal | İş |
|---|---|---|---|
| `s00_axi` | AXI4-Lite | 21 | Veri uzunluğu ve başlat komutu |
| `s01_axi` | AXI4-Full | 46 | Gönderilecek verinin kendisi (burst destekler) |

Veri akışı:

```
işlemci --veri-->  [AXI4-Full] --> IP içi bellek
                                       |
                                   (2. port)
                                       ↓
işlemci --komut--> [AXI4-Lite] --> uart_tx --> tx_o (seri hat)
```

Tasarımın özü **iki portlu bellek**tir (dual-port RAM): iskeletin kendi belleği zaten
AXI tarafından yazılıyor; hoca o belleğe **ikinci bir okuma yolu**
ekleyip UART modülünü oradan besliyor. Bu okuma yolu kodda tek satırdır:

```vhdl
mba_data_out <= byte_ram(to_integer(unsigned(mba_mem_address)));
```

İskelette AXI okuması ve yazması tek adresi (`mem_address`) paylaşır;
hocanın eklediği bu satır belleğe ikinci bir okuma yolu açar. Okunan
değer ardından saatli bir yazmaca alındığı için sentezleyici bu belleği
(4 × 256 bayt = 1 KB) blok RAM'a yerleştirebilir; bu durumda ikinci okuma
yolu blok RAM'ın ikinci portunu kullanır (Bölüm 75.2). Kesin sonuç sentez
raporundan görülür.

## 83.3 Kontrol yazmaçları: bir komut kalıbı

Lite tarafındaki kullanıcı mantığı kısa ama öğretici:

```vhdl
if rising_edge(S_AXI_ACLK) then
    slv_reg1_prev <= slv_reg1;
    sent_trig_o   <= '0';
    if (slv_reg1_prev = x"00000000" and slv_reg1 = x"000000BA") then
        data_length_o <= slv_reg0(9 downto 0);
        sent_trig_o   <= '1';
    end if;
end if;
```

Kullanım protokolü (gönderilecek veri önceden `s01_axi` üzerinden IP
belleğine yazılmış olmalıdır):

| Adım | Yazmaç | Değer | Etki |
|---|---|---|---|
| 1 | `slv_reg0` (`+0x00`) | uzunluk | Kaç bayt gönderilecek (10 bit, 1–1.023; 0 yazılırsa 1.024 bayt gider) |
| 2 | `slv_reg1` (`+0x04`) | `0x00000000` | Tetiği kur (yalnızca `slv_reg1` 0 değilse gerekir; reset sonrası 0'dır) |
| 3 | `slv_reg1` (`+0x04`) | `0x000000BA` | **Gönder** |

Üç ayrıntı dikkat çekiyor:

- **Kenar tetikleme.** Koşul `slv_reg1`'in *değeri* değil, `0x00`'dan
  `0xBA`'ya *geçişi*. Aynı değeri iki kez yazmak ikinci bir gönderim
  başlatmaz; önce sıfırlamak gerekir. Bu, yazmaç düzeyinde kenar
  yakalamadır: önceki değer `slv_reg1_prev` içinde saklanır ve yeni
  değerle karşılaştırılır.
- **Sihirli sayı.** `0xBA` keyfî bir imza. Yanlışlıkla yazılan bir
  değerin gönderim başlatmasını zorlaştırıyor.
- **`sent_trig_o` her çevrim sıfırlanıyor**, yani çıkan şey tek çevrimlik
  bir darbe (pulse), seviye değil.

## 83.4 Hoca ne kadarını yazdı?

Bu dersin dosyalarında güzel bir belgeleme alışkanlığı var: hoca kendi
eklediği her bloğu `-- MBA START` ve `-- MBA END` yorumlarıyla
işaretlemiş. Bu sayede şablon ile kendi katkısı ayrıştırılabiliyor:

| Dosya | Toplam satır | MBA işaretli | Oran |
|---|---|---|---|
| `uart_axifull_v1_0.vhd` | 335 | 37 | %11,0 |
| `uart_axifull_v1_0_S00_AXI.vhd` (Lite) | 412 | 22 | %5,3 |
| `uart_axifull_v1_0_S01_AXI.vhd` (Full) | 653 | 109 | %16,7 |
| `uart_tx.vhd` | 113 | — (tamamı kendi modülü) | %100 |
| **Toplam** | **1.513** | **168 + 113** | **~%18,6** |

Bölüm 82.8'deki "tekerleği yeniden icat etmeyin" öğüdü burada da geçerli,
ama oran değişmiş: Bölüm 80'de kullanıcı mantığı %0,6 idi (517 satırda 3),
burada %18,6. Yine de satırların yaklaşık beşte dördü şablondan geliyor.

## 83.5 Kart testi neden yapılamadı

Hoca, bu tasarımı ZedBoard üzerinde test edemediğini belirtiyor; çünkü
kart üzerindeki UART entegresi doğrudan **PS'nin MIO pinlerine** bağlı.
PL tarafından üretilen bir TX sinyali oraya ulaşamıyor. Bunu geç fark
ettiğini ve tasarımı kart yerine UVVM testbench'iyle simülasyonda
sınadığını söylüyor.

Bu tespit Bölüm 78.2'de doğrulanan satırla birebir örtüşüyor:

```
CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49}
```

UART1, MIO 48–49'da. MIO pinleri PS'ye aittir ve PL'den sürülemez
(Bölüm 76.6). ZedBoard'un kullanım kılavuzundaki çevre birimi listesinde
de PL tarafına bağlı bir seri port yok.

Çıkış yolunu hoca da söylüyor: TX sinyalini bir Pmod başlığından dışarı
alıp 3,3 V mantık düzeyinde çalışan harici bir USB-seri çevirici kullanmak
(ZedBoard'daki beş Pmod'dan JA–JD PL tarafına bağlıdır; JE ise PS'nin MIO
pinlerindedir ve bu iş için kullanılamaz, Bölüm 75.4). Elinde böyle bir
çevirici olmadığı için satın almak yerine simülasyonla yetiniyor. Buradan
çıkan genel ders şudur: tasarıma başlamadan önce kartın şeması okunmalıdır.
Bu tür kısıtlar sentezde görünmez; belgeler baştan okunmazsa geç bir aşamada
fark edilir.

Hocanın bu noktadaki öğüdü ise kart sahibi olmayanlaradır: FPGA kartları
pahalı, simülasyon ücretsizdir. Kart alınana kadar doğrulama öğrenilmelidir;
hocaya göre doğrulama kodu yazmak tasarım yapmaktan daha zor ve daha
öğreticidir.

## 83.6 Testbench'i çalıştırma: başlangıç değeri sorunu

Videodaki UVVM testbench'i ders deposunda değil, ayrı bir depodadır:
`apis_anatolia/website/axifull_uvvm/tb_axifull.vhd`, 485 satır. Üç BFM
kullanıyor: `axilite_bfm_pkg`, `axi_bfm_pkg` ve `uart_bfm_pkg`.

Tasarım GHDL 4.1.0 ile çalıştırıldığında simülasyon daha sıfırıncı anda
şu sınır denetimi hatasıyla duruyor:

```
ghdl:error: bound check failure at
    uart_axifull_v1_0_S01_AXI.vhd:286
```

Sorunun kaynağı, Vivado şablonundan gelen 286. satırdır:

```vhdl
aw_wrap_en <= '1' when (((axi_awaddr AND
    std_logic_vector(to_unsigned(aw_wrap_size, C_S_AXI_ADDR_WIDTH)))
  XOR std_logic_vector(to_unsigned(aw_wrap_size, C_S_AXI_ADDR_WIDTH)))
  = low) else '0';
```

`aw_wrap_size` şöyle tanımlanmış:

```vhdl
signal aw_wrap_size : integer;      -- baslangic degeri YOK
```

VHDL'de başlangıç değeri verilmemiş bir `integer` sinyal `integer'left`
ile, yani 32 bitlik tamsayı kullanan araçlarda **−2.147.483.648** ile
başlar. Simülasyonun sıfırıncı anında, `aw_wrap_size` sinyaline değer
veren eşzamanlı atama henüz etkisini göstermeden `aw_wrap_en` ifadesi de
bir kez değerlendirilir ve `to_unsigned(-2147483648, 10)` çağrısı sınır
ihlaline yol açar. `to_unsigned`'ın ilk parametresi `natural` türündedir,
yani 0'dan küçük değer kabul etmez; ihlal buradan doğar.

Okuma kanalındaki `ar_wrap_size` sinyali de başlangıç değeri verilmeden
tanımlanmıştır ve `ar_wrap_en` ifadesinde aynı kalıpla kullanılır; bu
yüzden iki sinyale de başlangıç değeri verilir.

**Düzeltme iki satır:**

```vhdl
signal aw_wrap_size : integer := 0;
signal ar_wrap_size : integer := 0;
```

Bu düzeltmeyle sınır ihlali ortadan kalkıyor ve simülasyon sonuna kadar
çalışıyor.

> Bu, şablon kodundaki bir başlangıç değeri eksikliğidir. `to_unsigned`'ın
> ilk parametresi `natural` türündedir; negatif değer VHDL'de aralık
> hatasıdır. Çalışma anı aralık denetiminin kapalı olduğu bir simülatörde
> ya da ayarda sorun görünmeyebilir; örneğin XSIM'de bu denetim
> `xelab -rangecheck` ile açılır. Başlangıç değeri vermek bu riski giderir.

## 83.7 Testbench ne yapıyor ve sonuç

Bu alt bölümdeki çıktılar, 83.6'daki düzeltme uygulanıp testbench GHDL ile
çalıştırılarak alınmıştır (Ek H.2); ayrıntılı iletilerin görünmesi için
testbench'teki `disable_log_msg` çağrısı devre dışı bırakılmıştır. İleti
satırlarının başındaki zaman ve kimlik alanları burada gösterilmez.

Hocanın testbench'indeki işlem dizisi şöyledir:

**1. AXI4-Full portundan yazma (tek vuruşluk).** 256 baytlık artan bir
dizi (`0x00, 0x01, 0x02, …`) IP'nin belleğine yazılıyor:

```
axi_write(A:x"000", (x"03020100"))=> completed.
axi_write(A:x"004", (x"07060504"))=> completed.
axi_write(A:x"008", (x"0B0A0908"))=> completed.
...
```

Her `axi_write` 32 bit, yani dört bayt taşır; bu yüzden adres 4'er artar.
En düşük adresteki bayt, sözcüğün en düşük anlamlı baytıdır:
`x"03020100"` yazıldığında `0x000` adresine `0x00` gider. IP burst
destekler; ancak bu testbench uzunluğu 1'den büyük burst ve AXI okuması
yapmaz.

**2. Kontrol (AXI4-Lite portundan).** Bölüm 83.3'teki protokol:

```
axilite_write(A:x"0", x"00000100")=> completed.    -- uzunluk = 256
axilite_write(A:x"4", x"000000BA")=> completed.    -- gonder
```

`0x100` = 256, yani yazılan bayt sayısı. Reset sonrası `slv_reg1` 0
olduğundan ilk gönderimde sıfırlama adımı gerekmez; testbench `0x0`
değerini her gönderimden sonra yazar ve böylece sonraki tetiği hazırlar.

**3. UART çıkışının doğrulanması.** Testbench seri hattı dinleyip her
baytı sırayla bekliyor:

```
uart_expect(x"00")=> OK, received data = x"00"
uart_expect(x"01")=> OK, received data = x"1"
uart_expect(x"02")=> OK, received data = x"2"
...
```

Testbench ardından 8 baytlık ikinci bir paket gönderir
(F1 21 03 BA BD A5 29 31): 2 AXI4-Full yazması ve 8 `uart_expect`. Toplam
64 + 2 = 66 yazma ve 256 + 8 = 264 bayt eder. Her turda üç AXI4-Lite
yazması vardır (uzunluk, `0xBA`, ardından `0x0`); iki turda 6 eder.

Toplam sonuç:

| İşlem | Sayı |
|---|---|
| AXI4-Full yazma (tek vuruşluk) | 66 |
| AXI4-Lite kontrol yazma | 6 |
| **Başarılı `uart_expect`** | **264** |
| Başarısız `uart_expect` | **0** |
| UVVM `ERROR` / `FAILURE` | **0 / 0** |

Son satır (devamında, zaman damgasının yuvarlanmasıyla ilgili bir
`TB_WARNING` anılır):

```
>> Simulation SUCCESS: No mismatch between counted and expected serious alerts, ...
```

264 baytın tamamı doğru sırada ve doğru değerle alındı; benzetim zamanı
25,3 ms.

**Testbench'in bakmadığı yer: burst.** Hocanın testbench'i burst ve AXI
okuması yapmadığı için, bu kitap için ayrı bir testbench yazıldı. FIXED,
INCR ve WRAP türlerinde, 1–16 vuruşluk, rastgele bayt maskeli ve rastgele
beklemeli 1.200 burst'te (9.695 vuruş) okunan her veri beklenenle
aynı çıktı. 16 vuruşluk bir yazma 20, okuma 33 çevrim sürüyor: bu
tasarımda okuma, vuruş başına iki çevrim ister.

**Baud hızı hesabı.** Simülasyonda ardışık iki baytın başlangıçları
arasındaki süre (bayt periyodu) 95,50 µs'dir. Tasarımın generic'leri `c_clkfreq = 100_000_000`,
`c_baudrate = 115_200`, `c_stopbit = 2`:

```
bölen        = 100.000.000 / 115.200 ≈ 868 çevrim/bit
bir bit      = 868 × 10 ns = 8,68 µs
1 start + 8 veri + 2 stop = 11 bit
toplam       = 11 × 8,68 = 95,48 µs      (+ S_IDLE'daki 2 çevrim = 9.550 çevrim = 95,50 µs)
```

Aradaki 20 ns, durum makinesinin her bayttan önce S_IDLE'da geçirdiği
2 çevrimdir (2 × 10 ns).

## 83.8 Adresler

Block design'da IP'nin iki portu ayrı adres alır:

| Port | Adres | Bölge |
|---|---|---|
| `s00_axi` (Lite) | `0x43C1_0000` | GP0 penceresi |
| `s01_axi` (Full) | `0x7A00_0000` | GP0 penceresi |

İkisi de Bölüm 76.3'teki `0x4000_0000`–`0x7FFF_FFFF` aralığında.

Bu adresler videoda görülen değerlerdir. Adresler Vivado'nun Address
Editor penceresinde atanır ve projeden projeye değişebilir; yazılımda
ilgili projedeki değer kullanılmalıdır.

## 83.9 Sıradaki: boot

Custom IP tasarımı konusu bu dersle kapanıyor. Sıradaki ders donanımdan
çıkıp Zynq'in yazılım tarafına, **boot aşamalarına, BootROM ve FSBL'ye**
geçiyor.

Bölüm 76.7'de bu zincir DS190'dan özetlenmişti: mod pinleri okunur,
BootROM çalışır, FSBL OCM'ye kopyalanır, PL'yi yazılım yapılandırır.
Bölüm 84 bunu ayrıntılandırır.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 9. dersine dayanır; kod:
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders9 klasörü,
testbench: github.com/mbaykenar/apis_anatolia deposu. ✔ Kodla doğrulandı: kontrol mantığı,
ikinci okuma yolu, satır sayıları. ✔ Çalıştırılarak doğrulandı (GHDL,
UVVM): sınır hatası ve düzeltmesi, testbench sonuçları, bayt periyodu,
burst sınaması. ◐ Belgeden
doğrulandı: UART1'in MIO 48–49 bağlantısı, GP0 adres aralığı. ○ Videoya
özgü: IP adresleri, kart testinin yapılamaması, kaynak azlığı gözlemi.*
