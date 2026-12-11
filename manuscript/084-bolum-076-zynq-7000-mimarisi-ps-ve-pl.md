# Bölüm 76 — Zynq-7000 Mimarisi: PS ve PL

Bu bölüm serinin kavramsal omurgası. Hoca dersi tamamen Xilinx'in kendi
belgeleri (DS190 ve UG585 TRM) üzerinden işliyor; tek satır kod yok. Aynı
belgeler bu bölümün de kaynağı, dolayısıyla anlatılanların tamamı birinci
elden doğrulanabildi.

## 76.1 İki alan, tek çip

Zynq-7000 iki bölgeden oluşur:

- **PS (Processing System)** — ARM Cortex-A9 işlemci(ler), önbellekler,
  bellek denetleyicileri, çevre birimleri. Sert, sabit, silikona kazınmış.
- **PL (Programmable Logic)** — Artix-7 veya Kintex-7 sınıfı FPGA dokusu.
  Boş, ne yazarsanız o.

Aralarındaki bağlantı AXI. Bu kitabın geri kalanının neredeyse tamamı, o
bağlantının farklı biçimlerini anlatıyor.

İkisi **ayrı güç alanlarındadır.** PL kapalıyken PS çalışabilir; tersi
mümkün değildir. Güvenlik gerekçesiyle PL, PS'den önce açılamaz.

## 76.2 İşlemci tarafı: APU

PS'nin kalbi **Application Processor Unit (APU)**:

- İki adet ARM Cortex-A9 MPCore, her biri 2,5 DMIPS/MHz
- Çekirdek başına 32 KB buyruk + 32 KB veri L1 önbelleği (4-yollu,
  bağımsız)
- 512 KB birleşik L2 önbellek (8-yollu, iki çekirdek arasında paylaşımlı)
- Bellek yönetim birimi (MMU), NEON SIMD motoru, kayan nokta birimi
- **Snoop Control Unit (SCU)** — iki çekirdeğin önbelleklerini birbirine
  bağlayan birim
