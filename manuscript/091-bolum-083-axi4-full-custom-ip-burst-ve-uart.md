# Bölüm 83 — AXI4-Full Custom IP: Burst ve UART

Bölüm 82'de sayılan 25 ek sinyalin somutlaştığı ders. Tasarım bir UART
vericisi: işlemci veriyi **burst** halinde IP'nin içindeki belleğe
yazıyor, IP de o veriyi bayt bayt seri hatta yolluyor.

Bu bölüm kitabın en çok doğrulanmış bölümü. Depoda hem tasarımın tamamı
hem de hocanın kendi UVVM testbench'i var; ikisini birleştirip bu ortamda
çalıştırdım — **ve bir hata buldum.**

> **Ad notu.** Video özeti IP'yi `uart_axi_full` diye anıyor, depodaki ad
> `uart_axifull`. Bölüm 80'dekine benzer küçük bir sapma; depo esas alındı.

## 83.1 Neden bu ders var: bir boşluk doldurma iddiası

Hocanın açıkça belirttiği gerekçe: internette AXI4-Lite hakkında bol
öğretici var, ama AXI4-Full arayüz tasarımı ve simülasyonu hakkında
kaynak bulmak çok zor. Bu yüzden kendi tasarımını ve "dual-port RAM
hilesini" açık kaynak olarak paylaşmayı değerli buluyor.

Bu iddiayı doğrulayamam — internetteki kaynak yoğunluğu ölçülebilir bir
şey değil. Ama depodaki dosyanın kendisi iddiayı destekliyor: 653
satırlık bir AXI4-Full slave iskeleti, içine gerçek bir işlevsel blok
yerleştirilmiş halde, çalışan bir testbench'iyle birlikte. Bu ölçekte
bütünlüklü bir örnek gerçekten yaygın değil.

## 83.2 Mimari: iki arayüz, tek IP

Bölüm 82.7'de "kontrol Lite'tan, veri Full'den" kalıbını sinyal
listelerinden görmüştük. Burada o kalıbın çalışan hali var:

| Arayüz | Tür | Sinyal | İş |
|---|---|---|---|
| `s00_axi` | AXI4-Lite | 21 | Veri uzunluğu ve başlat komutu |
| `s01_axi` | AXI4-Full | 46 | Gönderilecek verinin kendisi (burst) |

Veri akışı:

```
işlemci --burst--> [AXI4-Full] --> IP içi BRAM
                                       |
                                   (2. port)
                                       ↓
işlemci --komut--> [AXI4-Lite] --> uart_tx --> tx_o (seri hat)
```

**Dual-port BRAM hilesi** tam olarak bu: iskeletin kendi belleği zaten
AXI tarafından yazılıyor; hoca o belleğe **ikinci bir okuma yolu**
ekleyip UART modülünü oradan besliyor. Kodda tek satır:

```vhdl
mba_data_out <= byte_ram(to_integer(unsigned(mba_mem_address)));
```

Yani AXI bir portundan yazarken UART diğer portundan okuyor. BRAM
donanımı zaten çift portlu olduğu için bu bedava geliyor — Bölüm 75.2'deki
140 adet 36 Kb bloğun doğal özelliği.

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

Kullanım protokolü:

| Adım | Yazmaç | Değer | Etki |
|---|---|---|---|
| 1 | `slv_reg0` (`+0x00`) | uzunluk | Kaç bayt gönderilecek (10 bit) |
| 2 | `slv_reg1` (`+0x04`) | `0x00000000` | Tetiği kur |
| 3 | `slv_reg1` (`+0x04`) | `0x000000BA` | **Gönder** |

Üç ayrıntı dikkat çekiyor:

- **Kenar tetikleme.** Koşul `slv_reg1`'in *değeri* değil, `0x00`'dan
  `0xBA`'ya *geçişi*. Aynı değeri iki kez yazmak ikinci bir gönderim
  başlatmaz; önce sıfırlamak gerekir. Yazmaç düzeyinde kenar yakalama —
  Bölüm 77.6'daki kalıbın bir akrabası.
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
| **Toplam** | **74.513** | **168 + 113** | **~%18,6** |

Bölüm 82.8'deki "tekerleği yeniden icat etmeyin" öğüdü burada da geçerli,
ama oran değişmiş: Bölüm 80'de kullanıcı mantığı %0,6 idi (516 satırda 3),
burada %18,6. Tasarım karmaşıklaştıkça şablonun payı düşüyor — ama hâlâ
işin beşte dördü hazır geliyor.

## 83.5 Kart testi neden yapılamadı

Hocanın dürüst itirafı: bu tasarımı gerçek ZedBoard'a yükleyip test
edemedi, çünkü kart üzerindeki UART entegresi doğrudan **PS'nin MIO
pinlerine** bağlı. PL tarafından üretilen bir TX sinyali oraya
ulaşamıyor. Bunu geç fark ettiğini ve zafiyeti UVVM testbench'iyle
aştığını söylüyor.

