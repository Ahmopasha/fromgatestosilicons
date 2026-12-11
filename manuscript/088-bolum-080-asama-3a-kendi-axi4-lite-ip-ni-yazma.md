# Bölüm 80 — Aşama 3a: Kendi AXI4-Lite IP'ni Yazmak

Üçlemenin son basamağının donanım ayağı. Bu kez Xilinx'in hazır IP'si
yok: sıfırdan, kendi yazmaçlarına sahip bir AXI4-Lite slave tasarlanıyor.

Serinin dönüm noktası burası. Şu ana kadar AXI hep vardı ama hep
başkasının kodunun içindeydi — Bölüm 78'de Interconnect'in, Bölüm 79'da
`xgpio.c`'nin. Kendi IP'nizi yazdığınızda AXI görünür hale gelir.

**Bu bölüm depodaki gerçek kod üzerinden yazıldı.** `ders6/` klasöründe
iki dosya var ve ikisi de GHDL 4.1.0 ile derlendi, ayrıca bu ortamda
yazdığım bir AXI4-Lite testbench ile çalıştırıldı.

> **Ad uyuşmazlığı.** Video özeti IP'nin adını `led_switch` /
> `led_switch_v1_0` olarak veriyor; depodaki dosyalar
> `mba_ledsw_v1_0.vhd` ve `mba_ledsw_v1_0_S00_AXI.vhd`. Port adları da
> farklı: özet `switch_i` diyor, kod `sw_i` kullanıyor. Bu kitapta
> **depodaki adlar** esas alındı. Muhtemelen hoca videoda bir ad kullanıp
> depoya başka adla koymuş, ya da özet kaymış — ama derlenip koşan kod
> depodaki.

## 80.1 "Create and Package New IP" ne üretiyor?

Vivado'nun sihirbazı, seçilen arayüz tipine göre çalışan bir **iskelet**
üretir. Seçimler:

| Ayar | Değer |
|---|---|
| Arayüz | AXI4, Slave, **Lite** |
| Yazmaç sayısı | 4 (32 bit) |
| Veri genişliği | 32 bit |
| Adres genişliği | 4 bit |

Ortaya iki dosya çıkıyor:

| Dosya | Satır | Görevi |
|---|---|---|
| `mba_ledsw_v1_0.vhd` | 123 | Tepe sarmalayıcı; alt modülü örnekler |
| `mba_ledsw_v1_0_S00_AXI.vhd` | 393 | AXI4-Lite protokolünün tamamı |

**393 satır.** Bu sayı bir şey söylüyor: Bölüm 79'da aynı işi yapan C
kodu dört satırdı. Aradaki fark, protokolün kendisi. Xilinx bu 393
satırı sizin için yazıyor — sihirbazın asıl değeri bu, yoksa "yeni bir
dosya oluşturmak" değil.

Kodda değiştirilmesi beklenen yerler açıkça işaretlenmiş:

```vhdl
-- Users to add ports here
sw_i  : in  std_logic_vector (7 downto 0);
led_o : out std_logic_vector (7 downto 0);
-- User ports ends
-- Do not modify the ports beyond this line
```

Bu yorum satırları ciddiye alınmalı. "Bu satırın ötesini değiştirme"
uyarısının altında AXI el sıkışma mantığı var ve orada yapılacak bir
hata, veriyolunu kilitleyip **tüm sistemi** durdurabilir.

## 80.2 Neden Lite?

Hoca AXI4'ün "Lite" türünü seçiyor ve gerekçesini veriyor: AXI4-Lite
**burst** (ardışık toplu aktarım) desteklemez, yalnızca tek tek 32 bitlik
yazmaç okuma/yazma yapar. Kontrol ve durum yazmaçları için tasarlanmış
bir alt kümedir; anahtar–LED uygulaması için fazlasıyla yeterli ve çok
daha basit.

Tercihin bedeli iskeletin boyutunda görünür. 393 satır bir AXI4-Lite
slave için normaldir; **tam AXI4** slave çok daha büyüktür. Depoda
karşılaştırma imkânı var: Ders 9'un AXI4-Full IP'si
(`ders9/uart_axifull_v1_0_S01_AXI.vhd`) **652 satır** — aynı işi yapan
protokol katmanı, burst desteği eklendiği için %66 daha uzun.

