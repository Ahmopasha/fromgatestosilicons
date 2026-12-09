# Bölüm 1 — Sayı Sistemleri ve Taban Aritmetiği

## 1.1 Taban (Radix) Kavramı

**Taban (base/radix):** bir sayı sisteminde kullanılan farklı basamak
değeri sayısı. N tabanlı bir sistemde basamak kümesi `{0, 1, ..., N-1}`
şeklindedir.

- 10'luk taban (decimal): `{0,...,9}` — insanlık tarihinde 10 parmaktan
  kaynaklandığı düşünülür.
- 2'lik taban (binary): `{0,1}` — dijital donanımın doğal dili, çünkü bir
  flip-flop (FF) iki kararlı duruma sahiptir.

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

Onluk tabandan başka bir tabana geçerken klasik yöntem: sayıyı hedef tabana
ardışık olarak böl, her adımın kalanını (bölümün tersi sırada okunmak
üzere) not et.

```
11001 (2) → 2'ye böl: bölüm 1100, kalan 1
 1100 (2) → 2'ye böl: bölüm  110, kalan 0
  110 (2) → 2'ye böl: bölüm   11, kalan 0
   11 (2) → 2'ye böl: bölüm    1, kalan 1
    1 (2) → 2'ye böl: bölüm    0, kalan 1

Kalanlar aşağıdan yukarıya okunur: 1 1 0 0 1 → 25 (10) = 11001 (2) ✓
```

## 1.3 Kesirli Sayılarda Taban Dönüşümü ve Hassasiyet Kaybı

Kesirli kısım için yöntem tersine döner: sürekli hedef taban ile **çarp**,
her adımda taşan (1'i geçen) tam sayı kısmını bit olarak not et, kalan
kesri bir sonraki adıma taşı.

```
0.6875 (10) = ? (2)

0.6875 × 2 = 1.375  → bit: 1
0.375  × 2 = 0.75   → bit: 0
0.75   × 2 = 1.5    → bit: 1
0.5    × 2 = 1.0    → bit: 1   (kesir 0'a ulaştı, işlem bitti)

0.6875 (10) = 0.1011 (2)   — tam sayıya, kalansız dönüştü
```

Her sayı bu kadar şanslı değil. `0.513 (10)`'u 8'lik tabana çevirmeye
çalışırsak (`0.406517...` şeklinde) kesir asla tam olarak 0'a ulaşmıyor —
sonsuza kadar sürebilecek, hiç bitmeyen bir dönüşüm.

**Bunun donanımdaki karşılığı:** bilgisayarlarda her bit bir flip-flop'a
kaydedilir ve FF sayısı sınırlıdır. Sonsuza gidebilen bir dönüşüm,
ayrılmış bit genişliği kadar yerde **kesilir (truncation)** — kaçınılmaz
bir hassasiyet kaybı oluşur. Sabit noktalı (fixed-point) ve kayan noktalı
(floating-point) gösterimler tam olarak bu sorunu farklı ödünleşimlerle
yönetmek için var.

## 1.4 Kaydırma (Shift) ile Çarpma/Bölme İlişkisi

> **Düzeltme notu:** Bu kitabın önceki bir taslağında bu ilişki ters
> yazılmıştı. Doğrusu, hocanın slaytında da açıkça yazan ve standart
> donanım/Verilog kuralıyla (`<<`, `>>`) birebir örtüşen şu:

**Sola kaydırma → tabanla çarpma. Sağa kaydırma → tabana bölme.**
(Hem 2'lik hem 10'luk tabanda geçerli genel bir kural.)

Bunu en açık gösteren, slayttaki `0.1011`'i tekrar tekrar 2 ile çarpma
örneği — her çarpımda basamaklar sabit kalıp virgül bir konum sağa kayıyor,
yani dizi sanki sola kayıyormuş gibi davranıyor:

```
0.1011 × 2 = 1.011
 1.011 × 2 = 10.11
 10.11 × 2 = 101.1
 101.1 × 2 = 1011.
```

Dört kez ×2 = 2⁴ = 16'yla çarpım; sonuç da tam olarak öyle davranıyor.
Verilog'da bu ileride `<<` (sola kaydırma) ve `>>` (sağa kaydırma)
operatörleriyle donanımsal karşılığını bulacak — `x << 1` işlemi x'i
2 ile çarpar, `x >> 1` işlemi x'i 2'ye böler (taşan/eksilen bit atılır).

---
