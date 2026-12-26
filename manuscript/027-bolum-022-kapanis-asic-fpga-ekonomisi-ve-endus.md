# Bölüm 22 — Kapanış: ASIC/FPGA Ekonomisi ve Endüstri Yapısı

Bu bölümde kod yoktur; sayısal tasarımın ekonomik ve endüstriyel
çerçevesi ele alınır. Bölüm, Mantıksal Devre Tasarımı serisinin son
dersine dayanır ve Kısım I'in son ders bölümüdür; ardından Bölüm 23'te
final sınavı gelir.

## 22.1 ASIC mi FPGA mi? Karşılaştırma Tablosu

Aşağıdaki tablo iki seçeneğe iten başlıca etkenleri karşılaştırır:

| ASIC'e iten sebepler | FPGA'ya iten sebepler |
|---|---|
| Düşük güç tüketimi | Pazara hızlı giriş (faster time to market) |
| Küçük yonga alanı | Sonradan programlanabilme |
| Yüksek hız gereksinimi | Prototipleme |
| Karma sinyalli (mixed-signal: analog ve sayısal bir arada) bloklar | Düşük adetli üretim |
| Yüksek adetli üretim (**>100.000**) | Düşük tasarım ve NRE maliyeti |

1.000 adetlik bir ürün için ASIC genellikle ekonomik değildir: tek
seferlik mühendislik maliyeti (NRE, Non-Recurring Engineering; tasarım,
doğrulama, projeye düşen lisans giderleri ve maske seti) ileri üretim
düğümlerinde (örn. 7 nm ve altı) milyonlarca dolara ulaşabilir; olgun
düğümlerde (örn. 130 nm) başta maske seti olmak üzere bu giderler
genellikle belirgin biçimde daha düşüktür. Milyonlarca adet satılacak
bir üründe (örneğin cep telefonu) ise FPGA'nın yüksek birim maliyeti
belirleyici olur; ASIC'in tek seferlik gideri birim başına tasarrufla
karşılanır ve ASIC, FPGA'ya göre çoğunlukla çok daha ekonomik hâle
gelir. Tablodaki >100.000 adet
eşiği kaynak derste verilen kaba bir örnek değerdir; gerçek başa baş
noktası üretim düğümüne, tasarımın büyüklüğüne, NRE'ye ve FPGA'nın
birim fiyatına göre geniş bir aralıkta değişir.

Bu tablo, Bölüm 5.4'te ele alınan konuyu, yani kapı sayısını azaltmanın
FPGA'da neden belirleyici olmadığını, ASIC'te ise neden daha belirleyici
olduğunu tamamlar: aynı mantık işlevi FPGA'da LUT'lara, ASIC'te standart
hücrelere eşlenir; tablodaki alan, güç ve hız farklarının nedenlerinden
biri de budur. Büyük tasarımlarda sadeleştirmeyi iki hedef için de
sentez araçları yapar. Karnaugh haritası ise bu araçların ne yaptığını
kavramak ve küçük işlevleri elle denetlemek için öğrenilir.

## 22.2 Üç Aktör: IDM, Fabless, Foundry

Yarı iletken sektöründe tasarım ile üretim arasındaki iş bölümünü üç
temel iş modeli açıklar:

- **IDM (Integrated Device Manufacturer):** hem tasarlar hem kendi
  fabrikasında üretir (örn. Intel).
- **Fabless:** yalnızca tasarlar, fabrikası yoktur (örn. Apple, AMD,
  Nvidia). Günümüzde çip tasarımı işlerinin büyük bölümü fabless
  şirketlerde ve tasarım hizmeti veren firmalarda yapılır; bununla
  birlikte IDM'lerin de büyük tasarım ekipleri vardır.