## 80.3 AXI4-Lite'ın beş kanalı

Tepe modülün port listesinde 21 ayrı AXI sinyali var. Rastgele değiller;
beş bağımsız kanala ayrılıyorlar:

| Kanal | Sinyaller | İş |
|---|---|---|
| Yazma adresi (AW) | `awaddr`, `awprot`, `awvalid`, `awready` | "Şu adrese yazacağım" |
| Yazma verisi (W) | `wdata`, `wstrb`, `wvalid`, `wready` | "Yazılacak veri bu" |
| Yazma yanıtı (B) | `bresp`, `bvalid`, `bready` | "Yazma tamam / hata" |
| Okuma adresi (AR) | `araddr`, `arprot`, `arvalid`, `arready` | "Şu adresi oku" |
| Okuma verisi (R) | `rdata`, `rresp`, `rvalid`, `rready` | "İşte veri" |

Artı `aclk` ve `aresetn`. Toplam 21.

Her kanalda aynı ikili var: **`valid` ve `ready`**. Kaynak "verim hazır"
der (`valid`), hedef "alabilirim" der (`ready`); ikisi aynı saat
kenarında birlikte '1' olduğunda aktarım gerçekleşir. AXI'nin tamamı bu
tek kuralın üzerine kuruludur.

Yazma ve okumanın **ayrı** kanallar olması da tesadüf değil: aynı anda
hem okuma hem yazma yürüyebilir. Ders 8 bu yapıyı ayrıntılı işleyecek.

Bir ayrıntı `wstrb`: 32 bitin hangi baytlarının yazılacağını seçen 4
bitlik maske. İskelet kodu bunu ciddiye alıyor, bayt bayt döngüyle
uyguluyor:

```vhdl
for byte_index in 0 to (C_S_AXI_DATA_WIDTH/8-1) loop
  if ( S_AXI_WSTRB(byte_index) = '1' ) then
    slv_reg1(byte_index*8+7 downto byte_index*8)
        <= S_AXI_WDATA(byte_index*8+7 downto byte_index*8);
  end if;
end loop;
```

Yani C'de `*(char*)addr = 0x12` yazsanız yalnızca ilgili bayt değişir,
yazmacın geri kalanı korunur.

## 80.4 Adres çözme: 4 bit nasıl 4 yazmaca dönüşüyor?

`C_S00_AXI_ADDR_WIDTH = 4`, yani 16 baytlık bir pencere. İskeletin
hesabı:

```vhdl
constant ADDR_LSB          : integer := (C_S_AXI_DATA_WIDTH/32) + 1;  -- = 2
constant OPT_MEM_ADDR_BITS : integer := 1;
...
loc_addr := axi_awaddr(ADDR_LSB + OPT_MEM_ADDR_BITS downto ADDR_LSB);  -- (3 downto 2)
```

`ADDR_LSB = 2` çünkü yazmaçlar 32 bitlik, yani 4 baytlık; adresin alt
iki biti bayt içi konumu gösterir ve yazmaç seçiminde kullanılmaz.
Geriye `axi_awaddr(3 downto 2)` kalır — iki bit, dört yazmaç:

| `loc_addr` | Yazmaç | Bayt ofseti |
|---|---|---|
| `00` | `slv_reg0` | `0x00` |
| `01` | `slv_reg1` | `0x04` |
| `10` | `slv_reg2` | `0x08` |
| `11` | `slv_reg3` | `0x0C` |

Aynı `case` yapısı hem yazma hem okuma tarafında ayrı ayrı bulunuyor.

## 80.5 Kullanıcı mantığı: üç satır

393 satırlık dosyada hocanın yazdığı kısım dosyanın en sonunda, üç
satır:

```vhdl
-- Add user logic here
slv_reg0(7 downto 0)  <= reg0;
slv_reg0(31 downto 8) <= (others => '0');
reg1                  <= slv_reg1(7 downto 0);
-- User logic ends
```

Tepe modüldeki port eşlemesiyle birlikte okununca anlamı çıkıyor:

```vhdl
reg0 => sw_i,      -- anahtarlar  IP'ye girer
reg1 => led_o,     -- LED'ler     IP'den çıkar
```

Zincir şu:

```
anahtarlar → sw_i → reg0 → slv_reg0 → (ofset 0x00) → işlemci OKUR
işlemci YAZAR → (ofset 0x04) → slv_reg1 → reg1 → led_o → LED'ler
```

Yani **`slv_reg0` anahtarlar, `slv_reg1` LED'ler.** Bu ayrım pratikte
kritik: C kodu LED'leri sürmek için `0x43C0_0004`'e yazacak,
`0x43C0_0000`'e değil.

## 80.6 En öğretici ayrıntı: yoruma alınan sürücüler

Kodda kolay gözden kaçan ama en önemli müdahale bu. `slv_reg0` artık
donanımdan (anahtarlardan) sürülüyor. Ama iskelet kodu onu **yazma
process'i içinde de** sürüyordu. İki sürücü, tek sinyal — VHDL'de bu
hatadır.

Hocanın çözümü: iskeletteki `slv_reg0` atamalarının **hepsini** yorum
satırına almak. Üç ayrı yerde:

```vhdl
if S_AXI_ARESETN = '0' then
  -- slv_reg0 <= (others => '0');          <-- reset'te
     slv_reg1 <= (others => '0');
...
  when b"00" =>
    ...
    -- slv_reg0(byte_index*8+7 downto byte_index*8) <= ...   <-- yazmada
...
  when others =>
    -- slv_reg0 <= slv_reg0;                <-- others dalında
```

Üçünden biri unutulsa dosya derlenmez. Bu, custom AXI IP yazarken en sık
karşılaşılan hatadır ve hata mesajı ("multiple drivers") ilk bakışta
nedeni açıklamaz.

Kuralın kendisi tek cümle: **bir yazmacı donanıma sürdürdüğünüz anda,
onu işlemcinin yazma yolundan çıkarmak zorundasınız.** İşlemci
açısından o yazmaç artık salt okunur hale gelir.

`slv_reg0`'ın üst 24 biti de boşuna sıfırlanmıyor. Anahtarlar 8 bit,
yazmaç 32 bit. Üst bitler sürülmeseydi tanımsız (`U`) kalır ve C
kodundaki okuma çöp değer döndürürdü.

## 80.7 Doğrulama: gerçek AXI işlemleriyle koşum

Yukarıdaki iddiaları sınamak için bu ortamda bir AXI4-Lite master
testbench yazdım — `Xil_Out32` ve `Xil_In32`'nin veriyolu üzerindeki
karşılığını üreten iki yordam. Depodaki IP değiştirilmeden çalıştırıldı.

Koşum çıktısı:

```
=== TEST 1: ofset 0x04'e yazmak LED'leri sürüyor mu? ===
  Xil_Out32(BASE+0x04, 0x000000AB)   BRESP=00
  led_o = 0xAB   beklenen 0xAB   [OK]
  Xil_Out32(BASE+0x04, 0x0000003C)   BRESP=00
  led_o = 0x3C   beklenen 0x3C   [OK]

=== TEST 2: ofset 0x00'dan okumak anahtarları veriyor mu? ===
  Xil_In32 (BASE+0x00)            -> 0x0000005A   RRESP=00
  beklenen 0x0000005A   [OK]
  Xil_In32 (BASE+0x00)            -> 0x000000F1   RRESP=00
  beklenen 0x000000F1   [OK]

=== TEST 3: ofset 0x00'a yazmak işe yarıyor mu? (yaramamalı) ===
  Xil_Out32(BASE+0x00, 0xFFFFFFFF)   BRESP=00
  Xil_In32 (BASE+0x00)            -> 0x000000F1   [OK]
```

Üç sonuç birden çıkıyor:

1. **Ofset `0x04` LED'leri sürüyor.** Yazılan değer iki AXI çevrimi
   sonra `led_o`'da görünüyor.
2. **Ofset `0x00` anahtarları okuyor.** `sw_i` değiştikçe okunan değer
   değişiyor.
