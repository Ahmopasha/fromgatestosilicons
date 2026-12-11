# Bölüm 90 — AXI-Stream FIFO ve ILA ile Hata Ayıklama

Adresin bittiği yer. Bölüm 89'a kadar her aktarımda bir hedef adres
vardı; burada yok. Veri bir noktadan çıkıp bir noktaya gidiyor, arada
bellek haritası bulunmuyor.

Ders ayrıca kitapta ilk kez **PL içinde koşan bir hata ayıklama aracı**
kullanıyor: ILA.

Depoda tasarımın tamamı var: `ders16/axi_stream_fifo.tcl` (1.616 satır),
`ders16/system.tcl` (651 satır), `ders16/helloworld.c` (611 satır).

## 90.1 Tasarım: kendi kuyruğuna bağlanan bir FIFO

Block design'daki IP'ler (Bölüm 78.1'de sayılmıştı):

```
processing_system7   axi_interconnect   proc_sys_reset
axi_fifo_mm_s        ila
```

Bağlantılar Tcl'den okundu:

| Bağlantı | Ne |
|---|---|
| PS `M_AXI_GP0` → Interconnect → FIFO `S_AXI` | Kontrol (AXI4-Lite) |
| FIFO `AXI_STR_TXD` → FIFO `AXI_STR_RXD` | **Loopback** |
| FIFO `AXI_STR_RXD` → ILA `SLOT_0_AXIS` | Dinleme |
| FIFO `interrupt` → PS `IRQ_F2P` | Tamamlanma bildirimi |

İkinci satır dersin bütün fikri: FIFO'nun çıkışı kendi girişine
bağlanıyor. Gönderilen veri anında geri geliyor. Böylece hiçbir dış
donanım olmadan protokolün çalıştığı gösterilebiliyor.

Üçüncü satır ILA'nın araya değil, **paralel** bağlandığını gösteriyor —
hattı kesmiyor, dinliyor. Mantık analizörü mantığı bu.

**Dördüncü satır ise kitapta ilk kez gerçekleşen bir şey.** Bölüm 76.4'te `IRQ_F2P` portunun depoda sekiz yerde kullanıldığını saymış,
Bölüm 79.4'te "işlemci uyur, yalnızca olay olunca uyanır" diye tarif
etmiş, Bölüm 87.2'de DMA'nın bitişi kesmeyle bildirdiğini yazmıştım.
Burada FIFO'nun kesme çıkışı fiilen PS'nin GIC'sine bağlanıyor
(`PCW_IRQ_F2P_INTR {1}`) ve C kodu bir kesme işleyicisi kuruyor.

## 90.2 AXI-Stream: adres yok, akış var

Bölüm 82.6'da AXI-Stream'in altı sinyalini `ders17`'nin port listesinden
saymıştım: `aclk`, `aresetn`, `tdata`, `tvalid`, `tready`, `tlast`.
Eksik olan şey adresti.

Hocanın vurgusu bunun sonucu: AXI-Lite ve CDMA'da hep bir bellek
haritası vardı; stream'de "nereye" sorusunun karşılığı yok. Veri
noktadan noktaya akar. Kamera görüntüsü ya da ağ paketi için doğru model
budur — orada önemli olan adres değil, hız ve süreklilik.

Kitabın en başındaki AD7960 kartı (Bölüm 75.6: 18 bit, 5 MSPS, saniyede
~90 Mbit ham akış) tam olarak bu tür bir kaynak. O bölümde "veriyi PL
yakalar, tamponlar, sonra PS'ye teslim eder" demiştim; bu bölüm o
teslimatın protokolünü gösteriyor.

ILA'nın yapılandırması da protokolün genişliğini ele veriyor:

```tcl
set ila_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:ila:6.2 ila_0 ]
  CONFIG.C_NUM_OF_PROBES {9}
  CONFIG.C_SLOT_0_AXI_PROTOCOL {AXI4S}
```

ILA, AXI4-Stream kipinde ve **dokuz prob** ile kurulmuş. Bu, tam
AXI4-Stream tanımının bu tasarımda görünür olan sinyal kümesi;
`ders17`'nin port listesindeki altı sinyalden fazlası, çünkü tam
spesifikasyon `tkeep`, `tstrb`, `tuser`, `tid`, `tdest` gibi isteğe
bağlı sinyaller de tanımlar. Bir IP bunların hepsini kullanmak zorunda
değildir — Bölüm 82.6'daki altılı, asgari kümedir.

`C_SLOT_0_AXI_PROTOCOL {AXI4S}` ayarının pratik değeri şu: ILA sinyalleri
tek tek isimsiz probe olarak değil, **protokolü bilerek** kaydeder.
Dalga formunda `tdata`, `tvalid`, `tready`, `tlast` adlarıyla görünür ve
protokol düzeyinde tetikleyici kurulabilir.

## 90.3 Yazılım: ne gönderiliyor?

Kodun sabitleri:

```c
#define WORD_SIZE             4               /* bayt */
#define MAX_PACKET_LEN        4               /* paket başına sözcük */
#define NO_OF_PACKETS         64
#define MAX_DATA_BUFFER_SIZE  NO_OF_PACKETS * MAX_PACKET_LEN   /* = 256 */
```

Gönderme:

```c
for (i = 0; i < MAX_DATA_BUFFER_SIZE; i++)
    *(SourceAddr + i) = i;                    /* 0, 1, 2, ... 255 */

for (i = 0; i < NO_OF_PACKETS; i++)
    for (j = 0; j < MAX_PACKET_LEN; j++)
        if (XLlFifo_iTxVacancy(InstancePtr))
            XLlFifo_TxPutWord(InstancePtr, *(SourceAddr + (i*MAX_PACKET_LEN) + j));

XLlFifo_iTxSetLen(InstancePtr, (MAX_DATA_BUFFER_SIZE * WORD_SIZE));
```

> **Bir ölçek düzeltmesi.** Video özeti "256 byte'lık bir veri bloğu"
> diyor. Kod **256 sözcük** gönderiyor; her sözcük 4 bayt olduğuna göre
> toplam **1.024 bayt**. Son satırdaki `iTxSetLen` çağrısı da bunu
> doğruluyor: `256 × 4 = 1024`. Değerlerin 0'dan 255'e gitmesi
> özetteki karışıklığın kaynağı olsa gerek — 256 **adet** var, ama her
> biri 32 bitlik.

Yapının iki ayrıntısı öğretici:

**`XLlFifo_iTxVacancy` kontrolü.** Her yazma öncesi FIFO'da yer olup
olmadığı soruluyor. AXI-Stream'de alıcı `tready`'yi düşürerek kaynağı
beklettirebilir (backpressure, Bölüm 82.6); bu kontrol o durumun yazılım
tarafındaki karşılığı.

**Uzunluk en sonda yazılıyor.** 256 sözcüğün tamamı FIFO'ya konduktan
*sonra* `iTxSetLen` çağrılıyor. AXI-Stream FIFO'sunda aktarımı başlatan
şey bu yazma; uzunluk yazmacına (TLR) değer girilene kadar veri
FIFO'da bekler. Ve uzunluk bir kez verildiği için `tlast` **bir kez**,
paketin sonunda çıkar — 64 ayrı paket değil, 1.024 baytlık tek bir
paket gönderiliyor.

> **Fonksiyon adları.** Özet `XLlFifo_TxSetLen` ve `XLlFifo_Write`
> diyor; koddaki çağrılar `XLlFifo_iTxSetLen`, `XLlFifo_TxPutWord`,
> `XLlFifo_iTxVacancy`. Aynı kütüphanenin farklı üyeleri.

## 90.4 ILA tuzağı: saat işlemciden geliyor

Dersin en değerli pratik bulgusu bu ve tamamen mühendislik tecrübesi.

Hoca ILA'yı tasarıma ekliyor, bitstream'i yüklüyor, karta güç veriyor —
ve Vivado Hardware Manager'da ILA görünmüyor.

Sebep: **ILA'nın saati Zynq PS'den geliyor.** Tasarımdaki tüm saatler
`FCLK_CLK0` üzerinden besleniyor (Bölüm 78.3'te doğrulanan 100 MHz
zinciri). Ama PS boot etmeden `FCLK_CLK0` üretilmiyor. Saati olmayan bir
ILA çalışmaz; Hardware Manager onu göremez.

Çözüm: Vitis'ten C kodunu hata ayıklama kipinde başlatmak. `ps7_init`
çalışıp PS'yi uyandırınca (Bölüm 85.3'teki 204 yazmaç yazma işlemi
burada devreye giriyor) saat üretilmeye başlıyor ve ILA aniden Vivado'da
beliriyor.

