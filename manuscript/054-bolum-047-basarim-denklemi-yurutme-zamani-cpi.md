# Bölüm 47 — Başarım Denklemi: Yürütme Zamanı, CPI ve Saat Periyodu

Benchmark bir ölçüm aracıdır; bu bölüm ölçülen şeyin *neyden* oluştuğunu
kurar. Sonunda üç çarpanlı bir denklem ortaya çıkar; kitabın geri
kalanı boyunca hangi tasarım kararının hangi çarpana dokunduğu
sorulur.

## 47.1 Başarım neye göre? Gecikme mi, iş hacmi mi

**Başarımın tanımı değişkenlik gösterir.**

- Tek kullanıcıya hizmet veren bir bilgisayarda tek bir işin ne kadar
  sürede bittiği (**latency**) önemlidir.
- Çok kullanıcıya hizmet veren bir sunucuda tek işin süresinden çok,
  birim zamanda bitirilen iş sayısı (**throughput / bandwidth**)
  önemlidir.

Bu ders birinci tanımı kullanıyor: **başarım, yürütme zamanıyla ters
orantılıdır.**

```
Başarım(X)   Yürütme zamanı(Y)
────────── = ───────────────── = n
Başarım(Y)   Yürütme zamanı(X)
```

Okunuşu: "X'in başarımı, Y'nin n katıdır" ya da "X, Y'den n kat
hızlıdır."

**Örnek.** A bir işi 10 saniyede, B aynı işi 15 saniyede bitiriyorsa:

```
Başarım(A)/Başarım(B) = 15/10 = 1,5
```

A, B'den 1,5 kat hızlıdır. Dikkat: pay ve payda ters döner — hızlı olan
makinenin *süresi* küçüktür.

## 47.2 Saat çevrimi, frekans, periyot

İşlemciler gibi senkron sayısal sistemler bir saat sinyaliyle çalışır.
Frekans, saniyede gerçekleşen çevrim sayısıdır; periyot onun tersidir ve
bir zaman ifade eder.

Sık karşılaşılan frekanslar ve karşılık gelen periyotlar:

| Frekans | Periyot | | Frekans | Periyot |
|---------|---------|---|---------|---------|
| 1 Hz | 1 s | | 333,3 MHz | 3 ns |
| 5 Hz | 200 ms | | 1 GHz | 1 ns |
| 1 kHz | 1 ms | | 4 GHz | 250 ps |
| 500 kHz | 2 µs | | 10 GHz | 100 ps |
| 1 MHz | 1 µs | | | |
| 100 MHz | 10 ns | | | |

GHz düzeyindeki değerler kitabın ilerisi için önemlidir: 4 GHz'de bir
saat çevrimi 250 pikosaniyedir. Bölüm 52'deki statik zamanlama analizinde, kombinasyonel
yolun gecikmesi flip-flop gecikmesi ve setup süresiyle birlikte
hedeflenen saat periyoduna sığdırılır; Bölüm 63–64'te tek çevrimli
işlemcinin en yavaş buyruğunun bütün saat periyodunu belirlemesi de aynı
hesabın sonucudur.

## 47.3 İlk denklem ve bir tasarım problemi

Bir programın CPU yürütme zamanı, programı oluşturan toplam saat çevrim
sayısı ile çevrim başına geçen zamanın çarpımıdır:

```
CPU yürütme zamanı = CPU saat çevrim sayısı × Saat periyodu
                   = CPU saat çevrim sayısı / Saat frekansı
```

CPU yürütme zamanı, işlemcinin yalnızca bu program için harcadığı
süredir; giriş/çıkış beklemeleri ve başka programlara ayrılan süre dahil
değildir. Bu bölümde başarım bu süre üzerinden karşılaştırılır.

Hedef ve çözüm:

> **Amaç:** Program yürütme zamanını en aza indirmek.
> **Çözüm:** Gereken saat çevrim sayısını azaltmak *ve* saat frekansını
> artırmak.
> **Nasıl:** ???

Bölümün geri kalanı bu "nasıl"ı açıyor.

**Örnek problem.** Bir program, 2 GHz'lik A bilgisayarında 10 saniyede
çalışıyor. Aynı programı 6 saniyede bitirecek bir B bilgisayarı
tasarlanacak. Tasarımcı saat frekansını epey artırabileceğini,
ama bunun için işlemci tasarımında değişiklikler gerektiğini, bu
değişikliklerin de aynı programın **1,2 katı kadar (%20 daha fazla) saat
çevrimi** tüketmesine yol açacağını söylüyor. B için hangi frekans hedeflenmeli?

