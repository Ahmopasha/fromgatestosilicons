# Bölüm 93 — ASIC ile FPGA arasındaki fark

## 93.1 Silikon hazır mı, yoksa çizilecek mi ○

Hocanın serinin ilk videosunda kurduğu ana çerçeve şu: FPGA'de silikon
zaten üretilmiş halde masanızda duruyor, siz yalnızca içindeki hazır
kaynakları programlıyorsunuz. ASIC'te ise sınırları tasarımcı bizzat
çiziyor — çipin alanı, güç dağıtım ağı, pinlerin fiziksel yerleşimi
tasarımın parçası.

Bu ayrım kitabın geri kalanının neden bu kadar uzun olduğunu açıklıyor.
VHDL/FPGA kitabında sentez sonrası tek adım vardı: `bitstream` üret, karta
gönder. Burada sentez sonrası **dokuz ayrı aşama** var (linting, synthesis,
STA, floorplan, placement, CTS, routing, sign-off, GDS) ve her birinin
kendi parametreleri, kendi log dosyaları, kendi başarısızlık biçimleri
var. Ders 5–13'ün tamamı bu dokuz aşamayı tek tek geziyor.

## 93.2 Hatanın maliyeti asimetriktir ○

Hocanın vurgusu: yazılımda hatalı sürüm geri alınır, donanımda üretilmiş
çip geri alınmaz. Wafer'dan dönen bir hata, süreci baştan başlatır. Bu
yüzden akışın sonundaki sign-off aşaması (Ders 12) yalnızca bir formalite
değil, ekonominin kendisi.

Bu, Bölüm 104'te sign-off adımlarının neden bu kadar çok olduğunu ve neden
sıfır ihlal beklendiğini anlamanın anahtarı.

## 93.3 Akış saatlerce sürer ○

Videoda açık bir uyarı var: özellikle routing aşaması saatler alabilir,
başında beklenmez. Kitap boyunca "bu adım N dakika sürdü" türü bilgiler
verildiğinde bunun tasarımın büyüklüğüne ve makineye bağlı olduğu
unutulmamalı.

Bunun pratik bir sonucu var ve ilerideki bölümlerde işe yarayacak:
OpenLane akışı `-interactive` kipinde adım adım çalıştırılabildiği için,
tek bir parametreyi denemek için tüm akışı baştan çalıştırmak gerekmiyor.
Ders 6'dan itibaren hocanın kullandığı yöntem de bu.

## 93.4 Kapalı araç dünyası ○

Ticari EDA üçlüsü (Synopsys, Cadence, Siemens EDA — video sırasında hâlâ
yaygın olarak eski adıyla Mentor anılıyor) hem lisans olarak çok pahalı hem
de eğitim materyali açısından kapalı. Hocanın açık kaynak yığına verdiği
önemin gerekçesi bu: yalnızca ücretsiz olması değil, **öğrenilebilir**
olması.

> **Serinin tonu hakkında bir not** ○
> Hoca bu videoda kendisinin de ASIC tarafında yeni olduğunu, FPGA
> serilerindeki gibi uzmanlık iddiasında bulunmadığını açıkça söylüyor;
> serinin amacının karşılaştığı hataları ve çözümleri izleyiciyle birlikte
> deneyimlemek olduğunu belirtiyor. Bu kitap açısından bunun somut bir
> karşılığı var: ilerideki derslerde ekranda görülen bir parametre seçimi
> "en doğru yöntem" değil, "o an denenen yöntem" olabilir. Böyle yerleri
> ○ işaretiyle ve mümkün olduğunca OpenLane belgelerindeki varsayılanla
> karşılaştırarak vereceğim.

---
