# Bölüm 62 — Vize Sınavı: Sorular ve Çözümler

Dönemin ilk yarısı burada kapanıyor. **BZ403 Bahar 2023 vizesi**
12 Mayıs 2023'te, 09:30–11:30 arasında yapılmış ve ilk sekiz haftayı
kapsıyor. Hoca dokuzuncu haftanın dersini bütünüyle bu sınavın
çözümüne ayırmış.

Bu bölüm sınavı, kitabın hangi bölümlerine karşılık geldiğini
göstererek işliyor. Sınavın çözüm anahtarı depoda mevcut; buradaki
bütün sayısal sonuçlar **bağımsız olarak yeniden hesaplanmış**, iki
assembly sorusu da yorumlayıcıda çalıştırılmıştır.

Puan dağılımı: 15 + 20 + 20 + 15 + 30 = 100.

## 62.1 Soru 1 — Sayı sistemleri (15 puan)

Boşluk doldurma; beş şık. Konu Bölüm 43 ve 3.

| Soru | Cevap | Doğrulama |
|------|-------|-----------|
| 3'lük tabanda hangi rakamlar kullanılır? | 0, 1, 2 | Bölüm 43.2 kuralı: N tabanının rakam kümesi {0…N−1} |
| `101000111010101011110001`₂ → 8'lik | `50725361` | ✔ |
| Aynı sayı → 16'lık | `A3AAF1` | ✔ |
| `135.13`₆ → 10'luk | `59.25` | ✔ |
| `1100101011` (2'ye tümleyen) → 10'luk | `−213` | ✔ |

Beş cevabın hepsi bağımsız olarak yeniden hesaplandı ve tutuyor.

İkinci ve üçüncü şık, Bölüm 43.2'deki gruplama kuralının doğrudan
uygulaması: sekizlik için üçerli, onaltılık için dörderli bit
grupları. Hocanın sözlü vurgusu tam buraya: ikilik tabandan sekizlik
veya onaltılığa geçerken **önce onluğa çevirmek büyük bir zaman
kaybıdır.** Bit gruplarına ayırıp doğrudan yazmak bir sayısal
tasarımcı için refleks olmalıdır.

Beşinci şık, Bölüm 44.1'deki "MSB'nin ağırlığı negatiftir" kısayolunun
uygulaması ve çözüm anahtarı da o biçimde açıyor:

```
−1·2⁹ + 1·2⁸ + 1·2⁵ + 1·2³ + 1·2¹ + 1·2⁰
= −512 + 256 + 32 + 8 + 2 + 1 = −213
```

> Çözüm anahtarında küçük bir dizgi hatası var: `135.13`₆ açılımı
> `5 + 18 + 36` diye yazılmış, halbuki terimlerin sırası
> `36 + 18 + 5` olmalıydı. Toplam doğru (59.25), yalnızca sıra
> karışmış.

## 62.2 Soru 2 — C'den assembly'ye (20 puan)

```c
int a,b,c,d,e;
a = 7; b = 4; c = 6; d = 3;
if ((a-b) == (c-d))
    e = (a-b) + (c-d);
else
    e = (a+b) - (c+d);
// a,b,c,d,e → a0,a1,a2,a3,a4
```

Konu Bölüm 59.4'teki `branch.asm` kalıbı. Çözüm anahtarı
(`midterm/midterm_q_2.asm`):

```asm
main:
    addi a0, x0, 7
    addi a1, x0, 4
    addi a2, x0, 6
    addi a3, x0, 3

    sub  t0, a0, a1      # (a - b)
    sub  t1, a2, a3      # (c - d)
    beq  t0, t1, equal   # eşit mi?

    add  t2, a0, a1      # (a + b)
    add  t3, a2, a3      # (c + d)
    sub  t4, t2, t3      # (a+b) - (c+d)
    add  a4, x0, t4
    j    end

equal:
    add  t4, t0, t1      # (a-b) + (c-d)
    add  a4, x0, t4

end:
    nop
```

Çalıştırıldı:

```
t0(x5)=3   t1(x6)=3   a4(x14)=6
```

`a−b = 3`, `c−d = 3`, eşit → `e = 3 + 3 = 6` ✔

Kod Bölüm 59.4 ve 19'daki iki kalıbı birden kullanıyor. Dallanma
mantığı `branch.asm`'in aynısı: koşul sağlanırsa `equal` etiketine
atla, sağlanmazsa sıradaki satırdan devam et ve sonunda `j end` ile
`else` bloğunu atla. `j` ve `add a4, x0, t4` ise sözde-buyruk
kullanımları — ikincisi aslında `mv a4, t4` demek (Bölüm 60.3).

Hoca bu kodu videoda Venus simülatörüne yapıştırıp adım adım
çalıştırıyor ve yazmaç içeriklerini canlı gösteriyor.

## 62.3 Soru 3 — Kavramsal sorular (20 puan)

Dört şık, dört ayrı bölüme karşılık geliyor.

**a) Stack nedir, işlevi nedir, stack overflow ne zaman olur?**
→ Bölüm 61.2 ve 61.5.

