# Bölüm 3 — Bool Cebiri

## 3.1 Mantıksal Kapılar, Doğruluk Tablosu ve Fiziksel Gerçeklik

Temel kapılar, 2-girişli doğruluk tablosu (NOT tek girişlidir: `x'`):

| x | y | AND `x·y` | OR `x+y` | NAND | NOR | XOR `x⊕y` |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| 0 | 1 | 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 1 | 0 | 1 |
| 1 | 1 | 1 | 1 | 0 | 0 | 0 |

Gösterim: AND noktası çoğu zaman yazılmaz (`x·y = xy`); `x'`, `x` değişkeninin tümleyenidir (`0'=1`, `1'=0`). İşlem önceliği parantez, tümleyen, AND, OR sırasını izler; yani `y'z` ifadesi `(y')·z` demektir.

Kapıların geri beslemesiz birleşimi, yani çıkışı yalnızca o anki girişlere bağlı (kombinasyonel) bir devre, bir **Bool fonksiyonu** oluşturur; fonksiyon da kendi doğruluk tablosuyla tanımlanır:

```
F1 = x + y'z
F2 = x'y'z + x'yz + xy'

 x  y  z | F1  F2
 0  0  0 |  0   0
 0  0  1 |  1   1
 0  1  0 |  0   0
 0  1  1 |  0   1
 1  0  0 |  1   1
 1  0  1 |  1   1
 1  1  0 |  1   0
 1  1  1 |  1   0
```

**Fiziksel gerçeklik:** 0 ve 1 ideal semboller. Devrede mantık sinyalleri nominal olarak toprak (0V) ile besleme gerilimi arasında değişir; besleme gerilimi teknolojiye göre örneğin 5V, 3,3V ya da 1,2V olabilir. Bir sinyalin "0" ya da "1" sayılması ise bu nominal değerlere değil, alıcının giriş eşiklerine bağlıdır; datasheet'lerde bunlar "input high/low" (VIH/VIL) olarak verilir. Sürücünün garanti ettiği çıkış sınırları ise "output high/low" (VOH/VOL) olarak verilir. 3,3V'luk LVTTL (düşük gerilimli transistör-transistör mantığı) ailesinde giriş için en az 2,0V (VIH) "1", en çok 0,8V (VIL) "0" kabul edilir. Çıkış ise, veri sayfasında belirtilen yük akımı ve besleme koşullarında, "1" için en az 2,4V (VOH), "0" için en çok 0,4V (VOL) garanti eder. Çıkış garantisi ile giriş eşiği arasındaki farka gürültü payı (noise margin) denir: yüksek düzeyde VOH−VIH = 2,4−2,0 = 0,4V, alçak düzeyde VIL−VOL = 0,8−0,4 = 0,4V. VIL ile VIH arasındaki, yani 0,8V ile 2,0V arasındaki gerilimlerin mantık değeri garanti edilmez; kapı çıkışı öngörülemez hâle gelebilir. Giriş katının yapısına bağlı olarak devre fazladan akım da çekebilir (örn. CMOS girişte pMOS ve nMOS transistörleri aynı anda kısmen iletime geçer). Böyle bir sinyal ya da saat kenarına çok yakın değişen bir veri bir flip-flop tarafından örneklenirse, flip-flop **yarı kararlı (metastable)** bir duruma girebilir; çıkışın 0'a mı 1'e mi yerleşeceği bir süre belirsiz kalır.

**Hocanın notu — Tampon kapısı neden var?** `F=x` olan, girişini aynen
çıkışa veren bir Tampon *mantıksal* olarak anlamsız görünür. Ama
*elektriksel* olarak zaruridir: çipin her yerine ulaşması gereken bir
sinyal (örn. saat/clock hattı) uzun hatlar ve çok sayıda giriş yüzünden büyük bir kapasitif yük görür; geçişleri yavaşlar. Tampon, bu yükü kendi beslemesinden çektiği akımla sürerek keskin geçişleri geri kazandırır. Bir kapının yükü doldurup boşaltabilme gücüne **sürme gücü (drive strength)** denir. Fonksiyon değişmez,
elektriksel sağlamlık değişir.

