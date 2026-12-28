# Bölüm 90 — AXI-Stream FIFO ve ILA ile Hata Ayıklama

Adresin bittiği yer. Bölüm 89'a kadar her aktarımda bir hedef adres
vardı; burada, akış hattında, yok. Veri bir noktadan çıkıp bir noktaya
gidiyor, arada bellek haritası bulunmuyor.

Ders ayrıca kitapta ilk kez **PL içinde çalışan bir hata ayıklama aracı**
kullanıyor: ILA (Integrated Logic Analyzer, tümleşik mantık analizörü).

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
| PS `M_AXI_GP0` → Interconnect → FIFO `S_AXI` | Kontrol ve veri yazmaçlarına erişim (AXI4-Lite) |
| FIFO `AXI_STR_TXD` → FIFO `AXI_STR_RXD` | **Loopback** |
| TXD → RXD hattı → ILA `SLOT_0_AXIS` | Dinleme |
| FIFO `interrupt` → PS `IRQ_F2P` | Gönderim ve alma kesmeleri |

İşlemci FIFO'nun yazmaçlarına yine adresle erişir (0x43C0_0000);
adressiz olan, FIFO'dan çıkan TXD → RXD akış hattıdır.

İkinci satır tasarımın temel fikri: FIFO'nun çıkışı kendi girişine
bağlanıyor. Gönderilen veri aynı FIFO'nun alım tarafına geri geliyor.
Böylece hiçbir dış donanım olmadan protokolün çalıştığı
gösterilebiliyor.

Üçüncü satır ILA'nın araya değil, **paralel** bağlandığını gösteriyor —
hattı kesmiyor, dinliyor. Mantık analizörü mantığı bu.

Dördüncü satır, Bölüm 89'daki CDMA tasarımında olduğu gibi bir PL
kesmesini PS'ye taşıyor: FIFO'nun `interrupt` çıkışı `IRQ_F2P` üzerinden
PS'nin GIC'sine bağlanıyor (`PCW_IRQ_F2P_INTR {1}`) ve C kodu bir kesme
işleyicisi kuruyor.

## 90.2 AXI-Stream: adres yok, akış var

Bölüm 82.6'da `ders17`'deki IP'nin kullandığı altı AXI-Stream sinyali port
listesinden sayılmıştı: `aclk`, `aresetn`, `tdata`, `tvalid`, `tready`, `tlast`.
Eksik olan şey adresti.

Hoca bunun sonucunu vurguluyor: AXI-Lite ve CDMA'da hep bir bellek
haritası vardı, stream'de bellek adresi yoktur; veri bir kaynaktan bir
alıcıya akar. Birden çok hedef varsa isteğe bağlı `tdest` sinyaliyle
yönlendirme yapılabilir. Kamera görüntüsü ya da ağ paketi gibi
sürekli akan veriler için uygun model budur — orada önemli olan bellek adresi değil, hız ve süreklilik.

Bölüm 75.6'daki AD7960 kartı (18 bit, 5 MSPS, saniyede ~90 Mbit ham
akış) bu tür bir kaynağa örnektir. O bölümde "veriyi PL yakalar,
tamponlar, sonra PS'ye teslim eder" denmişti; bu bölüm o zincirin PL
içindeki akış protokolünü gösteriyor. Bu tasarımda PS veriyi yine
FIFO'nun yazmaçlarından, AXI4-Lite üzerinden ve adresle okur.

ILA'nın Tcl'deki yapılandırması:

```tcl
set ila_0 [ create_bd_cell -type ip -vlnv xilinx.com:ip:ila:6.2 ila_0 ]
set_property -dict [ list \
 CONFIG.C_NUM_OF_PROBES {9} \
 CONFIG.C_SLOT_0_AXI_PROTOCOL {AXI4S} \
] $ila_0
```

ILA, AXI4-Stream kipinde ve dokuz probla kurulmuş; Tcl, probların hangi
sinyallere karşılık geldiğini tek tek listelemiyor. Belirtim `tkeep`,
`tstrb`, `tuser`, `tid`, `tdest` gibi isteğe bağlı sinyaller de
tanımlar; dokuz sayısının bunlarla ilgili olduğu düşünülebilir, ancak bu
bir yorumdur. Bir IP bunların hepsini kullanmak zorunda değildir;
`tready` ve `tlast` da belirtimde isteğe bağlıdır. Bölüm 82.6'daki altılı
asgari küme değil, `ders17`'deki IP'nin kullandığı kümedir.

