# Bölüm 55 — Sabit Noktalı Sayılar ve Bir DSP Uygulaması

Şimdiye kadarki bütün aritmetik tam sayılar üzerineydi. Slaydın açtığı
soru şu: doğal sayılar için `unsigned`, tam sayılar için `signed`
(2'ye tümleyen) var. Peki **reel sayılar için ne var?**

İki cevap var ve ikisi de bu ders haftasının konusu: sabit noktalı
(fixed-point) ve kayan noktalı (floating-point) gösterim. Bu bölüm
birincisini işliyor; ikincisi Bölüm 56'nın konusu.

## 55.1 Ondalıklı taban dönüşümü — kısa hatırlatma

Bu konu Bölüm 43.3 ve 43.4'te işlenmişti ve ders notunun ilk
slaytları onu birebir tekrar ediyor: `0,6875 → 0,1011`, `0,513 →
0,10000011 → 0,51171875`, ve dört bitte 0,513'ün ancak 0,5 olarak
saklanabilmesi. Hoca da videoda bu hesabı yeniden elle yapıyor.

Buradan taşınacak tek fikir, Bölüm 43.4'te "bilgi kaybı" başlığıyla
kaydedilen tespittir: **sonlu bit sayısı, temsil edilebilecek değerler
kümesini de sonlu yapar.** Bu bölümün geri kalanı o kaybın nasıl
yönetileceğiyle ilgili.

## 55.2 Q notasyonu: nokta nereye konur?

Sabit noktalı gösterimde her sinyalin kelime genişliği ve nokta konumu
tasarım sırasında seçilir; çalışma anında sayının değerine göre
değişmez. Bir işlemin sonucu ise girişlerinden farklı bir biçimde
olabilir (55.3). Genişlik ve sayının işaretli olup
olmadığı belliyse geriye noktanın nereye konacağı kalır. Bunu ifade
eden gösterim **Q notasyonu**:

```
 s i₂ i₁ i₀ . f₁ f₂ f₃ f₄        Q4.4
 └──────────┘ └──────────┘
  4 tamsayı    4 ondalık
  biti          biti
 (işaret dahil)
```

Bu kitapta işaret biti tam sayı bitlerine dahildir; bazı kaynaklar
işaret bitini saymaz: yukarıdaki Q4.4 biçimini Q3.4, aşağıda geçecek
Q1.15 biçimini ise Q0.15 ya da kısaca Q15 diye yazar.

En soldaki bit de sıradan bir bit gibi okunursa (işaretsiz okuma),
değeri okumak konumsal gösterimin ondalıklı kısma uzatılmasından
ibaret:

```
s·2³ + i₂·2² + i₁·2¹ + i₀·2⁰ + f₁·2⁻¹ + f₂·2⁻² + f₃·2⁻³ + f₄·2⁻⁴
```

2'ye tümleyen kullanılıyorsa tek fark, en anlamlı bitin ağırlığının
negatif olmasıdır — Bölüm 44.1'deki kısayolun aynısı:

```
−s·2³ + i₂·2² + i₁·2¹ + i₀·2⁰ + f₁·2⁻¹ + …
```

### İki gösterim, aynı sayı

Slayt `−2,375` sayısını iki yöntemle de kuruyor:

| Yöntem | Adımlar | Sonuç |
|--------|---------|-------|
| İşaretli büyüklük | `2,375 = 0010,0110`, sonra işaret biti 1 yapılır | `1010,0110` |
| 2'ye tümleyen | `0010,0110` → terslenir `1101,1001` → +1 LSB | `1101,1010` |

Buradaki 1 en sağdaki bite eklenir; Q4.4'te değeri 2⁻⁴ = 0,0625'tir.

İkincisinin doğruluğu, ağırlıkları toplayarak sınanıyor:

```
1101 = −8 + 4 + 1 = −3
0,1010 = 0,5 + 0,125 = 0,625
−3 + 0,625 = −2,375   ✔
```

Doğrulandı. Bölüm 44.2'de görüldüğü gibi donanım ikinci yöntemi seçer,
çünkü aynı toplayıcı işaretten bağımsız çalışır.

### Toplama gerçekten tam sayı toplaması

Slaydın ikinci örneği bunu gösteriyor: `0,75 + (−0,625)`, Q4.4'te.

```
   0,750   →           0000,1100
  -0,625   →  +0,625 = 0000,1010 → 1'e tüml. 1111,0101 → +1 LSB → 1111,0110

     0000,1100
   + 1111,0110
   ───────────
     0000,0010   →  0,125     ✔  (0,75 − 0,625 = 0,125)
```

Doğrulandı. **Nokta hesaba hiç girmedi.** Toplayıcı bitleri topladı,
elde atıldı, sonuç doğru çıktı. Nokta yalnızca sonucu *okurken*
devreye girdi.

### Yaygın formatlar

Slayt, Harris & Harris'ten aktardığı bir bölümde sabit noktalı
sistemlerin neden DSP (digital signal processing, sayısal işaret
işleme), grafik ve makine öğrenmesi uygulamalarında
tercih edildiğini açıklıyor: sabit noktalı hesaplamalar kayan noktalıya
göre genellikle daha hızlıdır ve daha az güç tüketir. Sıkça kullanılan üç format:

| Format | Aralık | Kullanım |
|--------|--------|----------|
| **Q1.15** (Q15) | `[−1, 1)`, 15 bit hassasiyet | En yaygın format |
| **Q1.31** (Q31) | `[−1, 1)`, 31 bit | Ara sonuçlar için yüksek hassasiyet (örn. FFT) |
| **U8.8** | `[0; 255,99609375]`, işaretsiz | ADC sensör okumaları |

Üçünün de ortak özelliği, 16 ya da 32 bitlik kelimelere tam
oturmasıdır; işlemcilerin yazmaçları ve veri yolları bu
genişliklerde çalıştığı için böyle biçimler verimli işlenir.

Q1.15'in çözünürlüğü `2⁻¹⁵ = 0,000030517578125`, aralığı
`[−1; 0,999969482421875]`.

## 55.3 Verilog'da sabit nokta: yapılacak özel bir şey yok

Slaydın başlığı doğrudan: **"Özel bir şey yapmaya gerek yok."**

```
Toplama : +
Çıkarma : -
Çarpma  : *
```

Bu söz işleçler için geçerlidir: sabit noktaya özel bir işleç yoktur.
İşaret, taşma ve ölçekleme ise aşağıda görüleceği gibi tasarımcının
sorumluluğundadır.

Temel uyarı slaytta da var: işaretli sayılarla çarpma yaparken bütün işlenenleri `signed`
tanımlamak gerekir; işlenenlerden biri bile işaretsizse işlem işaretsiz
yapılır. Parça seçimi de işaretsiz sonuç verdiğinden, kesilen değer
işaretli bir ifadede kullanılacaksa `$signed(...)` ile sarılmalıdır.

Hocanın sözlü olarak eklediği kısım bu sadeliğin *nedenini* veriyor ve
kaydetmeye değer: **Standart Verilog'da sabit nokta için özel bir tür
ya da kütüphane yoktur. Buna ihtiyaç da duyulmayabilir, çünkü ondalık
noktanın donanımda fiziksel bir karşılığı yoktur; konumunu tasarımcı
izler.** Donanım 32 bitlik bir sayı görür ve toplar; o sayının Q1.31 mi
Q16.16 mı olduğunu bilmez, bilmesine de gerek yoktur.

Bu, Bölüm 44.1'deki "aynı bitler, üç farklı sayı" tespitinin bir
adım ilerisi: bit örüntüsünün anlamı bitlerin içinde değil,
**yorumlayanın kafasındadır.**

İki pratik sonucu var:

**Toplama ve çıkarma için ek ölçekleme gerekmez.** Aynı Q formatındaki
iki sayı, sıradan `signed` tam sayı gibi toplanır. 55.2'deki örnek tam
olarak bunu gösterdi. Ancak sonuç aralığa sığmayabilir: Q1.15'te
0,75 + 0,75 taşar ve −0,5 okunur; bu yüzden toplam bir bit geniş
tutulur ya da doyurma uygulanır.

**Çarpmada bit büyümesi var.** Bölüm 54.1'de görüldüğü gibi
N bit × N bit = 2N bit. Sabit noktada bunun ek bir sonucu daha var:
**ondalık bit sayıları da toplanır**; aynı biçimdeki iki sayı
çarpıldığında ikiye katlanır: Q1.15 × Q1.15 = Q2.30.
Sonucu tekrar Q1.15'e oturtmak için kaydırma ve kesme (slicing)
gerekir — ve bunu yapmak tamamen tasarımcının görevidir. 32 bitlik
Q2.30 çarpımında Q1.15 sonucu `[30:15]` bitleridir; alttaki 15 bit
atıldığı için hassasiyet kaybolur, (−1) × (−1) = +1 sonucu ise Q1.15'e
sığmaz. Hocanın uyarısı burada: kaydırma unutulur, yanlış bitler
seçilir ya da sonuç taşarsa derleyici bunu yakalamaz, çünkü kod dil
açısından geçerlidir.

55.4'te incelenen filtrenin MATLAB ile üretilmiş Verilog kodu (ders
deposundaki `filter_fixed.v`) bit büyümesinin somut örneğini taşıyor: giriş
`sfix16_En15` (Q1.15), çıkış `sfix32_En30` (Q2.30). Üretilen
kod, ondalık nokta konumunu her sinyalin yanına yorum olarak yazmış —
tam da nokta kodda görünmediği için.

