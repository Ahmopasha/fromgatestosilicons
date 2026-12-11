# Bölüm 79 — Aşama 2b: Vitis ile Yazılım Tarafı

Üç aşamalı planın ikinci basamağının yazılım yarısı, ve serinin ilk C
kodu. Ders 4'te üretilen `.xsa` dosyası Vitis'e alınıyor, üzerine
bare-metal bir uygulama yazılıyor ve anahtar–LED işi bu kez işlemci
üzerinden yürütülüyor.

Bu bölüm kitapta ilk kez **iki dünyanın buluştuğu** yer: Bölüm 78'de
sürükle-bırak ile atanan `0x4120_0000` adresi, burada C kodunun içine
bir makro olarak giriyor.

## 79.1 Vitis platformu

`.xsa` dosyasından bir **Platform Project** oluşturuluyor. İki seçim
yapılıyor:

| Ayar | Değer | Anlamı |
|---|---|---|
| İşletim sistemi | `standalone` | Bare-metal; işletim sistemi yok |
| İşlemci | `ps7_cortexa9_0` | İki Cortex-A9'dan birincisi |

İkinci satır Bölüm 76.2'deki tabloya bağlanıyor: çipte iki çekirdek var,
bu uygulama yalnızca birincisini kullanıyor. `ps7_cortexa9_1` boşta
duruyor.

Platform oluşturulduğunda Vitis, `.xsa` içindeki donanım tanımını okuyup
**BSP**'yi (Board Support Package) üretir: kullanılan her IP için sürücü
kaynakları ve donanıma özgü başlık dosyaları. Bu üretim otomatiktir;
donanım değişip yeni bir `.xsa` geldiğinde BSP yeniden üretilir.

**Bir sürüm notu.** Hoca 2016–2019 arasında bu işi Xilinx SDK ile
yaptığını, 2020 sürümüyle adın Vitis'e döndüğünü ve Workspace/Platform
kavramlarının değiştiğini hatırlatıyor. Eski öğreticileri takip ederken
karşılaşılacak somut bir fark: SDK'de "Board Support Package" ayrı bir
proje türüydü, Vitis'te Platform Project'in içinde.

## 79.2 `xparameters.h`: adresin yazılıma geçtiği yer

Hocanın bu dersteki en önemli kavramsal vurgusu bu. Yazılımcı,
donanımcının Address Editor'de hangi IP'ye hangi adresi verdiğini ezbere
bilemez — bilmek zorunda da değildir. Vitis, `.xsa` içindeki adres
haritasını okuyup otomatik olarak `xparameters.h` üretir ve yazılımcı
yalnızca makro adı kullanır:

```c
XPAR_AXI_GPIO_0_BASEADDR     /* -> 0x41200000 */
XPAR_AXI_GPIO_0_DEVICE_ID    /* -> 0 */
```

Zincir böylece kapanıyor:

```
Vivado Address Editor      →  0x4120_0000
      ↓ Export Hardware
    .xsa dosyası           →  adres haritası paketlendi
      ↓ Vitis platform üretimi
  xparameters.h            →  XPAR_AXI_GPIO_0_BASEADDR
      ↓ C kodu
 XGpio_Initialize(...)     →  sürücü bu adrese erişir
```

Bu zincirin değeri, donanım değiştiğinde ortaya çıkar. Donanımcı IP'nin
adresini başka bir yere taşırsa yazılımcının C kodunda **tek bir satır
bile değişmez** — yeni `.xsa` alınır, BSP yeniden üretilir, makronun
değeri kendiliğinden güncellenir. Adresi C kodunun içine elle yazmak
(`#define GPIO_ADDR 0x41200000`) bu bağı koparır; tam olarak bu yüzden
kötü bir alışkanlıktır.

## 79.3 Sürücü ne yapıyor?

Kod Xilinx'in hazır AXI GPIO sürücüsünü (`xgpio.h` / `xgpio.c`)
kullanıyor. Dört fonksiyon:

```c
XGpio_Initialize(&Gpio, XPAR_AXI_GPIO_0_DEVICE_ID);
XGpio_SetDataDirection(&Gpio, 1, 0xFF);   /* Kanal 1: giriş */
XGpio_SetDataDirection(&Gpio, 2, 0x00);   /* Kanal 2: çıkış */

while (1) {
    u32 deger = XGpio_DiscreteRead(&Gpio, 1);
    XGpio_DiscreteWrite(&Gpio, 2, deger);
}
```

Bu dört çağrının donanımda ne yaptığını **fiilen doğruladım.** Xilinx'in
resmî sürücü kaynağını (`Xilinx/embeddedsw` deposundan `xgpio.c`,
`xgpio.h`, `xgpio_l.h`) indirip, gerçek donanım yerine sahte bir yazmaç
bloğuna bağlayarak derledim ve çalıştırdım. Sürücünün kendisi Xilinx'in
kodu; yalnızca altındaki bellek erişimi saplandı.

Koşum çıktısı:

```
[1] Yön ayarı: Kanal 1 = 0xFF (giriş), Kanal 2 = 0x00 (çıkış)
  YAZ  0x41200004 (ofset 0x04) <- 0xFF
  YAZ  0x4120000C (ofset 0x0C) <- 0x00

[2] while(1) döngüsünün ilk üç turu:
  -- tur 1: anahtarlar fiziksel olarak 0x07 --
  OKU  0x41200000 (ofset 0x00) -> 0x07
  YAZ  0x41200008 (ofset 0x08) <- 0x07
  SONUÇ: LED'lere ulaşan değer = 0x07  [OK]

  -- tur 2: anahtarlar fiziksel olarak 0xAA --
  OKU  0x41200000 (ofset 0x00) -> 0xAA
  YAZ  0x41200008 (ofset 0x08) <- 0xAA
  SONUÇ: LED'lere ulaşan değer = 0xAA  [OK]
```

Bölüm 78.7'de PG144'ten alıp yazdığım tablo böylece koşan kodla
doğrulandı:

| Fonksiyon | Erişilen ofset | Yazmaç |
|---|---|---|
| `XGpio_SetDataDirection(.., 1, ..)` | `0x04` | `GPIO_TRI` |
| `XGpio_SetDataDirection(.., 2, ..)` | `0x0C` | `GPIO2_TRI` |
| `XGpio_DiscreteRead(.., 1)` | `0x00` | `GPIO_DATA` |
| `XGpio_DiscreteWrite(.., 2, ..)` | `0x08` | `GPIO2_DATA` |

Kanal aritmetiği sürücü kaynağında açıkça duruyor:

```c
XGpio_WriteReg(InstancePtr->BaseAddress,
        ((Channel - 1) * XGPIO_CHAN_OFFSET) + XGPIO_TRI_OFFSET,
        DirectionMask);
```

`XGPIO_CHAN_OFFSET` 8'dir. Yani Kanal 2'nin yazmaçları, Kanal 1'in
yazmaçlarından tam 8 bayt ileridedir. Dört ayrı yazmaç değil, iki
yazmaçlık bir blok ve onun kopyası.

**Yön maskesi neden `0xFF` = giriş?** Bölüm 78.7'de belirtilen ters
sezgisel kural burada somutlaşıyor: `TRI` yazmacındaki bit **1** ise pin
giriştir, **0** ise çıkış. Anahtarlar için `0xFF` (sekiz bitin hepsi
giriş), LED'ler için `0x00` (hepsi çıkış). Karıştırılırsa donanım hata
vermez — LED'ler sadece hiç yanmaz, anahtarlar hep sıfır okunur. Sessiz
bir hata, bu yüzden tehlikeli.

## 79.4 Polling: çalışan ama savurgan çözüm

Hocanın açıkça uyardığı nokta: `while(1)` döngüsü anahtarları **sürekli
sorar**. Bu yönteme yoklama (polling) denir ve işlemciyi %100 meşgul
eder. Profesyonel projelerde bunun yerine kesme (interrupt) mimarisi
kullanılmalıdır.

