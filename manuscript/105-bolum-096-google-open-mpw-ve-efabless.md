# Bölüm 96 — Google Open MPW ve efabless

## 96.1 Neden bedava üretim diye bir şey var ◐

Videolarda bu konuya Ders 1 ve 2'de giriş yapılıyor; asıl işleniş Ders 14'te
("Efabless Caravel Framework — 10000 Dolara Çip Üretimi"), bu kitapta
Bölüm 110'dadır. Buradaki mantık MPW (multi-project wafer) mantığı: az
sayıda çip gerektiğinde maske setinin tek seferlik maliyeti ile wafer
üretiminin bedeli tek bir tasarım için çok yüksek kalır; bu yüzden çok
sayıda küçük tasarım aynı maske setine ve aynı wafer'a yerleştirilerek
maliyet paylaşılıyor. Paylaşım maliyeti düşürür ama sıfırlamaz. Open MPW
programının katılımcıya ücretsiz olmasının nedeni, kalan üretim bedelini
Google'ın üstlenmesiydi; bunun karşılığında tasarımın açık kaynak lisansla
yayımlanması isteniyordu.

Efabless, tasarımları toplayıp çip üreticisinde (videolarda anlatılan akışta
SkyWater'da) ürettiren aracı platformdu; birçok tasarımın birlikte üretime
gönderildiği ortak turlara shuttle deniyor. Open MPW turları da efabless
üzerinden yürütüldü.

Videoda geçen iki rakam ○:

| Yol | Maliyet |
|---|---|
| efabless üzerinden ücretli üretim (tasarımın açık kaynak olması gerekmez), tapeout (tasarımın üretime gönderilmesi) başına | ~10.000 USD |
| Google sponsorluğundaki Open MPW shuttle (açık kaynak lisans şartıyla, sınırlı kontenjan) | 0 USD |

Hocanın derste vurguladığı nokta maliyetten çok ekosistem: hoca, ticari
PDK'lerin (TSMC, GlobalFoundries) genellikle NDA ile korunuyor olması
nedeniyle bir öğrencinin evde üretime uygun bir çip tasarlamasının eskiden
imkânsız olduğunu, SkyWater'ın 130 nm'lik SKY130 PDK'sinin açık kaynak
yapılmasının bu engeli kaldırdığını anlatıyor.
GlobalFoundries 2022'de 180 nm'lik GF180MCU PDK'sini açık kaynak yaptı;
IHP SG13G2 de açık PDK'ler arasındadır.

**Bölüm 110**'da Caravel mimarisi ve kullanıcı alanının gerçek boyutu
işleniyor. Yukarıdaki rakamlar 2022 tarihli videolara ait ve bugün geçerli
değil: efabless, videolardan sonra, Mart 2025'in başında kapandığını duyurdu.
Eylül 2025'te ChipFoundry, efabless'in fikrî mülkiyet ve teknoloji
varlıklarını satın aldığını açıkladı; ücretli üretim programı chipIgnite'ın
ChipFoundry'deki sayfasında Aralık 2026 itibarıyla tapeout başına 14.950 USD
fiyat gösteriliyor (ayrıntı Bölüm 110'da). Ücretsiz yolda ise Google'ın
desteklediği program SKY130'da sekiz, GF180MCU'da iki turu (bir deneme turu
ve Kasım 2023'te duyurulan GFMPW-1) kapsadı ve sonra durduruldu.
