# Bölüm 76 — Zynq-7000 Mimarisi: PS ve PL

Bu bölüm serinin kavramsal omurgası. Hoca dersi tamamen Xilinx'in kendi
belgeleri (DS190 ve UG585 TRM) üzerinden işliyor; tek satır kod yok. Bu
bölümdeki teknik bilgilerin çoğu, DS190 başta olmak üzere üretici belgeleriyle
karşılaştırıldı; yalnızca videoya dayanan noktalar bölüm sonundaki notta
belirtilir.

## 76.1 İki alan, tek çip

Zynq-7000 iki bölgeden oluşur:

- **PS (Processing System)** — ARM Cortex-A9 işlemci(ler), önbellekler,
  bellek denetleyicileri, çevre birimleri. Sert, sabit, silikona kazınmış.
- **PL (Programmable Logic)** — Artix-7 veya Kintex-7 sınıfı FPGA dokusu.
  Boş, içine hangi tasarım yüklenirse o olur.

Aralarındaki ana veri yolu AXI'dir; saat, reset, kesme ve EMIO hatları bunu
tamamlar (76.4; EMIO için 76.6). Bu kısmın kalan bölümlerinin çoğu bu bağlantının farklı
biçimlerini anlatır.
AXI'de işlemi başlatan tarafa master, yanıt veren tarafa slave denir; protokolün ayrıntısı Bölüm 82'dedir.

İkisi **ayrı güç alanlarındadır**; güç tasarrufu için PL kapatılabilir ve PS
çalışmayı sürdürür. Açılışta önce PS boot eder, PL sonradan yapılandırılır
(76.7).

## 76.2 İşlemci tarafı: APU

PS'nin kalbi **Application Processor Unit (APU)**:

- İki çekirdekli ARM Cortex-A9 MPCore (S ile biten üyelerde tek çekirdek,
  bkz. 76.8); çekirdek başına 2,5 DMIPS/MHz
- Çekirdek başına 32 KB buyruk + 32 KB veri L1 önbelleği (4-yollu,
  bağımsız)
- 512 KB birleşik L2 önbellek (8-yollu, iki çekirdek arasında paylaşımlı)
- Bellek yönetim birimi (MMU), NEON SIMD motoru, kayan nokta birimi
- **Snoop Control Unit (SCU)** — iki çekirdeğin L1 veri önbelleklerini
  donanımla tutarlı tutan birim (bkz. 76.5)
