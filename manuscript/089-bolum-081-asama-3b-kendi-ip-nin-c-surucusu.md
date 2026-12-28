# Bölüm 81 — Aşama 3b: Kendi IP'nin C Sürücüsü

Üçlemenin son karesi. Bölüm 80'de tasarlanan custom IP bu kez Vitis'ten
sürülüyor — ama Bölüm 79'dan farklı olarak, IP'nin işine özgü hazır bir
sürücü yok.

## 81.1 Hazır fonksiyon yok

Bu dersi Bölüm 79'dan ayıran şey bir yokluktur. Bölüm 79'da Xilinx'in
AXI GPIO IP'si kullanılırken `XGpio_DiscreteRead` gibi yüksek seviyeli
fonksiyonlar hazır geliyordu; çünkü o IP'yi Xilinx yazmıştı, sürücüsünü
de o yazmıştı.

Custom IP'de `XGpio_DiscreteRead` düzeyinde, IP'nin işine özgü hazır işlevler yoktur; sihirbazın ürettiği sürücü şablonu ise ofset tanımları ile yazmaç okuma/yazma makrolarını içerir.
Bu derste donanımın bellek adresine doğrudan erişiliyor.

Fark somut olarak şu:

| | Hazır IP (Bölüm 79) | Custom IP (bu bölüm) |
|---|---|---|
| Sürücü | `xgpio.c`, Xilinx yazdı | Sihirbazın ürettiği şablon (ofset tanımları, yazmaç okuma/yazma makroları); işe özgü işlev yok |
| Çağrı | `XGpio_DiscreteRead(&Gpio, 1)` | `Xil_In8(0x43C00000)` |
| Soyutlama | Kanal numarası | Ham adres |
| Yazmaç haritası bilgisi | Sürücünün içinde | Geliştiricinin belgelediği haritada |

Son satır bir uyarı taşıyor: hangi ofsetin ne olduğunu artık kimse
hatırlatmıyor.
Bölüm 80.8'de ele alınan yazmaç sırasının (hangisi anahtar, hangisi LED) önemi burada ortaya çıkar: IP'nin adres aralığı içinde yanlış bir ofsete yazıldığında ne derleyici ne de veriyolu hata bildirir.

## 81.2 Kod

Videodaki `main.c`'nin çekirdeği iki satır:

```c
while (1) {
    unsigned char data_read = Xil_In8(0x43C00000);  /* anahtarlar  */
    Xil_Out8(0x43C00004, data_read);                /* LED'ler     */
}
```

