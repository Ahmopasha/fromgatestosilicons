# Bölüm 43 — Sayı Sistemleri, Taban Dönüşümü ve Tümleme

Bu konu Mantıksal Devre Tasarımı dersinde (bu kitabın Kısım I'i,
Bölüm 1–2) ayrıntılı işlenmişti. Burada temel mekanik özetlenir ve
**bilgisayar mimarisi açısından farklı olan** iki noktaya ağırlık
verilir: sonlu bit sayısının yol açtığı bilgi kaybı ve tümlemenin
donanım maliyetiyle ilişkisi.

## 43.1 Neden onluk, neden ikilik?

Taban için kullanılan *base* temel, *radix* kök demektir (radical,
"radikal değişim" ile aynı kökten). İngilizce *decimal* (onluk) sözcüğü
Latince *decem* (on) sözcüğünden gelir; slayttaki Latince sayı adları:
*unus, duo, tres, quattuor, quinque, sex, septem, octo, novem, decem*.

Günlük hayatta yaygın olarak onluk taban kullanılır; bunun on parmakla
saymaktan geldiği düşünülür. Derste verilen gerekçe de budur.
Elektronik devrede iki gerilim düzeyini (düşük/yüksek) güvenilir
biçimde ayırt etmek, on düzeyi ayırt etmekten çok daha kolay ve
ucuzdur; ikilik taban bu yüzden sayısal donanımın standart seçimi
olmuştur.

Bu, Bölüm 42.2'deki katman fikrinin ilk somut örneği: insan onluk
düşünür, donanım ikilik çalışır, arada bir çeviri katmanı vardır.

## 43.2 Konumsal gösterim ve taban kuralları

Bir sayının her basamağı, tabanın bir kuvvetiyle ağırlıklandırılır:

```
(10864)₁₀ = 1·10⁴ + 0·10³ + 8·10² + 6·10¹ + 4·10⁰
          = 10000 + 0 + 800 + 60 + 4

(11001)₂  = 1·2⁴ + 1·2³ + 0·2² + 0·2¹ + 1·2⁰
          = 16 + 8 + 0 + 0 + 1 = (25)₁₀
```

Genel kural: **N tabanının rakam kümesi {0, 1, …, N−1}'dir.** Onluk
tabanda {0…9}, ikilik tabanda {0,1}, onaltılık tabanda
{0…9, A, B, C, D, E, F}.

Onaltılık taban donanımda ikilik sayıları okunur kılmak için
kullanılır; her hex karakter tam dört bite karşılık gelir:

| Gösterim | İkilik karşılık | Genişlik |
|----------|-----------------|----------|
| `0x35` | `0011 0101` | 8-bit = 1 byte |
| `0x13AF` | `0001 0011 1010 1111` | 16-bit |
| `0xA7D394FB` | `1010 0111 1101 0011 1001 0100 1111 1011` | 32-bit |

Bu son satır özellikle önemli: RV32I'da hem yazmaçlar hem
buyruklar 32 bit genişliğindedir. Bölüm 57–62 boyunca buyruk kodlamaları
tam bu biçimde okunacaktır.

## 43.3 Taban dönüşümü

**İkilikten onluğa** doğrudan konumsal açılımla gidilir (yukarıdaki
örnek).

**Onluktan ikiliğe** iki yol var:

*Ardışık bölme.* Sayı 2'ye bölünür, kalan yazılır, bölümle devam edilir.
Kalanlar sondan başa okunur.

| Sayı | Bölüm | Kalan | Bit sırası |
|------|-------|-------|------------|
| 25 | 12 | 1 | 0 |
| 12 | 6 | 0 | 1 |
| 6 | 3 | 0 | 2 |
| 3 | 1 | 1 | 3 |
| 1 | 0 | 1 | 4 |

Aşağıdan yukarı okunursa `11001`.

*En büyük kuvvetten düşme.* 25'i aşmayan en büyük 2 kuvveti 2⁴=16,
kalan 9; 9'u aşmayan en büyük kuvvet 2³=8, kalan 1; 1 için 2⁰=1.
Kullanılan kuvvetler {4, 3, 0} → `11001`.

**Ondalıklı kısım** için yöntem terstir: sürekli 2 ile çarpılır, her
çarpımın tamsayı kısmı bir bit verir, kalan kesirle devam edilir.
Bitler bu kez üretildikleri sırayla, yukarıdan aşağıya okunur; kalan
kesir 0 olunca ya da ayrılan bit sayısı dolunca durulur.

| Sayı | 2 ile çarpım | Tamsayı kısmı (bit) | Kalan kesir | Bit sırası |
|------|--------------|---------------------|-------------|------------|
| 0,6875 | 1,375 | 1 | 0,375 | −1 |
| 0,375 | 0,75 | 0 | 0,75 | −2 |
| 0,75 | 1,5 | 1 | 0,5 | −3 |
| 0,5 | 1,0 | 1 | 0 | −4 |

`(0,6875)₁₀ = (0,1011)₂`. Sağlama: `0,1011₂ = 11/16 = 0,6875`.

