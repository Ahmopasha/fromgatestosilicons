# Bölüm 74 — Neden Zynq? FPGA'dan SoC'a

## 74.1 Serinin çerçevesi

Serinin ilk videosu teknik bir ders değil, bir gerekçelendirme. Hoca
kartların kutusunu açarken aslında şu soruyu cevaplıyor: VHDL ve FPGA
zaten öğrenildikten sonra, neden bir de SoC (System on Chip, çip üzerinde
sistem)?

Verdiği cevap sektörel. Saf FPGA tasarımının yerini, donanımı ve yazılımı
tek çipte buluşturan SoC mimarilerinin aldığını; iş ilanlarında yalnızca
VHDL bilgisinin artık yeterli görülmediğini, ARM tabanlı uygulama
geliştirme, SoC mimarisi ve AXI veriyolu (ARM'ın AMBA ailesinden çip içi
veriyolu protokolü) tecrübesinin arandığını söylüyor.
Bu bir kişisel gözlem ve öyle okunmalı — bir istatistiğe dayanmıyor. Ama
serinin neden bu sırayla kurulduğunu açıklıyor: VHDL serisi RTL tasarımını
öğretti, bu seri o RTL'yi bir işlemcinin yanına koymayı öğretiyor.

Hocanın kendi ifadesiyle, VHDL serisinde anlatılan RTL tasarım mantığı
burada programlanabilir mantık (Programmable Logic, PL), yani çipin FPGA
tarafı kodlanırken temeli oluşturacak. Yani bu seri o serinin devamı olarak
tasarlanmış, alternatifi olarak değil.

## 74.2 FPGA'nın evrimi: LUT ve flip-flop'tan sert bloklara

Videoda kısa bir tarihçe var ve bu tarihçe, Zynq'i anlamak için beklenenden
önemli. İlk FPGA'larda mantık kaynağı olarak yalnızca iki ilkel yapı vardı:
**Look-Up Table (LUT)** ve **flip-flop**. Bunları içeren mantık blokları,
programlanabilir ara bağlantı ve G/Ç bloklarıyla birbirine ve dış dünyaya
bağlanıyordu. Her şey — toplama, çarpma, bellek — bu iki ilkel yapıdan
kurulmak zorundaydı.

Zamanla üreticiler, herkesin tekrar tekrar LUT'lardan kurduğu şeyleri
doğrudan silikona gömmeye başladı:

- **Block RAM (BRAM)** — büyük bellekler için özel bloklar (7 serisinde blok
  başına 36 Kb); küçük bellekler hâlâ LUT'lardan (dağıtık RAM olarak)
  kurulabiliyor.
- **DSP blokları** — çarpma ve biriktirme (multiply-accumulate) işine
  ayrılmış sert devreler (7 serisinde 18×25 işaretli çarpan ve 48 bit
  biriktirici).

Bu evrimin mantığı tek bir cümlede toplanabilir: **sık kullanılan ve genel
amaçlı mantıkla verimsiz gerçeklenen bir işlev varsa, onu sert (hard)
bloğa çevir.** Bu cümle kabul edildiğinde Zynq'in ne olduğu daha kolay
anlaşılır. Bir işlemci de sık kullanılan bir işlevdir. Karmaşık kontrol
akışı, kapsamlı protokol yığınları, kullanıcı arayüzü — bu tür işleri FPGA
dokusunda gerçeklemek mümkün ama çoğu zaman pahalı; basit durum makineleri
ise dokuda az kaynakla kurulur. O hâlde işlemciyi de sert bloğa çevir.

Zynq bu fikrin ürünüdür: silikona sert blok olarak yerleştirilmiş ARM
tabanlı bir işlemci sistemi (Processing System, PS) ile FPGA dokusunu
(Programmable Logic, PL) aynı çipte birleştiren bir SoC. PS yalnızca işlemci
çekirdeğini değil, bellek denetleyicisini ve çevre birimlerini de içerir.

## 74.3 Sert çekirdek ile yumuşak çekirdek arasındaki fark

