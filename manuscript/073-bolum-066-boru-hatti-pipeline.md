# Bölüm 66 — Boru Hattı (Pipeline)

Bölüm 64 tek çevrimli tasarımın periyodunu en yavaş buyruğa
kilitlediğini gösterdi. Bölüm 65 buyruğu adımlara böldü ama CPI'yı
4,10'a çıkardı ve Bölüm 64.5'teki gecikmelerle net kazanç sağlamadı.

Boru hattı, ikisinin iyi yanlarını birleştiriyor: **çok çevrimlinin
kısa periyodu, tek çevrimlininkine yakın bir CPI.**

## 66.1 Fikir: aşamaları örtüştürmek

Slayt fikri çamaşır örneğiyle veriyor. Dört kişi (A, B, C, D)
çamaşırlarını yıkayacak; her iş dört adımdan oluşuyor: yıkama,
kurutma, katlama, dolaba koyma; her adım 30 dakika sürüyor.

**Sırayla yapılırsa:** A'nın dört adımı biter, sonra B başlar. Dört
kişinin işi akşam 6'dan gece 2'ye kadar sürüyor.

**Örtüştürülürse:** A yıkamayı bitirip kurutmaya geçtiğinde, çamaşır
makinesi boşalır ve B hemen yıkamaya başlayabilir. Dört kişinin işi
akşam 9:30'da bitiyor.

Kritik nokta şu: **hiçbir adım hızlanmadı.** A'nın işi yine aynı
sürede bitiyor. Değişen tek şey, boşta duran makinelerin
kullanılması. Slayttaki ikinci örnek yemekhane sırasıdır: bir kişi
tepsisine ekmeği alıp ilerlediğinde, arkasındaki beklemeden ekmek
bölümüne geçer.

Bunun işlemcideki karşılığı doğrudan Bölüm 65'in beş adımı:

```
IF (Instruction Fetch) → DEC (Decode) → EXE (Execute) → MEM (Memory) → WB (Writeback)
```

Buyruk ve veri bellekleri ayrıysa, PC + 4 ve dallanma hedefi ALU'dan
ayrı toplayıcılarla hesaplanıyorsa ve yazmaç dosyası aynı çevrimde hem
okunup hem yazılabiliyorsa, beş aşama birbirinin donanımını beklemeden
çalışabilir. Öyleyse beş ayrı buyruk aynı anda, farklı aşamalarda
bulunabilir:

```
buyruk 1:  IF  DEC  EXE  MEM  WB
buyruk 2:      IF   DEC  EXE  MEM  WB
buyruk 3:           IF   DEC  EXE  MEM  WB
buyruk 4:                IF   DEC  EXE  MEM  WB
buyruk 5:                     IF   DEC  EXE  MEM  WB
```