```
10 s = çevrim(A) / (2×10⁹ Hz)   → çevrim(A) = 20×10⁹
çevrim(B) = 1,2 × 20×10⁹        = 24×10⁹
 6 s = 24×10⁹ / frekans(B)      → frekans(B) = 4 GHz
```

Bu problem tek başına dersin ana ödünleşimini içeriyor:
frekansı iki katına çıkarmak, çevrim sayısını %20 artırma pahasına
geliyor ve net kazanç 10 saniyeden 6 saniyeye. Bölüm 66–67'deki boru
hattı tasarımında da bu türden bir takas yapılır.

## 47.4 "En az buyruk en iyi başarım" hipotezi ve çürütülmesi

Şu hipotez ilk bakışta doğru görünür:

> **Hipotez:** Derleyici, aynı işi yapan en az sayıda buyruk üretirse
> başarımı maksimize etmiş olur.

Buyruk sayısı çalışma sırasında yürütülen buyruklar olarak alınsa ve
saat periyodu sabit tutulsa bile, bu ifade **ancak bütün buyruklar eşit
sayıda saat çevriminde tamamlanıyorsa doğrudur.** Çünkü o durumda en az
buyruk yürütmek, en az çevrim demektir.

Peki durum bu mudur? **ARM Cortex-M3** buyruk kümesi tablosu öyle
olmadığını gösteriyor. Aynı işlemcide:

| Buyruk | Çevrim |
|--------|--------|
| `MOV Rd, <op2>` | 1 |
| `ADD Rd, Rn, <op2>` | 1 |
| `SUB Rd, Rn, <op2>` | 1 |
| `MUL Rd, Rn, Rm` | 1 |
| `MLA Rd, Rn, Rm` (çarp-topla) | 2 |
| `SMULL RdLo, RdHi, Rn, Rm` (uzun işaretli çarpma) | 3–5 |
| `SMLAL RdLo, RdHi, Rn, Rm` (uzun işaretli çarp-biriktir) | 4–7 |
| `MOV PC, Rm` (PC'ye yazma) | 1 + P |

Tablo, kaynaktaki yazımı korur; ARM'ın güncel söz diziminde çarp-topla buyruğu dört işlenenlidir: `MLA Rd, Rn, Rm, Ra` (Rd = Ra + Rn × Rm).

Yedi kata varan fark var — ve `MOV PC, Rm` satırındaki `P`, boru
hattının yeniden doldurulma cezası. Bu `P`'nin nereden geldiği Bölüm
67'de, dallanma tehlikeleriyle birlikte ele alınıyor.

x86 tarafı için Agner Fog'un buyruk gecikme tablolarına
(`agner.org/optimize/instruction_tables.pdf`) bakılabilir. Sonuç:

> Bütün buyruklar eşit saat vuruşunda tamamlanmıyor. Öyleyse tek başına
> buyruk sayısı, programın gecikmesini hesaplamak için yeterli değil.

## 47.5 CPI: eksik parça

Buyruklar eşit sürmüyorsa, ortalamasını almak gerekir. **CPI (Clock
Cycles Per Instruction)**, ortalama olarak bir buyruk için harcanan
çevrim sayısıdır. Bu, buyruk türlerinin çevrim sayılarının düz ortalaması
değil, her türün programda kaç kez yürütüldüğüne göre ağırlıklı
ortalamasıdır: CPI = toplam çevrim sayısı / yürütülen buyruk sayısı.

İki nokta önemlidir:

- CPI **programdan programa** değişir (farklı program, farklı buyruk
  karışımı).
- Aynı program ve derleyici için bile **mikromimariden mikromimariye**
  değişir. Farklı RISC-V işlemci tasarımlarında aynı buyruğun farklı
  çevrim sayısına sahip olması muhtemeldir; boru hattı derinliği ve
  tasarım farkları CPI'yı etkiler.

Bu ikinci madde, Bölüm 42.2'deki ISA-mikromimari ayrımının başarım
tarafındaki karşılığıdır. ISA aynı kalır, CPI değişir.

## 47.6 Çözümlü örnek: yüksek frekans mı, düşük CPI mı?

Aşağıdaki soru, hocanın en çok vurguladığı yanılgıyı hedefliyor.

> **Soru.** Aynı ISA'nın iki farklı gerçeklenmesinde A bilgisayarı
> 4 GHz'de, B bilgisayarı 2 GHz'de çalışıyor. Bir program derlendikten
> sonra buyrukların CPI değeri A'da 2, B'de 1,2 oluyor. Program hangi
> bilgisayarda daha hızlı çalışır ve ne kadar?

Çözüm:

```
Saat_Çevrim(A) = BuyrukSayısı × 2
Saat_Çevrim(B) = BuyrukSayısı × 1,2

Periyot(A) = 1 / (4 GHz) = 250 ps
Periyot(B) = 1 / (2 GHz) = 500 ps

YürütmeZamanı(A) = BuyrukSayısı × 2   × 250 ps = BuyrukSayısı × 500 ps
YürütmeZamanı(B) = BuyrukSayısı × 1,2 × 500 ps = BuyrukSayısı × 600 ps

Başarım(A)   YürütmeZamanı(B)   600 ps
────────── = ──────────────── = ────── = 1,2
Başarım(B)   YürütmeZamanı(A)   500 ps
```

**A bilgisayarı, B'den 1,2 kat hızlıdır.**

Buradaki asıl ders, sayının kendisi değil, kurulan denge. A'nın frekansı
iki katı, ama CPI'sı da 1,67 kat kötü. İki etki birbirini büyük ölçüde
götürüyor ve geriye yalnızca %20'lik bir fark kalıyor. Hocanın sözlü
vurgusu tam burada:

> Pazarda en yaygın yanılgı, "GHz'i yüksek olan her zaman daha
> hızlıdır" inancıdır. Yanlıştır. Mikromimarideki farklar yüzünden
> 2 GHz'lik bir işlemci, CPI'sını düşürerek 4 GHz'lik bir işlemciden
> daha hızlı olabilir.

Bu örnekte öyle olmadı — A yine de kazandı — ama az daha kaldı. B'nin
CPI'sı 1,0 olsaydı iki makine eşitlenirdi; 1,0'ın altına inseydi B
kazanırdı (CPI'nın 1'in altına nasıl inebildiği 47.9'da anlatılıyor).

## 47.7 Denklemin tam hâli

Bütün parçalar bir araya geldiğinde:

```
CPU yürütme zamanı = CPU saat çevrim sayısı × Saat periyodu

CPU saat çevrim sayısı = Buyruk sayısı × Ortalama CPI

CPU zamanı = Buyruk sayısı × CPI × Saat periyodu

                Buyruk sayısı × CPI
CPU zamanı = ─────────────────────────
                  Saat frekansı

Başarım(X)   Yürütme zamanı(Y)
────────── = ───────────────── = n
Başarım(Y)   Yürütme zamanı(X)
```

Buradaki buyruk sayısı, program dosyasındaki değil, çalışma sırasında
yürütülen buyrukların sayısıdır; döngüdeki bir buyruk her dönüşte yeniden
sayılır.

Üçüncü satır bu dersin merkezî denklemi. Çarpanlar farklı katmanlardan
etkilenir; bazı katmanlar birden çok çarpana dokunur. Bu, Bölüm 42.2'deki
soyutlama yığınının başarım tarafındaki karşılığıdır:

| Çarpan | Kim belirler | Kitapta nerede |
|--------|--------------|----------------|
| **Buyruk sayısı** | Algoritma, derleyici, ISA | Bölüm 57–61 |
| **CPI** | Mikromimari, ISA, derleyici ve programın buyruk karışımı | Bölüm 63–67, Bölüm 68–71 |
| **Saat periyodu** | Mikromimari, devre tasarımı, üretim teknolojisi | Bölüm 52 (zaman analizi), Bölüm 66–67 (boru hattı) |

Bölüm 45'in sonucu buraya bağlanır: 2004 dolaylarından beri üçüncü
çarpandaki iyileşme, güç sınırı nedeniyle çok yavaşlamıştır. Bu yüzden
ilk iki çarpanın önemi artmıştır; saat periyodu ise Bölüm 52'de ve boru
hattı bölümlerinde bir tasarım değişkeni olarak yeniden ele alınır.

Hocanın derste eklediği son nokta da bu tabloyu tamamlıyor: başarım
sadece donanımın işi değildir. Derleyici hem yürütülen buyruk sayısını
hem de seçtiği buyruklar üzerinden ortalama CPI'yı etkiler. Başarımı
tek bir katman değil, algoritmadan üretim teknolojisine kadar bütün
katmanların etkilediği üç çarpanın (buyruk sayısı, CPI, saat periyodu)
çarpımı belirler.

## 47.8 Çözümlü problem: üç işlemci

Ders 5 denklemi üç şıklı bir problemle pekiştiriyor. Aynı ISA'yı
çalıştıran üç işlemci:

| İşlemci | Frekans | CPI |
|---------|---------|-----|
| P1 | 3,0 GHz | 1,5 |
| P2 | 2,5 GHz | 1,0 |
| P3 | 4,0 GHz | 2,2 |

**a) Saniyede işlenen buyruk sayısına göre işlemciler nasıl sıralanır?**

Kullanılan dönüşüm, denklemin tersten okunmuş hâli:

```
Buyruk    Buyruk    Çevrim      1
────── = ────────  × ────── = ───── × Frekans
Saniye    Çevrim     Saniye    CPI
```

| İşlemci | Hesap | Sonuç |
|---------|-------|-------|
| P1 | (1/1,5) × 3,0×10⁹ | 2,00 milyar buyruk/s |
| P2 | (1/1,0) × 2,5×10⁹ | **2,50 milyar buyruk/s** |
| P3 | (1/2,2) × 4,0×10⁹ | 1,82 milyar buyruk/s |

**P2 > P1 > P3.**

Üç işlemci aynı ISA'yı çalıştırdığından, aynı derlenmiş program için
yürütülen buyruk sayısı üçünde de aynıdır; bu yüzden buyruk/s sıralaması
burada başarım sıralamasıyla örtüşür. Buyruk sayıları farklı olsaydı
buyruk/s tek başına yeterli bir ölçü olmazdı.

Bu, Bölüm 47.6'daki yanılgının daha keskin hâli: **en yüksek frekanslı
işlemci (P3, 4 GHz) sonuncu, en düşük frekanslı işlemci (P2, 2,5 GHz)
birinci.** CPI farkı frekans farkını tamamen götürüyor.

**b) Her işlemci 10 saniye süren birer program yürütüyorsa, bu sürede
yürütülen buyruk ve çevrim sayıları nedir?**

