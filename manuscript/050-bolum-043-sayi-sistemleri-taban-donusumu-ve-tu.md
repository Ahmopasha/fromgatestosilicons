# Bölüm 43 — Sayı Sistemleri, Taban Dönüşümü ve Tümleme

Bu konu Mantıksal Devre Tasarımı dersinde ayrıntılı işlenmişti ve hoca
burada bunu açıkça söylüyor: "orada çok detaylı anlattım, eksiği olan
oraya baksın, burada daha hızlı geçiyorum." Bu kitapta da öyle
yapılacak — temel mekanik özetlenip, **bilgisayar mimarisi açısından
farklı olan** iki şeye ağırlık verilecek: sonlu bit sayısının yol
açtığı bilgi kaybı ve tümlemenin donanım maliyetiyle ilişkisi.

## 43.1 Neden onluk, neden ikilik?

Slayt işe kelimenin kökeninden başlıyor: *base* temel, *radix* kök
demek (radical, "radikal değişim" ile aynı kökten). İnsanlık onluk
tabanı seçmiş — Latince sayılar bile bunu taşıyor: *unus, duo, tres,
quattuor, quinque, sex, septem, octo, novem, decem*.

Hocanın sözlü eklediği gerekçe anatomik: on parmağımız olduğu için
onluk tabana evrilmişiz. Ve insan beyni üç-dört basamaklı onluk
sayıları rahatça toplayabiliyor. Elektronik devrenin böyle bir lüksü
yok; güvenilir biçimde ayırt edebildiği tek şey "akım var / akım yok",
yani iki durum. İkilik taban bir tercih değil, donanımın dayattığı bir
zorunluluk.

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

Bu son satır bu ders için özellikle önemli: RV32I'da hem yazmaçlar hem
buyruklar 32 bit genişliğindedir. Bölüm 57–62 boyunca buyruk kodlamalarını
tam bu biçimde okuyacağız.

## 43.3 Taban dönüşümü

**İkilikten onluğa** doğrudan konumsal açılımla gidilir (yukarıdaki
örnek).

**Onluktan ikiliğe** iki yol var, slayt ikisini de veriyor:

*Ardışık bölme.* Sayıyı 2'ye böl, kalanı yaz, bölümle devam et.
Kalanlar sondan başa okunur.

| Sayı | Bölüm | Kalan | Bit sırası |
|------|-------|-------|------------|
| 25 | 12 | 1 | 0 |
| 12 | 6 | 0 | 1 |
| 6 | 3 | 0 | 2 |
| 3 | 1 | 1 | 3 |
| 1 | 0 | 1 | 4 |

Aşağıdan yukarı okunursa `11001`.

*En büyük kuvvetten düşme.* 25'e en yakın 2 kuvveti 2⁴=16, kalan 9;
9'a en yakın 2³=8, kalan 1; 1 için 2⁰=1. Kullanılan kuvvetler
{4, 3, 0} → `11001`.

**Ondalıklı kısım** için yöntem terstir: sürekli 2 ile çarpılır, her
çarpımın tamsayı kısmı (elde) bir bit verir, kalan kesirle devam
edilir.

| Sayı | Çarpım | Elde | Bit sırası |
|------|--------|------|------------|
| 0.6875 | 0.375 | 1 | −1 |
| 0.375 | 0.75 | 0 | −2 |
| 0.75 | 0.5 | 1 | −3 |
| 0.5 | 0 | 1 | −4 |

`(0.6875)₁₀ = (0.1011)₂`. Doğrulandı: `0.1011₂ = 11/16 = 0.6875`.

Slaytın sonundaki kaydırma kuralı, ilerideki bölümlerde çok
kullanılacak:

| | Sola kaydırma | Sağa kaydırma |
|---|---|---|
| **İkilik tabanda** | 2 ile çarpma | 2'ye bölme |
| **Onluk tabanda** | 10 ile çarpma | 10'a bölme |

Bölüm 54'te çarpma devresini kaydır-topla algoritmasıyla kurarken
dayanacağımız kural budur.

## 43.4 Sonlu bit sayısının bedeli: bilgi kaybı

Slaytın en öğretici örneği bu. `(0.513)₁₀` sayısını ikiliğe çevirelim,
ondalıklı kısım için 8 bit ayrılmış olsun:

```
0.513 → 0.10000011₂
```

Geri çevirelim: `0.10000011₂ = 0.51171875`. Yani sakladığımız sayı
artık 0.513 değil. Aradaki fark 0.0018 civarında.

**Bilgi kaybı yaşandı.** Ve bu, hesaplama hatası değil, temsil sınırı:
0.513 sayısının ikilik açılımı sonlanmıyor, biz onu bir yerden kesmek
zorundayız.