Kaydırma kuralı, ilerideki bölümlerde çok kullanılacak:

| | 1 basamak sola kaydırma | 1 basamak sağa kaydırma |
|---|---|---|
| **İkilik tabanda** | 2 ile çarpma | 2'ye bölme |
| **Onluk tabanda** | 10 ile çarpma | 10'a bölme |

Sabit genişlikli işaretsiz tamsayılarda bu kural, sola kaydırmada
anlamlı bit kaybolmadığı sürece geçerlidir; sağa kaydırmada düşen
bitler bölmenin kalanıdır.

Bölüm 54'te çarpma devresi kaydır-topla algoritmasıyla kurulurken
dayanılan kural budur.

## 43.4 Sonlu bit sayısının bedeli: bilgi kaybı

`(0,513)₁₀` sayısı, ondalıklı kısım için 8 bit ayrılarak ikiliğe
çevrildiğinde:

```
0,513 → 0,10000011₂
```

Geri çevrildiğinde `0,10000011₂ = 0,51171875` bulunur. Yani saklanan
sayı artık 0,513 değil. Aradaki fark 0,00128125, yani yaklaşık 0,0013'tür.

**Bilgi kaybı yaşandı.** Ve bu, hesaplama hatası değil, temsil sınırı:
0,513 sayısının ikilik açılımı sonlanmıyor, bir yerden kesilmesi
gerekir.

Ondalıklı kısım için 8 değil sadece **4 bit** ayrılsaydı, 0,513 ancak
`0,1000₂ = 0,5` olarak saklanabilecekti.

Kesir kısmına az bit ayırmak doğruluğu, tamsayı kısmına az bit ayırmak
temsil aralığını azaltır. Kaç bitin nereye ayrılacağı bir tasarım
kararıdır; sabit noktalı ve kayan noktalı gösterimler (Bölüm 55 ve 56)
bu ödünleşimi ele alır.

## 43.5 Sabit noktalı ve kayan noktalı gösterime ilk bakış

Burada iki yaklaşım tanımlanır:

**Sabit noktalı (fixed-point).** Tamsayı ve ondalıklı kısımlar için
sabit uzunlukta bit ayrılır; sayı büyüse de küçülse de bu bölüşüm
değişmez. 10 bit tamsayı + 8 bit ondalık ayrılmış bir formatta:

```
(326,513)₁₀ ≈ (0101000110,10000011)₂
```

Burada `326 = 101000110₂` (10 bite tamamlanmış hâli `0101000110`),
ondalıklı kısım 43.4'teki gibi `10000011`'dir. Bu biçimde saklanan
değer 326,51171875'tir.

**Kayan noktalı (floating-point).** Noktanın yeri sabit değildir,
sayının büyüklüğüne göre kayar. Bilgisayarlarda bunun standardı
IEEE-754'tür.

IEEE-754'te tek duyarlık (single precision) 32 bit, çift duyarlık
(double precision) 64 bittir; ayrıntılar Bölüm 56'dadır. Ders
slaytlarının bir yerinde çift duyarlık 32 bit olarak geçer; bu bir
dizgi hatasıdır.

## 43.6 Taban tümleme: çıkarmayı toplamaya çevirmek

Bu bölümün asıl konusu burası, çünkü doğrudan donanım tasarımına
bağlanıyor.

Tümleme **çıkarma işlemini basitleştirmek** için kullanılır. Fikir şu:
çıkarma zaten ikinci sayının işareti değiştirilip toplanmasıdır.
Öyleyse işareti değiştirme işi bir "tümleyen alma" adımına
indirgenebilirse geriye yalnızca toplayıcı kalır.

### Onluk tabanda: 9'a ve 10'a tümleyen

N tabanında iki tümleyen tanımlıdır: (N−1)'e tümleyen ve N'e tümleyen.
Onluk için bunlar 9'a ve 10'a tümleyendir. n basamaklı bir x sayısının
9'a tümleyeni her basamağın 9'dan çıkarılmasıyla bulunur; 10'a
tümleyeni bunun 1 fazlasıdır: x ≠ 0 için 10ⁿ − x'tir; x = 0 için n
basamağa sığmayan elde atıldığından 0'dır. Çıkarmada iki sayı aynı
basamak sayısıyla (ikilikte aynı bit sayısıyla) yazılır.

| Rakam | 9'a tümleyen | 10'a tümleyen |
|-------|--------------|---------------|
| 3 | 6 | 7 |
| 9 | 0 | 1 |
| 7 | 2 | 3 |

**Örnek 1: 3 − 9.** 9'un 10'a tümleyeni 1'dir. `3 + 1 = 4`, elde yok.

**Örnek 2: 9 − 7.** 7'nin 10'a tümleyeni 3'tür. `9 + 3 = 12`, elde var.

Derste verilen iki kural şöyledir:

> **Kural 1.** 10'a tümleyenle toplandığında **elde yoksa**, sonuç kalan
> sayının 10'a tümleyeninin eksi işaretlisidir.
> → 4'ün tümleyeni 6, sonuç **−6**. (3 − 9 = −6 ✔)
>
> **Kural 2.** 10'a tümleyenle toplandığında **elde varsa**, sonuç elde
> hariç kalan sayıdır.
> → 12'nin eldesi atılır, sonuç **2**. (9 − 7 = 2 ✔)

