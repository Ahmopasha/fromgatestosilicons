# Bölüm 62 — Vize Sınavı: Sorular ve Çözümler

Dönemin ilk yarısı burada kapanıyor. **BZ403 Bahar 2023 vizesi**
12 Mayıs 2023'te, 09:30–11:30 arasında yapılmış ve ilk sekiz haftayı
kapsıyor. Hoca bir dersi bütünüyle bu sınavın çözümüne ayırıyor.

Bu bölüm sınavı, kitabın hangi bölümlerine karşılık geldiğini
göstererek işliyor. Sınavın çözüm anahtarı depoda mevcut; buradaki
bütün sayısal sonuçlar **bağımsız olarak yeniden hesaplanmıştır**.

Puan dağılımı: 15 + 20 + 20 + 15 + 30 = 100.

## 62.1 Soru 1 — Sayı sistemleri (15 puan)

Boşluk doldurma; beş şık. Konu Bölüm 43 ve 44.

| Soru | Cevap | Doğrulama |
|------|-------|-----------|
| 3'lük tabanda hangi rakamlar kullanılır? | 0, 1, 2 | Bölüm 43.2 kuralı: N tabanının rakam kümesi {0…N−1} |
| `101000111010101011110001`₂ → 8'lik | `50725361` | `101 000 111 010 101 011 110 001` |
| Aynı sayı → 16'lık | `A3AAF1` | `1010 0011 1010 1010 1111 0001` |
| `135,13`₆ → 10'luk | `59,25` | Açılım aşağıda |
| `1100101011` (2'ye tümleyen) → 10'luk | `−213` | Açılım aşağıda |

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

Dördüncü şıkkın, `135,13`₆ sayısının açılımı:

```
1·6² + 3·6¹ + 5·6⁰ + 1·6⁻¹ + 3·6⁻²
= 36 + 18 + 5 + 1/6 + 3/36 = 59,25
```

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
(`assembly/midterm/midterm_q_2.asm`):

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

Program yürütüldüğünde yazmaçlar:

```
t0(x5)=3   t1(x6)=3   a4(x14)=6
```

`a−b = 3`, `c−d = 3`, eşit → `e = 3 + 3 = 6` ✔

Kod, Bölüm 59.4'teki `if`–`else` dallanma kalıbını ve Bölüm 60.3'teki
sözde-buyrukları (`j`) birlikte kullanıyor. Dallanma mantığı `branch.asm`'in aynısı: koşul sağlanırsa `equal` etiketine
(`if` gövdesi) atlanır; sağlanmazsa sıradaki satırlardaki `else` bloğu
çalışır ve sonundaki `j end` ile `equal` bloğu atlanır. `j end` bir
sözde-buyruktur (`jal x0, end`). `add a4, x0, t4` ise gerçek bir
buyruktur; `t4`'ü `a4`'e kopyalar ve açılımı `addi a4, t4, 0` olan
`mv a4, t4` sözde-buyruğuyla aynı işi görür (Bölüm 60.3).

Hoca bu kodu videoda Venus simülatörüne yapıştırıp adım adım
çalıştırıyor ve yazmaç içeriklerini canlı gösteriyor.

## 62.3 Soru 3 — Kavramsal sorular (20 puan)

Dört şık, kitabın farklı bölümlerine karşılık geliyor.

**a) Stack nedir, işlevi nedir, stack overflow ne zaman olur?**
→ Bölüm 61.2 ve 61.5.

Çözüm anahtarının özeti: stack bellekte yüksek bir adresten başlar ve
düşük adreslere doğru büyür; stack pointer o anki tepeyi gösterir.
Prosedür çağrıldığında, prosedür bitip program eski durumuna
dönebilsin diye bazı yazmaçlar stack'e saklanır; stack **LIFO**
mantığıyla çalışır. Adres uzayında stack'in altında heap bulunur. Çok
derin prosedür çağrıları ya da stack'e çok veri yazılması sonucu stack
kendisine ayrılan sınırı aşarsa **stack overflow** oluşur. Anahtar,
dinamik bellek gereksiniminin çok fazla olmasını da neden sayar. Oysa
heap'in büyümesi tek başına stack overflow değildir; heap ile stack'in
aynı boşluğu paylaştığı sistemlerde stack'e kalan yeri daraltır
(Bölüm 61.5).

