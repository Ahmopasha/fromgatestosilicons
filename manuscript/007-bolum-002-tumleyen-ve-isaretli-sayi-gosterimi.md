# Bölüm 2 — Tümleyen ve İşaretli Sayı Gösterimi

## 2.1 Taban Tümlemesi (Radix Complement) ve Donanımda Çıkarma

**Neden var?** Donanımda ayrı bir çıkarma devresi kurmak yerine, çıkarma
işlemini *"ikinci sayının işaretini değiştirip toplama"* şeklinde ifade
edip **var olan toplayıcı devreyi** tekrar kullanmak, donanım maliyetini
belirgin şekilde düşürür. Tümleyen kavramının tüm donanım gerekçesi bu.

**10'luk tabanda (sezgi için):** taban tümleyeni = `10 - sayı`,
taban-eksi-bir tümleyeni (9'a tümleyen) = `9 - sayı`.
```
3 → 9'a tümleyen: 6,  10'a tümleyen: 7
```

**2'lik tabanda:** 1'e tümleyen = her biti tersine çevir (`~x`);
2'ye tümleyen = 1'e tümleyene 1 ekle.
```
1101 → 1'e tümleyen: 0010,  2'ye tümleyen: 0011
```

**Tümleyenle çıkarma algoritması:** iki sayıyı topla (biri 2'ye tümleyen
alınmış); elde (carry-out) oluşursa elde atılır, sonuç doğrudan cevaptır.
Elde oluşmazsa sonuç negatiftir — kalan sayının 2'ye tümleyeninin eksili
hâlidir.

```
Örnek: 1001 − 0111
0111'in 2'ye tümleyeni: 1001
1001 + 1001 = 10010 → elde var (5 bitlik taşma) → elde at → 0010 = 2
Kontrol: 1001(9) − 0111(7) = 2 ✓
```

## 2.2 İşaretli İkili Sayılar: Üç Yöntem

2'lik sistemde en anlamlı bit (MSB) işareti taşır: **1 = eksi, 0 = artı.**
Üç yaygın gösterim yöntemi vardır ve **aynı bit dizisi, yönteme göre
tamamen farklı bir değer ifade eder** — bu yüzden bir bit dizisi
verildiğinde önce her zaman *"işaretli mi işaretsiz mi?"* diye sormak
gerekir.

`11001` dizisini üç yöntemle okuyalım:

| Yöntem | İşlem | Sonuç |
|---|---|---|
| İşaretsiz (unsigned) | doğrudan ağırlıklı toplam | **25** |
| İşaretli Büyüklük (Signed Magnitude) | MSB=1 → kalan `1001`'i işaretsiz oku, eksi koy | **−9** |
| İşaretli 1'e Tümleyen | MSB=1 → kalan `1001`'in 1'e tümleyenini al (`0110`=6), eksi koy | **−6** |
| İşaretli 2'ye Tümleyen | MSB=1 → kalan `1001`'in 2'ye tümleyenini al (`0111`=7), eksi koy | **−7** |

(Verilog'da bu diziyi `5'b11001` olarak yazacağız — Bölüm 3'ten itibaren.)

**Not:** günümüz bilgisayarlarının tamamı **İkiye Tümleyen (Two's
Complement)** yöntemini kullanır. Diğer ikisi tarihsel/kavramsal önem
taşır.

## 2.3 Neden İkiye Tümleyen (Two's Complement)?

5 bitlik bir yazmaç ile temsil edilebilecek sayı aralığını
karşılaştıralım:

| Yöntem | Aralık | Sıfır temsili |
|---|---|---|
| İşaretli Büyüklük | −15 … +15 | **iki tane**: +0 ve −0 |
| İşaretli 1'e Tümleyen | −15 … +15 | **iki tane**: +0 ve −0 |
| İşaretli 2'ye Tümleyen | **−16 … +15** | **tek tane**: 0 |

İkiye tümleyen hem bir ekstra negatif değeri kullanılabilir kılıyor hem de
donanımda ayrı bir "±0 eşitliği" kontrolüne gerek bırakmıyor — en yalın ve
en ucuz donanım bu yüzden bu yöntemden çıkıyor. Modern CPU'ların, DSP'lerin
ve bu kursta yazacağımız Verilog tasarımlarının hepsi bu kurala göre
çalışacak.

## 2.4 Taşma (Overflow)

Donanımdaki her aritmetik birim sınırlı bit genişliğine sahiptir. Bu
sınırı aşan bir toplama/çıkarma **taşmaya (overflow)** yol açar — sonuç
sessizce yanlış bir değere döner, herhangi bir hata sinyali kendiliğinden
oluşmaz.

**4-bit işaretli (2'ye tümleyen) örnek — aralık −8…+7:**
```
  0111  (+7)
+ 0101  (+5)
-------
  1100  → 4-bit işaretli olarak okunursa: −4   ✗ (gerçek sonuç +12, aralık dışı)
```
Matematiksel olarak +7 + +5 = +12, ama 4 bit bunu temsil edemiyor
(aralık −8…+7); donanım sessizce yanlış bir sonuç (−4) üretiyor. Taşma
tespiti (iki pozitifin toplamı negatif çıkıyorsa, ya da tersi) bu yüzden
ayrı bir kontrol gerektirir — Verilog'da toplama sonucuna fazladan bir bit
ekleyerek ya da işaret bitlerini karşılaştırarak yapılacak, ileride
göreceğiz.

**Pratik referans — C tipi veri genişlikleri (aynı mantık, farklı ölçek):**

| Tip | Genişlik | Aralık |
|---|---|---|
| `unsigned char` | 8-bit işaretsiz | 0 … 255 |
| `signed char` | 8-bit işaretli | −128 … 127 (−2⁷ … 2⁷−1) |
| `int` | 32-bit işaretli | −2.147.483.648 … 2.147.483.647 (−2³¹ … 2³¹−1) |
| `long` | 64-bit işaretli | −2⁶³ … 2⁶³−1 |

**Hocanın notu:** mühendislik hesaplamalarında donanım/veri tipi
genişliğinin işin büyüklüğüne göre bilinçli seçilmesi gerektiği özellikle
vurgulanıyor — yanlış seçim, fark edilmesi zor sessiz hatalara yol açar.

---