## 55.4 DSP örneği: alçak geçiren filtre

Dersin ikinci yarısı, sabit noktalı aritmetiğin neden önemli olduğunu
gerçek bir tasarımla gösteriyor. Hoca MATLAB'ın filtre tasarım aracıyla
alçak geçiren bir FIR (finite impulse response, sonlu dürtü yanıtlı)
filtre tasarlayıp Verilog'a çeviriyor.

### Tasarım özellikleri

Buradaki FIR filtre, son 17 giriş örneğinin her birini sabit bir
katsayıyla çarpıp toplar:
`y[n] = c₁·x[n] + c₂·x[n−1] + … + c₁₇·x[n−16]`. Her çarpma koluna tap
denir.

Slayttaki arayüzden okunan tam spesifikasyon:

| Parametre | Değer |
|-----------|-------|
| Yapı | Direct-Form (yukarıdaki toplamı doğrudan kuran yapı) FIR |
| Derece (order) | 16 → **17 tap** |
| Tasarım yöntemi | FIR, Equiripple (her bantta eşit tepeli dalgalanma), minimum order |
| Örnekleme frekansı (Fs) | 20.000 Hz |
| Geçirme bandı sınırı (Fpass) | 2.400 Hz |
| Durdurma bandı sınırı (Fstop) | 4.800 Hz |
| Geçirme bandı dalgalanması (Apass) | 1 dB |
| Durdurma bandı bastırması (Astop) | 60 dB |

