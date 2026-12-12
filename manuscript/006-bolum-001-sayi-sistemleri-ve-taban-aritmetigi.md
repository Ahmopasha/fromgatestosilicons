# Bölüm 1 — Sayı Sistemleri ve Taban Aritmetiği

## 1.1 Taban (Radix) Kavramı

**Taban (base/radix):** bir sayı sisteminde her basamakta kullanılabilen
farklı rakamların sayısı. N tabanlı bir sistemde rakam kümesi
`{0, 1, ..., N-1}` şeklindedir.

- 10'luk taban (decimal): `{0,...,9}` — insanlık tarihinde 10 parmaktan
  kaynaklandığı düşünülür.
- 2'lik taban (binary): `{0,1}` — dijital donanımın doğal dili, çünkü
  dijital mantık devreleri genellikle iki gerilim aralığını (düşük/yüksek)
  ayırt ederek çalışır; örneğin bir flip-flop (FF; tek bit saklayan, iki kararlı durumlu temel bellek elemanı)
  bu iki durumdan birini tutar.

Bir sayının değeri, her basamağın taban kuvvetiyle ağırlıklandırılıp
toplanmasıyla bulunur:

```
10864 (taban 10) = 1*10^4 + 0*10^3 + 8*10^2 + 6*10^1 + 4*10^0 = 10864

11001 (taban 2)  = 1*2^4 + 1*2^3 + 0*2^2 + 0*2^1 + 1*2^0
                 = 16 + 8 + 0 + 0 + 1 = 25 (işaretsiz yorumla)
```

Bu `11001` dizisi Bölüm 2'de tekrar karşımıza çıkacak — işaretli/işaretsiz
ayrımına göre tamamen farklı bir değer alabildiğini göreceğiz.

## 1.2 Tam Sayılarda Taban Dönüşümü

Onluk tabandaki negatif olmayan bir tam sayıyı başka bir tabana çevirirken
klasik yöntem: sayıyı, bölüm 0 olana kadar hedef tabana ardışık olarak böl; her adımın kalanını not et.
Kalanlar elde edildikleri sıranın tersinde (son kalandan ilk kalana doğru)
okunur. Bundan sonraki örneklerde taban, sayının yanında parantez içinde kısaca gösterilir: 25 (10), 11001 (2).

```
25 (10) = ? (2)

25 ÷ 2 → bölüm 12, kalan 1
12 ÷ 2 → bölüm  6, kalan 0
 6 ÷ 2 → bölüm  3, kalan 0
 3 ÷ 2 → bölüm  1, kalan 1
 1 ÷ 2 → bölüm  0, kalan 1   (bölüm 0'a ulaştı, işlem bitti)

Kalanlar aşağıdan yukarıya okunur: 1 1 0 0 1 → 25 (10) = 11001 (2) ✓
```

## 1.3 Kesirli Sayılarda Taban Dönüşümü ve Hassasiyet Kaybı

Hem tam hem kesirli kısmı olan bir sayıda iki kısım ayrı ayrı dönüştürülür: tam kısım 1.2'deki yöntemle, kesirli kısım aşağıdaki yöntemle; sonuçlar taban noktasının (radix point; onluk tabandaki ondalık ayırıcının genel adı, örneklerde `.`) soluna ve sağına yazılır.
Kesirli kısım için yöntem tersine döner: kesirli kısım 0 olana ya da
istenen basamak sayısına ulaşılana kadar hedef taban ile **çarp**; her adımda çarpımın tam sayı kısmını (0 da olabilir) hedef tabandaki sıradaki
rakam olarak not et — 2'lik tabanda bu bir bittir (0 ya da 1), N tabanında
`{0, ..., N-1}` kümesinden bir rakamdır — ve kesirli kısmı bir sonraki adıma
taşı. Rakamlar, 1.2'dekinin tersine, üretildikleri sırayla (yukarıdan
aşağıya) okunur. İşlem basamak sınırında durdurulduğunda kesirli kısım hâlâ 0 değilse, yazılan basamaklar sayının kesilmiş, yaklaşık bir gösterimidir. Taban noktasının sağındaki basamaklar tabanın negatif
kuvvetleriyle ağırlıklandırılır.

```
0.6875 (10) = ? (2)

0.6875 × 2 = 1.375  → bit: 1
0.375  × 2 = 0.75   → bit: 0
0.75   × 2 = 1.5    → bit: 1
0.5    × 2 = 1.0    → bit: 1   (kesir 0'a ulaştı, işlem bitti)

0.6875 (10) = 0.1011 (2)   — dört ikilik kesir basamağında, tam olarak (hassasiyet kaybı olmadan) dönüştü

Doğrulama: 0.1011 (2) = 1*2^-1 + 0*2^-2 + 1*2^-3 + 1*2^-4
                      = 0.5 + 0 + 0.125 + 0.0625 = 0.6875 ✓

1.2'deki sonuçla birlikte: 25.6875 (10) = 11001.1011 (2)
```