Boru hattı dolduktan sonra, hiçbir bekleme olmadığı ideal durumda
**her saat çevriminde bir buyruk tamamlanıyor** — CPI = 1 (pratikte
neden tutmadığı 66.4'te).

## 66.2 Sayılarla: tek çevrimli vs boru hatlı

Slayt aşama sürelerini veriyor. Bu değerler Bölüm 64.5'tekilerden
farklı (daha yuvarlak, ders kitabı örneği), ama iç tutarlılığı var.
Tablodaki adlar 66.1'deki aşamalara karşılık geliyor: Reg read = DEC,
ALU = EXE, Data access = MEM, Reg write = WB.

| Buyruk sınıfı | IF | Reg read | ALU | Data access | Reg write | **Toplam** |
|---------------|-----|----------|-----|-------------|-----------|-----------|
| `lw` | 200 | 100 | 200 | 200 | 100 | **800 ps** |
| `sw` | 200 | 100 | 200 | 200 | — | **700 ps** |
| R-format | 200 | 100 | 200 | — | 100 | **600 ps** |
| `beq` | 200 | 100 | 200 | — | — | **500 ps** |

İki periyot bu tablodan çıkıyor:

```
Tek çevrimli periyot = en yavaş BUYRUK   = 800 ps
Boru hatlı periyot   = en yavaş AŞAMA    = 200 ps
```

Slayttaki zaman çizelgesi üç `lw` buyruğunu iki mikromimaride
karşılaştırıyor:

```
Tek çevrimli:  |◄─ 800 ─►|◄─ 800 ─►|◄─ 800 ─►|      = 2.400 ps

Boru hatlı:    IF  Reg ALU Mem Reg
                   IF  Reg ALU Mem Reg
                       IF  Reg ALU Mem Reg
               |◄───────── 1.400 ps ──────────►|
```

Hesapla: `(5 + 3 − 1) × 200 = 1.400 ps`; hızlanma 2.400 / 1.400 ≈ **1,71 kat** (formülün genel hâli aşağıda).

### Hızlanma neden 1,71'de kalıyor?

Çünkü boru hattının **dolması** zaman alıyor. İlk buyruk beş aşamayı
da geçmek zorunda; kazanç ancak sonraki buyruklar örtüştüğünde
başlıyor. İkinci etken aşamaların eşit sürmemesidir; bu yüzden hızlanma
çok sayıda buyrukta bile 5'e değil 4'e yaklaşır (66.3).

Hiçbir bekleme (tehlike) olmadığı ve aşama yazmaçlarının gecikmesi
ihmal edildiği varsayımıyla genel formül:

```
Boru hatlı süre = (aşama sayısı + buyruk sayısı − 1) × periyot
```

Bütün buyruklar `lw` alınırsa, buyruk sayısı arttıkça:

| Buyruk sayısı | Tek çevrimli | Boru hatlı | Hızlanma |
|---------------|--------------|------------|----------|
| 1 | 800 ps | 1.000 ps | **0,80×** |
| 3 | 2.400 ps | 1.400 ps | 1,71× |
| 10 | 8.000 ps | 2.800 ps | 2,86× |
| 100 | 80.000 ps | 20.800 ps | 3,85× |
| 1.000 | 800.000 ps | 200.800 ps | 3,98× |
| → ∞ | | | **4,00×** |

İlk satır dikkat çekici: **tek buyruk için boru hattı daha yavaş.**
1.000 ps'ye karşı 800 ps. Bu, boru hattının tek bir buyruğu
hızlandırmadığının sayısal örneği; nedeni aşağıda açıklanıyor.

### Gecikme (latency) ve iş hacmi (throughput)

Slaydın birinci notu:

> Boru Hattı ile bir buyruğun tamamlanma süresi (**latency**) azalmaz,
> sistemin toplam başarımı (**throughput**) artar.

Hocanın sözlü olarak eklediği kısım daha da net: boru hattı tek bir
buyruğun süresini kısaltmaz, hatta araya giren yazmaç gecikmeleri
yüzünden **biraz uzatır.** Kazanç, donanım bloklarının aynı anda
çalışmasından geliyor.

Yukarıdaki tablo ayrımı sayıyla gösteriyor: tek buyruk için 800 → 1.000 ps
(latency kötüleşti), bin buyruk için 800.000 → 200.800 ps (throughput
yaklaşık 4 kat, 3,98× iyileşti). Tablodaki gecikme artışı, 100 ps'lik
aşamaların da 200 ps'lik çevrim tutmasından geliyor; yazmaç gecikmeleri
(66.5) bu süreyi ayrıca uzatır.

Hoca, latency ile throughput farkının çamaşır (ya da yemekhane)
örneğiyle açıklanabilmesini bekliyor.

## 66.3 Neden 5 kat değil?

Slaydın ikinci ve üçüncü notu bu soruyu ele alıyor.

**Teorik olarak** en iyi durumda başarım, aşama sayısı katı kadar
artar. Slaydın örneği: boru hattı olmayan bir işlemcide 1 ms süren bir
program 5 aşamalı boru hattıyla en iyi durumda 200 µs, 10 aşamalıyla
100 µs sürer. Bunun için saat periyodunun **eşit bölünebilmesi** gerekir.

**Pratikte** bu neredeyse imkânsız, çünkü buyruğun veriyolunda geçtiği
aşamaları tam eşit süreli adımlara bölmek çoğu zaman mümkün olmuyor.
Bu durumda saat frekansı **en yavaş adıma** göre belirlenir.

66.2'deki aşama süreleri bunu sayıyla gösteriyor (hızlanmalar, 66.2'deki
varsayımlarla çok sayıda buyruk için ulaşılan sınır değerlerdir):