Slayt aynı örneği daha da keskinleştiriyor: ondalıklı kısım için 8 değil
sadece **4 bit** ayrılsaydı, 0.513 ancak `0.1000₂ = 0.5` olarak
saklanabilecekti. Doğrulandı.

Bu gözlem tek başına Bölüm 55 ve 15'in (fixed-point ve floating-point)
gerekçesidir. Sabit noktalı aritmetikte kaç bitin nereye ayrılacağı bir
tasarım kararıdır ve o kararın bedeli doğrudan doğruluk kaybıdır.

## 43.5 Sabit noktalı ve kayan noktalı gösterime ilk bakış

Slayt iki yaklaşımı tanımlıyor:

**Sabit noktalı (fixed-point).** Tamsayı ve ondalıklı kısımlar için
sabit uzunlukta bit ayrılır; sayı büyüse de küçülse de bu bölüşüm
değişmez. 10 bit tamsayı + 8 bit ondalık ayrılmış bir formatta:

```
(326.513)₁₀ = (0101000110.10000011)₂
```

Doğrulandı: `326 = 101000110₂` (10 bite tamamlanmış hâli
`0101000110`), ondalıklı kısım 43.4'teki gibi `10000011`.

**Kayan noktalı (floating-point).** Noktanın yeri sabit değildir,
sayının büyüklüğüne göre kayar. Bilgisayarlarda bunun standardı
IEEE-754'tür.

> **Slaytta bir hata.** `lecture01.pdf` s.43 (ve aynı slaydın
> tekrarlandığı `lecture06.pdf` s.6) şöyle yazıyor:
> "Single Precision : 32-bit / Double Precision : **32-bit**".
> Double precision 64 bittir. Bu bir dizgi hatası; nitekim aynı
> sunumun ilerisinde, `lecture06.pdf` s.15'te doğrusu yazıyor:
> "Single precision (32-bit) / Double precision (64-bit)". Bölüm 56'da
> IEEE-754'ü işlerken doğru değerler kullanılacaktır.

## 43.6 Taban tümleme: çıkarmayı toplamaya çevirmek

Bu bölümün asıl konusu burası, çünkü doğrudan donanım tasarımına
bağlanıyor.

Slaydın açılış cümlesi niyeti belli ediyor: tümleme **çıkarma işlemini
basitleştirmek** için kullanılır. Fikir şu: çıkarma zaten ikinci
sayının işareti değiştirilip toplanmasıdır. Öyleyse işareti değiştirme
işini bir "tümleyen alma" adımına indirgeyebilirsek, elimizde yalnızca
toplayıcı kalır.

### Onluk tabanda: 9'a ve 10'a tümleyen

N tabanında iki tümleyen tanımlıdır: (N−1)'e tümleyen ve N'e tümleyen.
Onluk için bunlar 9'a ve 10'a tümleyen:

| Rakam | 9'a tümleyen | 10'a tümleyen |
|-------|--------------|---------------|
| 3 | 6 | 7 |
| 9 | 0 | 1 |
| 7 | 2 | 3 |

**Örnek 1: 3 − 9.** 9'un 10'a tümleyeni 1'dir. `3 + 1 = 4`, elde yok.

**Örnek 2: 9 − 7.** 7'nin 10'a tümleyeni 3'tür. `9 + 3 = 12`, elde var.

İki kural, slayttan birebir:

> **Kural 1.** 10'a tümleyenle topladığında **elde yoksa**, sonuç kalan
> sayının 10'a tümleyeninin eksi işaretlisidir.
> → 4'ün tümleyeni 6, sonuç **−6**. (3 − 9 = −6 ✔)
>
> **Kural 2.** 10'a tümleyenle topladığında **elde varsa**, sonuç elde
> hariç kalan sayıdır.
> → 12'nin eldesi atılır, sonuç **2**. (9 − 7 = 2 ✔)

### İkilik tabanda: 1'e ve 2'ye tümleyen

Aynı tanım ikilik tabanda 1'e (2−1) ve 2'ye tümleyen olur. 1'e tümleyen
bütün bitleri ters çevirmektir; 2'ye tümleyen ona 1 eklemektir:

| Sayı | 1'e tümleyen | 2'ye tümleyen |
|------|--------------|---------------|
| `0` | `1` | `0` |
| `1` | `0` | `1` |
| `1101` | `0010` | `0011` |

Slayt aynı iki örneği üç sütunda yan yana kuruyor — doğrudan toplama,
doğrudan çıkarma ve tümleyenle toplama:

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
eksisi. `1010`'un 2'ye tümleyeni `0110` = 6, sonuç **−6**. Doğrulandı.