`C_SLOT_0_AXI_PROTOCOL {AXI4S}` ayarının pratik değeri şu: ILA sinyalleri
tek tek isimsiz probe olarak değil, **protokolü bilerek** kaydeder.
Dalga formunda `tdata`, `tvalid`, `tready`, `tlast` adlarıyla görünür ve
tetikleyici bu sinyaller üzerinden kurulabilir (90.5'teki `tvalid` kenarı
gibi).

## 90.3 Yazılım: ne gönderiliyor?

Kodun sabitleri:

```c
#define WORD_SIZE             4               /* bayt */
#define MAX_PACKET_LEN        4               /* iç döngüdeki sözcük sayısı */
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

Kod 256 sözcük gönderiyor; her sözcük 4 bayt olduğundan toplam 1.024
bayt eder. Son satırdaki `iTxSetLen` çağrısına verilen `256 × 4` de
budur. Kolay karıştırılan nokta: değerler 0'dan 255'e gittiği için 256
bayt sanılabilir; oysa 256 adet 32 bitlik sözcük vardır.

Yapının iki ayrıntısı öğretici:

**`XLlFifo_iTxVacancy` kontrolü.** Her yazmadan önce FIFO'da yer olup
olmadığı soruluyor. Bu bir bekleme değildir: yer yoksa sözcük atlanır,
döngü sürer ve veri eksik kalır. Dolayısıyla AXI-Stream'deki geri
basıncın (backpressure, Bölüm 82.6) yazılım karşılığı sayılamaz; yer
açılmasını beklemek için `while (!XLlFifo_iTxVacancy(InstancePtr));`
gerekirdi. Ancak bu kodda bekleme de tek başına yetmez: uzunluk döngüden
sonra yazıldığı için, aşağıda anlatılan store-and-forward kipinde dolan
FIFO boşalmaz ve bekleme bitmez. FIFO'ya sığmayan veri, sığacak
büyüklükte paketlere bölünmeli ve her paketin ardından `iTxSetLen`
çağrılmalıdır. Bu örnekte FIFO başlangıçta boş olduğu ve 256 sözcük FIFO'ya
sığdığı için sorun görülmez.

**Uzunluk en sonda yazılıyor.** 256 sözcüğün tamamı FIFO'ya konduktan
*sonra* `iTxSetLen` çağrılıyor. IP'nin varsayılan store-and-forward
kipinde aktarımı başlatan şey bu yazmadır; uzunluk yazmacına (TLR) değer
girilene kadar veri FIFO'da bekler. Ve uzunluk bir kez verildiği için
`tlast` **bir kez**, paketin sonunda çıkar. `NO_OF_PACKETS` ve
`MAX_PACKET_LEN` adları yanıltıcıdır: tek `iTxSetLen` çağrısı olduğu için
4'er sözcüklük 64 ayrı paket değil, 1.024 baytlık tek paket gider.

Alma tarafı kesmeyle yürür: alma kesmesi (`XLLF_INT_RC_MASK`) geldiğinde
işleyici gelen veriyi `DestinationBuffer`'a okur. `Done` bayrağı gönderim
tamamlanma kesmesinde (`XLLF_INT_TC_MASK`) 1 yapılır; `main` bu bayraktan
sonra kaynak ve hedef tamponlarını karşılaştırır. Kolay karıştırılan
nokta: `Done` yalnız gönderimin bittiğini bildirir; alımın bittiğini
ayrıca göstermez. `Done` ve `Error` bayrakları burada `volatile int` tanımlıdır (Bölüm 88.4).

### Yazılım modeliyle çalıştırma

Program, Bölüm 89.2'deki yöntemle QEMU'da çalıştırıldı. Modelde FIFO'nun
derinliği 512 sözcüktür (IP bunun 508'ini kullandırır) ve TXD çıkışı,
tasarımdaki gibi RXD girişine bağlıdır. Hocanın kodu ve Xilinx sürücüsü
değiştirilmedi. Program `-O0` ve `-O2` ile aynı çıktıyı verdi (`[FIFO]` satırı
modelindir):

```
--- Entering main() ---
Transmitting Data ...
  [FIFO] 256 word'luk paket alindi