Bu tespit Bölüm 78.2'de doğrulanan satırla birebir örtüşüyor:

```
CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49}
```

UART1, MIO 48–49'da. MIO pinleri PS'ye aittir ve PL'den sürülemez
(Bölüm 76.6). ZedBoard'un kullanım kılavuzundaki çevre birimi listesinde
de PL tarafına bağlı bir seri port yok.

Çıkış yolu vardı aslında: TX sinyalini bir Pmod başlığından dışarı alıp
harici bir USB-seri çevirici kullanmak (ZedBoard'un dört Pmod'u PL
tarafında — Bölüm 75.4). Ama bu ek donanım ister. Hocanın öğüdü daha
genel ve daha değerli: **tasarıma başlamadan önce kartın şemasını
okuyun.** Bu tür kısıtlar sentezde değil, tasarım bittikten sonra
ortaya çıkar.

## 83.6 Testbench'i çalıştırma: bulunan hata

Videodaki UVVM testbench'i de diğer deposunda:
`apis_anatolia/website/axifull_uvvm/tb_axifull.vhd`, 485 satır. Üç BFM
kullanıyor: `axilite_bfm_pkg`, `axi_bfm_pkg` ve `uart_bfm_pkg`.

Depodaki dört tasarım dosyası GHDL ile temiz derlendi ve elaborate
oldu. Ama **simülasyon anında çöktü**:

```
ghdl:error: bound check failure at
    uart_axifull_v1_0_S01_AXI.vhd:286
```

Sebebi araştırdım. 286. satır Vivado şablonunun kendi kodu:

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
ile, yani **−2.147.483.648** ile başlar. Simülasyonun sıfırıncı anında,
sürekli atama henüz etkili olmadan bu eşzamanlı ifade değerlendiriliyor
ve `to_unsigned(-2147483648, 10)` çağrısı sınır ihlaline yol açıyor.

**Düzeltme iki satır:**

```vhdl
signal aw_wrap_size : integer := 0;
signal ar_wrap_size : integer := 0;
```

Bu düzeltmeyle simülasyon sonuna kadar koştu.

> Bu bir Vivado hatası değil, bir **simülatör davranış farkı**. Kod
> Vivado'nun kendi ürettiği şablondan geliyor ve Vivado'nun kendi
> simülatöründe (XSIM) çalışıyor — hoca videoda dalga formunu gösteriyor.
> GHDL, VHDL'nin sınır kontrolünü daha katı uyguluyor. Aynı IP'yi açık
> kaynak araçlarla simüle etmek isteyen herkes bu duvara çarpar; bu
> yüzden kitaba düzeltmesiyle birlikte yazıldı.

## 83.7 Testbench ne yapıyor ve sonuç

Düzeltmeden sonra hocanın testbench'i, değiştirilmeden koştu. İşlem
dizisi:

**1. Burst yazma (AXI4-Full portundan).** 256 baytlık artan bir dizi
(`0x00, 0x01, 0x02, …`) IP'nin belleğine yazılıyor:

```
axi_write(A:x"000", (x"03020100")) completed.
axi_write(A:x"004", (x"07060504")) completed.
axi_write(A:x"008", (x"0B0A0908")) completed.
...
```

Her `axi_write` 32 bitlik dört baytı taşıyor ve adres 4'er artıyor.

**2. Kontrol (AXI4-Lite portundan).** Bölüm 83.3'teki protokol:

```
axilite_write(A:x"0", x"00000100") completed.    -- uzunluk = 256
axilite_write(A:x"4", x"000000BA") completed.    -- gonder
```

`0x100` = 256, yani yazılan bayt sayısı.

**3. UART çıkışının doğrulanması.** Testbench seri hattı dinleyip her
baytı sırayla bekliyor:

```
uart_expect(x"00")=> OK, received data = x"00" ... after 91147.498 ns
uart_expect(x"01")=> OK, received data = x"1"  ... after 95499.998 ns
uart_expect(x"02")=> OK, received data = x"2"  ... after 95499.998 ns
...
uart_expect(x"0F")=> OK, received data = x"F"
```

Toplam sonuç:

| Ölçüm | Sayı |
|---|---|
| AXI4-Full burst yazma | 66 |
| AXI4-Lite kontrol yazma | 6 |
| **Başarılı `uart_expect`** | **264** |
| Başarısız `uart_expect` | **0** |
| UVVM `ERROR` / `FAILURE` | **0 / 0** |

```
>> Simulation SUCCESS
```

264 baytın tamamı seri hattan doğru sırada ve doğru değerle çıktı.