```
Aşamaların toplamı        : 800 ps
5'e eşit bölünseydi       : 160 ps/aşama  →  hızlanma 5,00×
Gerçek periyot            : 200 ps (en yavaş aşama)  →  hızlanma 4,00×
Bir buyruk için toplam boş süre : 5 × 200 − 800 = 200 ps
```

Aşamalar dengesiz olduğu için bir `lw` buyruğu beş çevrim boyunca
toplam 200 ps boş bekliyor: `Reg read` ve `Reg write` aşamaları 100 ps
sürüyor ama 200 ps'lik birer çevrim tutuyor. İdeal bölünmeye göre
periyot 40 ps daha uzun.

Hocanın sözlü örneği aynı fikirde; temsilî sayılarla, bellek erişimi
300, ALU 200 birim sürüyorsa saat 300 birime göre ayarlanmak zorunda.

Bu, **dengeli aşama (balanced stage)** tasarımının neden bir mühendislik
hedefi olduğunu açıklıyor. Boru hattı derinliğini artırmak da tek
başına çare değil: aşama sayısı arttıkça hem yazmaç yükü hem de bir
sonraki bölümün konusu olan tehlikeler artıyor.

## 66.4 CPI = 1 neden gerçekleşmiyor?

Slaydın dördüncü notu:

> Teorik olarak boru hatlı bir işlemcide her saat vuruşunda bir buyruk
> tamamlanır (commit), yani CPI 1 olur. Pratikte bu imkânsızdır.

İki sebep veriliyor ve ikisi de sonraki bölümün konusu:

1. **Dallanmanın sonucu belli olmadan hangi buyruğun getirileceği kesin
   olarak bilinemez.** `beq` 1. çevrimde getiriliyor; atlayıp
   atlamayacağı (ve atlarsa nereye gideceği) ancak 3. çevrimde (EXE)
   belli oluyor; oysa bu arada 2. ve 3. çevrimlerde iki buyruğun daha
   getirilmiş olması gerekirdi.
2. **Bir buyruk, bir öncekinin yazmaç dosyasına yazacağı veriyi
   kullanacaksa**, ek bir önlem alınmadıkça önceki buyruğun bu değeri
   yazmasını beklemek zorunda.

Örnek:

```asm
add x5, x1, x2      # x5'i yazıyor
sub x6, x5, x3      # x5'i okumak istiyor
```

`add` sonucunu WB'de (5. çevrim) yazmaç dosyasına yazıyor, ama `sub`
DEC'te (3. çevrim) okumak istiyor. İki çevrim erken.

Bu tür durumların genel adı **hazard (tehlike)** ve Bölüm 67'nin
konusu.

## 66.5 Boru hattının bedeli: aşama yazmaçları

Aşama yazmaçları (boru hattı yazmaçları) slaytlarda ayrı bir başlık
değil, ama veriyolu şemalarında çizili (IF/ID, ID/EX, EX/MEM, MEM/WB
adlarıyla; ID = DEC). Gerekçeleri Bölüm 65.1'deki mantıktan çıkıyor: bir
buyruk aşamalardan ardışık çevrimlerde geçtiği ve her aşama aynı anda
başka bir buyrukla meşgul olduğu için, aşamaların arasına **boru hattı
yazmaçları** konmak zorunda.