Çözüm anahtarının özeti: stack pointer bellekte yüksek bir adreste
başlar ve aşağı doğru sabit bir alan kaplar. Prosedür çağrıldığında,
prosedür bitip program eski durumuna dönebilsin diye bazı yazmaçların
bellekte saklanması gerekir; bu alan stack'tir ve **LIFO** mantığıyla
çalışır. Stack adres uzayının alt tarafında heap bulunur. Dinamik
bellek gereksiniminin çok fazla olması ya da çok fazla prosedür
çağrılıp stack'e çok veri yazılması sonucu stack kendi alanının
dışına taştığında **stack overflow** hatası oluşur.

**b) RISC ve CISC nedir, farkları nelerdir?** → Bölüm 57.6.

Çözüm anahtarındaki dört maddelik RISC felsefesi, Bölüm 57.6'da
verilen listeyle birebir aynı: eşit uzunlukta buyruklar, az sayıda
yazmaç, az sayıda buyruk tipi ve alanların aynı bit konumlarında
olması, ALU işlemlerinin yalnızca yazmaçlar arasında yapılması.

**c) Kritik yol gecikmesi** → Bölüm 49.6 ve 52.3.

Verilen kapı gecikmeleri: NOT 1 ns, AND ve OR 2 ns, XOR 4 ns, kablo
1 ns (giriş ve çıkış kabloları dahil).

```
a → kablo → NOT → kablo → OR → kablo → XOR → kablo → d
  1    +    1   +   1   +  2  +   1   +  4  +   1   = 11 ns
```

Doğrulandı. Bölüm 49.6'daki tam toplayıcı hesabının aynısı, farklı
gecikme değerleriyle. Çözüm anahtarının uyarısı da oradaki dersle
aynı: **giriş ve çıkıştaki kablo gecikmeleri de sayılmalı.**

**d) Aynı devrenin Bool fonksiyonları:**

```
d = (a' + c') ⊕ c
e = (b'c')'
```

## 62.4 Soru 4 — Başarım hesabı (15 puan)

Aynı ISA'nın iki gerçeklenmesi. Buyruklar CPI'larına göre A, B, C, D
sınıflarına ayrılmış:

| İşlemci | Frekans | CPI(A) | CPI(B) | CPI(C) | CPI(D) |
|---------|---------|--------|--------|--------|--------|
| P1 | 2.5 GHz | 1 | 2 | 3 | 3 |
| P2 | 3.0 GHz | 2 | 2 | 2 | 2 |

Bir milyon buyrukluk programın dağılımı: %10 A, %20 B, %50 C, %20 D.

Konu Bölüm 47.7 ve 47.8.

**b) Ortalama CPI:**

```
CPI(P1) = 0.1·1 + 0.2·2 + 0.5·3 + 0.2·3 = 0.1 + 0.4 + 1.5 + 0.6 = 2.6
CPI(P2) = 0.1·2 + 0.2·2 + 0.5·2 + 0.2·2 = 0.2 + 0.4 + 1.0 + 0.4 = 2.0
```

**a) Hangisi daha hızlı, ne kadar?**

```
T(P1) = 10⁶ × 2.6 / 2.5×10⁹ = 1.04 ms
T(P2) = 10⁶ × 2.0 / 3.0×10⁹ = 0.667 ms

T(P1)/T(P2) = 1.56  →  P2, P1'den 1.56 kat hızlı
```

**c) Toplam çevrim sayısı:**

```
P1: 10⁶ × 2.6 = 2.6 milyon çevrim
P2: 10⁶ × 2.0 = 2.0 milyon çevrim
```

Hepsi doğrulandı.

Bu soru Bölüm 47.6 ve 47.8'deki örneklerle aynı kalıpta ama sonuç
farklı yönde: burada **hem daha yüksek frekanslı hem daha düşük
CPI'lı olan P2 kazanıyor.** Bölüm 47.8'deki P1/P2/P3 probleminde ise
en yüksek frekanslı işlemci sonuncuydu. İkisi birlikte okununca
mesaj net: tek bir çarpana bakarak karar verilemez.

> Çözüm anahtarında iki küçük dizgi hatası var. Birincisi, CPI
> formülünde ikinci terim `0.2+2` yazılmış, `0.2*2` olmalıydı;
> aritmetik sonuç (0.4) doğru olduğu için toplam etkilenmiyor.
> İkincisi, `T(P2)` değeri `0.66 ms` diye yuvarlanmış ve oran
> `1.04/0.66 = 1.5758` çıkıyor; tam değer `0.6667 ms` alınırsa oran
> **42.56** olur ki çözümün kendi vardığı sonuç da budur.

## 62.5 Soru 5 — Üç sayının en büyüğü (30 puan)

Sınavın en yüksek puanlı sorusu. İstenenler:

- Üç sayı bir dizide, hepsi 32 bit genişliğinde ve bellekte.
- Dizinin ilk elemanının adresi `x10`'da.
- Bulunan en büyük sayı, adresi `x11`'de olan bellek konumuna
  yazılacak.