**b) RISC ve CISC nedir, farkları nelerdir?** → Bölüm 57.5.

Çözüm anahtarındaki dört maddelik RISC (Reduced Instruction Set
Computer) felsefesi, Bölüm 57.5'te verilen listeyle örtüşüyor: eşit
uzunlukta buyruklar; sınırlı ve sabit sayıda yazmaç (RV32I: 32; bellek
erişimini azaltacak kadar çok, yazmaç dosyasını yavaşlatmayacak kadar
az); az sayıda buyruk tipi ve alanların aynı bit konumlarında olması;
ALU buyruklarının bellek operandı almaması (operandlar yazmaçlardan ya
da buyruktaki sabitten gelir; belleğe yalnızca yükleme ve saklama
buyrukları erişir). Anahtarın
"Az sayıda register yeterli, örneğin 32 adet" ifadesi, CISC'ten az
yazmaç anlamına gelmez. CISC'te (Complex Instruction Set Computer) ise
buyruk uzunluğu değişkendir, buyruklar daha karmaşıktır ve ALU
buyruklarının operandı bellekte olabilir; anahtar CISC'in yararını
"sınırlı kapasitesi olan bellekte az yer harcamaktı" diye verir; bu
kitabın yorumuna göre az yer kaplayan, aynı işi daha az buyrukla yapan
program kodudur.

**c) Kritik yol gecikmesi** → Bölüm 49.6 ve 52.3.

Sorudaki devrenin bağlantıları:

```
a → NOT → OR
c → NOT → OR ve AND   (aynı NOT çıkışı)
b → NOT → AND
OR ve c → XOR → d
AND → NOT → e
```

Verilen kapı gecikmeleri: NOT 1 ns, AND ve OR 2 ns, XOR 4 ns, kablo
1 ns (giriş ve çıkış kabloları dahil).

```
a → kablo → NOT → kablo → OR → kablo → XOR → kablo → d
  1    +    1   +   1   +  2  +   1   +  4  +   1   = 11 ns
```

Devrenin kritik yol gecikmesi 11 ns'dir. Yöntem Bölüm 49.6'daki tam
toplayıcı hesabıyla aynıdır; devre ve gecikme değerleri farklıdır. Çözüm anahtarının uyarısı da oradaki dersle
aynı: **giriş ve çıkıştaki kablo gecikmeleri de sayılmalı.**

Anahtar yalnızca `a` yolunu anar; bu kitabın eklemesi olarak,
`c → NOT → OR → XOR → d` yolu da 11 ns'dir. Öteki yollar daha kısadır:
`c → XOR → d` 6 ns, `b` ya da `c`'den `e`'ye giden yol 8 ns.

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
| P1 | 2,5 GHz | 1 | 2 | 3 | 3 |
| P2 | 3,0 GHz | 2 | 2 | 2 | 2 |

Bir milyon buyrukluk programın dağılımı: %10 A, %20 B, %50 C, %20 D.

Konu Bölüm 47.7 ve 47.8. a şıkkındaki yürütme süresi ortalama CPI'ya
dayandığı için önce b şıkkı çözülüyor.

**b) Ortalama CPI:**

```
CPI(P1) = 0,1·1 + 0,2·2 + 0,5·3 + 0,2·3 = 0,1 + 0,4 + 1,5 + 0,6 = 2,6
CPI(P2) = 0,1·2 + 0,2·2 + 0,5·2 + 0,2·2 = 0,2 + 0,4 + 1,0 + 0,4 = 2,0
```

**a) Hangisi daha hızlı, ne kadar?**

```
T(P1) = (10⁶ × 2,6) / (2,5×10⁹) = 1,04 ms
T(P2) = (10⁶ × 2,0) / (3,0×10⁹) = 0,667 ms

T(P1)/T(P2) = 1,56  →  P2, P1'den 1,56 kat hızlı
```

**c) Toplam çevrim sayısı:**

```
P1: 10⁶ × 2,6 = 2,6 milyon çevrim
P2: 10⁶ × 2,0 = 2,0 milyon çevrim
```