3. **Ofset `0x00`'a yazmak hiçbir şey yapmıyor.** `0xFFFFFFFF`
   yazıldıktan sonra bile okunan değer anahtarların konumu. 80.6'daki
   "salt okunur hale gelir" tespiti fiilen doğrulandı.

Dikkat çeken bir ayrıntı: üçüncü testte veriyolu **hata döndürmüyor**.
`BRESP = 00` yani `OKAY`. Yazma başarıyla tamamlanmış sayılıyor, sadece
hiçbir etkisi olmuyor. Salt okunur bir yazmaca yazmak AXI düzeyinde
sessizce başarılı olur — hata ayıklarken bilinmesi gereken bir davranış.

## 80.8 Özet ile depo arasındaki uyuşmazlık

Video özeti bu dersin en can alıcı ayrıntısını **ters** aktarıyor:

> Özet: "`slv_reg0` işlemciden gelen LED değerini tutuyor…
> `slv_reg1` yerine dışarıdan gelen `switch_i` değeri okunarak
> işlemciye iletiliyor."

Depodaki kod tam tersini söylüyor: `slv_reg0` anahtarlar, `slv_reg1`
LED'ler.

Bunu tahmine bırakmamak için testbench'e ayrı bir sınama koydum —
özetin iddiası doğruysa ofset `0x00`'a yazmak LED'leri değiştirmeliydi:

```
=== TEST 4: özetin iddiası sınanıyor ===
  Xil_Out32(BASE+0x00, 0x00000099)   BRESP=00
  ofset 0x00'a 0x99 yazıldı; led_o = 0x3C  -> özet YANLIŞ, LED değişmedi
```

LED'ler bir önceki değerde (`0x3C`) kaldı. **Depo doğru, özet yanlış.**

Bu, kitabın "çelişkide depo esastır" ilkesinin somut bir örneği ve
sonucu önemsiz değil: özete güvenen biri Ders 7'de C kodunu yanlış
adrese yazar, devre çalışmaz ve hatayı yazılımda arar — oysa hata
başlangıç varsayımındadır.

## 80.9 Adres: `0x43C0_0000`

Block design'da IP'ye Vivado tarafından `0x43C0_0000` atanıyor. Bölüm 76.3'teki tabloyla karşılaştırma:

```
GP0 penceresi     : 0x4000_0000 – 0x7FFF_FFFF
mba_ledsw_v1_0    : 0x43C0_0000
```

Beklenen bölgede. Bu adres Bölüm 76.3'te depodaki `ders16` tasarımında da
görünmüştü — Vivado ilk custom IP'ye tipik olarak bu adresi verir.

IP'nin adres genişliği 4 bit olduğu için fiilen kullanılan pencere
yalnızca 16 bayt:

| Adres | Yazmaç | Yön |
|---|---|---|
| `0x43C0_0000` | `slv_reg0` | Salt okunur — anahtarlar |
| `0x43C0_0004` | `slv_reg1` | Yazılır — LED'ler |
| `0x43C0_0008` | `slv_reg2` | Kullanılmıyor |
| `0x43C0_000C` | `slv_reg3` | Kullanılmıyor |

Dört yazmaç üretilip ikisinin kullanılması israf değil: sihirbazın
asgari seçeneği dörttür ve kullanılmayan yazmaçlar birkaç düzine
flip-flop tutar. Bölüm 75.2'deki 106.400'lük bütçe karşısında ölçülemez.

## 80.10 Videodaki hata: unutulan kısıt dosyası

Hoca sentez ilerlerken XDC dosyasını bağlamadığını fark edip söylüyor ve
bir sonraki derste düzelteceğini belirtiyor.

Bu hatanın ne anlama geldiği Bölüm 77.4'teki tabloyla anlaşılıyor:
kısıt yoksa `sw_i` ve `led_o` pinlerinin karttaki hangi ayaklara
bağlanacağı belirsizdir. Vivado bu durumda ya hata verir ya da pinleri
rastgele yerleştirir — ikinci durum daha kötüdür, çünkü tasarım
"başarıyla" tamamlanır ama kartta hiçbir şey çalışmaz.

