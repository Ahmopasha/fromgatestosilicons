# Bölüm 44 — İşaretli Sayılar ve Taşma

Bölüm 43, sayıların işaretsiz olduğu varsayımıyla ilerledi. Şimdi
işaret de hesaba katılıyor. Derste de aynı bağlantı kurulur: önceki
haftanın konusu ikilik ve onluk sistemdeki sayılar ile taban tümleme
(complement) işlemidir.

## 44.1 Aynı bitler, üç farklı sayı

Slaydın açılış sorusu meselenin özünü veriyor. Beş bitlik bir dizi ele
alınsın:

```
01001 → 9
11001 → ???
```

İkinci dizi **işaretsiz (unsigned)** tanımlandıysa 25'tir. Peki
**işaretli (signed)** tanımlandıysa?

Cevap, hangi yöntemin kullanıldığına bağlı. Üç meşhur yöntem var ve
üçünde de en anlamlı bit (MSB) işareti gösterir: **MSB 1 ise sayı
negatif okunur** (ilk iki yöntemdeki −0 istisnası 44.2'de ele alınır).
Fark, bitlerin nasıl okunacağında. MSB 0 ise üç yöntemde de sayı
doğrudan işaretsiz okunur; aşağıdaki kurallar MSB 1 iken geçerlidir:

| Yöntem | Kural | `11001` |
|--------|-------|---------|
| İşaretli Büyüklük (signed magnitude) | Kalan bitler işaretsiz okunur, başına eksi konur | `1001` → **−9** |
| İşaretli 1'e Tümleyen | Bütün bitlerin 1'e tümleyeni alınır, işaretsiz okunur, başına eksi konur | `00110` → **−6** |
| İşaretli 2'ye Tümleyen | Bütün bitlerin 2'ye tümleyeni alınır, işaretsiz okunur, başına eksi konur | `00111` → **−7** |

2'ye tümleyen kuralı sınır değerde de geçerlidir: `10000`'in 2'ye tümleyeni yine kendisidir (`01111 + 1 = 10000`); işaretsiz okunup başına eksi konduğunda −16 elde edilir.

Aynı beş bit, yöntem belirtilmeden hiçbir şey ifade etmiyor — slaydın
altını çizdiği nokta bu: **bir bit dizisi verildiğinde önce hangi
yöntemle ifade edildiğinin belirtilmesi gerekir.**

Günümüz bilgisayarları işaretli tamsayılar için **2'ye tümleyen**
kullanır. Bu yöntemin pratik bir kısayolu var: MSB'ye negatif ağırlık verip normal konumsal
açılım yapmak.

```
11001 = −1·2⁴ + 1·2³ + 0·2² + 0·2¹ + 1·2⁰
      = −16 + 8 + 0 + 0 + 1 = −7
```

Aynı sonuç. Bu form, tümleyen almadan doğrudan hesap yapmayı sağladığı
için ileride sık kullanılacak.

## 44.2 Neden 2'ye tümleyen kazandı?

Slayt gerekçeyi iki adımda kuruyor.

**Birinci gerekçe: iki tane sıfır sorunu.** Beş bitle gösterilebilen
sayı aralıkları:

| Yöntem | Aralık | Farklı değer |
|--------|--------|--------------|
| İşaretli Büyüklük | −15 … −1, −0, +0, 1 … 15 | 31 |
| İşaretli 1'e Tümleyen | −15 … −1, −0, +0, 1 … 15 | 31 |
| İşaretli 2'ye Tümleyen | −16 … −1, 0, 1 … 15 | **32** |

İlk iki yöntem 32 bit örüntüsünden yalnızca 31 farklı sayı üretir,
çünkü sıfırın iki gösterimi vardır: işaretli büyüklükte `00000` ve
`10000`, 1'e tümleyende `00000` ve `11111`. 2'ye tümleyende sıfırın tek
gösterimi var ve bütün 32 örüntü bir işe yarıyor.

Derste sözlü olarak eklenen gerekçe şu: "+0" ve "−0" gibi iki ayrı sıfır
durumu donanımı gereksiz yere meşgul eder. Bir karşılaştırma devresinin
"bu sayı sıfır mı?" sorusuna cevap verirken iki farklı örüntüyü de
kontrol etmesi gerekir. 2'ye tümleyende tek bir kalıp yeterlidir.

**İkinci gerekçe, asıl önemli olan: tek toplayıcı yeter.** Slayt dört
işlemi yan yana koyuyor — 8 bitlik, işaretlerin dört olası
kombinasyonu:

```
  +6   00000110      −6   11111010
 +13   00001101     +13   00001101
 ----  --------     ----  --------
 +19   00010011      +7   00000111

  +6   00000110      −6   11111010
 −13   11110011     −13   11110011
 ----  --------     ----  --------
  −7   11111001     −19   11101101
```

Sağ sütundaki iki işlemde sekiz bitin dışına çıkan 1 eldesi, genişlik
sabit olduğu için atılır; bu eldenin anlamı 44.3'te ele alınır.

Dört işlem de **aynı toplayıcıyla** yapıldı — hiçbir yerde "işaretler farklıysa şunu yap" diye bir dallanma yok. Bunun nedeni
kodlamadır: n bitlik 2'ye tümleyende −x sayısı, 2ⁿ − x değerinin örüntüsüyle gösterilir (sekiz bitte −6 için 256 − 6 = 250 = `11111010`).
Toplayıcı n bitin dışına çıkan eldeyi attığında toplamdan 2ⁿ düşülmüş olur; bu nedenle gerçek sonuç gösterilebilir aralıkta kaldığı sürece toplayıcı işaretlere bakmadan doğru örüntüyü üretir.

Bölüm 43.7'de ayrı çıkarıcı devresinin pahalı olduğu belirtilmişti.
Buradaki gözlem onun devamı: 2'ye tümleyen sayesinde **ayrı bir işaretli
toplayıcı da gerekmiyor.** İşaretsiz sayılar için kurulan toplayıcı,
işaretli sayılar için de doğru toplam bitlerini üretir; değişen yalnızca
taşmanın nasıl anlaşılacağıdır (44.3).

## 44.3 Taşma (overflow): sonlu alanın ikinci bedeli

Bölüm 43.4'te sonlu bit sayısının ondalıklı kısımda bilgi kaybına yol
açtığı görülmüştü. Tamsayı tarafındaki karşılığı taşmadır.

Slaydın uyarısı net: aritmetik işlemlerin yapıldığı birimler **sınırlı
alana sahiptir** ve bu asla unutulmamalıdır. Dört bitlik 2'ye tümleyen
aritmetikte temsil edilebilen aralık −8 … +7'dir. Üç örnek:

```
① 1001 (−7)     ② 0111 (+7)      ③ 1101 (−3)
 + 0111 (+7)     + 0101 (+5)      + 1010 (−6)
  ----------      ----------       ----------
 1|0000  =  0     0|1100  = −4     1|0111  = +7
   elde=1           elde=0           elde=1
   gerçek: 0        gerçek: +12      gerçek: −9
   TAŞMA YOK        TAŞMA VAR        TAŞMA VAR
```

İkinci örnek derste `0111 (+7) − 1011 (−5)` çıkarması olarak verilir.
−5'i çıkarmak +5'i toplamaktır; işlem `0111 + 0101` olur. Gerçek sonuç
+12 dört bitte gösterilemez; elde edilen `1100` örüntüsü −4 olarak
okunur.

Bu üç örnek, elde ile taşmanın üç farklı birleşimini gösterir:

| Örnek | Elde (carry-out) | Taşma (overflow) |
|-------|------------------|------------------|
| ① −7 + 7 | **var** | yok |
| ② +7 + 5 | yok | **var** |
| ③ −3 + (−6) | **var** | **var** |

**Elde ile taşma aynı şey değildir.** Örnek ①'de elde var ama sonuç
doğru; örnek ②'de elde yok ama sonuç yanlış. İşaretsiz toplamada
taşmanın göstergesi eldedir; işaretli toplamada değildir.

Slayt kuralı yazmıyor, sadece örnekleri gösteriyor. Kural şudur:

> **Taşma kuralı.** İşaretli toplamada taşma, MSB'ye *giren* elde ile
> MSB'den *çıkan* elde birbirinden farklıysa oluşur. Buna denk bir
> ifade: aynı işaretli iki sayının toplamı ters işaretli çıkarsa taşma
> vardır.

MSB'ye giren elde, bir alt basamağın toplamından MSB konumuna aktarılan
eldedir; MSB'den çıkan elde ise toplayıcının elde çıkışıdır
(carry-out). Örnek ②'de MSB'ye giren elde 1, çıkan elde 0'dır; ikisi
farklı olduğu için taşma vardır.

Dört bitlik 256 giriş çifti sayıldığında, eldenin taşmayı tek başına
belirlemediği görülür:

| | taşma yok | taşma var |
|---|---|---|
| **elde yok** | 108 | 28 |
| **elde var** | 84 | 36 |

İşaretsiz toplamı 16 ve üstü olan, yani elde üreten 120 çift vardır;
kalan 136 çift elde üretmez. İki pozitif sayının toplamı 28 çiftte taşar
(hiçbirinde elde yok), iki negatif sayınınki 36 çiftte (hepsinde elde
var).
İşaretleri farklı olan ya da biri 0 olan iki sayının toplamı her zaman −8 … +7 aralığında kaldığı için bu çiftlerde taşma olmaz; taşan çiftler yalnızca bu 28 ve 36 çifttir.
Buradan 120 − 36 = 84 ve 136 − 28 = 108 bulunur.

Dört kutunun dördü de dolu; yani yalnızca eldeye bakarak taşma olup
olmadığına kesin olarak karar verilemez.

Bu ayrım Bölüm 63'te yeniden ele alınır: orada incelenen veri yolundaki
ALU, `beq` için bir `Zero` çıkış sinyali üretir, taşma sinyali üretmez.
RISC-V komut kümesi mimarisi (ISA) tamsayı taşması için bayrak ya da
istisna tanımlamaz; toplama ve çıkarmada taşma denetimi yazılıma
bırakılmıştır. Bu tercihin nedeni Bölüm 63'te tartışılır.

## 44.4 C veri tipleri: sınırlar somut olarak (LP64 platformlarda)

Slayt teoriyi doğrudan günlük programlamaya bağlıyor. LP64, `int`'in 32
bit, `long` ve işaretçilerin 64 bit olduğu veri modelidir (64 bit Linux
ve macOS). C standardı yalnızca asgari genişlikleri belirler; örneğin
64 bit Windows'ta `long` 32 bittir. C dili baz alınarak:

| Tip | Genişlik | Aralık |
|-----|----------|--------|
| `unsigned char` | 8 bit işaretsiz | 0 … 255 |
| `signed char` | 8 bit işaretli | −128 … 127 (−2⁷ … 2⁷−1) |
| `int` | 32 bit işaretli | −2.147.483.648 … 2.147.483.647 (−2³¹ … 2³¹−1) |
| `long` | 64 bit işaretli | −2⁶³ … 2⁶³−1 |
| `float` | 32 bit kayan noktalı | yaklaşık −3,4E+38 … +3,4E+38 |
| `double` | 64 bit kayan noktalı | yaklaşık −1,8E+308 … +1,8E+308 |

İki not: `int`'in aralığı tam olarak 2'ye tümleyenin asimetrisini
taşıyor — negatif tarafta bir sayı fazla. Ve `float`/`double`
satırları Bölüm 56'nın (IEEE-754) habercisi; aralıkların bu kadar geniş
olmasının bedelinin *hassasiyet* olduğu orada ele alınır. En küçük
pozitif normal değer `float` için ≈ 1,2E−38, `double` için ≈
2,2E−308'dir.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 3. dersinin ilk kısmına dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture02.pdf ders notundandır. Bu derste kod yoktur.*