SKY130 (130 nm) sürecinin açık kaynak PDK'sindeki `sky130_fd_sc_hd` standart hücre kütüphanesinde yukarıdaki temel kapıların gerçek karşılıkları da mevcut: AND2, NAND2, OR2, NOR2, XOR2 ve INV. Bu hücreler, kapı sembolü ile fiziksel silikon arasındaki köprüyü kurar (ayrıntısı Kısım V'te, Bölüm 95'te).

## 3.2 Tarihçe ve Temel Postülatlar

| Yıl | Olay |
|---|---|
| 1854 | George Boole, mantığı cebirsel olarak ifade eden sistemini yayımlıyor (*The Laws of Thought*); bugünkü Bool cebirinin temeli |
| 1904 | E.V. Huntington, postülatları biçimselleştiriyor |
| 1938 | Claude Shannon, 2-değerli Bool cebirini anahtarlama (switching) devrelerine uyguluyor |

Bool cebiri, `B` kümesi ve iki işlem (`+`, `·`) üzerinde tanımlı, aşağıdaki
**6 postülatı** (ispatsız kabul edilen temel önerme) sağlayan bir cebirsel
yapıdır:

1. **Kapalılık (closure):** `B`'deki her x, y için `x+y` ve `x·y` de `B`'dedir.
2. **Etkisiz eleman (identity):** `B`'de, her x için `x+0=x` ve `x·1=x` sağlayan `0` ve `1` elemanları vardır.
3. **Değişme (commutative):** `x+y=y+x`, `x·y=y·x`.
4. **Dağılma (distributive):** `x+(y·z)=(x+y)·(x+z)`, `x·(y+z)=(x·y)+(x·z)`.
5. **Tümleyen (complement):** her x için `x+x'=1` ve `x·x'=0` sağlayan bir `x'` vardır.
6. **Ayrışıklık:** `B`'de `x≠y` olan en az iki eleman vardır (`0≠1`) — `B`'nin
   tek elemanlı, önemsiz bir küme olmadığını garanti eder.

Vektör uzayı aksiyomlarında (Vector Space Axioms) olduğu gibi burada da birkaç sade kuraldan koca bir cebir inşa edilir; benzerlik yapıda değil, bu aksiyomatik yöntemdedir.

## 3.3 Postülatlardan Türeyen Teoremler

Postülatlardan türetilen (ispat gerektiren, postülat olmayan) teoremler:

**İdempotent:** `x+x=x`, `x·x=x`

**Yutan eleman (annulment):** `x+1=1`, `x·0=0`

**Birleşme (associativity):** `x+(y+z)=(x+y)+z`, `x·(y·z)=(x·y)·z`

**Yutma (absorption):** `x·(x+y) = x+(x·y) = x` — iki değerli Bool cebirinde (`B={0,1}`) tüm giriş kombinasyonlarını deneyerek, yani doğruluk tablosuyla ispatlanabilir:

| x | y | x(x+y) | x+(xy) |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 0 | 0 |
| 1 | 0 | 1 | 1 |
| 1 | 1 | 1 | 1 |

İki sonuç sütunu da her satırda `x` ile aynı — teorem iki değerli durumda doğrulandı.

Postülatlardan genel türetme: `x+(x·y) = (x·1)+(x·y) = x·(1+y) = x·1 = x`; öbür eşitlik dualiteyle elde edilir.

**Birleştirme (combining):** `(x·y)+(x·y') = (x+y)·(x+y') = x`

**Tümleyenli yutma:** `x+(x'·y) = x+y`, `x·(x'+y) = x·y` — ilki dağılma ile tek adımda çıkar: `x+(x'·y) = (x+x')·(x+y) = x+y`.

**De Morgan:** `(x·y)' = x'+y'`, `(x+y)' = x'·y'` — genelleşir:
`(x·y·z)' = x'+y'+z'`, `(x+y+z)' = x'·y'·z'`