| İşlemci | Buyruk sayısı | Çevrim sayısı |
|---------|---------------|---------------|
| P1 | 20,00 milyar | 30 milyar |
| P2 | 25,00 milyar | 25 milyar |
| P3 | 18,18 milyar | 40 milyar |

Şıkkın gizli dersi şu: aynı süre, üç ayrı iş miktarı
anlamına geliyor. P2 on saniyede 25 milyar buyruk işlerken P3 ancak
18,18 milyar işleyebiliyor. P3, aynı 10 saniyede P2'den daha çok çevrim
(40 milyara karşı 25 milyar) harcadığı hâlde daha az buyruk tamamlar.
P2'nin yürüttüğü 25 milyar buyruğu yürütmesi istenseydi 25 × 2,2 = 55
milyar çevrime, yani 13,75 saniyeye ihtiyaç duyardı.

**c) Yürütme zamanının %30 azaltılması isteniyor, ama bu değişiklik
CPI'yı %20 artırıyor. Frekans ne oranda artmalı?**

```
YürütmeZamanı(Eski)   10   Buyruk × CPI(Eski) / Frekans(Eski)
─────────────────── = ── = ──────────────────────────────────
YürütmeZamanı(Yeni)    7   Buyruk × CPI(Yeni) / Frekans(Yeni)

Buyruk sayısı sabit, CPI(Yeni) = 1,2 × CPI(Eski):

Frekans(Yeni)   10        12
───────────── = ── × 1,2 = ── = 1,714
Frekans(Eski)    7          7
```

Frekans eski değerinin **1,714 katına** çıkmalı, yani yaklaşık %71
artmalı.

Bu şık, Bölüm 47.3'teki tasarım probleminin genelleştirilmiş hâli:
CPI'daki kaybın frekansta fazlasıyla geri kazanılması gerekir. %30
zaman kazanmak isterken CPI'da %20 kaybediliyorsa, frekansın yaklaşık
%71 artırılması gerekir.

## 47.9 CPI'dan IPC'ye: bir çevrimde birden çok buyruk

CPI'nın alt sınırı, işlemcinin bir çevrimde en fazla kaç buyruk
tamamlayabildiğine bağlıdır.

Çevrim başına en fazla bir buyruk tamamlayabilen (skaler) işlemcilerde
CPI 1'in altına inemez (CPI ≥ 1); çok çevrim süren buyruklar ve boru
hattındaki beklemeler nedeniyle pratikte çoğu zaman 1'in üzerindedir.
**Superscalar** işlemcilerde ise bir çevrimde birden fazla buyruk tamamlanabiliyor. Bu durumda CPI
1'in altına düşebilir ve okunması zorlaşır; onun yerine tersi olan **IPC
(Instructions Per Cycle)** kullanılır.

