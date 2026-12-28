# Bölüm 79 — Aşama 2b: Vitis ile Yazılım Tarafı

Üç aşamalı planın ikinci basamağının yazılım yarısı, ve serinin ilk C
kodu. Ders 4'te (Bölüm 78) üretilen `.xsa` dosyası Vitis'e alınıyor, üzerine
bare-metal bir uygulama yazılıyor ve anahtar–LED işi bu kez işlemci
üzerinden yürütülüyor.

Bu bölüm, seride ilk kez **iki dünyanın buluştuğu** yer: Bölüm 78'de
Address Editor'de atanan `0x4120_0000` adresi, burada `xparameters.h`
içindeki bir makro olarak yazılım tarafına geçiyor.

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
**BSP**'yi (Board Support Package) üretir: sürücüsü bulunan IP'ler için
sürücü kaynakları, donanıma özgü başlık dosyaları ve `standalone`
katmanının açılış kodu. Bu dosyalar elle yazılmaz; donanım değiştiğinde platform yeni `.xsa` ile güncellenir ve
BSP yeniden üretilir.

C kodu, bu platformun üzerinde ayrıca oluşturulan uygulama projesine
(Application Project) yazılır. Program çalıştırılmadan önce bitstream
PL'ye yüklenmelidir; AXI GPIO ancak bundan sonra adresinde yanıt verir.

**Bir sürüm notu.** Hoca, 2016'lı sürümlerde bu aracın adının SDK
olduğunu, sonradan Vitis'e dönüştüğünü ve kendisinin de Vitis'e yeni
alıştığını söylüyor. Xilinx'in sürüm geçmişine göre SDK'nin yerini Vitis,
2019.2 sürümüyle almıştır. Eski öğreticileri takip ederken karşılaşılacak somut bir fark: SDK'de "Board Support Package" ayrı bir
proje türüydü, Vitis'in klasik arayüzünde Platform Project'in içinde.
2023.2 ile gelen Vitis Unified IDE'de proje türleri *platform component*
ve *application component* adını alır.

## 79.2 `xparameters.h`: adresin yazılıma geçtiği yer

Hoca, `xparameters.h`'nin önemli bir dosya olduğunu birkaç kez
söylüyor ve IP'nin taban adresinin burada bir makro olarak hazır geldiğini
gösteriyor. Yazılımcı,
donanımcının Address Editor'de hangi IP'ye hangi adresi verdiğini ezbere
bilemez — bilmek zorunda da değildir. Vitis, `.xsa` içindeki adres
haritasını okuyup otomatik olarak `xparameters.h` üretir ve yazılımcı
yalnızca makro adı kullanır:

```c
XPAR_AXI_GPIO_0_BASEADDR     /* -> 0x41200000 */
XPAR_AXI_GPIO_0_DEVICE_ID    /* -> 0 (yalnızca klasik akış) */
```

Zincir böylece kapanıyor:

```
Vivado Address Editor      →  0x4120_0000
      ↓ Export Hardware
    .xsa dosyası           →  adres haritası paketlendi
      ↓ Vitis platform üretimi
  xparameters.h            →  XPAR_AXI_GPIO_0_BASEADDR
      ↓ C kodu
 XGpio_Initialize(...)     →  sürücü bu adresi kullanır
```

Klasik akışta (videodaki 2020.1) koda adres değil aygıt kimliği
(`XPAR_AXI_GPIO_0_DEVICE_ID`) verilir; sürücü, BSP'nin ürettiği
yapılandırma tablosunda bu kimliğe karşılık gelen taban adresini bulur.
2023.2 ve sonrasında gelen Vitis Unified / SDT (System Device Tree)
akışında taban adresi doğrudan verilir (bkz. 79.3).

Bu zincirin değeri, donanım değiştiğinde ortaya çıkar. Donanımcı IP'nin
adresini başka bir yere taşırsa, IP'nin blok tasarımındaki adı aynı
kaldığı sürece C kodunda **tek bir satır bile değişmez** — platform yeni
`.xsa` ile güncellenip uygulama yeniden derlendiğinde makro yeni değeri
alır. Adresi C kodunun içine elle yazmak
(`#define GPIO_ADDR 0x41200000`) bu bağı koparır; tam olarak bu yüzden
kötü bir alışkanlıktır.

## 79.3 Sürücü ne yapıyor?