Uyarı Bölüm 78.5'teki master/slave ilişkisiyle birebir örtüşüyor ve
oradaki çıkarımı doğruluyor. AXI'de PS master, AXI GPIO slave; slave
kendiliğinden konuşamaz. Anahtarın konumu değiştiğinde IP'nin işlemciye
haber verme yolu yoktur. Dolayısıyla işlemcinin gidip sormaktan başka
seçeneği yoktur — **kod savurgan olduğu için değil, mimari böyle
kurulduğu için.**

Savurganlığın ölçeği: Bölüm 78.4'te doğruladığımız gibi APU 650 MHz'de
koşuyor. Döngünün bir turu bir AXI okuma ve bir AXI yazma içerir, kaba
bir tahminle birkaç yüz nanosaniye. Yani işlemci saniyede milyonlarca
kez anahtarları soruyor — konumu saatte belki birkaç kez değişen
anahtarları. Bu sırada başka hiçbir iş yapamıyor.

Çözüm, IP'ye haber verme yolu açmaktır: AXI GPIO'nun kesme çıkışı
`IRQ_F2P` üzerinden PS'nin GIC'sine bağlanır, işlemci uyur, yalnızca
anahtar değiştiğinde uyanır. Bölüm 76.4'teki depo taramasında `IRQ_F2P`
portunun sekiz yerde kullanıldığını görmüştük — o kullanımlar serinin
ilerleyen derslerinde geliyor.

## 79.5 UART ve `xil_printf`

Kodda ekrana yazı basılıp programın nerede olduğu izleniyor. En temel
hata ayıklama yöntemi, ve gömülü tarafta hâlâ en yaygın olanı.

Çıktının fiziksel yolu Bölüm 78.2'de doğrulanmıştı:
`PCW_UART1_UART1_IO {MIO 48 .. 49}`. Yani çıktı UART1'e, oradan MIO
48–49 pinlerine, oradan ZedBoard üzerindeki USB-UART köprüsüne, oradan
da bilgisayardaki seri terminale gidiyor.

Depodaki gerçek C dosyalarında kullanılan çağrı `printf` değil
**`xil_printf`**:

```c
xil_printf("--- Entering main() ---\n\r");
```

Aradaki fark önemsiz değil. `xil_printf` standart `printf`'in hafif bir
alternatifidir: kayan nokta biçimlendirmesini desteklemez, buna karşılık
çok daha küçük kod üretir ve daha az yığın (stack) kullanır. Bare-metal
bir uygulamada standart `printf` bağlamak ikili dosyayı onlarca kilobayt
şişirebilir — 256 KB'lık OCM'de koşacak bir program için ciddi bir
maliyet.

Depodaki bare-metal iskeletin tamamı şöyle:

```c
#include "xparameters.h"
#include "platform.h"
#include "xil_printf.h"

int main()
{
    init_platform();
    /* ... uygulama ... */
    cleanup_platform();
    return 0;
}
```

`init_platform()` önbellek ve UART'ı hazırlar; `cleanup_platform()`
önbelleği boşaltır. Vitis'in "Hello World" şablonundan gelen bu iki
çağrı serinin bütün C dosyalarında tekrarlanıyor.

## 79.6 Üç aşamanın karşılaştırması

Ders 3, 4 ve 5 ile üçlemenin ilk iki basamağı tamamlandı. Aynı işin iki
farklı gerçeklemesi:

| | Aşama 1 (Bölüm 77) | Aşama 2 (Bölüm 78–79) |
|---|---|---|
| Anahtar → LED yolu | 1 flip-flop | AXI okuma → C → AXI yazma |
| Gecikme | 10 ns | ~mikrosaniye |
| PL kaynağı | 8 FF, 17 I/O | AXI GPIO + Interconnect + Reset |
| İşlemci yükü | Yok | %100 (polling) |
| Saat kaynağı | Kart osilatörü (Y9) | PS'den `FCLK_CLK0` |
| Değişiklik maliyeti | Yeniden sentez (dakikalar) | Yeniden derleme (saniyeler) |

