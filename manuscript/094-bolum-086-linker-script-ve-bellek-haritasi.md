# Bölüm 86 — Linker Script ve Bellek Haritası

Bu derste yeni kod yazılmıyor; Xilinx'in hazır test şablonları
çalıştırılıp **kodun bellekte nereye yerleştiği** inceleniyor. Konu kuru
görünüyor ama Ders 14 ve 15'teki başarım karşılaştırmalarının bütün
altyapısı burada kuruluyor.

Depoda bu bölümü doğrulamak için iki gerçek linker script var:
`ders14/lscript.ld` (301 satır) ve `ders15/lscript.ld` (302 satır).

## 86.1 Linker script ne yapar?

Derleyici C kodunu makine koduna çevirir ama **nereye konacağını**
bilmez. Linker script bu boşluğu doldurur: hangi bellek bölgeleri var,
hangi kod parçası hangisine gidecek.

Bare-metal bir sistemde bu soru hayatidir, çünkü ortada bunu sizin
yerinize çözecek bir işletim sistemi yok. Masaüstünde program yazarken
bellek yerleşimi hiç düşünülmez; burada düşünmek zorunludur.

## 86.2 Zynq'in bellek bölgeleri

Depodaki linker script'in `MEMORY` bloğu, kitabın önceki bölümlerinde
parça parça toplanan her şeyi tek listede topluyor:

```
MEMORY
{
   axi_bram_ctrl_0_Mem0 : ORIGIN = 0x40000000, LENGTH = 0x8000
   ps7_ddr_0            : ORIGIN = 0x00100000, LENGTH = 0x1FF00000
   ps7_qspi_linear_0    : ORIGIN = 0xFC000000, LENGTH = 0x1000000
   ps7_ram_0            : ORIGIN = 0x00000000, LENGTH = 0x30000
   ps7_ram_1            : ORIGIN = 0xFFFF0000, LENGTH = 0xFE00
}
```

Açılımı:

| Bölge | Aralık | Boyut | Ne |
|---|---|---|---|
| `ps7_ram_0` | `0x0000_0000`–`0x0002_FFFF` | **192 KB** | OCM, alçak adres |
| `ps7_ddr_0` | `0x0010_0000`–`0x1FFF_FFFF` | **511 MB** | DDR3 |
| `axi_bram_ctrl_0_Mem0` | `0x4000_0000`–`0x4000_7FFF` | 32 KB | PL'deki BRAM |
| `ps7_qspi_linear_0` | `0xFC00_0000`–`0xFCFF_FFFF` | **16 MB** | QSPI doğrusal |
| `ps7_ram_1` | `0xFFFF_0000`–`0xFFFF_FDFF` | 63,5 KB | OCM, yüksek adres |

Bu beş satır, kitabın dört ayrı bölümündeki bulguyu bağımsız olarak
doğruluyor.

**DDR gerçekten 512 MB.** Bölge `0x0010_0000`'dan başlayıp
`0x2000_0000`'da bitiyor — tam 512 MB sınırı. Bölüm 76.3'te Ders 2
özetindeki "1 GB" ifadesini düzeltip doğrusunun 512 MB olduğunu
söylemiştim; linker script bunu bağımsız bir dosyadan teyit ediyor.

Dikkat çeken ayrıntı: DDR sıfırdan değil, **1 MB içeriden** başlıyor.
İlk 1 MB linker'a verilmiyor; orası kesme vektörleri ve FSBL'nin kendi
kullanımı için ayrılmış.

**OCM ikiye bölünmüş, toplamı 256 KB.** `ps7_ram_0` 192 KB, `ps7_ram_1`
63,5 KB; toplam 255,5 KB — fiziksel 256 KB'ın 512 bayt eksiği. İlk
bölgenin **tam 192 KB** olması tesadüf değil: Bölüm 84.3'te FSBL'nin
azami boyutu olarak belgelediğim sayının ta kendisi. Aynı alan boot'ta
FSBL'yi, sonra uygulamayı taşıyor.

`ps7_ram_1`'in adresi `0xFFFF_0000` — Bölüm 76.3'te DS190'dan aldığım
"yüksek adrese eşlenmiş OCM" penceresi. Orada `ders14`'ün C kodundaki
`Xil_SetTlbAttributes(0xFFFF0000, …)` çağrısını not etmiştim; bu bölge
o çağrının hedefi.

**QSPI penceresi tam 16 MB = 2²⁴.** Bölüm 85.4'te kart kılavuzundan
"Zynq yalnızca 24 bit adresleme destekliyor" notunu almıştım.
`LENGTH = 0x1000000` tam olarak 24 bitin kapsadığı alan. Flash 32 MB
olmasına rağmen doğrusal pencere yarısını görüyor; kalanına ancak
dahilî bank değiştirmeyle erişiliyor.