```
IPC = 1 / CPI
```

Hoca derste bunu birden çok ALU ve program sırasından bağımsız
(**out-of-order**) yürütmeyle açıklıyor. Asıl koşul, işlemcinin her
çevrimde birden çok buyruğu getirip çözebilmesi, birden çok yürütme
birimine (ör. birden çok ALU'ya) gönderebilmesi ve tamamlayabilmesidir
(superscalar). Out-of-order yürütme zorunlu değildir; bağımlılık yüzünden
bekleyen buyrukların arkasındakileri öne alarak bu birimlerin daha dolu
kullanılmasını sağlar.

> **Kapsam notu.** Yöntem ve Kaynaklar bölümünde görüldüğü gibi superscalar ve
> out-of-order execution, dönem içinde ders izlencesinden düşen "ileri mimari
> konuları" haftasının içeriğiydi. Derste ayrıca işlenmiyor; burada
> yalnızca CPI/IPC ayrımını açıklamak için geçiyor.

## 47.10 Amdahl Yasası: iyileştirmenin tavanı

Bölümün önceki örneklerinde değişiklik programın tamamını etkiliyordu.
Değişiklik programın yalnızca bir parçasını hızlandırdığında elde
edilebilecek kazancın **tavanını** Amdahl Yasası verir.

Gene Amdahl'ın (1922–2015) adıyla anılan yasa şöyle ifade edilir:

> Bir sistemin tek bir parçasını iyileştirerek elde edilen toplam
> başarım kazancı, o parçanın fiilen kullanıldığı zaman oranıyla
> sınırlıdır.

Formül hâli:

```
                        İyileştirmeden etkilenen kısmın süresi
Yürütme zamanı(sonra) = ─────────────────────────────────────── +
                                 İyileştirme oranı

                        İyileştirmeden etkilenmeyen kısmın süresi
```

İyileştirme oranı, etkilenen kısmın kaç kat hızlandığıdır; gecikmenin %50
azalması 2 kat hızlanma demektir.

**Örnek.** Bir program 100 saniyede yürütülüyor. Müşteri bunun en çok 80
saniye olmasını istiyor. Programdaki çarpma işlemleri toplam yürütme
zamanının %10'unu oluşturuyor. Proje yöneticisi, Amdahl Yasası'ndan
habersiz olduğu için, proje maliyetini sarsacak bir maaşla çok iyi bir
çarpma donanımı tasarımcısı işe alıyor. Tasarımcı da işini yapıyor ve
çarpma işleminin gecikmesini **%50 azaltmayı** başarıyor.

```
Yeni yürütme zamanı = 10/2 + 90 = 95 saniye
```

Müşteri 80 saniye istiyordu, 95 saniye aldı. Derste verilen
cevap: *"Müşteri memnun değil. Proje yöneticisi bilgisayar mimarisi
dersinde uyumuş."*

Örneği bir adım ileri götürmeye değer. Çarpma donanımı 2 kat değil,
**sonsuz** kat hızlandırılsaydı ne olurdu?

```
Yürütme zamanı = 10/∞ + 90 = 90 saniye
```

Yani çarpma işlemi tamamen bedava hâle gelseydi bile program 90
saniyenin altına inemezdi. Elde edilebilecek **maksimum hızlanma
1,111 kattır** ve müşterinin istediği 80 saniye (1,25 kat hızlanma)
bu tavanın üzerindedir. 80 saniye hedefine yalnızca çarpmayı
hızlandırarak ulaşmak baştan imkânsızdı; zamanın %90'ını tutan kısma
bakılması gerekirdi.

Amdahl Yasası'nın pratik özeti bu: **iyileştirmeye başlamadan önce,
iyileştirilecek parçanın toplam zamandaki payına bakılmalıdır.** Payı
küçük olan bir parça ne kadar hızlandırılırsa hızlandırılsın, kazanç o
payla sınırlıdır.

Aynı mantık Bölüm 68'deki bellek hiyerarşisi için de geçerlidir: bellek
erişimi toplam zamanın büyük bir payını tuttuğunda önbelleğin kazancı da
büyük olabilir.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 4. dersine ve 5. dersin başına dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture02.pdf ve lecture03.pdf ders notlarındandır; Cortex-M3 tablosu ARM belgelerindendir. Bu derslerde kod yazılmaz.*
