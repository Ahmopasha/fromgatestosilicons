# Bölüm 44 — İşaretli Sayılar ve Taşma

Bölüm 43, sayıların işaretsiz olduğu varsayımıyla ilerledi. Şimdi
işareti işin içine katıyoruz. Hoca da videoya "geçen hafta ikilik ve
onluk sistemdeki sayılardan, taban tümleme dediğimiz complement
operasyonundan bahsetmiştik" diye başlayarak tam bu bağlantıyı
kuruyor.

## 44.1 Aynı bitler, üç farklı sayı

Slaydın açılış sorusu meselenin özünü veriyor. Elimizde beş bitlik bir
dizi var:

```
01001 → 9
11001 → ???
```

İkinci dizi **işaretsiz (unsigned)** tanımlandıysa 25'tir. Peki
**işaretli (signed)** tanımlandıysa?

Cevap, hangi yöntemin kullanıldığına bağlı. Üç meşhur yöntem var ve
üçünde de kural aynı: **en anlamlı bit (MSB) 1 ise sayı negatiftir.**
Fark, geri kalan bitlerin nasıl okunacağında:

| Yöntem | Kural | `11001` |
|--------|-------|---------|
| İşaretli Büyüklük (signed magnitude) | Kalan bitler işaretsiz okunur, başına eksi | `-1001₂` → **−9** |
| İşaretli 1'e Tümleyen | Kalan bitlerin 1'e tümleyeni alınır | `-0110₂` → **−6** |
| İşaretli 2'ye Tümleyen | Kalan bitlerin 2'ye tümleyeni alınır | `-0111₂` → **−7** |

Üçü de doğrulandı. Aynı beş bit, yöntem belirtilmeden hiçbir şey ifade
etmiyor — slaytın altını çizdiği nokta bu: **bir bit dizisi verildiğinde
önce hangi yöntemle ifade edildiğinin belirtilmesi gerekir.**

Günümüz bilgisayarları **işaretli 2'ye tümleyen** kullanır. Bu yöntemin
pratik bir kısayolu var: MSB'ye negatif ağırlık verip normal konumsal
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

Doğrulandı: 32 farklı bit örüntüsünden ilk iki yöntem yalnızca 31
farklı sayı üretiyor, çünkü bir örüntü israf ediliyor — `10000` ve
`00000` ikisi de sıfır. 2'ye tümleyende sıfırın tek gösterimi var ve
bütün 32 örüntü bir işe yarıyor.

Hocanın sözlü eklediği kısım şu: "+0" ve "−0" gibi iki ayrı sıfır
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

Dördü de doğrulandı. Ve dördü de **aynı toplayıcıyla** yapıldı — hiçbir
yerde "işaretler farklıysa şunu yap" diye bir dallanma yok. İşaretler
2'ye tümleyen kodlamasının içine gömülü olduğu için toplayıcı işaretin
varlığından habersiz çalışabiliyor.

Bölüm 43.7'de "ayrı çıkarıcı devresi pahalıdır" demiştik. Buradaki
gözlem onun devamı: 2'ye tümleyen sayesinde **ayrı bir işaretli
toplayıcı da gerekmiyor.** İşaretsiz sayılar için yaptığınız devre,
işaretli sayılar için de aynen çalışır.

## 44.3 Taşma (overflow): sonlu alanın ikinci bedeli

Bölüm 43.4'te sonlu bit sayısının ondalıklı kısımda bilgi kaybına yol
açtığını görmüştük. Tamsayı tarafındaki karşılığı taşmadır.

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

İkinci örnek slaytta `0111 (+7) − 1011 (−5)` olarak başlıyor; sonuç +12
olması gerekirken dört bitte gösterilemiyor. Hoca oku çizip işlemi
"eksiyi çıkarmak = artıyı toplamak" kuralıyla `0111 + 0101`'e
dönüştürüyor ve sonucun `1100` yani **−4** olarak okunduğunu
gösteriyor.

Bu üç örneğin seçimi tesadüf değil. Karşılaştırın:

| Örnek | Elde (carry-out) | Taşma (overflow) |
|-------|------------------|------------------|
| ① −7 + 7 | **var** | yok |
| ② +7 + 5 | yok | **var** |
| ③ −3 + (−6) | **var** | **var** |