60 dB bastırma, durdurma bandındaki genliğin **1.000 kat**
zayıflatılması demek. Geçiş bölgesi 2.400 Hz genişliğinde, yani
örnekleme frekansının %12'si.

### Kuantalama: Q1.15'e indirmek

Filtre önce çift hassasiyetli (double, 64-bit) katsayılarla
tasarlanıyor, sonra donanıma uygun hâle getirmek için **Q1.15**'e
kuantalanıyor — MATLAB arayüzünde "Numerator word length: 16,
Numerator frac. length: 15".

Kuantalanmış 17 katsayı slaytta listeleniyor. Depodaki üretilmiş
Verilog'da ise aynı katsayılar 16 bitlik ikilik sabitler olarak
duruyor. İkisi karşılaştırıldı:

```
  #  Verilog (ikilik)     tamsayı   Q1.15 değeri        slayttaki değer
  1  0000000001001000          72   0,002197265625      0,002197265625
  2  1111111110101111         −81  −0,002471923828125  −0,002471923828125
  ...
  9  0010100100101001       10537   0,321563720703125   0,321563720703125
  ...
 17  0000000001001000          72   0,002197265625      0,002197265625

  -> 17 katsayının 17'si de slayttaki kuantalanmış değerlerle birebir aynı
```

Katsayı dizisi simetrik (`c₁ = c₁₇`, `c₂ = c₁₆`, …) — doğrusal fazlı
(linear phase; bütün frekanslar aynı süre gecikir) FIR filtrenin
imzası. Katsayıların toplamı 0,9007; yani DC kazancı (sabit girişe
uygulanan kazanç) birimin biraz altında, yaklaşık −0,91 dB.

Hocanın sözlü vurgusu bu adımla ilgili: 64 bitlik double yerine 16
bitlik fixed-point kullanılınca frekans tepkisinde küçük farklılıklar
oluşuyor; hocaya göre bu filtrede fark kabul edilebilir düzeyde ve
küçük bir hata için çok daha büyük bir donanım kurmaya değmez.
Kuantalanmış filtrenin tasarım hedeflerini (burada 1 dB ve 60 dB) hâlâ
sağlayıp sağlamadığı ise ayrıca denetlenmelidir. Slayt bu denetimi
yapmaz.