**AXI BRAM `0x4000_0000`'da, 32 KB.** Bölüm 76.3'te bu adresi Tcl
betiğinden okumuştum. Linker script ayrı bir dosya ve aynı şeyi
söylüyor.

## 86.3 Testin asıl fikri: kodu test edilen bellekten çıkarmak

Hocanın bu dersteki en önemli mimari vurgusu: DDR'yi test ederken test
kodunun **DDR üzerinde koşması mantıksızdır.** Kendi ayağının altındaki
zemini yıkmaya benzer.

Xilinx'in çözümü linker script'te: bellek testi uygulamasının `.text`,
`.data` ve `.bss` bölümleri DDR'ye değil **OCM'ye** yönlendiriliyor.
Böylece 512 MB'lık dış bellek serbest kalıyor ve rahatça strese
sokulabiliyor.

Bu, Bölüm 84.3'teki yumurta–tavuk sorununun bir başka görünümü. Orada
BootROM'un FSBL'yi OCM'ye koymak zorunda oluşu, DDR'nin henüz kurulmamış
olmasındandı. Burada test kodunun OCM'de olması, DDR'nin **kasıtlı olarak
zorlanacak** olmasından. İki farklı gerekçe, aynı çözüm: 256 KB'lık çip
içi bellek, DDR'ye güvenilemediği her anın sığınağı.

Sektörel bağlam da var. Hoca yeni bir PCB tasarlandığında üretim
bandından gelen ilk kartta DDR'nin çalışıp çalışmadığını sınamanın kritik
bir "bring-up" aşaması olduğunu, kendi DDR denetleyicinizi yazmanın on
binlerce dolarlık bir AR-GE işi olduğunu, Xilinx'in hazır test
uygulamasının bunu saniyeler içinde çözdüğünü belirtiyor.

## 86.4 Depodaki linker script'in kendi yerleşimi

Depodaki `ders14/lscript.ld`, bellek testininki değil — Ders 14'ün DMA
tasarımına ait. Yerleşimi de **tam tersi**:

| Bölüm | Gittiği bölge |
|---|---|
| `.text`, `.data`, `.bss`, `.heap`, `.stack` | `ps7_ddr_0` (DDR) |
| `.mba_ocm_section` | `ps7_ram_1` (yüksek OCM) |
| `.mba_bram_section` | `axi_bram_ctrl_0_Mem0` (PL BRAM) |

Kod DDR'de koşuyor. Ama asıl ilginç olan son iki satır: **hoca linker
script'e kendi özel bölümlerini eklemiş.** İsimlendirme yine `mba` ön
ekiyle — Bölüm 83.4'teki `-- MBA START/END` alışkanlığının C tarafındaki
karşılığı.

Linker script tarafı:

```
.mba_ocm_section : {
    KEEP(*(.mba_ocm_section))
} > ps7_ram_1

.mba_bram_section : {
    KEEP(*(.mba_bram_section))
} > axi_bram_ctrl_0_Mem0
```

C tarafı:

```c
unsigned char Dst_OCM [DMA_TRANSFER_SIZE] __attribute__((section(".mba_ocm_section")));
unsigned char Dst_BRAM[DMA_TRANSFER_SIZE] __attribute__((section(".mba_bram_section")));
```

**Bu, Ders 14 ve 15'in bütün ölçüm düzeneği.** O derslerde DDR, OCM ve
BRAM arasındaki veri aktarım başarımı karşılaştırılacak. Karşılaştırmayı
mümkün kılan şey, aynı boyuttaki üç tamponu üç ayrı fiziksel belleğe
yerleştirebilmek — ve bunu yapan mekanizma tam olarak burada
tanımlanıyor.

Yani bu bölüm bir ara ders değil; iki bölüm sonrasının terazisini
kuruyor.

`KEEP(...)` yönergesi de önemli: linker kullanılmadığını düşündüğü
bölümleri atabilir. `KEEP` bunu engelliyor — tampon bellekte yerini
koruyor.

## 86.5 `stdin` / `stdout`: `printf` nereye gidiyor?

Masaüstünde `printf` ekrana, `scanf` klavyeye gider. Bare-metal bir
sistemde ne ekran var ne klavye. Vitis bu soruyu BSP ayarlarında
çözüyor: `standalone` işletim sistemi ayarlarında `stdin` ve `stdout`
bir donanım birimine yönlendiriliyor. Bu seride seçilen değer
**`ps7_uart_1`**.

Zincir kitabın önceki bulgularıyla tamamlanıyor:

