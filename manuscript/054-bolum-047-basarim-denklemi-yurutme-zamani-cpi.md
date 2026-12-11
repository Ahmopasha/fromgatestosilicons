# Bölüm 47 — Başarım Denklemi: Yürütme Zamanı, CPI ve Saat Periyodu

Benchmark bir ölçüm aracıdır; bu bölüm ölçülen şeyin *neyden* oluştuğunu
kurar. Sonunda elimizde üç çarpanlı bir denklem olacak ve kitabın geri
kalanı boyunca hangi tasarım kararının hangi çarpana dokunduğunu
soracağız.

## 47.1 Başarım neye göre? Gecikme mi, iş hacmi mi

Slaydın ilk uyarısı: **başarımın tanımı değişkenlik gösterir.**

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
Başarım(A)/Başarım(B) = 15/10 = 1.5
```

A, B'den 1.5 kat hızlıdır. Dikkat: pay ve payda ters döner — hızlı olan
makinenin *süresi* küçüktür.

## 47.2 Saat çevrimi, frekans, periyot

Sayısal sistemler bir saat sinyaliyle senkron çalışır. Frekans, saniyede
gerçekleşen çevrim sayısıdır; periyot onun tersidir ve bir zaman ifade
eder.

Slayttaki tablonun tamamı doğrulandı:

| Frekans | Periyot | | Frekans | Periyot |
|---------|---------|---|---------|---------|
| 1 Hz | 1 s | | 333.3 MHz | 3 ns |
| 5 Hz | 200 ms | | 1 GHz | 1 ns |
| 1 kHz | 1 ms | | 4 GHz | 250 ps |
| 500 kHz | 2 µs | | 10 GHz | 100 ps |
| 1 MHz | 1 µs | | | |
| 100 MHz | 10 ns | | | |

Son satırlar kitabın ilerisi için önemli. 4 GHz'de bir saat çevrimi
250 pikosaniyedir. Bölüm 52'de durağan zaman analizi yaparken bir
kombinasyonel yolun gecikmesini tam bu bütçeye sığdırmaya çalışacağız;
Bölüm 63-64'te tek çevrimli işlemcinin en yavaş buyruğunun bütün saat
periyodunu belirlemesi de aynı hesabın sonucu olacak.

## 47.3 İlk denklem ve bir tasarım problemi

Bir programın CPU yürütme zamanı, programı oluşturan toplam saat çevrim
sayısı ile çevrim başına geçen zamanın çarpımıdır:

```
CPU yürütme zamanı = CPU saat çevrim sayısı × Saat periyodu
```

Slaydın koyduğu hedef ve çözüm:

> **Amaç:** Program yürütme zamanını en aza indirmek.
> **Çözüm:** Gereken saat çevrim sayısını azaltmak *ve* saat frekansını
> artırmak.
> **Nasıl:** ???

Soru işaretleri slaytta böyle duruyor — bölümün geri kalanı bu "nasıl"ı
açıyor.

**Örnek problem.** Bir program, 2 GHz'lik A bilgisayarında 10 saniyede
çalışıyor. Aynı programı 6 saniyede bitirecek bir B bilgisayarı
tasarlamak istiyoruz. Tasarımcı saat frekansını epey artırabileceğini,
ama bunun için işlemci tasarımında değişiklikler gerektiğini, bu
değişikliklerin de aynı programın **1.2 kat daha fazla saat çevrimi**
tüketmesine yol açacağını söylüyor. B için hangi frekans hedeflenmeli?

```
10 s = çevrim(A) / 2×10⁹        → çevrim(A) = 20×10⁹
çevrim(B) = 1.2 × 20×10⁹        = 24×10⁹
 6 s = 24×10⁹ / frekans(B)      → frekans(B) = 4 GHz
