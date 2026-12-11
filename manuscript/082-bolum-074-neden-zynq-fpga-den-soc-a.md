# Bölüm 74 — Neden Zynq? FPGA'dan SoC'a

## 74.1 Serinin çerçevesi

Serinin ilk videosu teknik bir ders değil, bir gerekçelendirme. Hoca
kartların kutusunu açarken aslında şu soruyu cevaplıyor: VHDL ve FPGA
zaten öğrenildikten sonra, neden bir de SoC?

Verdiği cevap sektörel. Saf FPGA tasarımının yerini, donanımı ve yazılımı
tek çipte buluşturan SoC mimarilerinin aldığını; iş ilanlarında yalnızca
VHDL bilgisinin artık yeterli görülmediğini, ARM tabanlı uygulama
geliştirme, SoC mimarisi ve AXI veriyolu tecrübesinin arandığını söylüyor.
Bu bir kişisel gözlem ve öyle okunmalı — bir istatistiğe dayanmıyor. Ama
serinin neden bu sırayla kurulduğunu açıklıyor: VHDL serisi RTL tasarımını
öğretti, bu seri o RTL'yi bir işlemcinin yanına koymayı öğretiyor.

Hocanın kendi ifadesiyle, VHDL serisinde anlatılan RTL tasarım mantığı
burada PL tarafını kodlarken temeli oluşturacak. Yani bu seri o serinin
devamı olarak tasarlanmış, alternatifi olarak değil.

## 74.2 FPGA'nın evrimi: LUT ve flip-flop'tan sert bloklara

Videoda kısa bir tarihçe var ve bu tarihçe, Zynq'i anlamak için beklenenden
önemli. FPGA'lar başlangıçta yalnızca iki şeyden oluşuyordu: **Look-Up
Table (LUT)** ve **flip-flop**. Her şey — toplama, çarpma, bellek — bu iki
ilkel yapıdan kurulmak zorundaydı.

Zamanla üreticiler, herkesin tekrar tekrar LUT'lardan kurduğu şeyleri
doğrudan silikona gömmeye başladı:

- **Block RAM (BRAM)** — bellek artık dağıtık LUT'lardan değil, özel
  bloklardan geliyor.
- **DSP blokları** — çarpma ve biriktirme (multiply-accumulate) işi için
  tam-özel devreler.

Bu evrimin mantığı tek bir cümlede toplanabilir: **sık kullanılan ve genel
amaçlı mantıkla verimsiz gerçeklenen bir işlev varsa, onu sert (hard)
bloğa çevir.** Bu cümle kabul edildiğinde Zynq'in ne olduğu kendiliğinden
anlaşılır. Bir işlemci de sık kullanılan bir işlevdir. Kontrol akışı,
karar verme, protokol yönetimi, kullanıcı arayüzü — bunların hepsini
FPGA dokusunda gerçeklemek mümkün ama pahalı. O hâlde işlemciyi de sert
bloğa çevir.

Zynq tam olarak budur: FPGA'nın içine gömülmüş, LUT'lardan kurulmamış,
silikona kazınmış bir ARM işlemcisi.

## 74.3 Sert çekirdek ile yumuşak çekirdek arasındaki fark

Videonun açıkça değinmediği ama bu noktada belirtilmesi gereken bir ayrım
var, çünkü kitabın ilerleyen bölümlerinde iki farklı dünyayla
karşılaşılacak.

Bir FPGA'da işlemci çalıştırmanın iki yolu vardır:

**Yumuşak çekirdek (soft-core).** İşlemci de tıpkı tasarımınızın geri
kalanı gibi, FPGA dokusundan sentezlenir. Xilinx'in MicroBlaze'i böyledir.
Esnektir — kaç tane isterseniz koyarsınız, çevre birimlerini istediğiniz
gibi seçersiniz — ama LUT harcar ve görece yavaştır.

**Sert çekirdek (hard-core).** İşlemci üretimde silikona yerleştirilmiştir.
FPGA kaynağı harcamaz, çok daha yüksek frekansta çalışır, ama sabittir:
ne değiştirebilirsiniz ne çoğaltabilirsiniz.

Zynq-7000 ikinci gruptadır. Çift çekirdekli ARM Cortex-A9 çip üzerinde
gömülüdür ve **PL tarafından tek bir LUT bile harcamaz.** Bu, kitabın
tamamında arka planda duran bir gerçek: PS tarafı ne kadar iş yaparsa
yapsın, PL'deki 53.200 LUT'un hepsi hâlâ sizindir.

## 74.4 Bare-metal mi, Linux mu?

Videoda kısaca geçen ama serinin yönünü belirleyen bir tercih: ARM
çekirdeğine iki türlü kod yazılabilir.

**Bare-metal** — işletim sistemi yok. Kod doğrudan donanıma konuşur,
`main()` fonksiyonu çalışır, kesmeler elle kurulur. Gecikme öngörülebilir,
başlangıç anlıktır.

**Linux** — tam bir işletim sistemi. Dosya sistemi, ağ yığını, sürücü
altyapısı hazır gelir; karşılığında bellek, boot süresi ve gerçek zaman
öngörülebilirliği ödenir.

Bu seri baştan sona **bare-metal** ilerliyor. Vitis'te yazılan C kodları
işletim sistemsiz çalışıyor, `xparameters.h` üzerinden doğrudan yazmaç
adresleriyle konuşuluyor. PetaLinux ya da gömülü Linux serinin kapsamı
dışında.

---

## Bölüm 74 kaynak notu

- **74.1** — ○ Videoya özgü. Sektörel talep gözlemi hocanın kişisel
  değerlendirmesi; bağımsız kaynağı yok, öyle okunmalı.
- **74.2** — ○ Videoya özgü (tarihçe anlatımı) + ◐ Belgeden doğrulandı.
  BRAM ve DSP bloklarının Zynq PL'sindeki varlığı DS190 ile teyit edildi:
  36 Kb blok RAM, 18×25 işaretli çarpan ve 48-bit biriktirici içeren DSP
  dilimleri.
- **74.3** — Videoda yok, kitaba eklendi. Sert/yumuşak çekirdek ayrımı
  benim eklediğim açıklayıcı bir çerçeve; DS190'ın Cortex-A9'u PS'nin bir
  parçası olarak tanımlaması bunu destekliyor.
- **74.4** — ○ Videoya özgü. Hoca bare-metal ve Linux seçeneklerinin
  ikisinden de söz ediyor; serinin bare-metal ilerlediği tespiti depodaki
  C dosyalarına dayanıyor (◐).