```
printf / xil_printf                          (Bölüm 6.5)
   ↓ BSP: stdout = ps7_uart_1
UART1 denetleyicisi
   ↓ PCW_UART1_UART1_IO {MIO 48 .. 49}       (Bölüm 5.2, Tcl'den)
MIO 48–49 pinleri
   ↓ ZedBoard USB-UART köprüsü               (Bölüm 2.4)
bilgisayardaki seri terminal, 115200 baud
```

Bölüm 83.5'teki kısıtın tersi burada. UART **PS tarafında** olduğu için
`printf` sorunsuz çalışıyor; Ders 9'un PL tarafından UART sürme denemesi
tam da bu yüzden karta inememişti. Aynı çevre birimi, iki farklı yönden
erişim: biri mümkün, diğeri değil.

`ps7_uart_0` değil de `ps7_uart_1` seçilmesi de tercih değil, kart
tasarımının sonucu — ZedBoard'un USB-UART köprüsü UART1'e bağlı.

## 86.6 İki hazır test

- **Memory Tests** — DDR adreslerine desenler yazıp geri okuyor; 32, 16
  ve 8 bitlik erişimleri ayrı ayrı sınıyor, terminale `PASSED` basıyor.
- **Peripheral Tests** — zamanlayıcı, kesme denetleyicisi, DMA gibi PS
  birimlerini otomatik sınıyor.

Üç farklı genişlikte test yapılması gelişigüzel değil. Bölüm 80.3'te
görülen `WSTRB` mekanizmasının bellek tarafındaki karşılığı: bayt yazma
yolundaki bir arıza, yalnızca 32 bitlik erişim denenirse fark
edilmeyebilir. Veri yolundaki bir kısa devre ya da kopukluk ancak farklı
genişliklerde denenince ortaya çıkar.

Peripheral Tests'in DMA'yı sınaması da ileriye dönük bir işaret: Bölüm 76.2'de sayılan 8 kanallı PS DMA denetleyicisi, bir sonraki bölümlerin
asıl konusu.

## 86.7 Sıradaki

Bu videonun sonunda fragman verilmiyor. Ama linker script'teki
`.mba_ocm_section` ve `.mba_bram_section` bölümleri neyin geleceğini
şimdiden söylüyor: **DDR, OCM ve BRAM arasında veri aktarım başarımı
karşılaştırması.**

Bölüm 76.5'teki notu burada tekrarlamak gerekiyor: o ölçümler
`Xil_DCacheDisable()` çağrısıyla, yani veri önbelleği kapalıyken
alınacak. Rakamlar aktarım mekanizmalarını birbiriyle karşılaştırmak
için geçerli olacak, mutlak başarım olarak değil.

---

## Bölüm 86 kaynak notu

- **86.1** — Genel bilgi; videonun çerçevesiyle uyumlu.
- **86.2** — **✔ Dosyadan doğrulandı.** `MEMORY` bloğu
  `ders14/lscript.ld`'den birebir alındı; `ders15/lscript.ld` yalnızca
  BRAM denetleyicisinin adında farklı (`_0` yerine `_1`), bölgeler aynı.
  Boyut hesapları ve dört çapraz kontrol (512 MB DDR, 192 KB OCM,
  16 MB = 2²⁴ QSPI penceresi, `0x4000_0000` BRAM) bağımsız yapıldı.
- **86.3** — ○ Videoya özgü (test stratejisi ve sektörel bağlam).
  Bölüm 84.3 ile kurulan paralellik bana ait.
- **86.4** — **✔ Dosyadan doğrulandı.** Bölüm→bölge eşlemesi
  `ders14/lscript.ld`'den programatik olarak çıkarıldı; `__attribute__`
  kullanımı `ders14/zynq_psdma_tutorial.c:78-79` ve
  `ders15/znyq_axi_cdma_tutorial.c:86-87`'den. **Bu ayrıntı videoda yok;**
  depodaki dosyalardan bulundu ve Ders 14–15'in ölçüm düzeneği olduğu
  tespit edildi.
- **86.5** — ○ Videoya özgü (`ps7_uart_1` ayarı) + ◐ Betikten
  doğrulandı (MIO 48–49 eşlemesi, Bölüm 78.2). Ders 9'un kısıtıyla
  kurulan karşıtlık bana ait.
- **86.6** — ○ Videoya özgü. Farklı bit genişliklerinde test yapmanın
  gerekçesi benim eklediğim açıklama.
- **86.7** — ✔ Dosyadan doğrulandı (linker script'teki özel bölümler) +
  Bölüm 76.5'teki önbellek uyarısının tekrarı.