### İkilik tabanda: 1'e ve 2'ye tümleyen

Aynı tanım ikilik tabanda 1'e (2−1) ve 2'ye tümleyen olur. 1'e tümleyen
bütün bitleri ters çevirmektir; 2'ye tümleyen ona 1 eklemektir. 4 bit
için:

| Sayı | 1'e tümleyen | 2'ye tümleyen |
|------|--------------|---------------|
| `0000` | `1111` | `0000` |
| `0001` | `1110` | `1111` |
| `1101` | `0010` | `0011` |

Aynı iki örnek aşağıda üç sütunda yan yana verilmiştir: karşılaştırma
için aynı iki sayının doğrudan toplamı (3 + 9 ve 9 + 7), doğrudan
çıkarma ve tümleyenle toplama. İlk sütun sonraki adımlarda kullanılmaz.

**3 − 9, dört bit:**

```
  doğrudan        doğrudan          tümleyenle
  toplama         çıkarma           toplama
   0011            0011              0011
 + 1001          − 1001           +  0111   ← 1001'in 2'ye tümleyeni
  ------          ------            ------
   1100           1 1010             1010   ← elde YOK
                   ↑ ödünç
                                 1010 → 1'e tüml. 0101 → 2'ye tüml. 0110 → −6
```

Kural 1 uygulanır: elde yok, o hâlde sonuç kalan sayının tümleyeninin
eksisi. `1010`'un 2'ye tümleyeni `0110` = 6, sonuç **−6**.

Dikkat çekici ayrıntı: doğrudan çıkarmanın verdiği bit örüntüsü de
`1010`. Yani iki yöntem **aynı bitleri** üretir; doğrudan çıkarmada
ödünç alınması, tümleyenle toplamada elde oluşmamasına karşılık gelir.

**9 − 7, dört bit:**

```
  doğrudan        doğrudan          tümleyenle
  toplama         çıkarma           toplama
   1001            1001              1001
 + 0111          − 0111           +  1001   ← 0111'in 2'ye tümleyeni
  ------          ------            ------
  10000            0010            1 0010   ← elde VAR → elde atılır → 0010 = 2
```

Kural 2 uygulanır, sonuç **2**.

Derste eklenen küçük bir not: sıfırın 2'ye tümleyeni yine sıfırdır —
bütün bitleri ters çevirince hepsi 1 olur, 1 eklenince en üst bitten
çıkan elde atıldığı için hepsi 0'a döner. Kural 1 ve Kural 2,
çıkarılan sayının (ikinci sayının) sıfırdan farklı olduğu durum için
geçerlidir. Çıkarılan sayı sıfırsa tümleyeni de sıfır olur, toplamada
elde oluşmaz ve Kural 1 yanlış sonuç verir. Donanımda bu sorun
yaşanmaz, çünkü 1 ekleme ayrı bir adımda yapılmaz; ters çevrilmiş
bitler ile 1 aynı toplamada eklenir. 3 − 0 için
`0011 + 1111 + 1 = 1 0011`: elde oluşur ve sonuç 3 çıkar.

## 43.7 Tümlemenin gerekçesi: donanım maliyeti

Derste özellikle vurgulanan gerekçe şudur: donanım seviyesinde **ayrı
bir çıkarıcı (subtractor) devresi tasarlamak maliyetlidir.** Tümleyen
yöntemi sayesinde tek bir toplayıcı (adder) devresiyle hem toplama hem
çıkarma yapılabilir. Bunun için ikinci girişin her bitine, işlem seçme
sinyaliyle denetlenen bir XOR kapısı eklenir ve aynı sinyal
toplayıcının zaten var olan elde girişine (`cin`) verilir. Sinyal 0 iken
bitler değişmez ve toplama yapılır; 1 iken bitler ters çevrilir, `cin`
1 olur ve çıkarma yapılır. Bu ek maliyet, ayrı bir çıkarıcı devresi
kurmaya göre küçüktür.

Bu, kitabın ilerisinde iki kez yeniden ele alınacaktır:

- **Bölüm 53.** `verilog/week5/add_sub.v` tam olarak bunu yapıyor;
  işlem seçme sinyalinin adı orada `op_i`'dir. Tek modül, iki işlem.
- **Bölüm 63.** İşlemcinin ALU'sunda `add` ve `sub` buyruklarının aynı
  donanımı paylaşmasının sebebi de budur.

Bir de ileriye dönük uyarı: bu bölümde "elde yoksa sonuç negatiftir"
kuralı, sayıların **işaretsiz** olduğu varsayımıyla kuruldu. İşaretli
sayı gösterimi — yani en anlamlı bitin (MSB) işaret biti olarak yorumlanması ve
taşma (overflow) kavramı — bir sonraki bölümün konusu.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 2. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture01.pdf ders notundandır. Bu derste kod yoktur.*