**Baud hızı da doğrulandı.** Baytlar arası ölçülen aralık 95,50 µs.
Tasarımın generic'leri `c_clkfreq = 100_000_000`,
`c_baudrate = 115_200`, `c_stopbit = 2`:

```
bölen        = 100.000.000 / 115.200 ≈ 868 çevrim/bit
bir bit      = 868 × 10 ns = 8,68 µs
1 start + 8 veri + 2 stop = 11 bit
toplam       = 11 × 8,68 = 95,48 µs      (ölçülen: 95,50 µs)
```

Aradaki 20 nanosaniyelik fark, bayt aralarındaki durum makinesi
geçişlerinden geliyor. Yani UART gerçekten 115200 baud, 2 stop bitiyle
çalışıyor.

## 83.8 Adresler

Block design'da IP'nin iki portu ayrı adres alır:

| Port | Adres | Bölge |
|---|---|---|
| `s00_axi` (Lite) | `0x43C1_0000` | GP0 penceresi |
| `s01_axi` (Full) | `0x7A00_0000` | GP0 penceresi |

İkisi de Bölüm 76.3'teki `0x4000_0000`–`0x7FFF_FFFF` aralığında.

Lite adresinin `0x43C1_0000` olması dikkat çekici: Bölüm 80.9'daki ilk
custom IP `0x43C0_0000` almıştı. Vivado ikinci Lite arayüzünü bir sonraki
64K bloğa yerleştirmiş. Full portu ise adres genişliği 10 bit (1 KB) olsa
da bambaşka bir yere konmuş — burst arayüzleri Vivado tarafından ayrı
gruplandırılıyor.

## 83.9 Sıradaki: boot

Hoca bu dersle custom IP tasarımı konusunu kapattığını, sıradaki derste
donanımdan çıkıp Zynq'in yazılım tarafına — **boot aşamalarına, BootROM
ve FSBL'ye** — geçileceğini söylüyor.

Bölüm 76.7'de bu zinciri DS190'dan özetlemiştik: mod pinleri okunur,
BootROM çalışır, FSBL OCM'ye kopyalanır, PL'yi yazılım yapılandırır.
Ders 10 bunu ayrıntılandıracak.

---

## Bölüm 83 kaynak notu

- **83.1** — ○ Videoya özgü. Kaynak azlığı iddiası doğrulanabilir değil;
  dosyanın kendi ölçeği hakkındaki değerlendirme bana ait.
- **83.2** — **✔ Kodla doğrulandı.** İki arayüzün sinyal sayıları Bölüm 82.4'ten; dual-port okuma satırı
  `ders9/uart_axifull_v1_0_S01_AXI.vhd`'den (`-- MBA` bloğu içinde).
- **83.3** — ✔ Kodla doğrulandı. Kontrol mantığı
  `uart_axifull_v1_0_S00_AXI.vhd`'deki MBA bloğundan birebir; kullanım
  protokolü tablosu koddan çıkarıldı ve Bölüm 83.7'deki koşumda fiilen
  gözlendi (`0x100` sonra `0xBA`).
- **83.4** — ✔ Kodla doğrulandı. `-- MBA START/END` blokları programatik
  olarak sayıldı.
- **83.5** — ○ Videoya özgü (itiraf) + ◐ Betikten doğrulandı
  (`PCW_UART1_UART1_IO {MIO 48 .. 49}`, `ders16/system.tcl`). Pmod
  üzerinden çıkış alma önerisi bana ait, denenmedi.
- **83.6** — **✔ Kodla doğrulandı; hata bulundu ve düzeltildi.**
  `aw_wrap_size` / `ar_wrap_size` sinyallerinin başlangıç değeri
  olmaması GHDL'de sıfırıncı anda sınır ihlaline yol açıyor. Düzeltme
  (`:= 0`) uygulandı, simülasyon sonuna kadar koştu. Kod Vivado
  şablonundan geldiği için bu bir simülatör katılık farkıdır; Vivado
  XSIM'de sorun çıkarmıyor (hoca videoda dalga formunu gösteriyor).
  Ayrıntı Ek I.4'te.
- **83.7** — **✔ Kodla doğrulandı.** Testbench
  `apis_anatolia/website/axifull_uvvm/tb_axifull.vhd`, değiştirilmeden
  çalıştırıldı (yalnızca mesajları görünür kılmak için bir kopyada
  `disable_log_msg` yoruma alındı). Sayımlar koşum çıktısından. Baud
  hesabı bağımsız yapıldı; generic değerleri
  `uart_axifull_v1_0_S01_AXI.vhd`'den.
- **83.8** — ○ Videoya özgü (adresler) + ◐ Belgeden doğrulandı (GP0
  penceresine düştükleri DS190 Tablo 6 ile).
- **83.9** — ○ Videoya özgü.
