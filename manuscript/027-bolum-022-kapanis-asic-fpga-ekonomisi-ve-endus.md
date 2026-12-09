# Bölüm 22 — Kapanış: ASIC/FPGA Ekonomisi ve Endüstri Yapısı

Serinin son videosu — hiç kod yok, tamamen sektörel bir kapanış
sohbeti. Bu kitap için de doğal bir kapanış noktası.

## 22.1 ASIC mi FPGA mi? Tam Karşılaştırma Tablosu

Slaytın kendi tablosu, iki sütun hâlinde:

| ASIC'e iten sebepler | FPGA'e iten sebepler |
|---|---|
| Düşük güç tüketimi | Pazara hızlı giriş (faster time to market) |
| Düşük alan (footprint) | Sonradan programlanabilme |
| Yüksek hız gereksinimi | Prototipleme |
| Mixed-signal tasarım blokları | Düşük adetli üretim |
| Yüksek adetli üretim (**>100.000**) | Düşük tasarım ve NRE maliyeti |

Tek cümlede hocanın gerekçesi: 1.000 adetlik bir ürün için ASIC
yaptırmak sizi batırır (maske maliyeti — NRE — milyonlarca dolar);
ama bir cep telefonu gibi milyonlarca adet satacaksanız FPGA'in
birim başına yüksek maliyeti sizi batırır, ASIC zorunlu hâle gelir.
Slaytın kendi eşiği (>100.000 adet) bu iki ucun arasındaki kabaca
kırılma noktası.

Bu tablo, kitabın önceki iki farklı bölümde ayrı ayrı değindiği bir
gerilimi tek çatı altında topluyor: Bölüm 5.4'ün "FPGA'de LUT önemli,
ASIC'te kapı önemli" ayrımı ile Bölüm 9.1'in "K-Map bugün pratikte
kullanılmıyor ama neden öğreniyoruz" sorusu, aslında hep bu ASIC/FPGA
ekonomik ayrımının farklı yüzleriydi.

## 22.2 Üç Aktör: IDM, Fabless, Foundry

Yarı iletken sektörü üç iş modeline ayrılıyor:
- **IDM (Integrated Device Manufacturer):** hem tasarlar hem kendi
  fabrikasında üretir (örn. Intel).
- **Fabless:** sadece tasarlar, fabrikası yok (örn. Apple, AMD,
  Nvidia) — hocanın notuna göre çip tasarım mühendislerinin ~%99'u
  dünya genelinde fabless şirketlerde çalışıyor.
- **Foundry:** sadece üretir, fabless şirketlerden gelen GDSII
  (layout) dosyalarını silikona döker (örn. TSMC, pazarın %50'sinden
  fazlasına sahip).

Bu üçlü ayrım, Yöntem ve Kaynaklar bölümünün tarihçesinde adı geçen SKY130/OpenLane
akışının ("fabless" bir öğrencinin/hobicinin GDSII üretip bir foundry'ye
gönderebilmesi) neden bu kadar devrimci olduğunu açıklıyor — normalde
foundry erişimi milyonlarca dolarlık ilişkiler gerektirir.

## 22.3 EDA Araçları: Milyon Dolarlık Lisanslar ve Açık Kaynak Devrimi

Fabrikası olmayan bir fabless şirket, çipi nasıl tasarlar? Cevap: EDA
(Electronic Design Automation) araçlarıyla — kodu silikon şablonuna
çeviren yazılımlar. Sektörün üç büyüğü slaytta sırayla: **Cadence**,
**Synopsys**, **Mentor (şimdi Siemens)**. Yıllık lisansları milyonlarca
dolar — üniversiteler bile zorlanıyor. Bu yüzden Google destekli
**OpenLane/Skywater** (bu kitapta Yöntem ve Kaynaklar bölümü, 3.1, 5.3, 9.1'de defalarca
adı geçen açık kaynak akış) öğrenciler için gerçek bir devrim —
hocanın deyimiyle bir "lütuf."

## 22.4 Serinin Tam Müfredatı: Son Slayt

Son videonun tekrarladığı, artık tamamlanmış syllabus — kitabın hangi
14 haftalık(*) akışı hangi sırayla kapsadığının orijinal referansı:

```
1. Hafta   — Sayısal sinyaller, taban aritmetiği, tarihçe
2. Hafta   — Bool cebiri, Karnaugh, don't-care, NAND/NOR/XOR
3-4. Hafta — FPGA, combinational devreler, Verilog HDL
5. Hafta   — Sequential devreler, latch, flip-flop, yazmaçlar
   [Lab Sınavı]
6. Hafta   — Durum makinaları, örnek tasarımlar, sayaçlar
7. Hafta   — FSM örnekleri
8. Hafta   — RTL/ASMD tasarımları
9. Hafta   — Durağan zaman analizi (STA)
   [Ara Sınav]
10. Hafta  — Bellekler, FPGA'de RAM, OpenRAM
11-12. Hafta — Boru hattı, FPGA/ASIC tasarım akışları
   [Final — Proje Teslimleri]
```
*(Orijinal takvimde 14 haftaya yayılan bir dönem, videolarda 23 derse
sıkıştırılmış.)* Bu kitap aynı içeriği hafta değil **konu** ekseninde
yeniden dizdi (Bölüm 1–22) — okuyucu "Karnaugh nasıldı" diye baktığında
hangi haftada anlatıldığını değil hangi bölümde olduğunu bulsun diye,
en baştaki karardı bu.

---

*Bölüm 22 kaynağı: Ders 23 ve `hafta12.pdf` — ASIC/FPGA karşılaştırma
tablosu, >100.000 adet eşiği, EDA araç sıralaması (Cadence/Synopsys/
Mentor) ve tam syllabus slayttan birebir alındı. IDM/Fabless/Foundry
tanımları ve "%99 fabless'te çalışıyor" istatistiği videoya özgü,
genel olarak bilinen sektör yapısıyla tutarlı ama slaytta metin olarak
doğrulanamadı.*

---