- 256 KB çift portlu çip içi RAM (OCM)
- Sekiz kanallı DMA denetleyicisi (dördü PL'ye ayrılmış)
- Genel kesme denetleyicisi (GIC), üç watchdog, iki üçlü zamanlayıcı (TTC)

Hocanın DMIPS rakamı (2,5 DMIPS/MHz) DS190'da aynen geçiyor. 667 MHz'de
çekirdek başına kabaca 1.670 DMIPS eder — iki çekirdekle 3.300 civarı.
Bu, mikrodenetleyici sınıfının çok üstünde, masaüstü işlemcinin çok
altında bir yer.

**Cortex-A9 çalışma kipleri** üç türlü: tek işlemci, simetrik çift
işlemci (aynı işletim sistemi iki çekirdeği de kullanır), asimetrik çift
işlemci (her çekirdek ayrı yazılım koşar). Bu seri tek çekirdekli
bare-metal ilerliyor; ikinci çekirdek boşta duruyor.

## 76.3 Bellek haritası

Zynq 4 GB adres alanı kullanır. DS190'ın kendi tablosu:

| Başlangıç adresi | Boyut | Ne var |
|---|---|---|
| `0x0000_0000` | 1024 MB | DDR DRAM ve OCM |
| `0x4000_0000` | 1024 MB | **PL AXI slave portu #0** |
| `0x8000_0000` | 1024 MB | **PL AXI slave portu #1** |
| `0xE000_0000` | 256 MB | IOP çevre birimleri |
| `0xF000_0000` | 128 MB | Ayrılmış |
| `0xF800_0000` | 32 MB | APB üzerinden programlanabilir yazmaçlar |
| `0xFA00_0000` | 32 MB | Ayrılmış |
| `0xFC00_0000` | 64 MB − 256 KB | Quad-SPI doğrusal adres tabanı (fiilen 32 MB destekleniyor) |
| `0xFFFC_0000` | 256 KB | Yüksek adrese eşlenmiş OCM |

Tablonun ikinci ve üçüncü satırı bu kitap için kritik. **PL'ye koyduğunuz
her AXI slave IP'si, işlemcinin gözünde 0x4000_0000 ya da 0x8000_0000'den
başlayan pencerelerde görünür.** Vitis'te `xparameters.h` açıp bir
`XPAR_..._BASEADDR` gördüğünüzde, o sayı bu tablonun bir yerinden geliyor.

**Depo ile doğrulama.** Bu tabloyu, serinin ilerleyen derslerinde
üretilmiş gerçek block design'ların Tcl betikleriyle karşılaştırdım.
Tamamı öngörülen pencerelere düşüyor:

| Ders | IP | Atanan adres | Aralık | Bölge |
|---|---|---|---|---|
| 14 | AXI BRAM denetleyici | `0x4000_0000` | 32 KB | GP0 penceresinin başı |
| 15 | AXI CDMA (AXI-Lite) | `0x7E20_0000` | 64 KB | GP0 penceresi |
| 16 | AXI-Stream FIFO | `0x43C0_0000` | 64 KB | GP0 penceresi |

Üçü de `0x4000_0000`–`0x7FFF_FFFF` aralığında, yani PL slave portu #0'ın
içinde. Vivado'nun otomatik atadığı `0x43C0_0000`'in nereden geldiği de
böylece anlaşılıyor: keyfî bir sayı değil, bu tablonun ikinci satırının
içinde bir yer.

Bir de ters yönde doğrulama var. Ders 15'in tasarımında CDMA, DDR'ye HP0
portu üzerinden erişiyor ve o segmentin adı betikte aynen
`HP0_DDR_LOWOCM` — yani "DDR ve alçak adresli OCM". Atanan aralık
`0x2000_0000`, tam 512 MB. ZedBoard'un DDR3 kapasitesiyle birebir
örtüşüyor.

> **Bir sayı düzeltmesi.** Video özetinde DDR "1 GB" olarak geçiyor.
> Doğrusu şu: 1 GB, **denetleyicinin adresleyebileceği azami alan.**
> ZedBoard'a fiilen takılı olan DDR3 512 MB ve yukarıdaki Tcl satırı bunu
> doğruluyor. Bellek testi yazarken ya da linker script düzenlerken
> (Ders 12) fark eden bir ayrım.

Hocanın belirttiği bir imkân da bu tablodan okunabilir: OCM 256 KB'lık
bir bloktur ve `0xFFFC_0000`'e eşlenebilir. Küçük bir bare-metal program
DDR'ye hiç dokunmadan tamamen OCM içinde koşabilir. Depodaki Ders 14
kodunda bunun izi var — `Xil_SetTlbAttributes(0xFFFF0000, ...)` çağrısı
tam da bu yüksek adresli OCM penceresini yapılandırıyor.

## 76.4 PS–PL arayüzleri

Zynq'te PS ile PL arasında dokuz AXI portu vardır ve hangisini
seçtiğiniz tasarımın başarımını belirler:

| Port | Yön | Genişlik | Ne için |
|---|---|---|---|
| **M_AXI_GP0/1** | PS master → PL slave | 32 bit | İşlemci PL'deki IP'nin yazmaçlarını okur/yazar |
| **S_AXI_GP0/1** | PL master → PS slave | 32 bit | PL, PS'ye genel amaçlı erişir |
| **S_AXI_HP0–3** | PL master → PS belleği | 32/64 bit | Yüksek başarımlı veri aktarımı; DDR ve OCM'ye doğrudan |
| **S_AXI_ACP** | PL master → APU | 64 bit | Önbellek tutarlı erişim |

Bunlara ek olarak: PL'ye dört saat çıkışı (`FCLK_CLK0–3`), dört reset
çıkışı (`FCLK_RESET0_N–3_N`), PL'den PS'ye 16 kesme hattı, ve EMIO.

**HP portlarının ayırt edici özelliği:** doğrudan bellek alt sistemine
bağlanırlar, merkezi ara bağlantıyı (central interconnect) atlarlar.
Her birinde 1 KB derinliğinde FIFO vardır. Dördün ikisi DDR
denetleyicisine, biri OCM'ye gider. Yani bir hızlandırıcının DDR'den
büyük blok okuması gerektiğinde doğru kapı GP değil HP'dir.

**Depo ile doğrulama.** Serideki tüm Tcl betiklerini tarayıp hangi
portların fiilen kullanıldığını saydım:

| Port | Kullanım sayısı |
|---|---|
| `M_AXI_GP0` | 21 |
| `FCLK_CLK0` / `FCLK_RESET0_N` | 15 / 15 |
| `S_AXI_HP0` | 8 |
| `IRQ_F2P` | 8 |
| GP1, HP1–3, ACP | **0** |

Yani seri boyunca yalnızca birer GP ve HP portu, tek saat ve tek reset
kullanılıyor. Diğerleri hiç açılmıyor. Bu bir eksiklik değil, öğretim
tercihi: aynı iki kapıyla ne kadar farklı mimari kurulabildiğini
göstermek, dokuz kapıyı birden tanıtmaktan daha öğretici. Ama ACP'nin
hiç kullanılmadığını akılda tutmak gerek — bir sonraki başlığın konusu
tam olarak bu.

## 76.5 Önbellek tutarlılığı ve ACP

Hocanın bu dersteki en önemli uyarısı önbellek tutarlılığı (cache
coherency) üzerine. Anlattığı senaryo şu: çift çekirdekli bir sistemde
birinci çekirdek bir veriyi günceller, ama güncel değer henüz L1/L2
önbellekte durmaktadır, dış DDR'ye yazılmamıştır. Bu sırada ikinci çekirdek
aynı adresi DDR'den okursa **eski değeri** alır. Hoca bunun bilgisayar
mimarisinde ciddi bir problem ve araştırma alanı olduğunu belirtiyor —
haklı olarak.

Aynı problem PL için de geçerlidir, hatta daha sinsi biçimde: PL'deki bir
hızlandırıcı DDR'ye yazar, işlemci o adresi okur, ama önbellekteki bayat
kopyayı görür. Ya da tersi.

Zynq bu soruna iki farklı çözüm sunar:

**1. ACP (Accelerator Coherency Port).** 64-bit AXI slave arayüz. Kritik
noktası: PL'yi doğrudan Cortex-A9'ların **snoop control unit**'ine bağlar.
Böylece PL'nin yaptığı erişim, işlemcinin L1 ve L2 önbelleklerine tutarlı
biçimde görünür. DS190'ın ifadesiyle bu, klasik "önbelleği boşalt, yeniden
yükle" yönteminden çok daha düşük gecikmeli bir yoldur.

**2. Yazılımla önbellek yönetimi.** Kod, PL ile veri paylaşmadan önce
önbelleği elle boşaltır ya da tamamen kapatır.

**Depodaki tercih ikincisi ve en sert biçimi.** Ders 14 ve Ders 15'in C
dosyalarının ikisi de veri aktarımından önce şunu çağırıyor:

```c
Xil_DCacheDisable();
```

Veri önbelleği baştan sona kapatılıyor. Tutarlılık sorunu böylece kökten
ortadan kalkıyor — çünkü ortada önbellek kalmıyor.

Bu, öğretici bir tasarımda makul bir sadeleştirme. Ama bir bedeli var ve
o bedel özellikle Ders 14–15'te önemli: o dersler bellek aktarım
başarımını ölçüyor ve **ölçümler veri önbelleği kapalıyken alınıyor.**
Çıkan rakamlar aktarım mekanizmalarını birbiriyle karşılaştırmak için
geçerli, ama gerçek bir uygulamanın göreceği mutlak başarımı temsil
etmez. O bölümlere geldiğimizde bu notu tekrar hatırlatacağım.

## 76.6 MIO ve EMIO

PS'nin çevre birimleri (UART, SPI, I2C, CAN, Ethernet, USB, SD, QSPI…)
çipin dışına **54 adet çok amaçlı pin** üzerinden çıkar. Bunlara **MIO
(Multiplexed I/O)** denir. 54 pin, tüm çevre birimlerinin aynı anda
kullanılmasına yetmez; her birim önceden tanımlı pin gruplarından birine
atanır.

Pin yetmediğinde ikinci bir yol vardır: **EMIO (Extendable Multiplexed
I/O)**. Çevre birimi sinyali bu kez PL üzerinden geçirilip PL'nin
pinlerinden dışarı çıkarılır.

Aradaki fark yalnızca pin sayısı değil. MIO üzerinden çıkan bir çevre
birimi PL'ye hiç dokunmaz; EMIO kullanıldığında PL'nin yapılandırılmış
olması gerekir. ZedBoard'daki beş Pmod başlığından dördü PL tarafında,
biri (JE1) doğrudan MIO pinlerine bağlı — bu ayrımın karttaki somut
karşılığı.

## 76.7 Boot: her zaman önce PS

Zynq'in klasik FPGA'dan en belirgin ayrıldığı yer burası. Klasik bir
FPGA'da açılışta bitstream yüklenir ve devre çalışmaya başlar. Zynq'te
sıra terstir:

1. Reset anında **mod pinleri** okunur, birincil boot aygıtı belirlenir
   (NOR, NAND, Quad-SPI, SD ya da JTAG).
2. Cortex-A9 çekirdeklerinden biri çip içi ROM'daki kodu koşar ve
   **FSBL**'i (First Stage Boot Loader) boot aygıtından OCM'ye kopyalar.
3. İşlemci FSBL'yi çalıştırır. FSBL PS'yi başlatır ve **isterse** PL'yi
   yapılandırır — ya da bunu sonraya bırakır.
4. FSBL ardından ya doğrudan kullanıcı uygulamasını ya da U-Boot gibi
   ikinci aşama bir yükleyiciyi (SSBL) yükler.

Cümlenin özeti: **PL'yi yapılandıran şey yazılımdır.** Zynq bir FPGA gibi
değil, bir ASSP gibi boot eder. Ders 11'in konusu olan QSPI flash imajı
hazırlama işi tam olarak bu zincirin paketlenmesidir.

## 76.8 Ailenin ölçeklenmesi

Hoca iki yönde ölçeklemeden söz ediyor; ikisi de doğrulanabildi.

**Aşağı doğru: tek çekirdek.** Zynq başlangıçta çift çekirdekli çıkmış,
sonra piyasadan "benim işime tek çekirdek yetiyor, neden çift çekirdeğin
maliyetini ve gücünü ödeyeyim" talebi gelmiş ve Xilinx tek çekirdekli
sürümler üretmiş. DS190'ın aile tablosu bunu doğruluyor: **Z-7007S,
Z-7012S ve Z-7014S** tek çekirdekli Cortex-A9 taşıyor, geri kalan yedi
üye çift çekirdekli. Sondaki "S" harfi tam olarak bunu gösteriyor.

**Yukarı doğru: UltraScale+ ve RFSoC.** Hocanın tezi şu: daha yeni nesil
çipler (Zynq UltraScale+ MPSoC, RFSoC) dört çekirdekli Cortex-A53 gibi
çok daha güçlü işlemciler taşısa da **mimari mantık ve AXI altyapısı
aynı**, dolayısıyla Zynq-7000 öğrenmek yeni nesli anlamak için zorunlu
temel.

Bu iddiayı UltraScale+'ın kendi veri sayfasıyla (DS891) karşılaştırdım ve
örtüşme çarpıcı: aynı PS/PL ayrımı, PL'ye yine **dört saat ve dört reset
çıkışı**, yine yüksek başarımlı AXI portları, yine SCU'ya bağlanan bir
ACP, ve yine "işlemciler her zaman önce boot eder, PL'yi yazılım
yapılandırır" cümlesi — neredeyse birebir aynı ifadelerle. Değişenler
ölçek ve ek yetenekler: 64-bit A53 çekirdekleri, gerçek zamanlı Cortex-R5
kompleksi, DDR4 desteği, ve HP portlarında 128-bit genişlik. Öğrenilen
kalıp aynı kalıyor.

## 76.9 Serinin yol haritası: aynı uygulama, üç mimari

Dersin sonunda hoca serinin öğretim planını açıklıyor ve bu plan kitabın
II. ve III. kısımlarının yapısını belirliyor. AXI teorisine girmeden
önce, **aynı basit uygulamayı (anahtar–LED) art arda üç farklı mimaride**
kuracaklar:

| Aşama | Mimari | İşlemci devrede mi? | Ders |
|---|---|---|---|
| 1 | Yalnızca PL, VHDL ile | Hayır | 3 |
| 2 | PS + hazır **AXI GPIO IP**'si + C kodu | Evet | 4, 5 |
| 3 | PS + sıfırdan yazılmış **custom IP** + C sürücüsü | Evet | 6, 7 |

Bu üçleme iyi kurulmuş bir pedagoji. Birinci aşama, Zynq'in bir FPGA
olarak da kullanılabildiğini gösterir — işlemci hiç uyandırılmaz. İkinci
aşama, hazır bir IP'yi işlemciye bağlamayı öğretir; AXI vardır ama
görünmez, çünkü IP'yi Xilinx yazmıştır. Üçüncü aşama AXI'yi görünür
kılar: kendi IP'nizi yazdığınızda AXI slave arayüzünü kendiniz
gerçeklemek zorunda kalırsınız.

Yani AXI, teorik bir ders olarak değil, üçüncü aşamada karşılaşılan
zorunluluk olarak geliyor. Ders 8'in ("AXI Bus Nedir?") neden altıncı ve
yedinci derslerden **sonra** geldiği de böylece anlaşılıyor.

---

## Bölüm 76 kaynak notu

- **76.1, 76.2** — ◐ Belgeden doğrulandı. DS190, "Processor System
  Description" ve APU bölümleri. DMIPS/MHz rakamı hocanın söylediğiyle
  birebir aynı.
- **76.3** — ◐ Belgeden doğrulandı (DS190 Tablo 6) **+ ◐ Betikten
  doğrulandı.** Adres eşleşmeleri `ders14/zynq_psdma.tcl`,
  `ders15/zynq_axi_cdma.tcl` ve `ders16/axi_stream_fifo.tcl`
  dosyalarındaki `assign_bd_address` satırlarından okundu. DDR
  kapasitesindeki 1 GB / 512 MB ayrımı, DS190 ile Tcl'deki
  `HP0_DDR_LOWOCM` aralığının (`0x2000_0000`) karşılaştırılmasından
  çıktı; video özetindeki "1 GB" ifadesi denetleyicinin azami adres
  alanıdır, karttaki fiziksel bellek değil.
- **76.4** — ◐ Belgeden doğrulandı (DS190, "PS-PL Interface") + ◐ Betikten
  doğrulandı. Port kullanım sayıları depodaki tüm `.tcl` dosyalarının
  taranmasıyla elde edildi.
- **76.5** — ○ Videoya özgü (hocanın uyarısı) + ◐ Belgeden doğrulandı
  (ACP'nin SCU'ya bağlandığı DS190'dan) + **✔ Kodla doğrulandı**
  (`Xil_DCacheDisable()` çağrıları `ders14/zynq_psdma_tutorial.c:126` ve
  `ders15/znyq_axi_cdma_tutorial.c:137`). Ölçümlerin önbellek kapalıyken
  alındığı tespiti bana ait; ilgili bölümlerde tekrar ele alınacak.
- **76.6, 76.7** — ◐ Belgeden doğrulandı. DS190, "MIO Overview" ve "PS Boot
  and Device Configuration". ZedBoard'daki Pmod dağılımı kart kılavuzundan.
- **76.8** — ○ Videoya özgü (sektörel anekdot ve tez) + ◐ Belgeden
  doğrulandı. Tek çekirdekli üyeler DS190 Tablo 1'den; UltraScale+
  karşılaştırması DS891'den.
- **76.9** — ○ Videoya özgü. Ders numarası eşleştirmesi hocanın kendi
  ders başlıklarından.
