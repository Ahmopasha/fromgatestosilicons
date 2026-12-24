# Bölüm 2 — Tümleyen ve İşaretli Sayı Gösterimi

## 2.1 Taban Tümlemesi (Radix Complement) ve Donanımda Çıkarma

**Neden var?** Çıkarma, *"ikinci sayının tümleyenini alıp toplama"* biçiminde ifade edilirse donanımda ayrı bir çıkarma devresi gerekmez; toplama ile çıkarma **aynı toplayıcı devreyi** paylaşır. Tümleyen kavramının temel donanım gerekçesi bu.

**10'luk tabanda (sezgi için):** n basamaklı bir sayı için taban tümleyeni (10'a tümleyen) = `10ⁿ - sayı`, taban-eksi-bir tümleyeni (9'a tümleyen) = `(10ⁿ - 1) - sayı`; tek basamakta bunlar `10 - sayı` ve `9 - sayı` olur.

```
3 → 9'a tümleyen: 6,  10'a tümleyen: 7
```

**2'lik tabanda:** 1'e tümleyen = her biti tersine çevir (`~x`);
2'ye tümleyen (ikiye tümleyen, two's complement) = 1'e tümleyene 1 ekle.
n bitte 1'e tümleyen = `(2ⁿ - 1) - x`, 2'ye tümleyen = `2ⁿ - x`.
Sonuç n bitte tutulur: `x = 0` için `2ⁿ` n bite sığmaz, en üstteki 1 atılır ve 0'ın 2'ye tümleyeni yine 0 olur (10'luk tabanda `10ⁿ - sayı` için de aynı kural geçerlidir).

```
1101 → 1'e tümleyen: 0010,  2'ye tümleyen: 0011
```

**Tümleyenle çıkarma algoritması:** İki n bitlik **işaretsiz** sayı için M − N: çıkanın (N) bitlerini tersleyin, M'ye ekleyin ve 1 ekleyin (`M + ~N + 1`; üç terim tek toplamada toplanır, `+1` toplayıcının elde girişinden verilir). N ≠ 0 için bu, M'ye N'nin n bitlik 2'ye tümleyenini eklemekle aynıdır. N = 0 iken `~N + 1` n bite sığmaz (4 bitte `1111 + 1 = 10000`); bu yüzden ara sonucu n bite kırpmadan toplayın: `0101 − 0000` → `0101 + 1111 + 1 = 10101` → elde var → `0101`. Elde (carry-out) oluşursa M ≥ N'dir; elde atılır, kalan n bit sonuçtur. Elde oluşmazsa M < N'dir; sonuç negatiftir ve büyüklüğü, elde edilen toplamın 2'ye tümleyeninin işaretsiz okunuşudur. Bu elde kuralı işaretsiz çıkarmaya özgüdür; işaretli 2'ye tümleyen aritmetiğinde elde atılır ve taşma olmadığı sürece (bkz. Bölüm 2.4) sonucun işaretini en anlamlı bit (MSB) belirler.

```
Örnek: 1001 − 0111
0111'in 2'ye tümleyeni: 1001
1001 + 1001 = 10010 → elde var (5. bite çıkan elde) → elde at → 0010 = 2
Kontrol: 1001(9) − 0111(7) = 2 ✓
```

```
Örnek: 0111 − 1001
1001'in 2'ye tümleyeni: 0111
0111 + 0111 = 1110 → elde yok → sonuç negatif
1110'un 2'ye tümleyeni: 0010 → −2
Kontrol: 0111(7) − 1001(9) = −2 ✓
```

## 2.2 İşaretli İkili Sayılar: Üç Yöntem

Bu bölümde ele alacağımız üç işaretli gösterimde en anlamlı bit (MSB) işareti belirtir: **1 = eksi, 0 = artı.**
İşaretsiz okumada ise MSB yalnızca en büyük ağırlıklı bittir.
**Aynı bit dizisi, MSB'si 1 olduğunda yönteme göre farklı değerler ifade edebilir** (MSB 0 ise işaretsiz okuma ve üç işaretli yöntem aynı değeri verir) — bu yüzden bir bit dizisi verildiğinde önce her zaman *"işaretli mi işaretsiz mi; işaretliyse hangi gösterimle?"* diye sormak gerekir.

`11001` dizisini önce işaretsiz, sonra üç işaretli yöntemle okuyalım:

| Yöntem | İşlem | Sonuç |
|---|---|---|
| İşaretsiz (unsigned) | doğrudan ağırlıklı toplam | **25** |
| İşaretli Büyüklük (Signed Magnitude) | MSB=1 → kalan `1001`'i işaretsiz oku, eksi koy | **−9** |
| İşaretli 1'e Tümleyen | MSB=1 → kalan `1001`'in 1'e tümleyenini al (`0110`=6), eksi koy | **−6** |
| İşaretli 2'ye Tümleyen | MSB=1 → 5 bitin tamamının 2'ye tümleyenini al, çıkan diziyi işaretsiz oku (`00111`=7), eksi koy | **−7** |

Eşdeğer olarak 2'ye tümleyende MSB'nin ağırlığı −2⁴ = −16'dır: −16 + 8 + 1 = −7; `10000` ise −16'dır.

(Verilog'da bu diziyi `5'b11001` olarak yazacağız — Bölüm 3'ten itibaren.)

**Not:** Günümüz işlemcilerinin hemen hepsi **işaretli tamsayıları** **2'ye tümleyen (two's complement)** ile gösterir. Diğer iki yöntem tamsayı aritmetiğinde artık pek kullanılmaz, ama başka yerlerde yaşar: işaretli büyüklük IEEE 754 kayan noktalı sayılarda, 1'e tümleyen toplamı İnternet sağlama toplamında.

## 2.3 Neden 2'ye Tümleyen (Two's Complement)?

5 bitlik bir yazmaç ile temsil edilebilecek sayı aralığını
karşılaştıralım:

| Yöntem | Aralık | Sıfır temsili |
|---|---|---|
| İşaretli Büyüklük | −15 … +15 | **iki tane**: +0 ve −0 |
| İşaretli 1'e Tümleyen | −15 … +15 | **iki tane**: +0 ve −0 |
| İşaretli 2'ye Tümleyen | **−16 … +15** | **tek tane**: 0 |

2'ye tümleyende toplama ve çıkarma, işaret ne olursa olsun aynı toplayıcıyla ve ek düzeltme adımı olmadan yapılır; tek sıfır gösterimi de ayrı bir "±0 eşitliği" kontrolünü gereksiz kılar. Bu yüzden donanımı diğer iki yönteme göre daha yalındır. Ayrıca aralık bir negatif değer daha geniştir (bedeli, −16'nın 5 bitte pozitif karşılığının olmamasıdır). Bölüm 2.2'deki notta belirtildiği gibi günümüz işlemcilerinin hemen hepsi işaretli tamsayılar için bu gösterimi kullanır; bu kitapta yazacağımız Verilog tasarımlarında da işaretli sayıları 2'ye tümleyenle göstereceğiz.

## 2.4 Taşma (Overflow)

Donanımdaki her aritmetik birim sınırlı bit genişliğine sahiptir. Sonuç bu genişliğe sığmazsa **taşma (overflow)** oluşur: taşma denetimi eklenmemiş yalın bir toplayıcı yalnızca alt n biti tutar ve sonuç sessizce yanlış bir değere döner. Birçok işlemci işaretli taşmayı bir durum bayrağıyla bildirir (ör. ARM'da V, x86'da OF); işaretsiz toplamada sonucun sığmadığını ise elde bayrağı gösterir (ARM'da C, x86'da CF). RISC-V'te tamsayı aritmetiği için durum bayrağı yoktur; taşma gerekirse yazılımla ayrıca denetlenir. Bu örneklerin hepsinde denetim programa kalır; Verilog'da yazacağımız yalın bir toplayıcı ise böyle bir sinyali kendiliğinden üretmez.

**4 bitlik işaretli (2'ye tümleyen) örnek — aralık −8…+7:**

```
  0111  (+7)
+ 0101  (+5)
-------
  1100  → 4 bit işaretli olarak okunursa: −4   ✗ (gerçek sonuç +12, aralık dışı)
```

Matematiksel olarak +7 + +5 = +12, ama 4 bit bunu temsil edemiyor
(aralık −8…+7); donanım sessizce yanlış bir sonuç (−4) üretiyor. İşaretsiz toplamada sonucun sığmadığını elde (carry-out) gösterir; işaretli (2'ye tümleyen) toplamada ise elde (carry) ile taşma (overflow) farklı şeylerdir: bu örnekte elde yoktur ama taşma vardır. Taşma tespiti bu yüzden ayrı bir kontrol gerektirir: toplamada iki işlenenin işaret bitleri aynı, sonucun işaret biti ise farklıysa taşma vardır (ör. iki pozitifin toplamı negatif görünüyorsa). Farklı işaretli iki sayının toplamı taşmaz. Verilog'da bunu işaret bitlerini karşılaştırarak ya da işlenenleri işaret genişletmesiyle (MSB'yi bir kez sola kopyalayarak) n+1 bite çıkarıp toplayarak ve n+1 bitlik toplamın (bu genişliğin dışına çıkan elde atılır) en üst iki bitine bakarak (farklıysa taşma vardır) yapacağız; ileride göreceğiz.

**Pratik referans — C tipi veri genişlikleri (bit genişliği ve temsil aralığı):**

| Tip | Genişlik | Aralık |
|---|---|---|
| `unsigned char` | 8 bit işaretsiz | 0 … 255 |
| `signed char` | 8 bit işaretli | −128 … 127 (−2⁷ … 2⁷−1) |
| `int` | 32 bit işaretli | −2.147.483.648 … 2.147.483.647 (−2³¹ … 2³¹−1) |
| `long` | 64 bit işaretli | −2⁶³ … 2⁶³−1 |

Bu değerler tipik bir 64 bit Linux/macOS (LP64) sistemi içindir. C standardı yalnızca alt sınır verir (`char` en az 8, `int` en az 16, `long` en az 32 bit); örneğin 64 bit Windows'ta (LLP64) ve 32 bit gömülü hedeflerin tipik veri modelinde (ILP32) `long` 32 bittir. Genişliğin kesin olması gerektiğinde `<stdint.h>` içindeki `uint8_t`, `int8_t`, `int32_t`, `int64_t` tiplerini kullanın. **Dikkat:** C'de işlem `unsigned int`, `unsigned long` gibi `int`'ten dar olmayan bir işaretsiz tipte yapılıyorsa taşan sonuç mod 2ⁿ alınır. `unsigned char` gibi `int`'ten dar tipler ise, bütün değerleri `int`'e sığdığında (yaygın durum budur) işlemden önce `int`'e yükseltilir ve işlem işaretli `int`'te yapılır: ara sonuç `int`'e sığıyorsa sarma, sonuç dar işaretsiz tipe geri atanırken görülür; sığmıyorsa (ör. `int`'in 32 bit olduğu bir sistemde değeri 65.535 olan iki 16 bitlik `unsigned short`'un çarpımı) işaretli taşma oluşur. İşaretli `int` ve `long` taşması tanımsız davranıştır; donanımdaki sarma davranışına güvenilmemelidir.

**Tasarım notu:** Donanım ve veri tipi genişliği, işlenecek değerlerin aralığına göre bilinçli seçilmelidir — gereğinden dar seçilen bir genişlik, fark edilmesi zor sessiz hatalara yol açabilir.