Bu soru Bölüm 47.6 ve 47.8'deki örneklerle aynı kalıpta ama sonuç
farklı yönde: burada **hem daha yüksek frekanslı hem daha düşük
CPI'lı olan P2 kazanıyor.** Bölüm 47.8'deki P1/P2/P3 probleminde ise
en yüksek frekanslı işlemci sonuncuydu. İkisi birlikte okununca
mesaj net: tek bir çarpana bakarak karar verilemez.

> Çözüm anahtarında bir dizgi hatası ve erken kesilmiş bir ara değer
> var. Birincisi, CPI formülünün hem P1 hem P2 satırında ikinci terim
> `0.2+2` yazılmış, `0.2*2` olmalıydı; aritmetik sonuç (0.4) doğru
> olduğu için toplam etkilenmiyor. İkincisi, `T(P2)` değeri `0,66 ms`
> diye kesilmiş ve anahtar `1,04/0,66 = 1,56` (%56 daha hızlı) yazmış.
> Bu işlem aslında `1,5758` verir; kesilmemiş `0,6667 ms` alınırsa oran
> **1,56** olur, yani anahtarın sonucu doğru, yazdığı ara değer kesiktir.

## 62.5 Soru 5 — Üç sayının en büyüğü (30 puan)

Sınavın en yüksek puanlı sorusu. İstenenler:

- Üç sayı bir dizide, hepsi 32 bit genişliğinde ve bellekte.
- Dizinin ilk elemanının adresi `x10`'da.
- Bulunan en büyük sayı, adresi `x11`'de olan bellek konumuna
  yazılacak.