**Elde ile taşma aynı şey değildir.** Örnek ①'de elde var ama sonuç
doğru; örnek ②'de elde yok ama sonuç yanlış. İşaretsiz aritmetikte
taşmanın göstergesi eldedir; işaretli aritmetikte değildir.

Slayt kuralı yazmıyor, sadece örnekleri gösteriyor. Doğru kural şu ve
bu kitapta dört bitlik bütün 256 giriş çifti üzerinde sınandı:

> **Taşma kuralı.** İşaretli toplamada taşma, MSB'ye *giren* elde ile
> MSB'den *çıkan* elde birbirinden farklıysa oluşur. Buna denk bir
> ifade: aynı işaretli iki sayının toplamı ters işaretli çıkarsa taşma
> vardır.

256 çiftin tamamında bu iki ölçüt ile "gerçek toplam temsil
edilemedi" koşulu **tam olarak aynı kümeyi** veriyor; tek bir istisna
yok. Aynı taramada elde ve taşmanın bağımsızlığı da sayıyla görülüyor:

| | taşma yok | taşma var |
|---|---|---|
| **elde yok** | 108 | 28 |
| **elde var** | 84 | 36 |

Dört kutunun dördü de dolu — yani eldenin durumundan taşmanın
durumuna hiçbir çıkarım yapılamaz.

Bu ayrım Bölüm 63'te yeniden karşımıza çıkacak: RISC-V'in ALU'su
`Zero` bayrağını `beq` için üretir, ama taşma bayrağı üretmez — RISC-V
taşmayı donanımda yakalamak yerine yazılıma bırakan bir ISA'dır. O
tercihin nedenini oradaki tartışmada göreceğiz.

## 44.4 C veri tipleri: sınırlar somut olarak (LP64 platformlarda)

Slayt teoriyi doğrudan günlük programlamaya bağlıyor. C dili baz
alınarak:

| Tip | Genişlik | Aralık |
|-----|----------|--------|
| `unsigned char` | 8-bit işaretsiz | 0 … 255 |
| `signed char` | 8-bit işaretli | −128 … 127 (−2⁷ … 2⁷−1) |
| `int` | 32-bit işaretli | −2 147 483 648 … 2 147 483 647 (−2³¹ … 2³¹−1) |
| `long` | 64-bit işaretli | −2⁶³ … 2⁶³−1 |
| `float` | 32-bit kayan | −1.2E−38 … 3.4E+38 |
| `double` | 64-bit kayan | −2.3E−308 … 1.7E+308 |

İki not: `int`'in aralığı tam olarak 2'ye tümleyenin asimetrisini
taşıyor — negatif tarafta bir sayı fazla. Ve `float`/`double`
satırları Bölüm 55'in (IEEE-754) habercisi; aralıkların bu kadar geniş
olmasının bedelinin *hassasiyet* olduğunu orada göreceğiz.

---

**Bölüm 44 kaynak notu**

- **44.1** — `lecture02.pdf` s.1-2. `11001`'in üç yöntemdeki değeri ve
  ağırlıklı form bağımsız olarak hesaplandı, dördü de tutuyor.
- **44.2** — s.3. Beş bitlik aralıklar ve "31'e karşı 32 farklı değer"
  gözlemi bu kitapta bütün 32 örüntü taranarak doğrulandı. Sekiz
  bitlik dört toplama örneğinin dördü de doğrulandı. "İki sıfırın
  donanımı meşgul etmesi" gerekçesi **hocanın sözlü anlatımından**;
  slaytta aralıklar var, gerekçe yazılı değil.
- **44.3** — s.4. Üç örnek slayttan; elde/taşma tablosu, taşma kuralı ve
  256 çiftlik doğrulama bu kitaba özgüdür — slayt kuralı yazılı olarak
  vermiyor, örneklerle sezdiriyor.
- **44.4** — s.4 alt yarısı.
- Hoca bu hesapları videoda slayt üzerine tablet kalemiyle elle
  yapıyor. Kod, simülatör veya dalga formu yok.

---