Çok çevrimli tasarımda `IR`, `MDR`, `A`, `B`, `ALUOut` vardı
(Bölüm 65.1). Boru hattında durum daha ağır: her aşama sınırında bir
yazmaç takımı bulunur ve her takım, o anda o sınırdan geçen buyruğun
sonraki aşamalarda gereken verisini, DEC/EXE'den itibaren de denetim
sinyallerini tutar. IF/DEC, DEC/EXE, EXE/MEM ve
MEM/WB olmak üzere dört takım vardır; böylece farklı aşamalardaki
buyruklar birbirinin değerlerini ezmez.

Bu yazmaçlar iki maliyet getiriyor:

- **Alan:** dört sınır × her sınırdan geçen bütün sinyaller.
- **Zaman:** her aşamaya `T_cq + T_setup` ekleniyor. 66.2'deki
  tabloda bu yük ihmal edildi; Bölüm 65.5'teki hesapta ise
  90 ps'lik bu yükün ne kadar belirleyici olabildiği görülmüştü.

66.2'deki, tek buyruk için "boru hattı daha yavaş" sonucu (800 → 1.000 ps)
yalnızca aşama dengesizliğinden (66.3) geliyor; ikinci maliyet hesaba
katılırsa tek buyruğun süresi daha da uzar.

## 66.6 Üç mikromimarinin karşılaştırması

Buraya kadar ele alınan üç tasarım (Bölüm 64–66), aynı başarım
denkleminin üç farklı noktasında duruyor:

| | Periyot | CPI | Donanım | Denetim |
|---|---------|-----|---------|---------|
| **Tek çevrimli** | en yavaş **buyruk** (800 ps) | **1** | çok (2 bellek, 1 ALU + 2 toplayıcı) | kombinasyonel |
| **Çok çevrimli** | en yavaş **aşama** (200 ps) | 4,10 (Bölüm 65'teki buyruk karışımıyla) | en az (1 bellek, 1 ALU) | FSM |
| **Boru hatlı** | en yavaş **aşama** (200 ps) | **≈1** (tehlikeler hariç) | en çok: tek çevrimlinin birimleri + aşama yazmaçları | kombinasyonel çözme; sinyaller aşama yazmaçlarında taşınır + tehlike birimleri |

Periyotlar 66.2'deki tablodan gelir ve yazmaç yükünü içermez. Bölüm
65.5'teki 320 ps'lik çok çevrimli periyot ise Bölüm 64.5'in
gecikmeleriyle ve yazmaç yükü dahil hesaplanmıştır; bu yüzden tablodaki
200 ps ile doğrudan karşılaştırılmaz. Aynı yük boru hatlı periyoda da
eklenir (66.5).

Boru hattı, çok çevrimlinin kısa periyodunu alıp CPI'yı yaklaşık 1'e
indiriyor. Bölüm 47.7'deki denklemde tek çevrimliye göre saat periyodu,
çok çevrimliye göre CPI iyileşiyor; boru hattı iki tasarımın iyi
çarpanlarını bir araya getiriyor:

```
CPU zamanı = Buyruk sayısı × CPI × Saat periyodu
                              ≈1      200 ps
```

Modern işlemcilerin boru hattı kullanmasının sebebi bu. Bölüm 65.5'te
çok çevrimli tasarımın boru hattına öğretici bir geçiş sağladığı
söylenmişti; geçişin öbür ucu burası.

> **Çalıştırma sonucu.** Beş aşamalı boru hattı da kitap için Verilog'a
> çevrildi (`boru_hatti`). Birbirine bağımlı olmayan beş buyruk, 66.1'deki
> çizimde olduğu gibi 9 çevrimde (5 + 5 − 1) tamamlandı; aynı program tek
> çevrimli işlemcide 5, çok çevrimlide 20 çevrim sürdü.

Bir uyarıyla: tablodaki CPI ≈ 1 değeri **tehlikeler hesaba
katılmadan** geçerli. Gerçek değer daha yüksek olacak ve ne kadar
yüksek olacağı Bölüm 67'nin konusu.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 22. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture12.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