- 256 KB çift portlu çip içi RAM (OCM)
- Sekiz kanallı DMA denetleyicisi (dördü PL'ye ayrılmış)
- Genel kesme denetleyicisi (GIC), üç watchdog, iki üçlü zamanlayıcı (TTC)

Hocanın verdiği 2,5 DMIPS/MHz değeri (DMIPS: Dhrystone testine dayalı bir
başarım ölçüsü) DS190'da aynen geçiyor. ZedBoard'daki -1 hız sınıfı yonganın
azami frekansı olan 667 MHz'de çekirdek başına yaklaşık 1.667, iki çekirdekte toplam yaklaşık 3.330 DMIPS eder. Kabaca bir
konumlandırmayla bu, tipik mikrodenetleyicilerin üstünde, masaüstü
işlemcilerin altında bir yerdir.

**APU üç biçimde kullanılabilir:** tek işlemci, simetrik çift
işlemci (SMP; aynı işletim sistemi iki çekirdeği de kullanır), asimetrik çift
işlemci (her çekirdek ayrı yazılım çalıştırır).
Depoda C kodu bulunan derslerde uygulamalar tek çekirdekte bare-metal çalışıyor; ikinci çekirdek kullanılmıyor.

## 76.3 Bellek haritası

Zynq 4 GB adres alanı kullanır. DS190'ın kendi tablosu:

| Başlangıç adresi | Boyut | Ne var |
|---|---|---|
| `0x0000_0000` | 1.024 MB | DDR DRAM ve OCM |
| `0x4000_0000` | 1.024 MB | **PL AXI slave portu #0** |
| `0x8000_0000` | 1.024 MB | **PL AXI slave portu #1** |
| `0xE000_0000` | 256 MB | Giriş/çıkış çevre birimleri (IOP; UART, SPI, I2C gibi, bkz. 76.6) |
| `0xF000_0000` | 128 MB | Ayrılmış |
| `0xF800_0000` | 32 MB | APB üzerinden programlanabilir yazmaçlar |
| `0xFA00_0000` | 32 MB | Ayrılmış |
| `0xFC00_0000` | 64 MB − 256 KB | Quad-SPI doğrusal adres tabanı (fiilen 32 MB destekleniyor) |
| `0xFFFC_0000` | 256 KB | Yüksek adrese eşlenmiş OCM |

Tablodaki PL slave portu #0 ve #1'e işlemci sırasıyla `M_AXI_GP0` ve
`M_AXI_GP1` üzerinden erişir (76.4).
`0xC000_0000`–`0xDFFF_FFFF` aralığı (512 MB) DS190'ın tablosunda yer almaz; satırların toplamı bu yüzden 4 GB'tan azdır.

Tablonun ikinci ve üçüncü satırı bu kitap için kritik.
**`M_AXI_GP0` ya da `M_AXI_GP1` üzerinden işlemciye bağlanan her AXI slave IP'si, işlemcinin gözünde `0x4000_0000` ya da `0x8000_0000`'dan başlayan pencerelerde görünür.**
Vitis'te `xparameters.h` açılıp bir `XPAR_..._BASEADDR` görüldüğünde, o sayı
bu tablonun bir yerinden geliyor.

**Depo ile doğrulama.** Depodaki üç tasarımın blok tasarımı betiklerinde
PL'deki IP'lere işlemcinin adres uzayında atanan adresler, tablonun PL slave
portu #0 penceresine düşüyor:

| Ders (Bölüm) | IP | Atanan adres | Aralık | Bölge |
|---|---|---|---|---|
| 14 (88) | AXI BRAM denetleyici | `0x4000_0000` | 32 KB | GP0 penceresinin başı |
| 15 (89) | AXI CDMA (Central Direct Memory Access; AXI-Lite) | `0x7E20_0000` | 64 KB | GP0 penceresi |
| 16 (90) | AXI-Stream FIFO | `0x43C0_0000` | 64 KB | GP0 penceresi |

Üçü de `0x4000_0000`–`0x7FFF_FFFF` aralığında. Vivado'nun atadığı
`0x43C0_0000`'ın neden bu aralıkta olduğu böylece anlaşılıyor; pencere
içindeki kesin konumu aracın otomatik adres ataması belirler.

Bir de ters yönde doğrulama var. Ders 15'in tasarımında (Bölüm 89) CDMA,
DDR'ye HP0 portu üzerinden erişiyor ve o segmentin adı betikte aynen
`HP0_DDR_LOWOCM` — yani "DDR ve alçak adresli OCM". Atanan aralık
`0x0000_0000`'dan başlıyor ve boyu `0x2000_0000`, yani tam 512 MB. ZedBoard'un DDR3 kapasitesiyle birebir
örtüşüyor.

> **1 GB ile 512 MB farkı.** 1 GB, DDR için ayrılan azami adres alanıdır;
> ZedBoard'daki DDR3 ise 512 MB'tır (ZedBoard Hardware User's Guide) ve
> betikte atanan aralık bununla uyumludur. Bellek testi yazılırken ya da
> linker script düzenlenirken (Bölüm 86) önem taşıyan bir ayrımdır.

Hocanın belirttiği bir imkân da bu tablodan okunabilir: OCM toplam
256 KB'tır; tümü yüksek adrese eşlendiğinde `0xFFFC_0000`'dan başlar. Küçük
bir bare-metal program DDR'ye hiç dokunmadan tamamen OCM içinde çalışabilir.
Bundan ayrı olarak, bu yüksek adres bölgesinin bellek öznitelikleri koddan
ayarlanabilir: Ders 14'ün kodundaki (Bölüm 88)
`Xil_SetTlbAttributes(0xFFFF0000, 0x14de2)` çağrısı, bu adresi içeren 1 MB'lık bölümü normal, paylaşımlı ve önbelleklenmeyen bellek yapar.
Yüksek adresli OCM de bu bölümün içindedir; çağrı adres eşlemesini
değiştirmez.

## 76.4 PS–PL arayüzleri

Zynq'te PS ile PL arasında dokuz AXI portu vardır ve hangisinin
seçildiği, tasarımın veri aktarım başarımını önemli ölçüde etkileyebilir:

| Port | Yön | Genişlik | Ne için |
|---|---|---|---|
| **`M_AXI_GP0/1`** | PS master → PL slave | 32 bit | İşlemci PL'deki IP'nin yazmaçlarını okur/yazar |
| **`S_AXI_GP0/1`** | PL master → PS slave | 32 bit | PL, PS'ye genel amaçlı erişir |
| **`S_AXI_HP0–3`** | PL master → PS belleği | 32/64 bit | Yüksek başarımlı veri aktarımı; DDR ve OCM'ye doğrudan |
| **`S_AXI_ACP`** | PL master → APU | 64 bit | Önbellek tutarlı erişim |

Port adlarındaki M ve S, PS'nin rolünü gösterir: `M_AXI` portlarında master PS'dir, `S_AXI` portlarında master PL'dedir.

Bunlara ek olarak: PL'ye dört saat çıkışı (`FCLK_CLK0–3`), dört reset çıkışı (`FCLK_RESET0_N–3_N`), PL'den PS'ye 16 paylaşımlı kesme hattı ve EMIO (bkz. 76.6).

**HP portlarının ayırt edici özelliği:** doğrudan bellek alt sistemine
bağlanırlar, merkezi ara bağlantıyı (central interconnect) atlarlar.
Her birinde 1 KB'lık FIFO tamponlaması vardır. Dört HP portu, FIFO'lar üzerinden
PL–bellek ara bağlantısına girer. Bu ara bağlantının üç çıkış portundan
ikisi DDR denetleyicisine, biri OCM'ye gider; dolayısıyla her HP portu hem
DDR'ye hem OCM'ye erişebilir. Yani bir hızlandırıcının DDR'den
büyük blok okuması gerektiğinde doğru kapı GP değil HP'dir.

**Depodaki kullanım.** Betiği depoda bulunan üç tasarımda kullanılan
portlar:

| Ders (Bölüm) | Kullanılan port ve sinyaller |
|---|---|
| 14 (88) | `M_AXI_GP0`, `FCLK_CLK0`, `FCLK_RESET0_N` |
| 15 (89) | `M_AXI_GP0`, `FCLK_CLK0`, `FCLK_RESET0_N`, `S_AXI_HP0`, `IRQ_F2P` |
| 16 (90) | `M_AXI_GP0`, `FCLK_CLK0`, `FCLK_RESET0_N`, `IRQ_F2P` |

Bu üç tasarımda GP1, `S_AXI_GP`, HP1–3 ve ACP kullanılmıyor; `S_AXI_HP0` yalnızca Ders 15'in tasarımında var. ACP'nin
bu üç tasarımın hiçbirinde kullanılmadığını akılda tutmak gerek — bir sonraki başlığın konusu
tam olarak bu.

## 76.5 Önbellek tutarlılığı ve ACP

Hocanın bu dersteki en önemli uyarısı önbellek tutarlılığı (cache
coherency) üzerine. Anlattığı senaryo şu: çift çekirdekli bir sistemde
birinci çekirdek bir veriyi günceller, ama güncel değer henüz L1/L2
önbellekte durmaktadır, dış DDR'ye yazılmamıştır. Bu sırada ikinci çekirdek
aynı adresi DDR'den okursa **eski değeri** alır. Hoca bunun bilgisayar
mimarisinde ciddi bir problem ve araştırma alanı olduğunu belirtiyor —
haklı olarak.

Zynq'in iki çekirdeği arasında bu sorunu, SMP yapılandırmasında ve
paylaşımlı (shareable) olarak işaretlenmiş bellek için SCU donanımla çözer; L2 zaten ortaktır.

SCU'nun adındaki "snoop" (gözetleme) yöntemin de adıdır: bir çekirdeğin bellek
işlemleri öteki önbelleklerin içeriğiyle karşılaştırılır. ARM'ın uygulama
notuna göre Cortex-A9 MPCore bunun için **MESI** protokolünü destekler.
Önbellekteki her satır dört durumdan birindedir:

| Durum | Anlamı |
|---|---|
| **M**odified | Satır yalnızca bu önbellekte var ve bellektekinden yeni |
| **E**xclusive | Satır yalnızca bu önbellekte var, bellektekiyle aynı |
| **S**hared | Satır başka bir önbellekte de var, bellektekiyle aynı |
| **I**nvalid | Satır geçersiz |

Yukarıdaki senaryoda birinci çekirdek satırı güncellediğinde onun kopyası M
olur, ikinci çekirdekteki kopya varsa I'ya düşer. İkinci çekirdek aynı adresi
okuduğunda SCU, çekirdeklerin L1 etiketlerinden tuttuğu kopyaya bakıp güncel
satırı bellekten değil öteki önbellekten getirir. Çekirdek sayısı arttıkça her
işlemi bütün önbelleklere duyurmak pahalılaşır; büyük sistemlerde bu yüzden
hangi satırın hangi önbellekte olduğunu tutan bir **dizin** (directory)
kullanılır.

Aynı problem PL için de geçerlidir, hatta daha sinsi biçimde: PL'deki bir
hızlandırıcı DDR'ye yazar, işlemci o adresi okur, ama önbellekteki bayat
kopyayı görür. Ya da tersi.
PL'nin HP portları SCU'dan geçmez; bu yolda tutarlılık yazılımla sağlanır.

PL ile işlemci arasındaki paylaşım için iki farklı çözüm vardır:

**1. ACP (Accelerator Coherency Port).** 64-bit AXI slave arayüz. Kritik
noktası: PL'yi doğrudan Cortex-A9'ların **snoop control unit**'ine bağlar.
Böylece tutarlı erişim olarak işaretlenen PL işlemleri, işlemcinin L1 ve L2
önbellekleriyle tutarlı yürütülür. DS190 bunu, klasik önbelleği boşaltıp
yeniden yükleme yöntemine kıyasla düşük gecikmeli bir yol olarak tanımlar.

**2. Yazılımla önbellek yönetimi.** PL okuyacaksa ilgili adres aralığı önce
önbellekten belleğe boşaltılır (flush); PL yazacaksa hedef aralık aktarım
başlamadan önce yine boşaltılır, aktarım bittikten sonra da işlemci okumadan
önce geçersiz kılınır (invalidate). Daha kaba yol, veri önbelleğini
tamamen kapatmaktır.

**Ders 14 ve Ders 15'in kodlarındaki tercih ikincisi ve en kaba biçimi.**
Bu iki dersin (Bölüm 88 ve 89) C dosyalarının ikisi de veri aktarımından önce şunu çağırıyor:

```c
Xil_DCacheDisable();
```

Bu çağrı hem L1 veri önbelleğini hem L2'yi devre dışı bırakır (L1 buyruk
önbelleği açık kalır). Veri erişimleri doğrudan belleğe gittiği için işlemci
ile PL arasında bayat kopya sorunu kalmaz.

Bu, öğretici bir tasarımda makul bir sadeleştirme. Ama bir bedeli var ve
o bedel özellikle Bölüm 88–89'da önemli: o bölümler bellek aktarım
başarımını ölçüyor ve **ölçümler veri önbelleği kapalıyken alınıyor.**
Rakamlar yalnızca önbelleğin kapalı olduğu bu koşuldaki karşılaştırmayı
gösterir; önbellek açıkken hem mutlak değerler hem mekanizmalar arasındaki
oranlar değişebilir. Bölüm 88 ve 89'daki ölçümler okunurken bu kayıt akılda
tutulmalıdır.

## 76.6 MIO ve EMIO

PS'nin çevre birimleri (UART, SPI, I2C, CAN, Ethernet, USB, SD, QSPI…) çipin dışına doğrudan **en fazla 54 çok amaçlı pin** üzerinden çıkar. Bunlara **MIO
(Multiplexed I/O)** denir. Bu pinler, tüm çevre birimlerinin aynı anda
kullanılmasına yetmez; her birim önceden tanımlı pin gruplarından birine
atanır.

Pin yetmediğinde ikinci bir yol vardır: **EMIO (Extendable Multiplexed
I/O)**. Çevre birimi sinyali bu kez PL üzerinden geçirilip PL'nin
pinlerinden dışarı çıkarılır. Çevre birimlerinin çoğu EMIO'ya
yönlendirilebilir, ama tamamı değil; örneğin USB ve Quad-SPI yalnızca MIO
üzerinden çıkar.

Aradaki fark yalnızca pin sayısı değil. MIO üzerinden çıkan bir çevre
birimi PL'ye hiç dokunmaz; EMIO kullanıldığında PL'nin yapılandırılmış
olması gerekir. ZedBoard'daki beş Pmod başlığından dördü PL tarafında,
biri (JE1) doğrudan MIO pinlerine bağlı — bu ayrımın karttaki somut
karşılığı.

## 76.7 Boot: her zaman önce PS

Zynq'in klasik FPGA'dan en belirgin ayrıldığı yer burası. Klasik bir
FPGA'da açılışta bitstream yüklenir ve devre çalışmaya başlar. Zynq'te
sıra terstir:

1. Güç açılışı resetinde **mod pinleri** okunur, birincil boot aygıtı belirlenir (NOR, NAND, Quad-SPI, SD ya da JTAG).
2. Cortex-A9 çekirdeklerinden biri çip içi ROM'daki kodu çalıştırır ve
   **FSBL**'yi (First Stage Boot Loader) boot aygıtından OCM'ye kopyalar.
3. İşlemci FSBL'yi çalıştırır.
   FSBL, PS'nin başlangıç ayarlarını tamamlar ve **isterse** PL'yi yapılandırır — ya da bunu sonraya bırakır.
4. FSBL ardından ya doğrudan kullanıcı uygulamasını ya da U-Boot gibi
   ikinci aşama bir yükleyiciyi (SSBL) yükler.

Bu zincir, kartın flash bellekten ya da SD karttan kendi başına açıldığı
durum (bağımsız boot) içindir; JTAG kipinde kod ve bitstream geliştirme bilgisayarından yüklenebilir.

Bu zincirin özeti: **Bağımsız boot'ta PL'yi yazılım yapılandırır.** Zynq
klasik bir FPGA gibi değil, işlemci tabanlı bir SoC gibi boot eder. Bölüm
85'in konusu olan QSPI flash imajı hazırlama işi tam olarak bu zincirin paketlenmesidir.

## 76.8 Ailenin ölçeklenmesi

Hoca iki yönde ölçeklemeden söz ediyor.

**Aşağı doğru: tek çekirdek.** Hocanın anlatımına göre Zynq başlangıçta çift
çekirdekli çıkmış; ikinci çekirdeğin maliyetini ve güç tüketimini gereksiz bulan
müşterilerin talebi üzerine Xilinx tek çekirdekli sürümler de üretmiş. DS190'ın aile tablosu tek çekirdekli üyeleri
listeliyor: **Z-7007S, Z-7012S ve Z-7014S** tek çekirdekli Cortex-A9 taşıyor, geri kalan yedi
üye çift çekirdekli. Sondaki "S" harfi tam olarak bunu gösteriyor.

**Yukarı doğru: UltraScale+ ve RFSoC.**
Hocanın tezi şu: daha yeni nesil çipler (Zynq UltraScale+ MPSoC, RFSoC) üyesine göre iki ya da dört çekirdekli Cortex-A53 gibi çok daha güçlü işlemciler taşısa da mimari mantık ve AXI altyapısı aynı; Zynq-7000 öğrenmek de hocanın değerlendirmesine göre yeni nesli anlamak için zorunlu temel.

MPSoC'un veri sayfasıyla (DS891) karşılaştırıldığında temel PS/PL ayrımı,
PL'ye dört saat ve dört reset çıkışı, SCU'ya bağlanan ACP ve "işlemciler her
zaman önce boot eder" ilkesi korunuyor. Başlıca farklar arasında şunlar var:
64-bit A53 çekirdekleri, çift çekirdekli Cortex-R5F, DDR4/LPDDR4 desteği,
128/64/32 bit HP portları, 128 bit ACP, ek ACE ve HPC portları. Karşılaştırma
yalnızca MPSoC içindir, RFSoC'u kapsamaz; bu sınır içinde temel PS/PL kalıbı
büyük ölçüde korunuyor.

## 76.9 Serinin yol haritası: aynı uygulama, üç mimari

Dersin sonunda hoca serinin öğretim planını açıklıyor ve bu plan, bu kısmın
77–81. bölümlerinin yapısını belirliyor. AXI teorisine girmeden
önce, **aynı basit uygulama (anahtar–LED) art arda üç farklı mimaride**
kuruluyor:

| Aşama | Mimari | İşlemcide uygulama yazılımı var mı? | Bölüm |
|---|---|---|---|
| 1 | Yalnızca PL, VHDL ile | Hayır | 77 |
| 2 | PS + hazır **AXI GPIO IP**'si + C kodu | Evet | 78, 79 |
| 3 | PS + özel yazılmış **custom IP** + C sürücüsü | Evet | 80, 81 |

Bu üçleme iyi kurulmuş bir pedagoji. Birinci aşama, Zynq'in bir FPGA
olarak da kullanılabildiğini gösterir — işlemci için uygulama yazılımı
yazılmaz. İkinci aşama, hazır bir IP'yi işlemciye bağlamayı öğretir; AXI
vardır ama görünmez, çünkü IP'yi Xilinx yazmıştır. Üçüncü aşama AXI'yi
görünür kılar: özel bir IP yazıldığında AXI slave arayüzünün kodu görünür
hâle gelir ve anlaşılması gerekir.

Yani AXI önce teorik bir ders olarak değil, üçüncü aşamada karşılaşılan bir
ihtiyaç olarak geliyor; teorisi bunun ardından ele alınıyor. AXI'yi anlatan Bölüm 82'nin (Ders 8, "AXI Bus
Nedir?") neden Bölüm 80–81'den **sonra** geldiği de böylece anlaşılıyor.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 2. dersine dayanır; adres, port ve önbellek örnekleri github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders14, ders15 ve ders16 klasörlerindendir. ✔ Kodla doğrulandı: ders14 ve ders15 kodlarındaki `Xil_DCacheDisable()` çağrısı ve ders14 kodundaki `Xil_SetTlbAttributes` çağrısı. ◐ Belgeden ya da betikten doğrulandı: APU özellikleri, bellek haritası, PS–PL portları, MIO/EMIO, boot sırası ve aile üyeleri (DS190, DS891, ZedBoard Hardware User's Guide); adres atamaları ve port kullanımı (blok tasarımı betikleri); MESI ve SCU'nun etiket kopyası (ARM Application Note 228, DAI 0228A, 2.1). MESI ve dizin açıklaması bu kitabın eklemesidir; konu Oğuz Ergin'in Bilgisayar Mimarisi dersinin "Önbellek Tutarlılığı" sunumunda (s. 3–13) ve Onur Mutlu'nun Digital Design and Computer Architecture dersinde (Bahar 2026, Ders 23, s. 114–124) işlenir. ○ Videoya özgü: önbellek tutarlılığı uyarısı, tek çekirdekli sürümlerin çıkış öyküsü, yeni nesle ilişkin değerlendirme ve serinin öğretim planı.*