```

Doğrulandı. Bu problem tek başına dersin ana ödünleşimini içeriyor:
frekansı iki katına çıkarmak, çevrim sayısını %20 artırma pahasına
geliyor ve net kazanç 10 saniyeden 6 saniyeye. Bölüm 63–67'de boru hattı
tasarımına geçtiğimizde tam bu türden bir takas yapacağız.

## 47.4 "En az buyruk en iyi başarım" hipotezi ve çürütülmesi

Slayt burada bir tuzak kuruyor ve sonra bozuyor.

> **Hipotez:** Derleyici, aynı işi yapan en az sayıda buyruk üretirse
> başarımı maksimize etmiş olur.

Slaydın kendi cevabı: bu ifade **ancak bütün buyruklar eşit sayıda saat
çevriminde tamamlanıyorsa doğrudur.** Çünkü o durumda en az buyruk, en
az çevrim demektir.

Peki durum bu mudur? Slayt kanıtı gösteriyor: bir **ARM Cortex-M3**
buyruk kümesi tablosu. Aynı işlemcide:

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

Yedi kata varan fark var — ve `MOV PC, Rm` satırındaki `P`, boru
hattının yeniden doldurulma cezası. Bölüm 67'de dallanma tehlikelerini
işlerken bu `P`'nin nereden geldiğini göreceğiz.

Slayt ayrıca x86 tarafı için Agner Fog'un buyruk gecikme tablolarına
(`agner.org/optimize/instruction_tables.pdf`) yönlendiriyor ve sonucu
yazıyor:

> Bütün buyruklar eşit saat vuruşunda tamamlanmıyor. Öyleyse tek başına
> buyruk sayısı, programın gecikmesini hesaplamak için yeterli değil.

## 47.5 CPI: eksik parça

Buyruklar eşit sürmüyorsa, ortalamasını almak gerekir. **CPI (Clock
Cycles Per Instruction)**, ortalama olarak bir buyruk için harcanan
çevrim sayısıdır.

Slaydın vurguladığı iki nokta:

- CPI **programdan programa** değişir (farklı program, farklı buyruk
  karışımı).
- Aynı program ve derleyici için bile **mikromimariden mikromimariye**
  değişir. Farklı RISC-V işlemci tasarımlarında aynı buyruğun farklı
  çevrim sayısına sahip olması muhtemeldir; boru hattı derinliği ve
  tasarım farkları CPI'yı etkiler.

Bu ikinci madde, Bölüm 42.2'deki ISA-mikromimari ayrımının başarım
tarafındaki karşılığıdır. ISA aynı kalır, CPI değişir.

## 47.6 Çözümlü örnek: yüksek frekans mı, düşük CPI mı?

Dersin kapanış sorusu, hocanın en çok vurguladığı yanılgıyı hedefliyor.

> **Soru.** Aynı ISA'nın iki farklı gerçeklenmesinde A bilgisayarı
> 4 GHz'de, B bilgisayarı 2 GHz'de çalışıyor. Bir program derlendikten
> sonra buyrukların CPI değeri A'da 2, B'de 1.2 oluyor. Program hangi
> bilgisayarda daha hızlı çalışır ve ne kadar?

Çözüm:

```
Saat_Çevrim(A) = BuyrukSayısı × 2
Saat_Çevrim(B) = BuyrukSayısı × 1.2

Periyot(A) = 1/4 GHz = 250 ps
Periyot(B) = 1/2 GHz = 500 ps

YürütmeZamanı(A) = BuyrukSayısı × 2   × 250 ps = BuyrukSayısı × 500 ps
YürütmeZamanı(B) = BuyrukSayısı × 1.2 × 500 ps = BuyrukSayısı × 600 ps

