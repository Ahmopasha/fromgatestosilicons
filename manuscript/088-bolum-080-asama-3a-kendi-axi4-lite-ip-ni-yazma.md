# Bölüm 80 — Aşama 3a: Kendi AXI4-Lite IP'ni Yazmak

Üçlemenin son basamağının donanım ayağı. Bu kez Xilinx'in hazır IP'si
yok: Vivado'nun ürettiği iskelet üzerine, kendi yazmaçlarına sahip bir
AXI4-Lite slave kuruluyor.

Serinin dönüm noktası burası. Şu ana kadar AXI hep vardı ama hep
hazır IP'lerin içindeydi — Bölüm 78'de Interconnect'in, Bölüm 79'da
AXI GPIO IP'sinin. Kendi IP'si yazıldığında AXI görünür hale gelir.

**Bu bölüm depodaki gerçek kod üzerinden yazıldı.** `ders6/` klasöründe
iki dosya var; Ek I'de bu IP için bir AXI4-Lite testbench'inin çekirdeği
verilir.

> Videoda IP'nin adı `led_switch` olarak geçebilir; bu bölüm depodaki
> adları (`mba_ledsw`, `sw_i`, `led_o`) kullanır.

## 80.1 "Create and Package New IP" ne üretiyor?

Vivado'nun sihirbazı, seçilen arayüz tipine göre çalışan bir **iskelet**
üretir. Seçimler:

| Ayar | Değer |
|---|---|
| Arayüz | AXI4, Slave, **Lite** |
| Yazmaç sayısı | 4 (32 bit) |
| Veri genişliği | 32 bit |

Adres genişliği seçilmez; yazmaç sayısından türetilir (4 yazmaç × 4 bayt
= 16 bayt → 4 bit). Yazmaç sayısı 4 ile 512 arasında seçilebilir.

Donanım tarafında iki VHDL dosyası çıkıyor (yanlarında IP tanım dosyası
ve basit bir sürücü iskeleti gibi yardımcı dosyalar da oluşur):

| Dosya | Satır | Görevi |
|---|---|---|
| `mba_ledsw_v1_0.vhd` | 123 | Tepe sarmalayıcı; alt modülü örnekler |
| `mba_ledsw_v1_0_S00_AXI.vhd` | 394 | AXI4-Lite slave mantığı, dört yazmaç ve kullanıcı mantığı |

**394 satır.** Bölüm 79'da bu protokol katmanı hazır AXI GPIO IP'sinin
içindeydi; C kodu yalnızca ona erişiyordu. Burada aynı katman açıkça
görülüyor. Bu 394 satırın neredeyse tamamını sihirbaz üretir; sonradan
eklenen birkaç satır 80.5'te gösterilir. Sihirbazın asıl değeri de
budur: yalnızca yeni bir dosya açmaz, protokol kodunu hazır verir.

Kodda değiştirilmesi beklenen yerler açıkça işaretlenmiş:

```vhdl
-- Users to add ports here
sw_i  : in  std_logic_vector (7 downto 0);
led_o : out std_logic_vector (7 downto 0);
-- User ports ends
-- Do not modify the ports beyond this line
```

Bu yorum satırları ciddiye alınmalı. Son satır, altındaki AXI
portlarının değiştirilmemesi gerektiğini söyler. Mimari gövdesindeki el
sıkışma mantığına da gerekmedikçe dokunulmaz; oradaki bir hata veriyolu
erişimini askıda bırakıp **tüm sistemi** durdurabilir. Bu bölümdeki tek
istisna, 80.6'da anlatılan `slv_reg0` atamalarıdır.

## 80.2 Neden Lite?

Hoca AXI4'ün "Lite" türünü seçiyor; gerekçesi, bu uygulamada yalnızca iki
yazmaca gereksinim duyulmasıdır (sihirbaz en az dört yazmaca izin verir). AXI4-Lite **burst**
(ardışık toplu aktarım) desteklemez; her işlem tek bir aktarımdır (burst
uzunluğu 1) ve erişimler veriyolu genişliğindedir. Belirtim 32 ya da 64
bit veri genişliğine izin verir; bu IP'de 32 bittir. AXI4-Lite, AXI4'ün
kontrol ve durum yazmaçları için tasarlanmış bir alt kümesidir.

Sadeliğin etkisi iskeletin boyutunda da görülür. Depoda bir
karşılaştırma imkânı var: Bölüm 83'teki AXI4-Full IP'sinin dosyası
(`ders9/uart_axifull_v1_0_S01_AXI.vhd`) **653 satır**, yani 394 satırlık
Lite dosyasından yaklaşık %66 daha uzun. Bu dosya bellek dizisi ve
kullanıcı mantığı da içerdiği için karşılaştırma yalnızca kabaca fikir
verir.