Her sayı bu kadar şanslı değil. `0.513 (10)`'u 8'lik tabana çevirmeye
çalışırsak (`0.406517... (8)` şeklinde) kesir asla tam olarak 0'a ulaşmıyor.
`0.513 = 513/1000` kesri en sade biçimindedir (513 ne 2'ye ne 5'e bölünür);
paydadaki 5 çarpanı 8'in hiçbir kuvvetini bölmediği için açılım hiçbir zaman
sonlanmaz; basamaklar bir noktadan sonra tekrar ederek sürer. 8 = 2³
olduğundan aynı sayının 2'lik tabandaki açılımı da sonlanmaz.

**Bunun donanımdaki karşılığı:** donanımda bir sayı sınırlı sayıda bitle
tutulur (örneğin bir yazmaçta her bit bir flip-flop'ta, bellekte bir bellek
hücresinde saklanır) ve bu bit genişliği tasarımda sabittir. Sonlanmayan ya da ayrılan bit genişliğinden uzun olan bir
açılım, bu genişliğe sığdırılmak zorundadır; bu, **kesme
(truncation)** ya da **yuvarlama (rounding)** ile yapılır (örneğin IEEE 754'ün
ikilik kayan noktalı biçimlerinde varsayılan kip en yakına yuvarlamadır; iki
komşu değere tam eşit uzaklıkta kalan bir değer, bu komşulardan en düşük anlamlı biti 0 olana yuvarlanır). Hangisi
kullanılırsa kullanılsın, tam temsil edilemeyen bir değerde hassasiyet kaybı
kaçınılmazdır. Sabit noktalı (fixed-point) ve kayan noktalı (floating-point)
gösterimler, kesirli sayıları sınırlı sayıda bitle temsil etmenin iki yoludur;
temsil aralığı ile hassasiyet arasında farklı ödünleşimler yaparlar.

## 1.4 Kaydırma (Shift) ile Çarpma/Bölme İlişkisi

**Sola kaydırma → tabanla çarpma. Sağa kaydırma → tabana bölme.**
(Yalnızca 2'lik ve 10'luk tabanda değil, her tabanda geçerli genel bir kural;
basamak sayısı sınırlı olduğunda taşan ya da düşen basamakların etkisi aşağıda
ele alınıyor.)

Bunu en açık gösteren, 1.3'te elde ettiğimiz `0.1011 (2)`'yi tekrar tekrar
2 ile çarpma örneği — her çarpımda basamaklar sabit kalıp taban noktası
bir konum sağa kayıyor,
yani dizi sanki sola kayıyormuş gibi davranıyor:

```
0.1011 × 2 = 1.011
 1.011 × 2 = 10.11
 10.11 × 2 = 101.1
 101.1 × 2 = 1011.
```

Dört kez 2 ile çarpmak, 2⁴ = 16 ile çarpmaktır: `0.1011 (2)` = 0.6875 (10)
ve 0.6875 × 16 = 11 (10) = `1011 (2)`; yani dört konum sola kaydırma 16 ile
çarpmaya denktir.
Verilog'da bu ilişki ileride `<<` (sola kaydırma) ve `>>` (sağa kaydırma)
operatörleriyle karşımıza çıkacak. İşaretsiz bir x için, sonuç ayrılan bit
genişliğine sığdığı sürece `x << 1` 2x değerini verir; üstten taşan bit
atılırsa sonuç artık 2x değildir. `x >> 1` ise 2'ye tam sayı bölmesinin
bölümünü (⌊x/2⌋) verir; düşen en sağdaki bit bölmenin kalanıdır. `>>` boşalan
üst bitleri 0 ile doldurduğu için işaretli negatif sayılarda bu eşdeğerlik
geçerli değildir. Verilog'un aritmetik sağa kaydırma operatörü (`>>>`), boşalan üst bitleri yalnızca kaydırma ifadesi işaretli değerlendiriliyorsa işaret bitiyle (en üst bitle) doldurur. Bunun için sol işlenenin işaretli olması (`signed` tanımlanmış ya da `$signed()` ile dönüştürülmüş) gerekir ama yetmez: aynı ifadede işaretsiz bir işlenenle birlikte kullanılırsa (ör. işaretsiz bir sayıyla toplanırsa) ifade işaretsiz değerlendirilir. İşaretsiz değerlendirmede `>>>` da 0 ile doldurur. İşaretli değerlendirilen `x >>> 1` ifadesinin sonucu yine ⌊x/2⌋'dir, yani negatif tek sayılarda aşağı yuvarlanır (x = −3 için −2); Verilog'un sıfıra doğru kesen `/` operatörünün aynı x için verdiği sonuçla (`x / 2` = −1) aynı değildir.
