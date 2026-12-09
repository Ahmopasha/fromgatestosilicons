# Bölüm 3 — Bool Cebiri

## 3.1 Mantıksal Kapılar, Doğruluk Tablosu ve Fiziksel Gerçeklik

Temel kapılar, 2-girişli doğruluk tablosu (NOT tek girişlidir: `x'`):

| x | y | AND `x·y` | OR `x+y` | NAND | NOR | XOR `x⊕y` |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 1 | 1 | 0 |
| 0 | 1 | 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 1 | 0 | 1 |
| 1 | 1 | 1 | 1 | 0 | 0 | 0 |

Kapıların birleşimi bir **Bool fonksiyonu** oluşturur; fonksiyon da kendi
doğruluk tablosuyla tanımlanır:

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

**Fiziksel gerçeklik:** 0 ve 1 ideal semboller; devrede karşılıkları toprak
(0V) ve besleme voltajı (5V / 3.3V / 1.2V, teknolojiye göre) —
datasheet'lerde "input high/low" seviyeleri olarak geçer. Bu seviyeler
kusursuz değil: örn. 3.3V'luk bir TTL sisteminde giriş için ~2V üzeri "1"
kabul edilir, çıkışta ayrı bir tolerans payı bırakılır (~2.4V). İki eşik
arasındaki ara değerler devreyi bozabilecek **metastable (kararsız)**
durumlara yol açabilir.

**Hocanın notu — Tampon kapısı neden var?** `F=x` olan, girişini aynen
çıkışa veren bir Tampon *mantıksal* olarak anlamsız görünür. Ama
*elektriksel* olarak zaruridir: çipin her yerine ulaşması gereken bir
sinyal (örn. saat/clock hattı) yol boyunca zayıflar; tampon bu akım/
voltajı yeniden güçlendirir (**drive strength**). Fonksiyon değişmez,
elektriksel sağlamlık değişir.

SKY130nm açık kaynak sürecinde bu kapıların gerçek standart hücre
karşılıkları da mevcut (`sky130_fd_sc_hd`): AND2/NAND2, OR2/NOR2,
INV/XOR2 — kapı sembolü ile fiziksel silikon arasındaki köprüyü
Yöntem ve Kaynaklar bölümü'deki tarihçeye bağlıyor.

## 3.2 Tarihçe ve Temel Postülatlar

| Yıl | Olay |
|---|---|
| 1854 | George Boole, cebirsel sistemi tanımlıyor — Bool Cebiri |
| 1904 | E.V. Huntington, postülatları biçimselleştiriyor |
| 1938 | Claude Shannon, 2-değerli Bool cebirini anahtarlama (switching) devrelerine uyguluyor |

Bool cebiri, `B` kümesi ve iki işlem (`+`, `·`) üzerinde tanımlı, aşağıdaki
**6 postülatı** (ispatsız kabul edilen temel önerme) sağlayan bir cebirsel
yapıdır:

1. **Kapalılık (closure):** `B`'deki her x, y için `x+y` ve `x·y` de `B`'dedir.
2. **Etkisiz eleman (identity):** `x+0=x`, `x·1=x`.
3. **Değişme (commutative):** `x+y=y+x`, `x·y=y·x`.
4. **Dağılma (distributive):** `x+(y·z)=(x+y)·(x+z)`, `x·(y+z)=(x·y)+(x·z)`.
5. **Tümleyen (complement):** her x için `x+x'=1` ve `x·x'=0` sağlayan bir `x'` vardır.
6. **Ayrışıklık:** `B`'de `x≠y` olan en az iki eleman vardır (`0≠1`) — B'nin
   tek elemanlı, önemsiz bir küme olmadığını garanti eder.

Vektör uzayı aksiyomlarıyla (Vector Space Axioms) yapısal benzerliği var —
ikisi de birkaç sade kuraldan koca bir cebir inşa etme fikrine dayanıyor.

## 3.3 Postülatlardan Türeyen Teoremler

Postülatlardan türetilen (ispat gerektiren, postülat olmayan) teoremler:

**İdempotent:** `x+x=x`, `x·x=x`
**Yutma (annulment):** `x+1=1`, `x·0=0`
**İlişkisellik (associativity):** `x+(y+z)=(x+y)+z`, `x·(y·z)=(x·y)·z`

**Absorption:** `x·(x+y) = x+(x·y) = x` — doğruluk tablosuyla ispat:

| x | y | x(x+y) | x+(xy) |
|---|---|---|---|
| 0 | 0 | 0 | 0 |
| 0 | 1 | 0 | 0 |
| 1 | 0 | 1 | 1 |
| 1 | 1 | 1 | 1 |

Sonuç sütunu her satırda x'e eşit — teorem doğrulandı.

**Birleştirme (combining):** `(x·y)+(x·y') = (x+y)·(x+y') = x`

**De Morgan:** `(x·y)' = x'+y'`, `(x+y)' = x'·y'` — genelleşir:
`(x·y·z)' = x'+y'+z'`, `(x+y+z)' = x'·y'·z'`

**Çifte tümleme (involution):** `(x')' = x`

**Dualite:** Bir eşitlikte `+`↔`·` ve `0`↔`1` karşılıklı değiştirilirse,
yeni eşitlik de doğrudur (yukarıdaki her teorem çifti birbirinin
ikilisidir). Pratik faydası: bir teoremi ispatlarsan ikilisini bedavaya
kazanırsın.