Konu Bölüm 58.3 (offset'li adresleme), 18.4 (`lw`/`sw`) ve 19
(dallanma sözde-buyrukları).

Çözüm anahtarı (`midterm/midterm_q_5.asm`) programı test edilebilir
kılmak için bir ilkleme bölümü de ekliyor — çözüm anahtarının kendi
notuyla, *"ilkleme buyruklarını yazmanız gerekmiyordu, bunlar yalnızca
test amaçlı"*:

```asm
initializations:
    addi x10, x0, 0x100     # dizinin taban adresi
    addi x11, x0, 0x110     # sonucun yazılacağı adres
    addi t0, x0, 4
    sw   t0, 0(x10)         # my_array[0] = 4
    addi t0, x0, 7
    sw   t0, 4(x10)         # my_array[1] = 7
    addi t0, x0, 10
    sw   t0, 8(x10)         # my_array[2] = 10
```

Offset'ler Bölüm 58.3'ün kuralıyla: 32 bit = 4 bayt, dolayısıyla
elemanlar 0, 4, 8 baytlık aralıklarla.

Program çalıştırıldı:

```
t0(x5)=10   t1(x6)=4   t2(x7)=7
a0(x10)=256 (0x100)    a1(x11)=272 (0x110)   t3(x28)=10

mem[0x110] = 10
```

`{4, 7, 10}` dizisinin en büyüğü **10** ve doğru adrese yazılmış ✔

## 62.6 Sınavın kitaba haritası

Beş sorunun kitaptaki karşılıkları:

| Soru | Puan | Konu | Bölüm |
|------|------|------|-------|
| 1 | 15 | Sayı sistemleri, taban dönüşümü, 2'ye tümleyen | 43, 44 |
| 2 | 20 | C'den RISC-V assembly'ye, dallanma | 58, 59, 60 |
| 3a |  | Stack ve stack overflow | 61.2, 61.5 |
| 3b |  | RISC vs CISC | 57.6 |
| 3c |  | Kritik yol gecikmesi | 49.6, 52.3 |
| 3d | 20 | Bool fonksiyonu çıkarma | 49.2 |
| 4 | 15 | CPI, yürütme zamanı, başarım oranı | 47.7, 47.8 |
| 5 | 30 | Dizi, `lw`/`sw`, offset, dallanma | 58.3, 59.4, 60 |

Dikkat çekici olan, **Verilog sorusunun olmaması.** Dönemin ilk
sekiz haftasının yaklaşık yarısı Verilog'du (Bölüm 48–52 ve III), ama
sınav tamamen sayı sistemleri, başarım, ISA ve assembly üzerine
kurulmuş. Verilog tarafı, %30 ağırlıklı proje ile ölçülüyor
görünüyor (Bölüm 42.1).

## 62.7 Videoya özgü: derleyici mi, mikromimari mi?

Hoca sınav çözümleri sırasında sorumlulukları ayırıyor ve bu, Bölüm 47.7'deki üç çarpanlı denklemin en net sözlü ifadesi:

- Bir programın kaç buyruk süreceğini ve hangi buyruk tiplerinin
  üretileceğini **derleyici** belirler.
- **CPI** ve **saat periyodu** ise doğrudan o işlemcinin donanımını
  çizen mimarın işidir — kritik yolu ne kadar iyi optimize ettiğine
  bağlıdır.

Dördüncü soru bunun sınav hâli: aynı ISA, aynı program, aynı buyruk
sayısı; farklı olan yalnızca mikromimarinin ürettiği CPI ve frekans.

---

**Bölüm 62 kaynak notu**

- Bütün soru metinleri ve çözümler `exams/BZ403_midterm_soln.pdf`
  dosyasındandır. **Sayısal cevapların tamamı bu kitapta bağımsız
  olarak yeniden hesaplanmıştır**: taban dönüşümleri, −213, 59.25,
  11 ns kritik yol, CPI 2.6 / 2.0, 1.04 ms / 0.667 ms, 1.56 oranı ve
  çevrim sayıları.
- **62.2 ve 62.5** — `midterm/midterm_q_2.asm` ve `midterm_q_5.asm`
  bu ortamda assemble edilip RV32I yorumlayıcısıyla çalıştırıldı
  (bkz. Ek G.2); sonuçlar `e = 6` ve `mem[0x110] = 10` olarak
  doğrulandı.
- **Çözüm anahtarındaki üç dizgi hatası** (135.13 açılımının sırası,
  `0.2+2`, `0.66` yuvarlaması) bu kitapta saptanmıştır; hiçbiri
  nihai cevabı değiştirmiyor.
- **62.6** — Soru-bölüm haritası ve Verilog sorusunun bulunmadığı
  gözlemi bu kitabın eklemesidir.
- **62.7** — **Videoya özgü**; hocanın sözlü ayrımı.
- **Kod durumu:** `midterm/midterm_q_2.asm` ✔, `midterm_q_5.asm` ✔.