## 80.3 AXI4-Lite'ın beş kanalı

Tepe modülün port listesinde 21 AXI sinyali var. Rastgele değiller:
19'u beş bağımsız kanala ayrılır, kalan ikisi ortak `aclk` ve `aresetn`
sinyalleridir.

| Kanal | Sinyaller | İş |
|---|---|---|
| Yazma adresi (AW) | `awaddr`, `awprot`, `awvalid`, `awready` | "Şu adrese yazacağım" |
| Yazma verisi (W) | `wdata`, `wstrb`, `wvalid`, `wready` | "Yazılacak veri bu" |
| Yazma yanıtı (B) | `bresp`, `bvalid`, `bready` | "Yazma tamam / hata" |
| Okuma adresi (AR) | `araddr`, `arprot`, `arvalid`, `arready` | "Şu adresi oku" |
| Okuma verisi (R) | `rdata`, `rresp`, `rvalid`, `rready` | "İşte veri" |

Her kanalda aynı ikili var: **`valid` ve `ready`**. Kaynak "verim hazır"
der (`valid`), hedef "alabilirim" der (`ready`); ikisi aynı saat
kenarında birlikte '1' olduğunda aktarım gerçekleşir. Bütün
kanallardaki aktarımlar bu ortak kurala dayanır; buna ek olarak kanallar
arasında sıralama kuralları da vardır (ör. yazma yanıtı, adres ve veri
kabul edildikten sonra gelir).

Yazma ve okumanın **ayrı** kanallar olması da tesadüf değil: aynı anda
hem okuma hem yazma yürüyebilir. Bölüm 82 bu yapıyı ayrıntılı işler.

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

Yani bu IP'de, C'de `*(volatile unsigned char *)addr = 0x12` yazıldığında
yalnızca ilgili bayt değişir, yazmacın geri kalanı korunur (`volatile`
için bkz. Bölüm 81.2). Veriyolundaki aktarım yine 32 bitliktir; `wstrb` yalnızca
hangi baytların yazılacağını bildirir.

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

394 satırlık dosyada kullanıcı mantığı dosyanın en sonundaki üç
atamadır. Bunun yanında iki dosyaya port ve port eşlemesi satırları
(`sw_i`, `led_o`, `reg0`, `reg1`) eklenmiş, iskeletteki `slv_reg0`
atamaları da yoruma alınmıştır (80.6).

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
kritik: C kodu LED'leri sürmek için taban adres + `0x04`'e yazacak,
taban adres + `0x00`'a değil (bu tasarımda taban adres `0x43C0_0000`;
bkz. 80.9).

## 80.6 En öğretici ayrıntı: yoruma alınan sürücüler

Kodda kolay gözden kaçan ama en önemli müdahale bu. `slv_reg0` artık
donanımdan (anahtarlardan) sürülüyor. Ama iskelet kodu onu **yazma
process'i içinde de** sürüyordu. İki sürücü, tek sinyal: VHDL bunu
`std_logic` türü sinyallerde derleme hatası saymaz, ama simülasyonda
değerler çakışır ve sentezde çoklu sürücü sorunu çıkar; bu bir tasarım
hatasıdır.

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

Üçünden biri unutulsa dosya yine derlenir, çünkü `std_logic_vector`
çözümlenmiş (resolved) bir tiptir. Saatli process içinde `slv_reg0`'a tek
bir atama kalması bile bütün yazmaç için ikinci bir sürücü oluşturur:
simülasyonda çakışan bitler `X` görünür, sentezde Vivado çoklu
sürücü (multi-driven net) uyarısı ya da hatası verir; tasarım
gerçeklemede takılabilir. Üç satırın yorumu tek tek açılarak denendi:
dosya her seferinde derlendi, ama ofset `0x00` okununca birinci durumda
`0x000000XX`, öbür ikisinde `0xXXXXXXXX` döndü; GHDL'in sentezi de
tasarımı `multiple assignments for "slv_reg0"` hatasıyla geri çevirdi. Akış takılmasa bile bu ileti bir tasarım
hatasını gösterir ve yok sayılmamalıdır. Bu, custom AXI IP yazarken
kolay düşülen bir hatadır; sentezde çoklu sürücü (multi-driven net)
iletisi görülürse ilk bakılacak yerlerden biri yazma process'idir.

Kuralın kendisi tek cümle: **bir sinyal tek bir yerden sürülmelidir.**
Burada `slv_reg0` doğrudan anahtarlardan sürüldüğü için işlemcinin yazma
yolundan çıkarılmıştır; işlemci açısından bu yazmaç artık salt
okunurdur.

