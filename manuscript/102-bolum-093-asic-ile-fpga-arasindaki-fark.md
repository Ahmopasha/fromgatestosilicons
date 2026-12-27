# Bölüm 93 — ASIC ile FPGA arasındaki fark

## 93.1 Silikon hazır mı, yoksa çizilecek mi ◐

Hocanın serinin ilk videosunda kurduğu ana çerçeve şu: FPGA'da silikon
zaten üretilmiştir; tasarımcı yalnızca içindeki hazır kaynakları
programlar. ASIC'te ise çipin alanı, güç dağıtım ağı ve pinlerin fiziksel
yerleşimi tasarımın parçasıdır; bunları, üreticinin tasarım kuralları içinde,
tasarımcı belirler.

Bu ayrım, ASIC akışını anlatan Kısım V'in neden bu kadar uzun olduğunu
açıklıyor. Kısım III'teki FPGA akışında da sentezden sonra yerleştirme ve
yönlendirme (implementation) ile `bitstream` üretimi vardı; ancak bu adımlar
hazır kaynaklar üzerinde yapılıyor ve çoğunlukla araç tarafından otomatik
yürütülüyordu. Burada akış **dokuz aşamaya** ayrılır (linting, sentez, STA,
floorplan, placement, CTS, routing, sign-off, GDS) ve her birinin kendi
parametreleri, kendi log dosyaları, kendi başarısızlık biçimleri var. Bu
dokuzlu ayrım kitabın bölümlemesidir; OpenLane'in kendi adım listesi
farklıdır (2023.09.21 sürümünde 13 üst düzey adım). Sıra da kitabın anlatım
sırasıdır; araç bu işleri birebir bu sırayla ve birer kez çalıştırmaz. Listede
linting kaynak kodun çalıştırılmadan olası hatalar açısından denetlenmesi, STA
statik zamanlama analizi (akış boyunca birkaç kez yinelenir), floorplan
yerleşim planı, placement yerleştirme, CTS saat ağacı sentezi, routing
yönlendirme, sign-off üretim öncesi son denetimler, GDS ise üreticiye
gönderilen nihai yerleşim (layout) dosyasının üretilmesidir. Bölüm 101–109
(Ders 5–13) bu dokuz aşamayı sırayla ele alır.

## 93.2 Hatanın maliyeti asimetriktir ○

Hocanın vurgusu: yazılımda hatalı sürüm geri alınır, FPGA yeniden
programlanır; üretilmiş bir ASIC ise değiştirilemez. Üretimden sonra bulunan
bir hata çoğu zaman yeni maske ve yeni bir üretim turu, yani yüksek maliyet
ve uzun gecikme demektir. Bu yüzden akışın sonlarındaki sign-off aşaması (Bölüm
108) bir formalite değil, üretime gitmeden önce fiziksel ve zamanlama
hatalarını yakalamanın son fırsatıdır.

Bu, Bölüm 108'de sign-off adımlarının neden bu kadar çok olduğunu ve bu
denetimlerde neden sıfır ihlal beklendiğini anlamanın anahtarıdır.

## 93.3 Akış saatler sürebilir ◐

Videoda açık bir uyarı var: özellikle routing aşaması saatler alabilir;
bitmesini bilgisayar başında beklemek gerekmez. Kitap boyunca "bu adım N dakika sürdü" türü bilgiler
verildiğinde bunun tasarımın büyüklüğüne ve makineye bağlı olduğu
unutulmamalı. Bir ölçek: kitap için çalıştırılan akışlarda (Bölüm 97.6) 739
hücrelik I2C tasarımı 3–9 dakikada bitti ve sürenin yarısı kadarı, sıkışık
denemelerde daha çoğu, yönlendirmede geçti ✔.
Bunun on dört katı büyüklükteki picorv32 (10.519 hücre) 22 dakika sürdü; yarısından çoğu yine yönlendirmeydi ✔.

Bunun pratik bir sonucu var ve ilerideki bölümlerde işe yarayacak:
OpenLane 1'de akış `flow.tcl -interactive` ile adım adım çalıştırılabildiği
için, tek bir parametreyi denemek için tüm akışı baştan çalıştırmak
gerekmez; parametrenin etkilediği adımın girdisine (bir önceki adımın
çıktısına) dönüp o adımı ve sonraki adımları yinelemek yeterlidir; önceki
adımların sonuçları korunur. Bölüm 102'den (Ders 6) itibaren hocanın kullandığı yöntem de budur.

## 93.4 Kapalı araç dünyası ◐

Ticari EDA (elektronik tasarım otomasyonu) üçlüsü Synopsys, Cadence ve
Siemens EDA'dır (sonuncusu, Siemens'in 2017'de satın aldığı ve 2021'de bu adı
alan eski Mentor Graphics'tir). Bu firmaların araçları lisans olarak
pahalıdır; belgelerine ve eğitim materyaline erişim de çoğunlukla lisans
koşullarına bağlıdır. Hocanın açık kaynak yığına verdiği
önemin gerekçesi bu: yalnızca ücretsiz olması değil, **öğrenilebilir**
olması.

> **Serinin tonu hakkında bir not** ○
> Hoca bu videoda kendisinin de ASIC tarafında yeni olduğunu ve
> uzmanlık iddiasında bulunmadığını açıkça söylüyor;
> serinin amacının karşılaştığı hataları ve çözümleri izleyiciyle birlikte
> deneyimlemek olduğunu belirtiyor. Bu kitap açısından bunun somut bir
> karşılığı var: ilerideki derslerde ekranda görülen bir parametre seçimi
> "en doğru yöntem" değil, "o an denenen yöntem" olabilir. Böyle yerler
> ○ işaretiyle ve mümkün olduğunca OpenLane belgelerindeki varsayılanla
> (sürüm etiketi belirtilerek) karşılaştırılarak verilir.