Başarım(A)   YürütmeZamanı(B)   600 ps
────────── = ──────────────── = ────── = 1.2
Başarım(B)   YürütmeZamanı(A)   500 ps
```

**A bilgisayarı, B'den 1.2 kat hızlıdır.** Doğrulandı.

Buradaki asıl ders, sayının kendisi değil, kurulan denge. A'nın frekansı
iki katı, ama CPI'sı da 1.67 kat kötü. İki etki birbirini büyük ölçüde
götürüyor ve geriye yalnızca %20'lik bir fark kalıyor. Hocanın sözlü
vurgusu tam burada:

> Pazarda en yaygın yanılgı, "GHz'i yüksek olan her zaman daha
> hızlıdır" inancıdır. Yanlıştır. Mikromimarideki farklar yüzünden
> 2 GHz'lik bir işlemci, CPI'sını düşürerek 4 GHz'lik bir işlemciden
> daha hızlı olabilir.

Bu örnekte öyle olmadı — A yine de kazandı — ama az daha kaldı. B'nin
CPI'sı 1.2 yerine 0.9 olsaydı sonuç tersine dönerdi.

> **Bir düzeltme.** Ders 4 video özeti bu problemin çözümünü doğru
> sonuçla (A, 1.2 kat hızlı) ama karışık bir gerekçeyle aktarıyor:
> "daha düşük CPI'ya sahip olan A" ve "yarı frekansta çalışmasına
> rağmen" ifadeleri makineleri birbirine karıştırıyor. Slayt ve
> hesaplama net: **yüksek frekanslı olan A'dır (4 GHz), düşük CPI'lı
> olan B'dir (1.2).** Kazanan A'dır.

## 47.7 Denklemin tam hâli

Dersin son slaydı bütün parçaları bir araya getiriyor:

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

Üçüncü satır bu dersin merkezî denklemi. Üç çarpanın her biri farklı
bir katmana ait ve bu, Bölüm 42.2'deki soyutlama yığınının başarım
tarafındaki tam karşılığıdır:

| Çarpan | Kim belirler | Kitapta nerede |
|--------|--------------|----------------|
| **Buyruk sayısı** | Algoritma, derleyici, ISA | Bölüm 57–62 (Bölüm 57-61) |
| **CPI** | Mikromimari, ISA | Bölüm 63–67 (Bölüm 63-67), Bölüm 68–71 (Bölüm 68-70) |
| **Saat periyodu** | Devre tasarımı, üretim teknolojisi | Bölüm 52 (zaman analizi) |

Ve Bölüm 45'in sonucu buraya bağlanıyor: 2004'ten beri **üçüncü çarpan
kilitli.** Geriye kalan iki çarpanı iyileştirmek, dersin geri kalanının
tamamıdır.

Hocanın sözlü eklediği son nokta da bu tabloyu tamamlıyor: başarım
sadece donanımın işi değildir. C/C++ kodunu makine koduna çeviren
derleyicinin ürettiği buyruk sayısı denklemin ilk çarpanıdır. En az
buyruk üreten derleyici ile buyruk başına en az çevrim harcayan
mikromimari, başarımı birlikte belirler.

## 47.8 Çözümlü problem: üç işlemci

Ders 5 denklemi üç şıklı bir problemle pekiştiriyor. Aynı ISA'yı
çalıştıran üç işlemci:

| İşlemci | Frekans | CPI |
|---------|---------|-----|
| P1 | 3.0 GHz | 1.5 |
| P2 | 2.5 GHz | 1.0 |
| P3 | 4.0 GHz | 2.2 |

**a) Saniyede işlenen buyruk sayısına göre kıyaslayın.**

Kullanılan dönüşüm, denklemin tersten okunmuş hâli:

```
Buyruk    Buyruk    Çevrim      1
────── = ────────  × ────── = ───── × Frekans
Saniye    Çevrim     Saniye    CPI
```

| İşlemci | Hesap | Sonuç |
|---------|-------|-------|
| P1 | (1/1.5) × 3.0×10⁹ | 2.00 milyar buyruk/sn |
| P2 | (1/1.0) × 2.5×10⁹ | **2.50 milyar buyruk/sn** |
| P3 | (1/2.2) × 4.0×10⁹ | 1.82 milyar buyruk/sn |

**P2 > P1 > P3.** Doğrulandı.

Bu, Bölüm 47.6'daki yanılgının daha keskin hâli: **en yüksek frekanslı
işlemci (P3, 4 GHz) sonuncu, en düşük frekanslı işlemci (P2, 2.5 GHz)
birinci.** CPI farkı frekans farkını tamamen götürüyor.

**b) Üçü de bir programı 10 saniyede yürütüyorsa, buyruk ve çevrim
sayıları nedir?**

| İşlemci | Buyruk sayısı | Çevrim sayısı |
|---------|---------------|---------------|
| P1 | 20.00 milyar | 30 milyar |
| P2 | 25.00 milyar | 25 milyar |
| P3 | 18.18 milyar | 40 milyar |

Doğrulandı. Şıkkın gizli dersi şu: aynı süre, üç ayrı iş miktarı
anlamına geliyor. P2 on saniyede 25 milyar buyruk işlerken P3 ancak
18 milyar işleyebiliyor — ama bunu yapmak için 40 milyar çevrim
harcıyor. Aynı işi bitirmek için harcanan çevrim sayısı P2'de 25,
P3'te 40 milyar.

**c) Yürütme zamanını %30 azaltmak istiyoruz, ama bu değişiklik CPI'yı
%20 artırıyor. Frekans ne oranda artmalı?**

```
YürütmeZamanı(Eski)   10   Buyruk × CPI(Eski) / Frekans(Eski)
─────────────────── = ── = ──────────────────────────────────
YürütmeZamanı(Yeni)    7   Buyruk × CPI(Yeni) / Frekans(Yeni)