Dikkat çekici ayrıntı: doğrudan çıkarmanın verdiği bit örüntüsü de
`1010`. Yani iki yöntem **aynı bitleri** üretiyor; fark yalnızca elde
ile ödünç arasındaki yorum farkı.

**9 − 7, dört bit:**

```
   1001            1001              1001
 + 0111          − 0111           +  1001   ← 0111'in 2'ye tümleyeni
  ------          ------            ------
  10000            0010            1 0010   ← elde VAR → eldeyi at → 0010 = 2
```

Kural 2 uygulanır, sonuç **2**. Doğrulandı.

Slaytın altına hocanın eklediği küçük bir not da var: sıfırın 2'ye
tümleyeni yine sıfırdır — bütün bitleri ters çevirince hepsi 1 olur,
1 eklenince taşma yok sayıldığı için hepsi 0'a döner.

## 43.7 Neden bu kadar uğraşıyoruz: donanım maliyeti

Hocanın bu bölümdeki en ısrarlı sözlü vurgusu, slaytta yazmayan
gerekçe: donanım seviyesinde **ayrı bir çıkarıcı (subtractor) devresi
tasarlamak maliyetlidir.** Tümleyen yöntemi sayesinde tek bir toplayıcı
(adder) devresiyle hem toplama hem çıkarma yapılabilir. Ödenen bedel,
ikinci girişin bitlerini ters çevirip bir eklemekten ibarettir — ki
bitleri ters çevirmek bir dizi NOT kapısı, "bir eklemek" ise
toplayıcının zaten var olan `cin` girişine 1 vermek demektir. Yani
neredeyse bedava.

Bu, kitabın ilerisinde iki kez daha karşımıza çıkacak:

- **Bölüm 53.** `verilog/week5/add_sub.v` tam olarak bunu yapıyor:
  `op_i` sinyali 1 olduğunda ikinci girişin her biti XOR ile ters
  çevriliyor ve aynı sinyal toplayıcının `cin` girişine veriliyor.
  Tek modül, iki işlem.
- **Bölüm 63.** İşlemcinin ALU'sunda `add` ve `sub` buyruklarının aynı
  donanımı paylaşmasının sebebi de budur.

Bir de ileriye dönük uyarı: bu bölümde "elde yoksa sonuç negatiftir"
kuralı, sayıların **işaretsiz** olduğu varsayımıyla kuruldu. İşaretli
sayı gösterimi — yani MSB'nin işaret biti olarak yorumlanması ve
taşma (overflow) kavramı — bir sonraki bölümün konusu. Hoca da videoyu
tam burada, "işaretli sayılara haftaya devam edelim, vaktimiz doldu"
diyerek bitiriyor.

---

**Bölüm 43 kaynak notu**

- **43.1** — `lecture01.pdf` s.33. Latince sayı adları ve *base/radix*
  köken açıklaması slaytta. On parmak gerekçesi slaytta kısaca var
  ("10'luk taban (decimal) – 10 parmak"); beynin üç-dört basamaklı
  toplama kapasitesi ve donanımın iki durumla sınırlı olması
  **sözlü anlatımdan**.
- **43.2** — s.34, s.36, s.37.
- **43.3** — s.38-41. Her iki dönüşüm yöntemi ve kaydırma kuralı
  slaytta; sayısal örneklerin tamamı bu kitapta bağımsız olarak
  yeniden hesaplandı ve doğrulandı.
- **43.4** — s.42. `0.513 → 0.10000011₂ → 0.51171875` ve 4 bitlik
  durumda `0.5` sonuçları doğrulandı.
- **43.5** — s.43. Double precision'ın 32-bit yazılması bir slayt
  hatasıdır; `lecture06.pdf` s.6'da tekrarlanıyor, s.15'te doğrusu
  veriliyor.
- **43.6** — s.44-45. Onluk ve ikilik tümleme örneklerinin tamamı
  (3−9, 9−7, dört bitlik karşılıkları, tümleyen tabloları) bağımsız
  olarak hesaplanıp slaytla karşılaştırıldı; hepsi tutuyor.
  Videoda hoca bu hesapları slayt üzerine tablet kalemiyle elle
  yapıyor.
- **43.7** — Ayrı çıkarıcı devresinin maliyetli olduğu ve tek
  toplayıcıyla iki işlemin yapılabildiği vurgusu **hocanın sözlü
  anlatımından**; slaytta bu gerekçe yazmıyor. İleriye dönük
  bağlantılar (Bölüm 53, 22) bu kitabın kendi düzenlemesidir.
- Bu bölümde de kod yok. Hoca ikinci videoda da Verilog, assembly,
  simülatör veya dalga formu göstermiyor.

---