**Çifte tümleme (involution):** `(x')' = x`

**Dualite:** Tüm değişken değerleri için geçerli bir eşitlikte (özdeşlikte) `+`↔`·` ve `0`↔`1` karşılıklı değiştirilirse, işlem sırası parantezlerle korunmak koşuluyla, elde edilen eşitlik de geçerlidir (yukarıdaki her teorem çifti birbirinin
ikilisidir). Pratik faydası: bir teoremi ispatlarsan ikilisini bedavaya
kazanırsın.

**Dualite ile tümleyen alma:** dualini al VE her literalin (bir değişkenin düz ya da tümlü hâli, örn. `x` ya da `x'`) de tümleyenini al:
```
G = x'yz' + x'y'z
  → dual:            (x'+y+z')(x'+y'+z)   [çarpımlar toplama dönüştüğü için her terim paranteze alınır]
  → literalleri tümle: (x+y'+z)(x+y+z') = G'
```

## 3.4 Cebirsel Sadeleştirme

**Neden önemli?** Daha az literal ve daha az kapı genellikle çipte daha az alan ve daha düşük güç tüketimi demektir; gecikme ise devrenin kaç kat derin olduğuna ve seçilen hücrelere de bağlıdır. Yani bu, soyut bir matematik bulmacası değil, silikon maliyetini etkileyen bir optimizasyondur.

İlk örnek 3.1'deki `F2` fonksiyonudur; sonucu oradaki doğruluk tablosuyla karşılaştırabilirsiniz.

```
F = x'y'z + x'yz + xy'
  = x'z(y'+y) + xy'        [dağılma]
  = x'z + xy'               [y'+y=1]
```

```
F = (x+y)(x+y')
  = x + yy'                  [dağılma: (x+y)(x+z) = x+yz]
  = x + 0                    [tümleyen: yy'=0]
  = x                        [etkisiz eleman]
```

Aynı sonuç 3.3'teki birleştirme teoremiyle tek adımda da yazılabilir.

```
F = xy + x'z + yz
  = xy + x'z + yz(x+x')      [x+x'=1 çarpanı ekle — sonucu değiştirmez]
  = xy + x'z + xyz + x'yz
  = xy(1+z) + x'z(1+y)
  = xy + x'z                 [1+z=1, 1+y=1: yutan eleman]
```

Bu son örnek **Konsensüs Teoremi**nin (Consensus Theorem) cebirsel ispatıdır: `xy+x'z+yz = xy+x'z` — üçüncü terim (`yz`, ilk ikisinin "konsensüsü") her zaman elenebilir.
`x+x'=1` çarpanını sonradan eklemek
doğrudan görülmüyor; derste de böyle bir adımın önceden kestirilmesinin
güç olduğu, sadeleştirmeyi deneme yanılmaya bırakmanın istenmediği
söyleniyor (video özetinden). İkilisi ise dualite sayesinde
bedavaya çıkıyor, hiç yeniden çalışmadan: `(x+y)(x'+z)(y+z) = (x+y)(x'+z)`.

Bu öngörülemezlik tam olarak bir sonraki bölümün (Karnaugh Haritası) var
olma sebebi: aynı sadeleştirmeyi görsel, adım adım takip edilebilir bir
yönteme çeviriyor.

**Elenen terimin zamandaki etkisi.** Konsensüs terimi mantık değerini
değiştirmez, ama çıkışın değerine nasıl ulaştığını değiştirebilir.
`F = xy + x'z` fonksiyonunda `y = z = 1` iken `F`, `x` ne olursa olsun 1'dir.
`x` 1'den 0'a indiğinde `xy` terimi 0 olur; `x'z` terimi ise ancak `x'`
üretildikten sonra, yani bir evirici gecikmesi kadar geç 1 olur. İki terim bu
arada birlikte 0 kaldığı için çıkışta **glitch**, yani kısa süreli, istenmeyen
bir darbe görülür. Her kapıya 1 ns gecikme verilen bir simülasyonda `x`
20. ns'de indirildiğinde çıkış 22. ns'de 0'a düştü ve 23. ns'de 1'e döndü;
`yz` terimi eklenince çıkış hiç değişmedi.