Receiving Data...
Comparing data...
Successfully ran Axi Streaming FIFO Interrupt Example
--- Exiting main() ---
```

Bayrakların `volatile` olması burada `-O2`'yi de kurtarır. Yukarıda koddan
okunan iki sınır da ayrıca denendi:

- **`Done` alımı beklemez.** Modelde alımın bitişi gönderimden 1 ms sonraya
  alınınca program, veri daha gelmeden karşılaştırmaya geçti ve hata verdi.
  Tasarımda iki olay birbirine çok yakın olduğundan bu görülmez; araya
  gecikmesi olan bir blok girerse görülür. Güvenilir ölçüt, alma kesmesinde
  kurulan ayrı bir bayraktır.
- **Sığmayan veri sessizce atlanır.** `NO_OF_PACKETS` 128 yapılıp 512 sözcük
  gönderilmek istenince yalnızca 508'i gitti. Uzunluk yazmacına 512
  sözcüğün boyu yazıldığı için model, IP'nin belgesindeki gibi, uyuşmazlığı
  hata kesmesiyle bildirdi ve program bunu yakaladı.

## 90.4 ILA tuzağı: saat işlemciden geliyor

Dersin öne çıkan pratik noktalarından biri budur.

Hoca ILA'yı tasarıma ekliyor, karta güç verip bitstream'i yüklüyor — ve
Vivado Hardware Manager'da ILA görünmüyor.

Sebep: **ILA'nın saati Zynq PS'den geliyor.** Tasarımdaki tüm saatler
`FCLK_CLK0` üzerinden besleniyor (Bölüm 78.3'te doğrulanan 100 MHz
zinciri). Ama PS yapılandırılmadan beklenen `FCLK_CLK0` yoktur. Saati
olmayan bir ILA çalışmaz; Hardware Manager onu göremez.

Çözüm: Vitis'ten C kodunu hata ayıklama kipinde başlatmak. `ps7_init`
PS'yi yapılandırınca (Bölüm 85.3'teki yazmaç yazma dizisi) saat
üretilmeye başlıyor ve ILA Vivado'da beliriyor. `ps7_init`, hata
ayıklamada JTAG üzerinden `ps7_init.tcl` ile, kalıcı açılışta ise FSBL
içindeki `ps7_init.c` ile uygulanır (Bölüm 85.3).

Bu tuzağın kökeni Bölüm 77.5'te belgelenmişti. ZedBoard'da **iki
osilatör** var: PS için 33,333 MHz, PL için bağımsız 100 MHz (Y9 pini).
Bölüm 77'deki tasarım ikinciyi kullandığı için işlemciye hiç ihtiyaç
duymuyordu. Bu tasarım ise PS'den türetilen saati kullanıyor;
Bölüm 78.3'te belirtildiği gibi PL, PS yapılandırılmadan çalışamaz. ILA'nın
görünmemesi bunun somut sonucudur.

Öneri: PL'de PS'den bağımsız çalışması gereken bir tasarım bölümü varsa,
o bölümün saati PL tarafındaki osilatörden gelmelidir. Yalnız ILA'nın
saatini değiştirmek çözüm değildir: ILA, izlediği sinyallerle aynı saat
bölgesinde (clock domain) olmalıdır. PS'nin yapılandırılamadığı durumlar incelenmek
istendiğinde bu ayrım önem kazanır; saati PS'den gelen bir ILA o anda
çalışmaz.

## 90.5 Dalga formunda görülen

ILA'da `tvalid`'in yükselen kenarına tetikleyici kuruluyor (yakalama derinliği
1.024 örnek), Vitis'te kesme noktasından devam ediliyor ve yakalanan dalga
formu inceleniyor. Videoda
raporlanan gözlemler:

| Gözlem | Anlamı |
|---|---|
| `tdata` her çevrimde artan değerler taşıyor | Sayaç deseni akıyor |
| Yakalanan pencerede `tready` sıfıra düşmüyor | Bu aktarımda alıcı hazır; backpressure görülmüyor |
| Son sözcükte `tlast` = 1 | Paket sonu işaretlendi |

İkinci satırın olası açıklaması şudur: alıcı, aynı FIFO'nun alım
tarafıdır ve bu kısa paketi alacak yeri vardır. Alıcının yetişemediği bir
sistemde `tready` düşebilir; Bölüm 82.6'da anlatılan geri basınç o zaman
görünür hale gelir.

Dalga formunda gözlenen `tvalid`/`tready` el sıkışması, Bölüm 82.3'te
AXI4-Lite için simülasyondaki çevrim dizisiyle gösterilen kuralın
donanımda, akış hattındaki karşılığıdır. Orada `valid`/`ready`
çiftinin aynı kenarda buluşması çevrim çevrim gösterilmişti; burada aynı
kural gerçek donanımda gözleniyor.

## 90.6 ILA ile simülasyonun iş bölümü

Bölüm 81.6'da kesme noktalarının bir sınırı not edilmişti: **işlemci
durdurulduğunda PL durmaz.** Bu derste o notun sonucu görülüyor:
kesme noktası PL'yi durdurmadığı ve PL sinyallerinin çevrim çevrim
davranışını göstermediği için PL tarafı ayrıca ILA ile izleniyor.

| Araç | Neyi görür | Neyi göremez |
|---|---|---|
| Vitis kesme noktası | İşlemcinin durumu, değişkenler | PL sinyallerinin çevrim çevrim davranışı |
| ILA | Seçilen PL sinyallerinin donanımdaki çevrim çevrim değerleri | Seçilmeyen sinyaller, yakalama derinliğini (BRAM ile sınırlı) aşan süre, saat çevrimi içindeki zamanlama, işlemcinin iç durumu |
| Simülasyon (GHDL/UVVM) | Modellenen her şeyi, tekrarlanabilir biçimde | Gerçek zamanlama, gerçek kart, modellenmeyen davranış |

Üçü birbirinin yerine geçmiyor. Bu dersin yaptığı da ilk ikisini
**birlikte** kullanmak: önce Vivado'da ILA tetikleyicisi kuruluyor, sonra
Vitis'te kesme noktasından devam ediliyor (90.5).

Üçüncü satır, Bölüm 80.7, 82.9 ve 83.7'de ele alınan testbench'lerle
donanım olmadan yapılabilecek doğrulamadır: ILA'nın sağlamadığı
tekrarlanabilirliği verir, ama gerçek kartın davranışını göstermez.

## 90.7 Sıradaki: özel bir stream IP'si

Hoca dersin sonunda bir AXI-Stream örneği daha yapacağını, bu kez DMA'nın da
işin içine gireceğini söylüyor: veri DDR'a yazılacak, sonra işlemci onu
okuyup işleyecek ○. Yayımlanan bir sonraki ders (Bölüm 91) ise hazır FIFO yerine
**özel bir AXI-Stream IP'si** yazıyor.

Bu IP'nin kaynağı depoda hazır: `ders17/axis_coprocessor_v1_0.vhd` (236 satır)
ve `ders17/axis_coprocessor_v1_0_S00_AXI.vhd` (395 satır). Bölüm 82.7'de
bu IP'nin üç arayüzü sayılmıştı — bir AXI4-Lite kontrol portu, bir
stream girişi, bir stream çıkışı. Kontrol portundan beslenen bir
`operation` sinyali de var, yani IP'nin ne yapacağı yazılımdan
seçiliyor.

`ders18/` klasöründe o IP'nin tamamlanmamış UVVM testbench'i (253 satır, Bölüm 91.9) bulunur;
Bölüm 82.9 ve 83.7'de ele alınan AXI-Lite ve AXI4-Full testbench'lerinin
AXI-Stream karşılığıdır.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 16. dersine dayanır; kod: github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders16 klasörü. ✔ Kodla doğrulandı: sabitler, gönderme döngüsü, paket uzunluğu ve alma tarafındaki kesme akışı. ✔ Çalıştırılarak doğrulandı (QEMU ve kitabın FIFO modeli): 90.3'teki çıktılar. ◐ Betikten doğrulandı: IP listesi, bağlantılar ve ILA ayarları. ○ Videoya özgü: ILA'nın görünmemesi ve çözümü, dalga formu gözlemleri.*