Konu Bölüm 58.3 (offset'li adresleme), 58.4 (`lw`/`sw`) ve 60.3
(dallanma sözde-buyrukları).

Çözüm anahtarı (`assembly/midterm/midterm_q_5.asm`) programı test edilebilir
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
ardışık elemanlar 4 bayt arayla durur; taban adresine göre
offset'leri 0, 4 ve 8'dir.

Ana program:

```asm
main:
    addi t0, x0, 0
    lw   t1, 0(x10)
    lw   t2, 4(x10)
    lw   t3, 8(x10)
    bgt  t1, t0, check_t1_t2    # t1 > 0 mı?
    bgt  t2, t0, check_t2_t3    # t2 > 0 mı?
    addi t0, t3, 0              # ikisi de değilse t3
    j    store_result

check_t1_t2:
    addi t0, t1, 0              # şimdilik en büyük t1
    bgt  t1, t2, check_t1_t3
    j    check_t2_t3

check_t1_t3:
    addi t0, t1, 0              # şimdilik en büyük t1
    bgt  t1, t3, store_result
    addi t0, t3, 0              # t1 <= t3: en büyük t3
    j    store_result

check_t2_t3:
    addi t0, t2, 0              # şimdilik en büyük t2
    bgt  t2, t3, store_result
    addi t0, t3, 0              # t2 <= t3: en büyük t3

store_result:
    sw   t0, 0(x11)

end:
    nop
```

`t1`, `t2` ve `t3` sırasıyla dizinin üç elemanını tutar. `t0` başta
0'dır ve ilk iki `bgt` sınamasında karşılaştırma değeri olarak
kullanılır; sonrasında o ana kadarki en büyük değeri tutar. `bgt rs, rt, L` sözde-buyruğu `blt rt, rs, L`
olarak açılır (Bölüm 60.3). `{4, 7, 10}` için `4 > 0` sağlandığından
`check_t1_t2`'ye, `4 > 7` sağlanmadığından `check_t2_t3`'e gidilir.
Burada `t0` önce 7, `7 > 10` sağlanmadığı için sonra 10 olur ve `sw`
bu değeri `x11`'deki adrese yazar.

Program yürütüldüğünde sonuç:

```
t0(x5)=10   t1(x6)=4   t2(x7)=7
a0(x10)=256 (0x100)    a1(x11)=272 (0x110)   t3(x28)=10

mem[0x110] = 10
```

`{4, 7, 10}` dizisinin en büyüğü **10** ve doğru adrese yazılıyor ✔

> Bu kitabın gözlemi: çözüm anahtarındaki program `t0 = 0` ile başlar,
> önce `t1 > 0`, sonra `t2 > 0` diye sınar; ikisi de sağlanmazsa başka
> karşılaştırma yapmadan `t3`'ü en büyük kabul eder. Soru sayıların
> işaretini belirtmez. En az bir sayı pozitifse program doğru çalışır;
> hiçbiri pozitif değilse sonuç yalnızca `t3` en büyükse doğrudur.
> Örneğin `{−1, −5, −9}` için program −9 yazar, doğrusu −1'dir. Program
> 512 üçlüyle denendi; yanlış sonuçların hepsi bu koşulun dışında kalan
> üçlülerdeydi. Aşağıdaki düzeltme 512 üçlünün hepsinde doğru sonuç verdi.

Bu kitabın önerdiği düzeltme (depoda yer almaz), ilk elemanı en büyük
kabul edip diğer ikisiyle karşılaştırmaktır:

```asm
    lw   t0, 0(x10)     # t0 = my_array[0], en büyük adayı
    lw   t1, 4(x10)     # t1 = my_array[1]
    lw   t2, 8(x10)     # t2 = my_array[2]
    bge  t0, t1, L1
    mv   t0, t1
L1:
    bge  t0, t2, L2
    mv   t0, t2
L2:
    sw   t0, 0(x11)
```

## 62.6 Sınavın kitaba haritası

Beş sorunun kitaptaki karşılıkları:

| Soru | Puan | Konu | Bölüm |
|------|------|------|-------|
| 1 | 15 | Sayı sistemleri, taban dönüşümü, 2'ye tümleyen | 43, 44 |
| 2 | 20 | C'den RISC-V assembly'ye, dallanma | 58, 59, 60 |
| 3a | 20 (3a–3d toplamı) | Stack ve stack overflow | 61.2, 61.5 |
| 3b | — | RISC vs CISC | 57.5 |
| 3c | — | Kritik yol gecikmesi | 49.6, 52.3 |
| 3d | — | Bool fonksiyonu çıkarma | 49.2 |
| 4 | 15 | CPI, yürütme zamanı, başarım oranı | 47.6, 47.7, 47.8 |
| 5 | 30 | Dizi, `lw`/`sw`, offset, dallanma | 58.3, 58.4, 60.3 |

Dikkat çekici olan, **Verilog sorusunun olmaması.** Dönemin ilk
sekiz haftasının bir bölümü Verilog'a ayrılmıştı (Bölüm 49–52), ama
sınavda Verilog kodu yazdıran ya da okutan bir soru yok; bu haftaların
içeriğinden yalnızca kritik yol ve Bool fonksiyonu soruları (3c, 3d)
gelmiş. Geri kalan sorular sayı sistemleri, başarım, ISA ve assembly
üzerine. Verilog tarafı, %30 ağırlıklı projeyle ölçülüyor
gibi görünüyor (Bölüm 42.1).

## 62.7 Derste sözlü: derleyici mi, mikromimari mi?

Hoca sınav çözümleri sırasında sorumlulukları sadeleştirerek ayırıyor; bu ayrım, Bölüm 47.7'deki üç çarpanlı denklemin sözlü bir özetidir:

- Aynı kaynak program ve aynı ISA için buyruk sayısını ve buyruk
  tiplerini büyük ölçüde **derleyici** belirler.
- **CPI** ve **saat periyodu** ise o işlemcinin donanımını çizen
  mimarın işidir; saat periyodu, kritik yolu ne kadar iyi optimize
  ettiğine bağlıdır.

Bu bir ilk yaklaşımdır: buyruk sayısını algoritma ve ISA da etkiler,
ortalama CPI programın buyruk karışımına da bağlıdır (Soru 4'teki
ağırlıklı ortalama), saat periyodu ise üretim teknolojisinden de
etkilenir.

Dördüncü soru bunun sınav hâli: aynı ISA, aynı program, aynı buyruk
sayısı; farklı olan yalnızca CPI ve frekans.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 17. dersine dayanır; sorular ve çözüm anahtarı github.com/mbaykenar/computer-architecture deposunun exams/BZ403_midterm_soln.pdf dosyasından, kodlar aynı deponun assembly/midterm klasöründendir.*