`slv_reg0`'ın üst 24 biti de boşuna sıfırlanmıyor. Anahtarlar 8 bit,
yazmaç 32 bit. Üst bitler sürülmeseydi simülasyonda `U` okunurdu.
Donanımda ise sentezleyici bu bitleri çoğunlukla sabit 0'a bağlar ve
uyarır, ama sürülmeyen bir bitin değerine güvenilemez; bu yüzden açıkça
sıfırlanırlar.

## 80.7 Doğrulama: AXI işlemleriyle sınama

Yukarıdaki iddiaları sınamak için Ek I'de bir AXI4-Lite master
testbench'inin çekirdeği verilir: `Xil_Out32` ve `Xil_In32`'nin veriyolu üzerindeki
karşılığını üreten iki yordam. Depodaki IP değiştirilmeden kullanılır.

Testbench GHDL 4.1.0 ile çalıştırıldığında çıktı şöyledir (GHDL dize
sabitlerinde Türkçe'ye özgü harflerin çoğunu kabul etmediği için iletiler
ASCII'dir):

```
=== TEST 1: ofset 0x04'e yazmak LED'leri suruyor mu? ===
  Xil_Out32(BASE+0x04, 0x000000AB)   BRESP=00
  led_o = 0xAB   beklenen 0xAB   [OK]
  Xil_Out32(BASE+0x04, 0x0000003C)   BRESP=00
  led_o = 0x3C   beklenen 0x3C   [OK]

=== TEST 2: ofset 0x00'dan okumak anahtarlari veriyor mu? ===
  Xil_In32 (BASE+0x00)  -> 0x0000005A   RRESP=00
  beklenen 0x0000005A   [OK]
  Xil_In32 (BASE+0x00)  -> 0x000000F1   RRESP=00
  beklenen 0x000000F1   [OK]

=== TEST 3: ofset 0x00'a yazmak ise yariyor mu? (yaramamali) ===
  Xil_Out32(BASE+0x00, 0xFFFFFFFF)   BRESP=00
  Xil_In32 (BASE+0x00)  -> 0x000000F1   RRESP=00
  beklenen 0x000000F1   [OK]
```

Üç sonuç çıkıyor:

1. **Ofset `0x04` LED'leri sürüyor.** Yazılan değer, adres ve
   veri `valid` olduktan sonraki ikinci saat kenarında `led_o`'da
   görünür: birinci kenarda `awready`/`wready` 1 olur, ikincisinde
   `slv_reg1` yazılır.
2. **Ofset `0x00` anahtarları okuyor.** `sw_i` değiştikçe okunan değer
   değişiyor.
3. **Ofset `0x00`'a yazmak hiçbir şey yapmıyor.** `0xFFFFFFFF`
   yazıldıktan sonra bile okunan değer anahtarların konumu. Bu,
   80.6'daki "salt okunurdur" tespitiyle uyumludur.

Dikkat çeken bir ayrıntı: üçüncü testte veriyolu **hata döndürmüyor**.
`BRESP = 00` yani `OKAY`. Yazma başarıyla tamamlanmış sayılıyor, sadece
hiçbir etkisi olmuyor. Bu IP her işleme `OKAY` döndürdüğü için salt
okunur yazmaca yazmak sessizce başarılı görünür. Bu, AXI'nin zorunluluğu
değildir; başka bir IP aynı durumda `SLVERR` döndürebilir. Hata
ayıklarken bilinmesi gereken bir davranıştır.

## 80.8 Kolay karıştırılan nokta: hangi yazmaç hangisi?

`slv_reg0` (ofset `0x00`) anahtarlar, `slv_reg1` (`0x04`) LED'lerdir.
İkisi karıştırılırsa Bölüm 81'deki C kodu yanlış adrese yazar ve yanlış
adresten okur. Kod derlenir, veriyolu da hata döndürmez; ama LED'ler
tepki vermez, okunan değer de anahtarların konumunu göstermez. Bu yüzden
ilk bakılacak yer C kodundaki ofsettir. Aynı testbench'in dördüncü testi
bunu gösterir:

```
=== TEST 4: ofset 0x00'a yazmak LED'leri degistirmez ===
  Xil_Out32(BASE+0x00, 0x00000099)   BRESP=00
  ofset 0x00'a 0x99 yazildi; led_o = 0x3C   [OK]
```

LED'ler bir önceki değerde (`0x3C`) kalır.

## 80.9 Adres: `0x43C0_0000`

Düzenlenen IP yeniden paketlenip block design'a eklenir, AXI arayüzü
işlemcinin GP0 portuna (`M_AXI_GP0`) bağlanır, `sw_i` ve `led_o` dış
port yapılır. AXI bağlantısı kurulduktan sonra Vivado IP'ye bir adres
atar; bu tasarımda `0x43C0_0000`. Bölüm 76.3'teki tabloyla
karşılaştırma:

```
GP0 penceresi     : 0x4000_0000 – 0x7FFF_FFFF
mba_ledsw_v1_0    : 0x43C0_0000
```

Beklenen bölgede. Bu adres, Vivado'nun bu tür AXI4-Lite IP'ler için sık
seçtiği adrestir; Bölüm 76.3'teki `ders16` tasarımında aynı adres bir
AXI-Stream FIFO IP'sine verilmiştir. Kesin değer her tasarımda adres
düzenleyicisinden okunmalıdır.

Vivado bu IP'ye varsayılan olarak 64 KB'lik bir pencere ayırır. IP'nin
adres genişliği 4 bit olduğu, yani yalnızca alt 4 adres biti çözüldüğü
için dört yazmaç bu pencerede her 16 baytta bir yinelenir; kullanılacak
adresler şunlardır:

| Adres | Yazmaç | Yön |
|---|---|---|
| `0x43C0_0000` | `slv_reg0` | Salt okunur — anahtarlar |
| `0x43C0_0004` | `slv_reg1` | Okunur/yazılır — LED'ler |
| `0x43C0_0008` | `slv_reg2` | Kullanılmıyor |
| `0x43C0_000C` | `slv_reg3` | Kullanılmıyor |

Dört yazmaç üretilip ikisinin kullanılması israf değil: sihirbazın
asgari seçeneği dörttür ve kullanılmayan iki yazmaç 64 flip-flop tutar;
bu, Bölüm 75.2'deki 106.400'lük bütçenin yaklaşık %0,06'sıdır ve ihmal
edilebilir.

## 80.10 Videodaki hata: unutulan kısıt dosyası

Hoca sentez ilerlerken XDC dosyasını bağlamadığını fark edip söylüyor ve
bir sonraki derste düzelteceğini belirtiyor.

Bu hatanın ne anlama geldiği Bölüm 77.4'teki tabloyla anlaşılıyor:
kısıt yoksa `sw_i` ve `led_o` portlarının aygıtın hangi pinlerine
bağlanacağı belirsizdir. Vivado, pin konumu ya da G/Ç standardı
atanmamış portlarla yerleştirmeyi sürdürebilir, ancak varsayılan ayarda
bitstream üretimini DRC hatasıyla (NSTD-1, UCIO-1) durdurur. Bu
denetimler bilerek uyarıya düşürülürse bitstream çıkar; ama pinler
karttaki anahtar ve LED'lerle eşleşmediği için tasarım kartta çalışmaz.
Bu yol önerilmez: yanlış pin ya da G/Ç standardı, aşırı durumda aygıta
ya da karta zarar verebilir.

Bölüm 77'de bu sorun yoktu çünkü orada XDC baştan eklenmişti. Blok
tasarıma geçildiğinde kısıt dosyası gözden kaçmaya daha müsait
hale geliyor: tasarımın çoğu grafik arayüzde yapılıyor ve XDC ayrı bir
dosya olarak arkada kalıyor.

## 80.11 C tarafına köprü

Hocanın verdiği ileriye dönük çerçeve: işlemci bu donanımla, taban
adresini tutan bir işaretçi üzerinden konuşacak. C'de işaretçi
üzerinden yapılan okuma/yazma işlemleri arka planda AXI işlemlerine
dönüşecek (işaretçinin `volatile` olması gerekir; bkz. Bölüm 81.2). Xilinx
bunun için `Xil_In32()` ve `Xil_Out32()` fonksiyonlarını veriyor.

Bu fonksiyonlar Bölüm 79.3'te geçmişti — `xgpio.c`'nin altında da
onlar vardı. Aradaki fark şu: orada aracı bir sürücü (`XGpio_*`
fonksiyonları) vardı. Burada böyle hazır, üst düzey bir sürücü yoktur;
sihirbazın ürettiği sürücü iskeleti (80.1) yalnızca temel yazmaç
erişimini sağlar, gerisi IP'yi yazana kalır.

Bölüm 80.7'deki çıktıda `Xil_Out32` ve `Xil_In32` etiketleri
tam olarak bu yüzden kullanıldı: o iki C fonksiyonunun veriyolu üzerindeki
karşılığı, testbench'in ürettiği AXI işlemleridir.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 6. dersine dayanır; kod:
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders6 klasörü.
✔ Kodla doğrulandı: iskeletin yapısı, kanal sinyalleri, adres çözme ve
kullanıcı mantığı. ✔ Çalıştırılarak doğrulandı (GHDL): dört test ve yoruma
alınan sürücülerin etkisi. ◐ Belgeden doğrulandı:
AXI4-Lite tanımı ve adresin GP0 penceresinde olduğu. ○ Videoya özgü:
Lite tercihinin gerekçesi, IP'ye atanan adres, unutulan kısıt dosyası.*