- **Foundry (dökümhane):** yalnızca üretir; müşterilerinden (çoğunlukla
  fabless şirketlerden, kimi zaman IDM'lerden) gelen serim (layout)
  verisini taşıyan GDSII dosyalarını silikona döker (örn. TSMC; 2020'li
  yıllarda dökümhane pazarında gelir bakımından yarıdan fazla paya
  sahiptir).

Bu ayrım, Yöntem ve Kaynaklar bölümünün tarihçesinde adı geçen iki açık
kaynak bileşenin neden önemli olduğunu açıklar: SkyWater dökümhanesinin
130 nm süreci için açık yayımlanan SKY130 PDK'si (PDK, Process Design
Kit, süreç tasarım kiti: bir üretim sürecine özgü tasarım kurallarını,
hücre kütüphanelerini ve modelleri içeren paket) ve RTL'den GDSII'ye
uzanan OpenLane tasarım akışı. Küçük ekipler çok projeli pul (MPW,
Multi-Project Wafer: birden çok tasarımın aynı pulu ve maske setini
paylaşarak üretim giderini bölüştüğü üretim) hizmetleriyle daha önce de
çip yaptırabiliyordu; ancak gizlilik sözleşmesi (NDA) gerektiren ticari
PDK'ler ve pahalı EDA (elektronik tasarım otomasyonu; bkz. 22.3)
lisansları bireyler için ciddi bir engeldi. Açık PDK ve açık kaynak
akış, bir öğrencinin ya da hobicinin gerçek bir dökümhane sürecine
yönelik, üretime gönderilebilecek bir GDSII dosyasını NDA imzalamadan
ve lisans bedeli ödemeden hazırlamasını mümkün kıldı; sponsorlu
(katılımcıya ücretsiz) MPW programları da bu tasarımların bir bölümünün
üretilmesini sağladı.

## 22.3 EDA Araçları: Ticari Lisanslar ve Açık Kaynak Seçenekler

Bir çip nasıl tasarlanır? EDA (Electronic Design Automation, elektronik
tasarım otomasyonu) araçlarıyla: tasarımın benzetimi, doğrulanması,
sentezi ve fiziksel seriminin (layout) üretilmesi için kullanılan
yazılımlar. Bu araçları fabless şirketler de IDM'ler de kullanır.
Sektörün üç büyük sağlayıcısı **Synopsys**, **Cadence** ve
**Siemens EDA**'dır (eski adıyla Mentor Graphics). Ticari bir tasarım
ekibinin tam araç takımı için ödediği yıllık lisans bedeli milyonlarca
dolara ulaşabilir. Üniversiteler indirimli akademik programlarla bu
araçlara erişebilir ve öğrenciler kurumlarının lisansı üzerinden
kullanabilir; ancak böyle bir kurumsal erişimi olmayan bireyler ve
bağımsız geliştiriciler için ticari ASIC tasarım araçlarının lisans
bedeli çoğu zaman karşılanamayacak düzeydedir. Bu yüzden Google'ın
desteğiyle açılan **SKY130** PDK'si ve açık kaynak **OpenLane** tasarım
akışı (bkz. 22.2; bu kitapta ayrıca Yöntem ve Kaynaklar bölümünde, 3.1,
4.1, 5.4 ve 6.1'de adı geçer) öğrenciler için büyük bir kolaylıktır.

## 22.4 Serinin Müfredatı

Kaynak dersin müfredatı aşağıdadır:

```
1. Hafta   — Sayısal sinyaller, taban aritmetiği, tarihçe
2. Hafta   — Bool cebiri, Karnaugh, don't-care, NAND/NOR/XOR
3-4. Hafta — FPGA, combinational devreler, Verilog HDL
5. Hafta   — Sequential devreler, latch, flip-flop, yazmaçlar
   [Lab Sınavı]
6. Hafta   — Durum makineleri, örnek tasarımlar, sayaçlar
7. Hafta   — FSM örnekleri
8. Hafta   — RTL/ASMD tasarımları
9. Hafta   — Statik zamanlama analizi (STA)
   [Ara Sınav]
10. Hafta  — Bellekler, FPGA'da RAM, OpenRAM
11-12. Hafta — Boru hattı, FPGA/ASIC tasarım akışları
   [Final — Proje Teslimleri]
```

*(Liste, 1–12. haftaların konularını ve dönem içindeki sınavları
gösterir.)*

Kitabın bu kısmı aynı içeriği hafta değil **konu** ekseninde yeniden
dizer: Kısım I (Bölüm 1–23). Bu düzen, okurun bir konuyu anlatıldığı
haftaya göre değil bölümüne göre bulabilmesi için seçilmiştir.

*Kaynak: Mantıksal Devre Tasarımı, Ders 23.*