Saatli devrelerde bu terim yine de çoğunlukla elenir: çıkışı bir flip-flop,
bütün yollar oturduktan sonra örneklediği için aradaki darbe sonucu etkilemez
(Bölüm 11.1). Çıkışın doğrudan kullanıldığı yerlerde durum farklıdır; saat ya
da asenkron reset hattındaki bir darbe flip-flop'u kendi başına tetikleyebilir
(Bölüm 10.5).

## 3.5 Minterm, Maxterm ve Canonical Form

Bir fonksiyonu, her terimde **tüm değişkenlerin** (düz ya da tümlü olarak)
bulunduğu standart biçimde yazmak **canonical form** olarak adlandırılır
— kelime kökeni Yunanca *kanōn* (kural, ölçü çubuğu).

- **Minterm:** tüm değişkenlerin AND'i. 3 değişken için `m0`…`m7`,
  ikili indeks = giriş kombinasyonu. Her değişken terimde tam bir kez geçer; A en anlamlı bit olmak üzere indeksin 0 olan bitine karşılık gelen değişken tümlü yazılır. Örn. `m3` (011) = `A'BC`. Her minterm yalnız kendi satırında 1'dir.
- **Sum of Minterms (SoM):** fonksiyonun 1 olduğu tüm minterm'lerin toplamı.
- **Maxterm:** tüm değişkenlerin OR'u. `M0`…`M7`; `Mi` = `mi`'nin tümleyeni. Burada kural terstir: 1 olan bitin değişkeni tümlü yazılır. Örn. `M3` (011) = `A+B'+C'`. Her maxterm yalnız kendi satırında 0'dır.
- **Product of Maxterms (PoM):** fonksiyonun 0 olduğu tüm maxterm'lerin çarpımı.

**Örnek — `H = A + BC + AC` fonksiyonunu canonical forma çevirelim:**

*SoM yönü* — eksik değişkeni her terime `(X+X')=1` çarparak tamamla:
```
H = A(B+B') + BC(A+A') + AC(B+B')
  = AB+AB' + ABC+A'BC + ABC+AB'C
  = AB(C+C')+AB'(C+C') + ABC+A'BC+ABC+AB'C   [AB ve AB' terimlerinde C değişkeni eksik]
  = ABC+ABC' + AB'C+AB'C' + ABC + A'BC + ABC + AB'C
  = ABC+ABC'+AB'C+AB'C'+A'BC          [tekrarlar elenir]
  = m7+m6+m5+m4+m3

H = m3+m4+m5+m6+m7
```

*PoM yönü* — SoM'dan bedavaya çıkar: 3 değişkenle 8 minterm var; `H` fonksiyonunun 0 olduğu satırlarda `H'` fonksiyonu 1'dir; yani `H` içinde olmayan minterm'ler `H'` fonksiyonuna aittir:
```
H' = m0+m1+m2                     [H içinde olmayan minterm'ler]
H  = (H')' = (m0+m1+m2)'
   = m0'·m1'·m2'                  [De Morgan]
   = M0·M1·M2                     [mi tümleyeni = Mi]
   = (A+B+C)(A+B+C')(A+B'+C)
```

Doğruluk tablosuyla doğrulama:

| A | B | C | H | H' |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 1 |
| 0 | 0 | 1 | 0 | 1 |
| 0 | 1 | 0 | 0 | 1 |
| 0 | 1 | 1 | 1 | 0 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 1 | 0 |
| 1 | 1 | 0 | 1 | 0 |
| 1 | 1 | 1 | 1 | 0 |

H=1 olan satırlar (011,100,101,110,111) = m3,m4,m5,m6,m7 — hesapla
birebir örtüşüyor.

## 3.6 Kapının İçi: Transistörler ve NAND