Bölüm 80.9'daki adres tablosuyla birebir örtüşüyor: `0x43C0_0000`
`slv_reg0` (anahtarlar, salt okunur), `0x43C0_0004` `slv_reg1` (LED'ler).

Hocanın bu erişimi bir işaretçi işlemi olarak anlatması mecazi değil,
harfiyen doğru. Xilinx'in `xil_io.h` dosyasındaki tanım şu:

```c
static INLINE u8 Xil_In8(UINTPTR Addr)
{
    return *(volatile u8 *) Addr;
}
```

Yani `Xil_In8` bir işaretçi çözümlemesinden (dereference) ibaret.
`static inline` tanımlandığı için eniyileme açıkken derleyici işlevi çağrı yerine gömer.
Bellek erişiminin kendisi tek bir ARM `LDRB` buyruğudur; çevresinde, eniyileme düzeyine bağlı olarak adresi hazırlayan başka buyruklar bulunabilir.
AXI veriyolunda bir okuma işlemine dönüşen, bu `LDRB` buyruğudur.

**`volatile` anahtar sözcüğü buradaki en kritik ayrıntı** ve videoda
geçmiyor. Onsuz derleyici, `while(1)` içinde aynı adresten defalarca
okunduğunu görür, "değer değişmiyor" diye düşünür ve okumayı döngü
dışına taşıyabilir.
Bu durumda LED'ler ilk okunan değerde donar. `volatile`,
derleyiciye "bu adres senin arkandan değişebilir, her seferinde
gerçekten oku" der. Donanım yazmaçlarına erişen her C kodunun
vazgeçilmezidir.
ARM için GCC 13.2 ile denendiğinde sonuç daha da serttir: aynı döngü `volatile` olmadan `-O2` ile derlenince okuma da yazma da tümüyle siliniyor, geriye kendine dallanan tek bir buyruk (`b .`) kalıyor. `Xil_In8` ve `Xil_Out8` ile yazılan döngüde ise `LDRB` ve `STRB` her turda duruyor.
`Xil_In8` bu sözcüğü kendi tanımında taşıdığı için videodaki kod bu sorundan etkilenmez; uyarı, işaretçiyi elle yazan kod içindir.

**Kolay karıştırılan nokta.** Videodaki kodda adres ham sayı olarak (`0x43C00000`) yazılmıştır.
Adresin nereye gittiğini görünür kıldığı için öğretim açısından anlaşılırdır; gerçek projede ise Bölüm 79.2'de önerildiği gibi `xparameters.h` makrosu kullanılmalıdır:

```c
#include "xparameters.h"
#include "xil_io.h"

#define LEDSW_BASE  XPAR_MBA_LEDSW_0_S00_AXI_BASEADDR

int main(void)
{
    while (1) {
        unsigned char data_read = Xil_In8(LEDSW_BASE + 0);
        Xil_Out8(LEDSW_BASE + 4, data_read);
    }
}
```

Bu makro adı klasik Vitis akışına aittir; SDT/Unified akışta `XPAR_MBA_LEDSW_0_BASEADDR` biçimindedir.
Kesin ad, üretilen `xparameters.h` dosyasından denetlenmelidir.

## 81.3 Neden `Xil_In8` / `Xil_Out8`? Bayt erişimi ve WSTRB

Kodda 32 bitlik `Xil_In32` / `Xil_Out32` yerine 8 bitlik `Xil_In8` / `Xil_Out8` kullanılıyor. Veri zaten 8 bit (sekiz anahtar, sekiz LED) olduğu için doğal bir seçim. Ama yazma tarafında, `Xil_Out8`'in altında, Bölüm 80.3'te sözü edilen bir mekanizma çalışıyor: **write strobe**.

`Xil_Out8(0x43C00004, 0x5A)` yazıldığında AXI veriyolunda `WSTRB` maskesi
`0001` olur — yani "yalnızca en alttaki baytı yaz, diğer üçüne dokunma".
Maskenin hangi bitinin 1 olacağını adresin son iki biti belirler: `0x43C00004` için `0001`, `0x43C00005` için `0010`.
`Xil_Out8`'in yalnızca hedef baytı değiştirmesi, IP'nin bu maskeyi uygulamasına bağlıdır: AXI4-Lite belirtimi doğru maskeyi üretmeyi master'a yükler; bellek erişimi sağlamayan bir slave'in ise maskeyi yok sayıp her yazmayı tam genişlikte saymasına izin verir. Buradaki IP'nin iskeleti maskeyi uygular (Bölüm 80.3).

Bu durumu Bölüm 80.7'deki testbench'in beşinci testi sınar; depodaki IP değiştirilmeden çalıştırıldığında çıktı şöyledir:

```
=== TEST 5: Xil_Out8 (bayt yazma, WSTRB=0001) ===
  Xil_Out32(BASE+0x04, 0xFFFFFFFF)   BRESP=00
  AXI yazma: WDATA=0xDEADBE5A, WSTRB=0001; led_o = 0x5A   [OK]
  Xil_In32 (BASE+0x04)  -> 0xFFFFFF5A   RRESP=00
  ust baytlar korundu mu? [OK]
```

Üst baytlardaki `DEADBE`, maskeyi sınamak için testbench'in bilerek sürdüğü veridir.

Sonuç: veri yolunda `0xDEADBE5A` sunulsa da yalnızca alt bayt (`0x5A`) yazmaca girer, üst üç bayt `0xFFFFFF` olarak kalır.
Bölüm 80.3'te verilen bayt bayt yazma döngüsünün gereği budur.

Okuma tarafında böyle bir maske **yoktur**: AXI4-Lite'ta okuma strobe'u da okuma boyutu sinyali de bulunmaz.
Bu yüzden `Xil_In8` erişiminde IP 32 bitin tamamını döndürür; istenen baytı işlemci tarafı alır.
`Xil_In32` ile okunduğunda ise 32 bitin tamamı yazılıma ulaşır; salt okunur bir yazmacın kullanılmayan üst bitlerini sıfırlamak (Bölüm 80.6) bu nedenle önemliydi.

## 81.4 Kaynak kullanımı: 146 flip-flop tam olarak nereden geliyor?

Hoca, gerçeklenmiş tasarımın kaynak raporunda IP'nin **49 LUT, 146
flip-flop** harcadığını gösteriyor (tasarımın tamamı 379 LUT ve 575
flip-flop).
Flip-flop sayısı için RTL'den bir üst sınır hesaplanabilir.
Depodaki kaynakta saatli process'lerde sürülen sinyaller sayıldığında şu tablo çıkar:

| Sinyal | Bit |
|---|---|
| `slv_reg1`, `slv_reg2`, `slv_reg3` | 32 × 3 = 96 |
| `axi_rdata` | 32 |
| `axi_awaddr`, `axi_araddr` | 4 + 4 = 8 |
| `axi_bresp`, `axi_rresp` | 2 + 2 = 4 |
| `axi_awready`, `axi_wready`, `axi_arready` | 3 |
| `axi_bvalid`, `axi_rvalid` | 2 |
| `aw_en` | 1 |
| **Toplam** | **146** |

**Birebir eşleşiyor.**
RTL sayımı bir üst sınırdır; sentezleyici örneğin sabit kalan (`axi_bresp`, `axi_rresp`) ya da kullanılmayan (`axi_awaddr(1:0)`, `axi_araddr(1:0)`) yazmaç bitlerini kaldırabilir; burada sayılan bu bitler 8 eder.
Bu tasarımda videodaki rapor üst sınırla aynı sayıyı veriyor; her tasarımda birebir eşleşme beklenmemelidir.
Aynı kaynak açık kaynak Yosys 0.33 ile sentezlendiğinde bu fark görülüyor: eniyilemeden önce 146, sonra 138 flip-flop. Yosys tam da bu 8 biti kaldırıyor.

Tablodaki en anlamlı satır ise **görünmeyen** olan: `slv_reg0` listede
yok. Çünkü Bölüm 80.6'da anlatıldığı gibi, o yazmacın saatli
atamalarının hepsi yorum satırına alınmış ve yerine sürekli bir atama
konmuştu:

```vhdl
slv_reg0(7 downto 0)  <= reg0;
slv_reg0(31 downto 8) <= (others => '0');
```

`reg0`, adına karşın bir yazmaç değildir; iskelet dosyasının 8 bitlik giriş portudur ve üst modülde `sw_i`'ye, yani anahtarlara bağlanır (Bölüm 80.5).
Buradaki koşulsuz sürekli atama flip-flop üretmez, yalnızca bağlantı (tel) oluşturur.
`slv_reg0` yoruma alınmasaydı 32 flip-flop daha eklenir, RTL sayımı 178 olurdu.
Bölüm 80.6'daki o küçük müdahale yazmaçların yaklaşık **%18'ini** (32/178) ortadan kaldırıyor.

49 LUT değeri videodan aktarılmıştır; Vivado raporu yeniden üretilemedi. Karşılaştırma için: aynı kaynak Yosys'te 51 LUT ve 12 `MUXF7` tutuyor.
Büyüklük mertebesi yine de makul: 4'e 1 çoklayıcının dört veri ve iki seçme girişi 6 girişli tek bir LUT'a sığar; dört 32 bitlik yazmaç arasından seçim yapan okuma çoklayıcısı bu yüzden bit başına bir LUT, toplam yaklaşık 32 LUT ister.
Kalanın adres çözme, bayt bazlı yazma izinleri ve el sıkışma mantığından gelmesi beklenir; bu döküm ölçülmemiştir.

## 81.5 Yazmaç haritasının teyidi

Bölüm 80'deki RTL, Bölüm 80.7'deki testbench ve bu bölümün C kodu aynı haritayı verir: `0x43C0_0000` anahtarlar (salt okunur), `0x43C0_0004` LED'ler.
`Xil_In8(0x43C00000)` anahtarları okur, `Xil_Out8(0x43C00004, …)` LED'lere yazar.
Harita belgelenmezse yanlış ofset sessiz bir hataya dönüşür.

## 81.6 Debug: kesme noktası ile canlı doğrulama

Hoca, Bölüm 79.5'te olduğu gibi kodu "Run" yerine "Debug as" ile yüklüyor, `data_read` satırına bir
kesme noktası (breakpoint) koyup anahtarları elle oynatarak değişkenin
doğru okunup okunmadığını izliyor.

Bu, gömülü tarafta Bölüm 79.5'teki `xil_printf` yönteminden bir adım
ileri: program durdurulup işlemcinin durumu (yazmaçlar, değişkenler,
bellek) incelenebiliyor. Zynq'te bu, Bölüm 76.7'de sözü edilen JTAG
zinciri ve ARM CoreSight altyapısı üzerinden çalışıyor — donanımsal
kesme noktaları ve tetikleyiciler DS190'ın saydığı PS yeteneklerinden.

Bir sınırı var: işlemci durdurulduğunda **PL durmaz**. Anahtar–LED
uygulamasında bu zararsız, çünkü PL tarafı yalnızca yazmaç tutuyor. Ama
sürekli veri akışı olan bir tasarımda (Bölüm 90'daki AXI-Stream FIFO gibi)
işlemciyi durdurmak, kaynak geri basınçla (`tready`) bekletilemiyorsa
veri kaybına yol açabilir.
O tür tasarımları gözlemek için kesme noktası yerine PL tarafında çalışan **ILA** (Bölüm 90) daha uygundur.

Tasarım ilk denemede çalışınca hoca, kayıt sırasında çalışmayabileceğini
de ekliyor.
Donanım üzerindeki ilk deneme, simülasyondan geçmiş bir tasarım için bile risk taşır: davranışsal simülasyon gerçek gecikmeleri, pin gerilimlerini ve karttaki jumper konumunu kapsamaz.

## 81.7 Eksik kısıt tamamlandı

Bölüm 80.10'da eksik olduğu belirtilen XDC dosyası bu ders öncesinde, kayıt dışında eklenmiş.
Hoca bunu açıkça söylüyor.

Yani Bölüm 77.4'teki pin tablosu (`sw_i` → SW0–SW7, `led_o` → LD0–LD7)
burada devreye giriyor.
Kısıt eklenmeden tasarım sentezlenebilir, ancak Vivado varsayılan ayarda bitstream üretimini durdurur; karta yüklenecek bir dosya oluşmaz (Bölüm 80.10).

## 81.8 Üçleme tamamlandı

Bölüm 77'den 81'e kadar aynı iş üç kez yapıldı. Toplu karşılaştırma:

| | Aşama 1 (Böl. 77) | Aşama 2 (Böl. 78–79) | Aşama 3 (Böl. 80–81) |
|---|---|---|---|
| Ders | 3 | 4–5 | 6–7 |
| İşlemci | Kullanılmıyor | Çalışıyor | Çalışıyor |
| PL'deki mantık | 8 FF, 17 I/O | AXI GPIO (Xilinx) | 146 FF, 49 LUT (yalnızca custom IP; blok tasarımdaki öbür bloklar hariç) |
| Yazılım | Yok | `XGpio_*` çağrıları | `Xil_In8`/`Xil_Out8` |
| Sürücüyü kim yazdı | — | Xilinx | Yazılmadı (sihirbazın şablonu var; yazmaçlara doğrudan erişildi) |
| AXI sinyalleri RTL'de görünür mü | Hayır (AXI yok) | Hayır (hazır IP'nin içinde) | **Evet** (IP'nin iskeletinde) |
| VHDL satırı | ~20 | 0 | 517 (123 + 394; çoğu sihirbaz şablonu) |
| C satırı | 0 | ~10 | ~5 |

Son üç satır üçlemenin asıl dersini taşıyor.
Aşama 2'de hiç VHDL yazılmadı; AXI de yalnızca blok tasarımdaki bir bağlantı olarak göründü, sinyal düzeyinde ele alınmadı.
Aşama 3'te 517 satır VHDL'nin **394'ü** AXI4-Lite iskelet dosyasıdır; kalan 123 satır, bu iskeleti örnekleyen tepe sarmalayıcıdır (`mba_ledsw_v1_0.vhd`).
İki dosyanın büyük bölümü sihirbazın ürettiği şablondur.
Elle eklenen, işlevi belirleyen üç atama (Bölüm 80.5), üst modüldeki `sw_i` ve `led_o` portları, iskelet dosyasına eklenen karşılık portları (anahtarlar için `reg0`, LED'ler için `reg1`) ve aralarındaki port eşlemeleridir; ayrıca iskeletteki `slv_reg0` atamaları yoruma alınmıştır (Bölüm 80.6).
Yani bu akışta "kendi IP'ni yaz" demek, sıfırdan protokol yazmak değil, sihirbazın ürettiği iskeleti anlayıp doğru yerlerine müdahale etmektir.

Üç aşama arasında bir "en iyi" yok. Seçim işin niteliğine bağlı:

- Veri hızlı, mantık basit ve yazılımla denetim gerekmiyorsa → Aşama 1 çoğu zaman yeterlidir.
- İhtiyaca uyan hazır IP varsa → Aşama 2. Geliştirmesi genellikle en kısa süren yol.
- Yazılımla denetlenen özel donanım gerekiyorsa → Aşama 3. Bedeli iskeleti anlamak.

## 81.9 Sıradaki: AXI'nin kendisi

Hoca bu videoyla üç aşamalı tanıtım serisinin bittiğini ilan ediyor ve
sıradaki konunun **AXI veriyolu protokolünün** teorik incelemesi
olduğunu söylüyor.

Sıralamanın mantığı artık görünür:
AXI, teorik bir giriş dersi olarak değil, önce hazır IP'nin arkasında (Aşama 2), sonra kendi IP'nin iskeletinde (Aşama 3) karşılaşılmış bir yapı olarak geliyor.
Bölüm 80.3'te beş kanal ve `valid`/`ready` el sıkışması zaten pratikte görülmüştü; Bölüm 82 bunu sistematikleştirecek.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 7. dersine dayanır; IP kodu: github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders6 klasörü. ✔ Kodla doğrulandı: yazmaç haritası ve RTL flip-flop sayımı. ◐ Belgeden doğrulandı: `Xil_In8` tanımı (`xil_io.h`), AXI4-Lite'ta write strobe kuralları (ARM AMBA AXI belirtimi), JTAG/CoreSight altyapısı (DS190). ✔ Çalıştırılarak doğrulandı: WSTRB testi (GHDL), Yosys sayıları, `volatile`'ın derleyici çıktısına etkisi (ARM GCC 13.2). ○ Videoya özgü: `main.c`, 49 LUT / 146 FF raporu, hata ayıklama oturumu.*