> **Hedefler tutuyor mu?** Kitap için, depodaki 17 katsayıdan filtrenin
> frekans tepkisi hesaplandı. Geçirme bandında (0–2.400 Hz) kazanç
> −0,91 dB ile +0,82 dB arasında dalgalanıyor; yani dalgalanma hedeflenen
> 1 dB değil, 1,73 dB. Durdurma bandında (4.800 Hz ve üstü) en zayıf
> bastırma 60 dB değil, yaklaşık 55 dB. Bunun nedeni 16 bitlik
> kuantalama değildir: slaytta double katsayılı filtrenin 5.136,719 Hz'teki
> değeri −55,81 dB, kuantalanmış olanınki −55,97 dB'dir (katsayılardan
> yapılan hesap da −55,97 dB verir). Slaytta filtrenin derecesi elle
> verilmemiş, "Minimum order" seçeneğiyle araca bırakılmıştır; aracın
> seçtiği 16. derece iki hedefi birlikte sağlamaya yetmiyor. Ders bu
> farktan söz etmez; hedefler gerçekten gerekiyorsa derece elle
> artırılıp tepki yeniden denetlenmelidir.

Bu bir mühendislik takasıdır: ek hassasiyetin donanım maliyeti,
uygulamanın gerçekten ihtiyaç duyduğu doğrulukla karşılaştırılır.

### İki mimari, aynı filtre

Hoca aynı filtreyi **iki farklı donanım mimarisiyle** üretiyor ve
kaynak tahminlerini yan yana koyuyor.

**Tam paralel** (fully parallel; `filter_fixed`): katlama çarpanı (folding factor;
bir örneğin işlendiği çevrim sayısı) 1, yani 17 çarpıcı aynı anda
çalışıyor, örnek başına tek saat çevrimi.

**Dağıtık aritmetik** (distributed arithmetic, DA; `filter_da`): katlama çarpanı 16, adres
genişliği 6, toplam LUT boyutu 2.336 bit (tabloların bit sayısı;
aşağıdaki FPGA LUT sayısından farklıdır). Çarpıcı yok. Giriş örnekleri
bit bit işlenir; birkaç tap'in aynı ağırlıktaki bitleri bir tabloyu
adresler (adres genişliği 6 olduğundan tablo başına en çok 6 tap) ve
tabloda ilgili katsayıların önceden hesaplanmış toplamları bulunur. 17
tap birden çok tabloya bölünür; her çevrimde tablolardan okunan
değerler toplanır ve kaydırılarak biriktirilir. İşaret bitine karşılık
gelen değer, bu bitin ağırlığı negatif olduğu için (55.2) eklenmez,
çıkarılır. 16 bitlik giriş için örnek başına 16 çevrim gerekir.

| Kaynak | Tam paralel | DA | Fark |
|--------|---------------|-----|------|
| LUT | 16 | 166 | +150 |
| LUTRAM | 0 | 16 | +16 |
| FF | 273 | 164 | **−109** |
| **DSP** | **19** | **0** | **−19** |
| IO | 51 | 51 | 0 |
| BUFG | 1 | 1 | 0 |