Videonun açıkça değinmediği ama bu noktada belirtilmesi gereken bir ayrım
var.

Bir FPGA'da işlemci çalıştırmanın iki yolu vardır:

**Yumuşak çekirdek (soft-core).** İşlemci de tasarımın geri kalanı gibi
FPGA dokusundan sentezlenir. Xilinx'in MicroBlaze'i böyledir. Esnektir: FPGA
kaynakları elverdiği ölçüde birden çok çekirdek yerleştirilebilir, çevre
birimleri ihtiyaca göre seçilebilir; ama LUT harcar ve görece yavaştır.

**Sert çekirdek (hard-core).** İşlemci üretimde silikona yerleştirilmiştir.
FPGA kaynağı harcamaz, çok daha yüksek frekansta çalışır, ama sabittir:
çekirdeğin yapısı değiştirilemez, sayısı artırılamaz.

Zynq-7000 ikinci gruptadır: ARM Cortex-A9, işlemci sisteminin (PS) parçası
olarak çip üzerinde sert blok hâlinde bulunur ve **PL'den tek bir LUT bile
harcamaz.** Bu seride kullanılan XC7Z020'de iki çekirdek vardır; ailenin
Z-7007S, Z-7012S ve Z-7014S üyeleri tek çekirdeklidir. İşlemcinin PL'den
kaynak harcamaması, Kısım IV'ün tamamında arka planda duran bir gerçek:
işlemci ne kadar iş yaparsa yapsın, XC7Z020'nin PL'sindeki 53.200 LUT'un
hiçbiri işlemci çekirdeği için harcanmaz. PS'nin PL'ye açılan AXI arayüzleri
de sert devredir; bunlara bağlanmak için PL'de kurulan AXI ara bağlantı
IP'si ve PL'ye eklenen çevre birimleri ise bu kaynaktan kullanır.

## 74.4 Bare-metal mi, Linux mu?

Videoda kısaca geçen ama serinin yönünü belirleyen bir tercih var: hoca ARM
çekirdeğinde yazılım çalıştırmanın iki yolundan söz ediyor.

**Bare-metal** — işletim sistemi yok. Kod doğrudan donanımla konuşur,
`main()` fonksiyonu çalışır, kesmeler elle kurulur. Araya giren bir
işletim sistemi zamanlayıcısı olmadığı için gecikme Linux'a göre daha
öngörülebilirdir; yüklenecek bir işletim sistemi olmadığı için başlangıç da
çok daha kısadır.

**Linux** — tam bir işletim sistemi. Dosya sistemi, ağ yığını, sürücü
altyapısı hazır gelir; karşılığında bellek, boot süresi ve gerçek zaman
öngörülebilirliği ödenir.

Derste geçmese de bu ikisinin arasında FreeRTOS gibi gerçek zamanlı işletim
sistemleri de yer alır; Vitis bunu da seçenek olarak sunar.

Bu seri **bare-metal** ilerliyor. Vitis'te yazılan C kodları
işletim sistemsiz çalışıyor. Donanım tasarımından üretilen `xparameters.h`
çevre birimlerinin taban adreslerini ve aygıt numaralarını tanımlıyor;
yazmaçlara ise sürücü fonksiyonları ya da `Xil_In32`/`Xil_Out32` ile
erişiliyor. PetaLinux ya da gömülü Linux serinin kapsamı dışında.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 1. dersine dayanır. ◐ Belgeden
doğrulandı: 36 Kb blok RAM, 18×25 işaretli çarpan ve 48 bit biriktirici
içeren DSP dilimleri, Cortex-A9'un PS'nin parçası olması, XC7Z020'nin
çekirdek ve LUT sayısı, ailenin tek çekirdekli üyeleri (DS190); kodu
paylaşılan derslerin bare-metal olduğu
(github.com/mbaykenar/zynq-soc-hw-sw-design deposundaki C dosyaları). ○ Videoya özgü: sektörel talep gözlemi, FPGA tarihçesi anlatımı,
bare-metal ve Linux karşılaştırması.*