Bu tuzağın kökeni Bölüm 77.5'te belgelenmişti. ZedBoard'da **iki
osilatör** var: PS için 33,333 MHz, PL için bağımsız 100 MHz (Y9 pini).
Ders 3'ün tasarımı ikinciyi kullandığı için işlemciye hiç ihtiyaç
duymuyordu. Bu tasarım ise PS'den türetilen saati kullanıyor — Bölüm 78.3'te "artık işlemciyi uyandırmamak bir seçenek değil" diye not
düştüğüm durumun somut sonucu.

Pratik kural: **PL'de bağımsız çalışması gereken bir şey varsa saatini
PS'den almayın.** ILA gibi hata ayıklama araçları için bu özellikle
önemli, çünkü tam da PS'nin boot edemediği durumları incelemek
isteyebilirsiniz — ve o anda ILA da ölü olur.

## 90.5 Dalga formunda görülen

ILA'da `tvalid == 1` koşuluna tetikleyici kuruluyor, Vitis'te kesme
noktasından devam ediliyor ve yakalanan dalga formu inceleniyor. Videoda
raporlanan gözlemler:

| Gözlem | Anlamı |
|---|---|
| `tdata` her çevrimde artan değerler taşıyor | Sayaç deseni akıyor |
| `tready` hiç sıfıra düşmüyor | Alıcı hep hazır; backpressure yok |
| Son sözcükte `tlast` = 1 | Paket sonu işaretlendi |