Buyruk sayısı sabit, CPI(Yeni) = 1.2 × CPI(Eski):

Frekans(Yeni)   10        12
───────────── = ── × 1.2 = ── = 1.714
Frekans(Eski)    7          7
```

Frekans **1.714 kat** artmalı. Doğrulandı.

Bu şık, Bölüm 47.3'teki tasarım probleminin genelleştirilmiş hâli:
CPI'da kaybettiğinizi frekansta fazlasıyla kazanmanız gerekir. %30
zaman kazanmak isterken CPI'da %20 kaybediyorsanız, frekansı %71
artırmanız gerekiyor.

## 47.9 CPI'dan IPC'ye: bir çevrimde birden çok buyruk

Slaydın kenarında duran not, CPI kavramının sınırını çiziyor.

Eski nesil işlemcilerde teorik olarak bir çevrimde en fazla bir buyruk
tamamlanabiliyordu. Bu yüzden **CPI pratikte her zaman 1'den büyük
olmak zorundaydı.** Yeni nesil **superscalar** ve **out-of-order**
işlemcilerde ise aynı anda birden çok buyruk işlenebiliyor ve bir
çevrimde birden fazla buyruk tamamlanabiliyor. Bu durumda CPI 1'in
altına düşer ve okunması zorlaşır; onun yerine tersi olan **IPC
(Instructions Per Cycle)** kullanılır.

```
IPC = 1 / CPI
```

Hocanın sözlü eklediği kısım mekanizmayı veriyor: bu, işlemcinin
içinde birden çok ALU bulunmasıyla ve buyrukların program sırasından
bağımsız (out-of-order) yürütülebilmesiyle mümkün oluyor.

> **Kapsam notu.** Yöntem ve Kaynaklar bölümünde görüldüğü gibi superscalar ve
> out-of-order execution, dönem içinde syllabus'tan düşen "ileri mimari
> konuları" haftasının içeriğiydi. Derste ayrıca işlenmiyor; burada
> yalnızca CPI/IPC ayrımını açıklamak için geçiyor.

## 47.10 Amdahl Yasası: iyileştirmenin tavanı

Bölüm 47 boyunca "şunu iyileştirirsek şu kadar kazanırız" hesapları
yaptık. Amdahl Yasası bu hesapların **tavanını** koyuyor.

Gene Amdahl'ın (1922–2015) ifadesi, slayttan:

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

**Slayttaki örnek — ve slaydın kendi anlattığı hikâye:**

Bir program 100 saniyede yürütülüyor. Müşteri bunun en çok 80 saniye
olmasını istiyor. Programdaki çarpma işlemleri toplam yürütme
zamanının %10'unu oluşturuyor. Proje yöneticisi, Amdahl yasasından
habersiz olduğu için, proje maliyetini sarsacak bir maaşla çok iyi bir
çarpma donanımı tasarımcısı işe alıyor. Tasarımcı da işini yapıyor ve
çarpma işleminin gecikmesini **%50 azaltmayı** başarıyor.

```
Yeni yürütme zamanı = 10/2 + 90 = 95 saniye
```

Doğrulandı. Müşteri 80 saniye istiyordu, 95 saniye aldı. Slaydın kendi
cevabı: *"Müşteri memnun değil. Proje yöneticisi bilgisayar mimarisi
dersinde uyumuş."*

Örneği bir adım ileri götürmeye değer. Çarpma donanımını %50 değil,
**sonsuz** hızlandırsaydık ne olurdu?

```
Yürütme zamanı = 10/∞ + 90 = 90 saniye
```

Yani çarpma işlemi tamamen bedava hâle gelseydi bile program 90
saniyenin altına inemezdi. Elde edilebilecek **maksimum hızlanma
1.111 kattır** ve müşterinin istediği 80 saniye (1.25 kat hızlanma)
bu tavanın üzerindedir. Proje, işe alım yapılmadan önce zaten
imkânsızdı.

Amdahl Yasasının pratik özeti bu: **iyileştirmeye başlamadan önce,
iyileştireceğiniz parçanın toplam zamandaki payına bakın.** Payı küçük
olan bir parçayı ne kadar hızlandırırsanız hızlandırın, kazanç o payla
sınırlıdır.

Bu yasa kitabın ilerisinde iki yerde belirleyici olacak. Bölüm 66'da
boru hattının neden bütün buyrukları değil, en yavaş aşamayı hedef
aldığını; Bölüm 68'de ise önbelleğin neden bu kadar önemli olduğunu
(çünkü bellek erişimi toplam zamanın büyük bir payını tutar) Amdahl'ın
mantığıyla açıklayacağız.

---

**Bölüm 47 kaynak notu**

- **47.1** — `lecture02.pdf` s.17-18. Latency/throughput ayrımı, başarım
  oranı formülü ve 10s/15s örneği slayttadır.
- **47.2** — s.19. Frekans-periyot tablosundaki on satırın tamamı bu
  kitapta yeniden hesaplanarak doğrulandı.
- **47.3** — s.20-21. "Amaç / Çözüm / Nasıl ???" kalıbı slaytın kendi
  ifadesidir. 2 GHz → 4 GHz tasarım problemi ve çözümü slayttadır;
  hesap bağımsız olarak doğrulandı.
- **47.4** — s.22-25. Hipotez ve çürütülmesi slaytın kurgusudur.
  Cortex-M3 buyruk tablosu s.23'ün görselinden okundu (metin katmanı
  yok). Agner Fog bağlantısı s.24'te. `1 + P` gösterimindeki P'nin
  boru hattı cezası olduğu yorumu bu kitaba aittir; slayt tabloyu
  olduğu gibi alıntılıyor.
- **47.5** — s.26 üst kısım.
- **47.6** — s.26-27. Soru ve çözüm slayttadır; hesap bağımsız olarak
  doğrulandı. "GHz yanılgısı" vurgusu **hocanın sözlü anlatımından**.
  Video özetindeki gerekçe karışıklığı metin içinde düzeltilmiştir.
- **47.7** — s.28 (görsel olarak okundu, metin katmanı yok). Üç çarpanın
  hangi katmana ait olduğu tablosu bu kitabın düzenlemesidir.
  Derleyicinin rolüne dair vurgu **hocanın sözlü anlatımından**.
- **47.8** — `lecture03.pdf` s.2-5 (Ders 5). Üç şıklı problem ve
  çözümlerinin tamamı slayttadır; her sayı bu kitapta bağımsız olarak
  yeniden hesaplandı ve tutuyor. "En yüksek frekanslı işlemci sonuncu"
  vurgusu bu kitabın yorumudur.
- **47.9** — s.3'ün kenar notu. CPI ≥ 1 sınırı, superscalar/out-of-order
  ile bunun aşılması ve IPC'ye geçiş slayttadır. Birden çok ALU
  bulunması mekanizması **hocanın sözlü anlatımından**.
- **47.10** — s.6. Amdahl'ın ifadesi, formül ve 100 saniyelik örnek
  (95 saniye sonucu dahil) slayttadır; hesap doğrulandı. "Sonsuz
  hızlandırma da 90 saniyenin altına inemez / maksimum hızlanma 1.111
  kat / proje baştan imkânsızdı" analizi bu kitabın eklemesidir —
  slayt bu adımı atmıyor.
- Bu bölümde de kod yok.