Kapı simgesinin altında transistörler vardır. **CMOS** (complementary MOS) kapılarda iki tür transistör birlikte kullanılır ve sayısal devrede ikisi de birer anahtar gibi düşünülebilir: **nMOS** girişi 1 iken, **pMOS** girişi 0 iken iletir. pMOS'lar çıkışı besleme gerilimine, nMOS'lar toprağa bağlar. Kapı, girişler oturduğunda bu iki ağdan yalnızca biri iletecek biçimde kurulur:

- **Evirici (NOT):** bir pMOS ve bir nMOS. Giriş 0 iken pMOS çıkışı 1'e, giriş 1 iken nMOS çıkışı 0'a çeker.
- **NAND:** paralel iki pMOS ve seri iki nMOS. Çıkış ancak iki giriş de 1 olduğunda, yani seri nMOS'ların ikisi de ilettiğinde 0'a çekilir.
- **NOR:** seri iki pMOS ve paralel iki nMOS. Girişlerden birinin 1 olması çıkışı 0'a çekmeye yeter.

Girişin 1 olması nMOS'u iletime geçirip çıkışı 0'a çektiği için bu yapıdaki tek katlı bir kapı hep tersleyicidir. AND ile OR bu yüzden NAND ile NOR'un ardına bir evirici eklenerek kurulur ve daha çok yer kaplar. SKY130 kütüphanesinin en düşük sürme güçlü (`_1`) hücrelerinde fark görülebilir:

| Hücre | İşlev | Transistör sayısı | Alan (µm²) |
|---|---|---|---|
| `inv_1` | NOT | 2 | 3,75 |
| `nand2_1` | NAND | 4 | 3,75 |
| `nor2_1` | NOR | 4 | 3,75 |
| `and2_1` | AND | 6 | 6,26 |
| `or2_1` | OR | 6 | 6,26 |
| `xor2_1` | XOR | 10 | 8,76 |

AND hücresi, NAND hücresinin yaklaşık 1,7 katı yer kaplar. İlk üç hücrenin alanının aynı olması rastlantı değildir: hücre genişlikleri 0,46 µm'lik bir adımın katıdır (Bölüm 95.4) ve üçü de üç adım genişliğindedir.

**NAND tek başına yeter.** NOT, AND ve OR yalnızca NAND ile kurulabilir:

```
x'    = x NAND x
x·y   = (x NAND y) NAND (x NAND y)
x+y   = (x NAND x) NAND (y NAND y)      [De Morgan]
```

Her Bool fonksiyonu 3.5'teki gibi NOT, AND ve OR ile yazılabildiğine göre, her Bool fonksiyonu yalnızca NAND kapılarıyla da gerçeklenebilir; dualite gereği aynı şey NOR için de doğrudur. Bu iki kapıya bu nedenle **evrensel kapı** (universal gate) denir. Çarpımların toplamı biçimindeki bir ifade NAND'e doğrudan çevrilir: `ab + cd = (a NAND b) NAND (c NAND d)`. Kapılar anahtar düzeyinde, yani tek tek transistörlerle modellenip simüle edildiğinde yukarıdaki yapıların hepsi bütün girişlerde doğruluk tablosunu verdi.

*Kaynak notu: Bu bölüm Ders 4–5 videolarına ve hafta 2 slaytlarına dayanır. Postülatlar, teoremler, canonical form örneği ve tarihler slayttan doğrulanmıştır. Tampon kapısı, gerilim seviyeleri ve metastabilite videoda anlatılan konulardır; gerilim eşikleri JEDEC JESD8C (3,3V LVTTL) değerleriyle verilmiş, tampon ve metastabilite açıklamaları teknik doğruluk için yeniden yazılmıştır. 3.3'teki tümleyenli yutma, 3.4'teki glitch açıklaması ve 3.6 bu kitabın eklemesidir; aynı konular Onur Mutlu'nun Digital Design and Computer Architecture dersinin (Bahar 2026) 1., 2. ve 6. ders slaytlarında da vardır. Transistör sayıları ve alanlar github.com/google/skywater-pdk-libs-sky130_fd_sc_hd deposundaki SPICE ve Liberty verisindendir.*