Ders 3'te bu sorun yoktu çünkü orada XDC baştan eklenmişti. Blok
tasarıma geçildiğinde kısıt dosyası gözden kaçmaya daha müsait
hale geliyor: tasarımın çoğu grafik arayüzde yapılıyor ve XDC ayrı bir
dosya olarak arkada kalıyor.

## 80.11 C tarafına köprü

Hocanın verdiği ileriye dönük çerçeve: işlemci bu donanımla, taban
adresini tutan bir işaretçi üzerinden konuşacak. C'deki sıradan işaretçi
okuma/yazma işlemleri arka planda AXI sinyallerine dönüşecek. Xilinx
bunun için `Xil_In32()` ve `Xil_Out32()` makrolarını veriyor.

Bu makroları Bölüm 79.3'te zaten görmüştük — `xgpio.c`'nin altında da
onlar vardı. Aradaki fark şu: orada aracı bir sürücü (`XGpio_*`
fonksiyonları) vardı, burada olmayacak. Kendi IP'nizin sürücüsünü de
kendiniz yazarsınız.

Bölüm 80.7'deki testbench çıktısında `Xil_Out32` ve `Xil_In32` etiketleri
tam olarak bu yüzden kullanıldı: o iki C makrosunun veriyolu üzerindeki
karşılığı, testbench'in ürettiği AXI işlemleridir.

---

## Bölüm 80 kaynak notu

- **80.1** — **✔ Kodla doğrulandı.** İskeletin yapısı, dosya boyutları ve
  "Do not modify" işaretleri `ders6/mba_ledsw_v1_0.vhd` ve
  `ders6/mba_ledsw_v1_0_S00_AXI.vhd`'den. İkisi de GHDL 4.1.0 ile temiz
  derlendi (yalnızca `byte_index` gölgeleme uyarıları çıktı, hata yok).
  **Ad uyuşmazlığı:** özet `led_switch` / `switch_i` diyor, depo
  `mba_ledsw` / `sw_i` kullanıyor; depo esas alındı.
- **80.2** — ○ Videoya özgü (Lite gerekçesi) + ✔ Kodla doğrulandı
  (satır sayısı karşılaştırması `ders9/uart_axifull_v1_0_S01_AXI.vhd`
  ile yapıldı: 652 satır).
- **80.3** — ✔ Kodla doğrulandı. 21 sinyalin kanal ayrımı tepe modülün
  port listesinden sayıldı; `wstrb` döngüsü kaynaktan alındı.
- **80.4** — ✔ Kodla doğrulandı. `ADDR_LSB = 2` hesabı kaynaktaki
  formülden bağımsız olarak doğrulandı; `case` tablosu kod içindeki iki
  adres çözme process'inden.
- **80.5** — ✔ Kodla doğrulandı. Üç satırlık kullanıcı mantığı ve tepe
  modüldeki port eşlemesi kaynaktan birebir.
- **80.6** — ✔ Kodla doğrulandı. Yoruma alınmış üç `slv_reg0` ataması
  kaynakta görülebiliyor. Çoklu sürücü kuralı ve üst bitlerin
  sıfırlanma gerekçesi benim eklediğim açıklama.
- **80.7** — **✔ Kodla doğrulandı.** Testbench bu ortamda yazıldı,
  depodaki IP değiştirilmeden çalıştırıldı; çıktı gerçek koşum
  çıktısıdır. Kod ve komutlar Ek I.3'te.
- **80.8** — **Video özeti ile depo çelişiyor; depo esas alındı ve
  çelişki simülasyonla çözüldü.** Özetin iddiası test edildi ve
  yanlışlandı.
- **80.9** — ○ Videoya özgü (adres) + ◐ Belgeden doğrulandı (GP0
  penceresine düştüğü DS190 Tablo 6 ile) + ✔ Kodla doğrulandı (16
  baytlık pencere `C_S00_AXI_ADDR_WIDTH = 4`'ten).
- **80.10** — ○ Videoya özgü. Sonucun ne olacağına dair değerlendirme
  bana ait.
- **80.11** — ○ Videoya özgü. `Xil_In32`/`Xil_Out32`'nin `xgpio.c`
  altında da kullanıldığı Bölüm 79.3'te çalıştırılarak görülmüştü.