Değerler slaytta, MATLAB penceresinin üzerine yapıştırılmış ayrı ekran
görüntülerindeki kaynak tablolarından alınmıştır. Slayt bu tabloların
hangi araca ait olduğunu yazmaz; sütun adları (Resource, Estimation,
Available, Utilization) ve biçim, Vivado'nun sentez sonrası kaynak
tahmini tablosuyla aynıdır. Tabloda hedef parça adı da yoktur, ancak
yukarıya alınmayan "Available" (kullanılabilir kaynak) sütunundaki
kapasiteler, Bölüm 53–54'te kullanılan Artix-7 xc7a100tcsg324-1 ile
örtüşür. `filter_fixed.v`'de
simetriden yararlanılmadan 17 ayrı çarpım vardır; 19 DSP bloğu
(FPGA'daki, çarpıcı ve toplayıcı içeren hazır aritmetik blok)
tahmininin neden 17'den fazla olduğu slaytta açıklanmaz. Yosys 0.33 ile
yapılan denemede `filter_fixed` 17 DSP bloğu kullandı, `filter_da` ise
hiç DSP kullanmadı.

DA mimarisi **19 DSP bloğunun tamamını ortadan kaldırıyor**, üstelik
%40 daha az flip-flop kullanıyor. Bedeli 150 ek LUT (toplam 166) ve
16 LUTRAM — ve asıl bedel kaynak değil, **zaman**: örnek başına 1 çevrim yerine
16 çevrim.

Örnekleme frekansı 20 kHz olduğuna göre:

- Tam paralel: 20 kHz saat yeter.
- DA: 320 kHz saat gerekir.

Her iki saat hızı da bir FPGA için çok düşüktür; bu örnekleme hızında
DA'nın 16 çevrimlik bedeli sorun yaratmaz. Örnekleme hızı yükseldikçe
bu bedel belirleyici olur.

DSP bütçesi açısından ise durum farklıdır. Slayttaki "Available"
sütununda 240 DSP görünür; bu, anılan Artix-7 parçasının 240 DSP48E1
bloğuyla örtüşür. 19 DSP tahmini esas alınırsa bu kapasiteye tam paralel
sürümden 12 tane sığar (240 / 19 ≈ 12,6); yalnızca 17 çarpım sayılır ve
her biri tek bir DSP bloğuna yerleşirse bu sayı 14 olur
(240 / 17 ≈ 14,1). DA sürümü DSP kullanmadığından bu sınıra takılmaz.

### İkisi gerçekten aynı sonucu mu veriyor?

Bu soruyu slayt ve video cevaplamıyor. Aşağıdaki sonuçlar kitabın
doğrulama ortamında (Icarus Verilog 12.0) yapılan benzetimlerdendir ve
denenen uyarım kümesiyle sınırlıdır.

**Birincisi, MATLAB'ın ürettiği kendi kendini denetleyen testbench.**
`filter_tb.v` 6.755 satırlık, dürtü, basamak, rampa, chirp (frekansı
zamanla değişen sinüs) ve gürültü uyarımları içeren ve beklenen
çıkışları gömülü olarak taşıyan bir dosya. `filter_fixed` ile yapılan benzetimin çıktısı:

```
**************TEST COMPLETED (PASSED)**************
```

**İkincisi, iki mimarinin karşılaştırması.** Dürtü, basamak, en büyük
ve en küçük değerler ile rastgele sayılardan oluşan yaklaşık 5.000
örneklik bir dizi ikisine birden verildi; sonuç denenen bu girişlerle
sınırlıdır. `filter_da` her örnek için 16 çevrim harcadığından çıkışlar
çevrim çevrim değil, örnek örnek karşılaştırıldı; karşılaştırılan
4.979 örneğin tamamında `filter_da` çıkışı, `filter_fixed` çıkışını
1 örnek gecikmeyle birebir izledi.

**DA mimarisi, tam paralel mimariyle aynı kuantalanmış katsayıları
kullanır ve aynı toplamı farklı bir sırayla hesaplar; ara basamaklarda
kesme, yuvarlama ya da taşma olmadığı sürece çıkışların sabit bir
gecikmeyle bit düzeyinde eşleşmesi beklenir.** Simülasyon bunu denenen girişlerde gösterdi; bütün girişler için kanıt değildir.

Bu, Bölüm 53.3 ve 54.3'teki alan/hız takaslarının bir başka örneği:
aynı matematiksel fonksiyon için, aynı sayısal sonucu veren iki
tamamen farklı donanım.

## 55.5 Derste sözlü olarak eklenenler

**Otomatik HDL üretimi.** Hoca kodu kendisi yazmıyor; MATLAB'ın
"Generate HDL" özelliği Verilog'u üretiyor. Ürettiği modülleri
GitHub deposuna yükleyeceğini söylüyor — nitekim `verilog/week6/`
klasöründeki `filter_fixed.v`, `filter_da.v` ve `filter_tb.v` bu sözün
karşılığı.

**IEEE standartlarının doğası.** IEEE 754 gibi standartların yalnızca
akademisyenlerin işi olmadığını, sektörden mühendislerin de katıldığı
uluslararası bir uzlaşma olduğunu anlatıyor. IEEE 754, sayı biçimlerini
(bit dizilimini), işlemlerin sonucunu, yuvarlamayı ve istisna
durumlarını tanımlar; donanımın nasıl kurulacağını ya da kaç çevrim
süreceğini belirlemez. Bu, Bölüm 56'ya giriş niteliğinde.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 11. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture06.pdf ders notundan, kodlar aynı deponun verilog/week6 klasöründendir.*