Kod Xilinx'in hazır AXI GPIO sürücüsünü (`xgpio.h` / `xgpio.c`)
kullanıyor; hoca çağrıları, sürücüyle gelen örnek programdan ("Import
Examples") uyarlıyor. Dört fonksiyon, kısaltılmış biçimiyle
(`#include "xparameters.h"`, `#include "xgpio.h"` ve `XGpio Gpio;`
bildirimi gösterilmemiştir):

```c
if (XGpio_Initialize(&Gpio, XPAR_AXI_GPIO_0_DEVICE_ID) != XST_SUCCESS)
    return XST_FAILURE;
XGpio_SetDataDirection(&Gpio, 1, 0xFF);   /* Kanal 1: giriş */
XGpio_SetDataDirection(&Gpio, 2, 0x00);   /* Kanal 2: çıkış */

while (1) {
    u32 deger = XGpio_DiscreteRead(&Gpio, 1);
    XGpio_DiscreteWrite(&Gpio, 2, deger);
}
```

Bu `XGpio_Initialize` çağrısı klasik akış içindir (videodaki 2020.1).
2023.2 ve sonrasında gelen Vitis Unified / SDT akışında `DEVICE_ID`
makroları yoktur; işlev taban adresini alır:
`XGpio_Initialize(&Gpio, XPAR_AXI_GPIO_0_BASEADDR)`.

Bu çağrıların hangi yazmaçlara eriştiği, Xilinx'in sürücü kaynağındaki
(`xgpio.c`, `xgpio_l.h`) ofset aritmetiğinden izlenebilir.
`XGpio_Initialize` yazmaçlara erişmez, yalnızca sürücü yapısını
doldurur; ilk erişim yön ayarıyla gelir. Aşağıdaki döküm, Ek I'deki
sahte yazmaç bloğuyla, Xilinx'in sürücü kaynağı masaüstünde derlenip
çalıştırılarak alınmıştır (açıklama satırları sonradan eklendi):

```
[1] Yön ayarı: Kanal 1 = 0xFF (giriş), Kanal 2 = 0x00 (çıkış)
  YAZ  0x41200004 (ofset 0x04) <- 0xFF
  YAZ  0x4120000C (ofset 0x0C) <- 0x00

[2] while(1) döngüsünün ilk iki turu:
  -- tur 1: örnek giriş değeri 0x07 --
  OKU  0x41200000 (ofset 0x00) -> 0x07
  YAZ  0x41200008 (ofset 0x08) <- 0x07

  -- tur 2: örnek giriş değeri 0xAA --
  OKU  0x41200000 (ofset 0x00) -> 0xAA
  YAZ  0x41200008 (ofset 0x08) <- 0xAA
```

Bölüm 78.7'de PG144'ten alınan tablo, sürücü kaynağındaki ofsetlerle
örtüşüyor:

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

Hoca da videoda sürücü işlevlerinin içine girip bu hesabı gösteriyor.
`XGPIO_CHAN_OFFSET` 8'dir. Yani Kanal 2'nin yazmaçları, Kanal 1'in
yazmaçlarından tam 8 bayt ileridedir. Dört yazmaç, aynı düzende
iki blok oluşturur: her kanalın bir DATA ve bir TRI yazmacı vardır,
ikinci blok birinciden 8 bayt sonra başlar.

**Yön maskesi neden `0xFF` = giriş?** Bölüm 78.7'de belirtilen ters
sezgisel kural burada somutlaşıyor: `TRI` yazmacındaki bit **1** ise pin
giriştir, **0** ise çıkış. Kuralın nedeni yazmacın adındadır: `TRI`, üç
durumlu (tri-state) çıkış sürücüsünü denetler; bit 1 iken sürücü
kapatılır (yüksek empedans) ve pin dışarıdan sürülebilir, 0 iken sürücü
pini sürer. Anahtarlar için `0xFF` (sekiz bitin hepsi
giriş), LED'ler için `0x00` (hepsi çıkış). Maskeler karıştırıldığında
donanım hata vermez. Kanalın yönü IP ayarında sabitlenmemişse (yalnız
giriş ya da yalnız çıkış olarak işaretlenmemişse) LED'ler yanmayabilir,
anahtarlar sıfır okunabilir. Sessiz bir hata olduğu için fark edilmesi
güçtür.

## 79.4 Polling: çalışan ama savurgan çözüm

`while(1)` döngüsü anahtarları **sürekli sorar**. Bu yönteme yoklama
(polling) denir. Bu döngü beklemeden döndüğü için çalıştığı çekirdeği
sürekli meşgul eder. Videoda bunun üzerinde durulmaz; ama bu tür seyrek
olaylar için kesme (interrupt) çoğu zaman daha uygundur.

Yoklamanın nedeni, Bölüm 78.5'teki master/slave ilişkisidir. AXI'de
işlemi yalnızca master başlatır; slave olan AXI GPIO, kendisine bir
istek gelmeden veri gönderemez. Haber verme ayrı bir hatla, kesmeyle
yapılır. AXI GPIO'nun kesme çıkışı bu tasarımda açılmadığı için işlemci
anahtarları sorarak izler.

Savurganlığın ölçeği: APU bu tasarımda 666 MHz'de çalışır (Bölüm 78.4). Döngünün bir
turu bir AXI okuma ve bir AXI yazma içerir; süresi kaba bir tahminle
birkaç yüz nanosaniyedir (ölçüm değildir). Bu tahmine göre işlemci
anahtarları saniyede milyonlarca kez sorabilir — konumu saatte belki
birkaç kez değişen anahtarları. Bu sırada bu çekirdek başka iş yapamıyor.

Çözüm, bu kesme çıkışını açmak ve yazılım tarafında kesmeyi
etkinleştirip bir kesme işleyicisi tanımlamaktır. AXI GPIO'nun kesme çıkışı `IRQ_F2P`
üzerinden PS'nin GIC'sine bağlanır; işlemci arada başka iş yapabilir ya
da uyku durumunda bekleyebilir, anahtar değiştiğinde kesmeyle haberdar
olur. `IRQ_F2P`, Ders 15 ve 16'nın (Bölüm 89 ve 90) tasarımlarında
bağlıdır.

## 79.5 UART ve `xil_printf`

Hoca bu derste programı hata ayıklayıcıyla izliyor: okuma ve yazma
satırlarına birer kesme noktası (breakpoint) koyuyor, anahtarları
değiştirip okunan değeri değişken penceresinde, sonucu LED'lerde görüyor.
Öbür temel yöntem, seri terminale ileti yazdırmaktır; gömülü yazılımda sık
kullanılır ve serinin sonraki derslerinde görülür.

Çıktının fiziksel yolu Bölüm 78.2'de doğrulanmıştı:
`PCW_UART1_UART1_IO {MIO 48 .. 49}`. Yani çıktı UART1'e, oradan
gönderme (TX) hattı olan MIO 48 pinine, oradan ZedBoard üzerindeki
USB-UART köprüsüne, oradan da bilgisayardaki seri terminale gidiyor;
MIO 49 alma (RX) hattıdır. Depodaki Ders 14 ve 15'in C
dosyalarındaki açıklamalara göre UART hızı 115.200 baud'dur; terminal de
aynı hıza ayarlanmalıdır.

Bu dersin kodu serinin deposunda
(github.com/mbaykenar/zynq-soc-hw-sw-design) yer almaz. Deponun sonraki derslere ait C
dosyalarında yazdırma için `printf` değil **`xil_printf`** görülür;
örneğin Ders 16'da (Bölüm 90):

```c
xil_printf("--- Entering main() ---\n\r");
```

Hoca nedenini Hello World şablonunu gösterirken söylüyor: `printf` çok
bellek harcar, Xilinx bu yüzden kendi işlevini tanımlamıştır. `xil_printf`
standart `printf`'in hafif bir
alternatifidir: kayan nokta biçimlendirmesini desteklemez, buna karşılık
çok daha küçük kod üretir. Bare-metal
bir uygulamada standart `printf` bağlamak ikili dosyayı belirgin biçimde
büyütebilir. Program 256 KB'lık OCM'ye yerleştirilecekse bu fark önem
kazanır; DDR'den çalışan uygulamada etkisi daha azdır.

Vitis'in Hello World şablonunun iskeleti şöyledir:

```c
#include <stdio.h>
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

Şablon MicroBlaze gibi başka işlemcilerle ortaktır: `init_platform()` ve
`cleanup_platform()` içindeki önbellek açma/kapama yalnızca MicroBlaze
(ve PowerPC), UART ayarı yalnızca 16550 UART içindir. Zynq-7000'de iki
çağrı da fiilen bir şey yapmaz; önbellekleri BSP'nin açılış
kodu açar, UART'ı BSP/FSBL (First Stage Boot Loader, ilk aşama
önyükleyici) kurar. Bu iki çağrı Ders 14 ve Ders 15'in
(Bölüm 88 ve 89) C dosyalarında da görülür.

## 79.6 İlk iki aşamanın karşılaştırması

Ders 3, 4 ve 5 (Bölüm 77–79) ile üçlemenin ilk iki basamağı tamamlandı. Aynı işin iki
farklı gerçeklemesi:

| | Aşama 1 (Bölüm 77) | Aşama 2 (Bölüm 78–79) |
|---|---|---|
| Anahtar → LED yolu | bit başına 1 flip-flop | AXI okuma → C → AXI yazma |
| Gecikme | en çok bir saat çevrimi (10 ns) | birkaç yüz ns düzeyi (kaba tahmin, ölçülmedi) |
| PL kaynağı | 8 FF, 17 I/O | AXI GPIO + Interconnect + Reset; 16 I/O (8 anahtar, 8 LED) |
| İşlemci yükü | Yok | bir çekirdek sürekli meşgul (yoklama) |
| Saat kaynağı | Kart osilatörü (Y9 pini) | PS'den `FCLK_CLK0` |
| Değişiklik maliyeti | Sentez + implementation + bitstream (dakikalar) | Yeniden derleme (saniyeler) |

Bu örnekte ikinci aşamanın en belirgin üstünlüğü son satırdadır:
davranış, donanım yeniden üretilmeden değiştirilebilir. Davranış
değiştirilmek istendiğinde (LED'leri ters çevirmek, ya da
yalnızca çift numaralı anahtarları yansıtmak) birinci aşamada sentez,
implementation ve bitstream üretimi gerekir; ikinci aşamada bir satır C
değiştirilip yeniden derlenir.

Basit bir iş için bu üstünlük bedelini karşılamayabilir. Davranış
karmaşıklaştıkça ve sık değiştikçe, hız ve zamanlama gereksinimi
elverdiği ölçüde, denge yazılım tarafına kayabilir. Serinin ilerleyen
bölümlerinde daha karmaşık örnekler ele alınıyor.

## 79.7 Sıradaki basamak

Üçlemenin son aşaması Ders 6–7 (Bölüm 80–81). Bu kez Xilinx'in hazır
AXI GPIO IP'si kullanılmayacak; kendi yazmaçlarına sahip, özel bir **AXI4-Lite
çevre birimi** tasarlanacak ve C kodu onun yazmaçlarına doğrudan
erişecek.

Bu aşamada AXI ilk kez görünür hale gelecek. Aşama 2'de AXI vardı
ama hazır blokların içindeydi: PS'nin master arayüzünde, Interconnect'te
ve AXI GPIO IP'sinin slave arayüzünde. C sürücüsü yalnızca adreslere
okuma/yazma yapıyordu. Özel bir IP tasarlanırken slave tarafındaki bu
mantık tasarımın parçası olur.

Depoda bu aşamanın kaynakları mevcut: `ders6/mba_ledsw_v1_0.vhd` (123
satır) ve `ders6/mba_ledsw_v1_0_S00_AXI.vhd` (394 satır). İkinci
dosyanın uzunluğu, bu bölümde hazır AXI GPIO IP'sinin üstlendiği
AXI4-Lite slave arayüzü mantığının boyutu hakkında bir fikir verir.
Arayüz dosyasının büyük bölümü Vivado'nun AXI4-Lite şablonundan gelir;
kullanıcı mantığı bunun içine eklenir.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 5. dersine dayanır. ◐ Belgeden doğrulandı: AXI GPIO yazmaç ofsetleri ve sürücüdeki kanal aritmetiği (PG144, Xilinx sürücü kaynağı); ✔ Çalıştırılarak doğrulandı: erişim dökümü (sürücünün 2020.1, 2021.1 ve Kasım 2026 sürümleri, Ek I'deki sahte yazmaç bloğuyla) ve `XGpio_Initialize`'ın iki akıştaki kimliği. ○ Videoya özgü: Vitis platform ayarları, SDK–Vitis geçişi, hata ayıklama oturumu ve sonraki ders duyurusu. Gecikme ve süre değerleri kaba tahmindir, ölçüm değildir.*