İkinci satır loopback yapısının doğal sonucu: alıcı, aynı FIFO'nun kendi
alım tarafı ve boş. Gerçek bir sistemde `tready` düşer — Bölüm 82.6'da
anlattığım backpressure tam da o zaman görünür hale gelir.

Bu, Bölüm 82.3'te AXI4-Lite için simülasyonla ürettiğim el sıkışma
izinin donanımdaki karşılığı. Orada `valid`/`ready` çiftinin aynı
kenarda buluşmasını çevrim çevrim göstermiştim; burada aynı kural
gerçek silikonda, gerçek saatte gözleniyor.

## 90.6 ILA ile simülasyonun iş bölümü

Bölüm 81.6'da kesme noktalarının bir sınırını not etmiştim: **işlemci
durdurulduğunda PL durmaz.** Bu ders o notun karşılığını gösteriyor.

| Araç | Neyi görür | Neyi göremez |
|---|---|---|
| Vitis kesme noktası | İşlemcinin durumu, değişkenler | PL'de olup biteni |
| ILA | PL'deki gerçek sinyaller, gerçek zamanlama | İşlemcinin iç durumunu |
| Simülasyon (GHDL/UVVM) | Her şeyi, tekrarlanabilir biçimde | Gerçek zamanlama, gerçek kart |

Üçü birbirinin yerine geçmiyor. Bu dersin yaptığı da ilk ikisini
**birlikte** kullanmak: Vitis'te kesme noktası, Vivado'da ILA
tetikleyicisi, ikisi eşzamanlı.

Üçüncü satır bu kitabın kendi yöntemi. Bölüm 80.7, 82.9 ve 83.7'de
donanım olmadan yapılan doğrulamalar tam olarak o sütunda duruyor:
ILA'nın göremediği tekrarlanabilirliği veriyor, ama gerçek kartın
söyleyeceğini söyleyemiyor.

## 90.7 Sıradaki: kendi stream IP'n

Hoca bir sonraki derste hazır FIFO yerine **kendi AXI-Stream IP'lerini**
yazacaklarını söylüyor.

Depoda karşılığı hazır: `ders17/axis_coprocessor_v1_0.vhd` (236 satır)
ve `ders17/axis_coprocessor_v1_0_S00_AXI.vhd` (394 satır). Bölüm 82.7'de
bu IP'nin üç arayüzünü saymıştım — bir AXI4-Lite kontrol portu, bir
stream girişi, bir stream çıkışı. Kontrol portundan beslenen bir
`operation` sinyali de var, yani IP'nin ne yapacağı yazılımdan
seçiliyor.

Ve `ders18/` klasöründe o IP'nin UVVM testbench'i duruyor. Bölüm 82.9 ve
83.7'de hocanın AXI-Lite ve AXI4-Full testbench'lerini bu ortamda
çalıştırmıştım; sıra AXI-Stream'de.

---

## Bölüm 90 kaynak notu

- **90.1** — **✔ Betikten doğrulandı.** IP listesi ve dört bağlantının
  hepsi `ders16/axi_stream_fifo.tcl`'deki `connect_bd_intf_net` ve
  `connect_bd_net` satırlarından okundu; `PCW_IRQ_F2P_INTR {1}` aynı
  dosyada.
- **90.2** — ○ Videoya özgü (adressizlik vurgusu) + **✔ Betikten
  doğrulandı** (ILA'nın `C_NUM_OF_PROBES {9}` ve
  `C_SLOT_0_AXI_PROTOCOL {AXI4S}` ayarları). Dokuz probun tam
  AXI4-Stream sinyal kümesiyle ilişkisi benim yorumum; hangi sinyallere
  karşılık geldiği Tcl'de tek tek listelenmiyor.
- **90.3** — **✔ Kodla doğrulandı.** Sabitler ve gönderme döngüsü
  `ders16/helloworld.c`'den birebir. **Video özetindeki "256 bayt"
  ifadesi yanlış:** kod 256 **sözcük** = 1.024 bayt gönderiyor,
  `iTxSetLen(256 × 4)` çağrısıyla doğrulandı. Özetteki fonksiyon adları
  da koddakilerden farklı.
- **90.4** — ○ Videoya özgü (tuzak ve çözüm) + ◐/✔ önceki bölümlerin
  bulgularıyla açıklandı (Bölüm 77.5'teki iki osilatör, Bölüm 78.3'teki
  saat zinciri, Bölüm 85.3'teki `ps7_init`). "Saatini PS'den almayın"
  kuralı benim çıkarımım.
- **90.5** — ○ **Videoya özgü, doğrulanamadı** (ILA çıktısı kart
  gerektirir). Gözlemler videodan aktarıldı; `tready`'nin neden hiç
  düşmediğine dair açıklama bana ait.
- **90.6** — Tablo bana ait; satırlar Bölüm 81.6 ve kitabın kendi
  doğrulama pratiğinden.
- **90.7** — ○ Videoya özgü + ✔ Bölüm 82.7'deki port sayımı ve depo
  içeriği.