**Dualite ile tümleyen alma:** dualini al VE her literalin de tümleyenini al:
```
F1 = x'yz' + x'y'z
  → dual:            (x'+y+z')(x'+y'+z)
  → literalleri tümle: (x+y'+z)(x+y+z') = F1'
```

## 3.4 Cebirsel Sadeleştirme

**Neden önemli?** Daha az literal ve daha az kapı = çipte daha az fiziksel
alan, daha az güç tüketimi, daha az gecikme — soyut bir matematik
bulmacası değil, doğrudan silikon maliyetine dönüşen bir optimizasyon.

```
F = x'y'z + x'yz + xy'
  = x'z(y'+y) + xy'        [dağılma]
  = x'z + xy'               [y'+y=1]
```

```
F = (x+y)(x+y')
  = x + x(y'+y)              [combining, doğrudan]
  = x
```

```
F = xy + x'z + yz
  = xy + x'z + yz(x+x')      [x+x'=1 çarpanı ekle — sonucu değiştirmez]
  = xy + x'z + xyz + x'yz
  = xy(1+z) + x'z(1+y)
  = xy + x'z                 [1+z=1, 1+y=1: yutma]
```

Bu son örnek **Konsensüs Teoremi**nin (Consensus Theorem) klasik bir
uygulaması: `xy+x'z+yz = xy+x'z` — üçüncü terim (`yz`, ilk ikisinin
"konsensüsü") her zaman elenebilir. `x+x'=1` çarpanını sonradan eklemek
doğrudan görülmüyor — hocanın kendi ifadesiyle: *"Bunu hangi akıllı
öngörebilir ki? İnsanoğlu deneme yanılma ile ya da cebirsel taklalar
atarak sadeleştirme yapmak istemez."* İkilisi ise dualite sayesinde
bedavaya çıkıyor, hiç yeniden çalışmadan: `(x+y)(x'+z)(y+z) = (x+y)(x'+z)`.

Bu öngörülemezlik tam olarak bir sonraki bölümün (Karnaugh Haritası) var
olma sebebi: aynı sadeleştirmeyi görsel, adım adım takip edilebilir bir
yönteme çeviriyor.

## 3.5 Minterm, Maxterm ve Canonical Form

Bir fonksiyonu, her terimde **tüm değişkenlerin** (düz ya da tümlü olarak)
bulunduğu standart biçimde yazmak **canonical form** olarak adlandırılır
— kelime kökeni Yunanca *kanōn* (kural, ölçü çubuğu).

- **Minterm:** tüm değişkenlerin AND'i. 3 değişken için `m0`…`m7`,
  ikili indeks = giriş kombinasyonu.
- **Sum of Minterms (SoM):** fonksiyonun 1 olduğu tüm minterm'lerin toplamı.
- **Maxterm:** tüm değişkenlerin OR'u. `M0`…`M7`; `Mi` = `mi`'nin tümleyeni.
- **Product of Maxterms (PoM):** fonksiyonun 0 olduğu tüm maxterm'lerin çarpımı.

**Örnek — F1 = A+BC+AC'yi canonical forma çevirelim:**

*SoM yönü* — eksik değişkeni her terime `(X+X')=1` çarparak tamamla:
```
F1 = A(B+B') + BC(A+A') + AC(B+B')
   = AB+AB' + ABC+A'BC + ABC+AB'C
   = AB(C+C')+AB'(C+C') + ABC+A'BC+ABC+AB'C   [AB, AB' de C'yi içermiyor]
   = ABC+ABC' + AB'C+AB'C' + ABC + A'BC + ABC + AB'C
   = ABC+ABC'+AB'C+AB'C'+A'BC          [tekrarlar elenir]
   = m7+m6+m5+m4+m3

F1 = m3+m4+m5+m6+m7
```

*PoM yönü* — SoM'dan bedavaya çıkar: 3 değişkenle 8 minterm var; F1'de
olmayanlar F1''e ait:
```
F1' = m0+m1+m2                    [F1'de olmayan minterm'ler]
F1 = (F1')' = M0·M1·M2            [her mi'nin tümleyeni Mi]
```

Doğruluk tablosuyla doğrulama:

| A | B | C | F1 | F1' |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 1 |
| 0 | 0 | 1 | 0 | 1 |
| 0 | 1 | 0 | 0 | 1 |
| 0 | 1 | 1 | 1 | 0 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 1 | 0 |
| 1 | 1 | 0 | 1 | 0 |
| 1 | 1 | 1 | 1 | 0 |

F1=1 olan satırlar (011,100,101,110,111) = m3,m4,m5,m6,m7 — hesapla
birebir örtüşüyor.

---

*Bölüm 1–2 kaynağı: Ders 1–3 (Gemini video özetleri) ve `hafta01.pdf`
(66 sayfa, çapraz kontrol edildi). Bölüm 3 kaynağı: Ders 4–5 ve
`hafta02.pdf` (56 sayfa — postülat sayısı, teoremler, F1 canonical form
örneği ve tarihler slayttan birebir doğrulandı; tampon/voltaj/metastable
içeriği slaytta yok, tamamen videoya özgü, harici bir ADC datasheet'i
üzerinden anlatılmış). Her iki dersin de lojistik/motivasyon içeriği
(Piazza, ders puanlaması, felsefi tarihçe vb.) kalıcı referans değeri
taşımadığı için kitaba alınmadı.*

---
