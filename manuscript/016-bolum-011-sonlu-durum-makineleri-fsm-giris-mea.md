# Bölüm 11 — Sonlu Durum Makineleri (FSM): Giriş, Mealy ve Moore

Bu bölüm tamamen teorik — kod yok, sadece kavram. Ders 13'te devre
şemasından durum diyagramı çıkarma ("FSM devre analizi") ve ardından
Verilog kodlaması geliyor; o iki konu kendi bölümünü hak ediyor,
burada karıştırmadım.

## 11.1 Senkronizasyon: Neden Aradaki Flip-Flop'lar?

Bir devrede onlarca kapı varsa, veriler bu kapılardan **farklı
hızlarda** geçer — biri işini erken bitirirken bir diğeri hâlâ
hesaplıyor olabilir. Flip-Flop eklemeden bu sinyaller birbirine
karışır, devre kararlı bir sonuca oturamaz. Flip-Flop'lar burada bir
**senkronizasyon bariyeri** görevi görür: tüm kombinasyonel yolun
işini bitirmesini bekler, saat vurduğunda herkes aynı anda çıkışını
dışarı verir.

## 11.2 Boru Hattı: Uzun Kombinasyonel Yolu Bölmek

İki flip-flop arasındaki kombinasyonel blok ne kadar büyükse (hesaplama
o kadar uzun sürer), veri bir sonraki FF'in girişine o kadar geç
ulaşır — bu da saat frekansını sınırlar (**setup time** penceresine
sığmak zorunda). Çözüm: yolu tek bir dev blok yerine, aralarına ekstra
flip-flop'lar serpiştirilmiş daha küçük parçalara bölmek —
**boru hattına ayırma**. Bölüm 9.7'de sözü edilen 8-bit toplayıcı/çıkarıcı, bu
dersin ele aldığı somut örnek: kombinasyonel hâliyle "senkronize"
(çıkışına FF eklenmiş) hâle nasıl getirileceği blok şemalarla
gösteriliyor — Verilog kodu henüz yok, kavram bu aşamada saf mimari.

## 11.3 Senkron Ardışıl Devre = Kombinasyonel + Durum Yazmacı

Senkron ardışıl (sequential) bir devre iki bloktan oluşur:
- **Kombinasyonel blok:** giriş değişimine anında tepki verir.
- **Ardışıl blok:** saat sinyaliyle senkronize, genellikle flip-flop'lardan
  kurulu, devrenin **o anki durumunu (state)** tutan blok.

(Karşılaştırma için: **asenkron** ardışıl devrelerde saat yok, durumlar
kapı gecikmesine dayalı geri besleme ile oluşur — teorik olarak daha
hızlı/az güç ama zamanlama analizi çok daha zor; hâlâ aktif bir
akademik araştırma alanı.)

## 11.4 Sonlu Durum Makinesi Nedir?

**Neden "sonlu"?** n adet flip-flop ile en fazla `2^n` farklı durum
kurulabilir — durum sayısı sınırlı (sonlu). Her saat vuruşunda FF'lar
**sonraki durum (next state)** değerini alır, çıkış sinyalleri buna
göre güncellenir. Durum tablosu: şu anki durum + giriş sinyalleri →
sonraki durum + çıkış.

İki tür sonlu durum makinesi var: **Moore** ve **Mealy** — ayrımları
çıkışın neye bağlı olduğunda.

## 11.5 Moore Makinesi

Çıkış sinyalleri **sadece ve sadece o anki duruma** bağlıdır — giriş
değişse bile, durum değişmediği sürece çıkış sabit kalır. Çıkış ancak
bir sonraki saat kenarında, durum güncellendiğinde değişebilir.

## 11.6 Mealy Makinesi

Çıkış sinyalleri hem **o anki duruma** hem **o anki girişe** bağlıdır.
Giriş değiştiği an, saati beklemeden çıkış anında değişebilir — bu
Mealy'yi Moore'a göre daha hızlı tepki verir hâle getirir, ama aynı
zamanda tehlikelidir: saat beklenmeden oluşan bu anlık değişim
**glitch (dalgalanma)** riski taşır.

## 11.7 Kısa Tarihçe

| | Moore | Mealy |
|---|---|---|
| Tam ad | Edward F. Moore | George H. Mealy |
| Yaşadığı yıllar | 1925–2003 | 1927–2010 |
| Bağlı olduğu kurum | Bell Labs, Wisconsin Üniversitesi | Bell Labs, Harvard Üniversitesi |
| Yöntemi ortaya attığı yıl | 1955/56 | 1955/56 |

**Hocanın notu (kültürel bağlam):** ikisi de 1950'lerde, henüz genç
yaşta, Bell Labs'te bu teorileri ortaya attı — Soğuk Savaş döneminin
ABD'de tetiklediği Ar-Ge patlamasının bir ürünü olarak. Bu bilginin
1980'lerde Japonya ve Güney Kore tarafından devralınıp bugünün teknoloji
devlerine (Samsung, TSMC gibi) dönüşmesi, hocanın aktardığı geniş
teknoloji-tarihi bağlamı — doğrulanabilir bir slayt verisi değil,
videoya özgü bir yorum olarak aktarıyorum.

---

*Bölüm 11 kaynağı: Ders 12 ve `hafta06.pdf`'in FSM giriş bölümü
("neden sonlu", Moore/Mealy tanımları, doğum-ölüm yılları, kurum
bilgileri, 1955/56 tarihi) — hepsi slayttan birebir doğrulandı.
Senkronizasyon/boru hattına ayırma felsefesi ve Soğuk Savaş/Japonya-Kore bağlamı
tamamen videoya özgü. `hafta06.pdf`'te bu bölümden hemen sonra gelen
"FSM Devre Analizi" (A_next/B_next/y formülleriyle somut örnek) kasıtlı
olarak bu bölüme alınmadı — Ders 12'nin kendisi de bunun "bir sonraki
ders" olduğunu söylüyor.*

---