Son satır ikinci aşamanın tek gerçek üstünlüğü — ve bütün mesele o.
Davranışı değiştirmek istediğinizde (LED'leri ters çevirmek, ya da
yalnızca çift numaralı anahtarları yansıtmak) birinci aşamada sentez,
implementation ve bitstream üretimi gerekir; ikinci aşamada bir satır C
değiştirip derlersiniz.

Basit bir iş için bu üstünlük bedelini karşılamaz. Karmaşıklık arttıkça
denge tersine döner — serinin geri kalanı o dengenin nerede döndüğünü
gösteriyor.

## 79.7 Sıradaki basamak

Üçlemenin son aşaması Ders 6–7. Bu kez Xilinx'in hazır IP'si
kullanılmayacak; sıfırdan, kendi yazmaçlarına sahip bir **custom AXI4
peripheral** tasarlanacak ve ona kendi C sürücüsü yazılacak.

Bu aşamada AXI ilk kez görünür hale gelecek. Şu ana kadar AXI hep vardı
ama hep birilerinin yazdığı kodun içindeydi: Ders 4'te Interconnect'in,
Ders 5'te `xgpio.c`'nin içinde. Kendi IP'nizi yazdığınızda o kodu **siz**
yazmak zorunda kalırsınız.

Depoda bu aşamanın kaynakları mevcut: `ders6/mba_ledsw_v1_0.vhd` (123
satır) ve `ders6/mba_ledsw_v1_0_S00_AXI.vhd` (393 satır). İkinci
dosyanın uzunluğu, "AXI slave arayüzü gerçeklemek" ifadesinin somut
ağırlığını şimdiden gösteriyor — aynı işi yapan bu bölümün C kodu dört
satırdı.

---

## Bölüm 79 kaynak notu

- **79.1** — ○ Videoya özgü. Platform ayarları ve SDK/Vitis isim
  değişikliği hocanın anlatımından; `ps7_cortexa9_0` seçiminin iki
  çekirdekli yapıyla ilişkisi Bölüm 76.2'ye (DS190) bağlanıyor.
- **79.2** — ○ Videoya özgü (kavramsal vurgu). Makro adları ve zincirin
  işleyişi standart Vitis akışıdır; `0x4120_0000` değeri Bölüm 78.6'dan.
  Elle adres yazmanın sakıncası benim eklediğim değerlendirme.
- **79.3** — **✔ Kodla doğrulandı.** Xilinx'in resmî sürücü kaynağı
  (`Xilinx/embeddedsw`, `XilinxProcessorIPLib/drivers/gpio/src`)
  indirildi, sahte bir yazmaç bloğuna karşı derlendi ve çalıştırıldı;
  yukarıdaki çıktı gerçek koşum çıktısıdır. Ofsetler ve
  `XGPIO_CHAN_OFFSET = 8` sürücü kaynağından okundu, PG144 ile örtüştü.
  Kod ve komutlar Ek I.2'de.
  **Sürüm uyarısı:** `XGpio_Initialize`'ın imzası derleme kipine göre
  değişiyor — klasik akışta `u16 DeviceId`, yeni SDT akışında
  `UINTPTR BaseAddress`. Videodaki 2020.1 birincisini kullanıyor; daha
  yeni Vitis sürümlerinde kod bu satırda derlenmeyebilir.
- **79.4** — ○ Videoya özgü (hocanın uyarısı). Master/slave gerekçesi
  Bölüm 78.5'teki çıkarımın teyidi; 650 MHz üzerinden yapılan ölçek
  değerlendirmesi bana ait, kaba bir tahmindir, ölçüm değildir.
- **79.5** — ○ Videoya özgü + ◐ Betikten/koddan doğrulandı. UART1'in MIO
  48–49'a atandığı `ders16/system.tcl`'den; `xil_printf` ve
  `init_platform`/`cleanup_platform` kalıbı `ders14` ve `ders16` C
  dosyalarından. `xil_printf` ile `printf` arasındaki boyut farkı benim
  eklediğim not.
- **79.6** — Karşılaştırma tablosu bana ait; satırlardaki her değer
  önceki bölümlerin doğrulanmış bulgularından geliyor.
- **79.7** — ○ Videoya özgü (sonraki ders duyurusu). Satır sayıları
  depodan.
