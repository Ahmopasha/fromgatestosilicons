# Bölüm 66 — Boru Hattı (Pipeline)

Bölüm 64 tek çevrimli tasarımın periyodunu en yavaş buyruğa
kilitlediğini gösterdi. Bölüm 65 buyruğu adımlara böldü ama CPI'ı
45.10'a çıkardı ve net kazanç sağlamadı.

Boru hattı, ikisinin iyi yanlarını birleştiriyor: **çok çevrimlinin
kısa periyodu, tek çevrimlinin CPI'ı.**

## 66.1 Fikir: aşamaları örtüştürmek

Slayt fikri çamaşır örneğiyle veriyor. Dört kişi (A, B, C, D)
çamaşırlarını yıkayacak; her iş dört adımdan oluşuyor: yıkama,
kurutma, katlama, dolaba koyma.

**Sırayla yapılırsa:** A'nın dört adımı biter, sonra B başlar. Dört
kişi akşam 6'dan gece 2'ye kadar sürüyor.

**Örtüştürülürse:** A yıkamayı bitirip kurutmaya geçtiğinde, çamaşır
makinesi boşalır ve B hemen yıkamaya başlayabilir. Dört kişi akşam
6'dan 9:30'a kadar bitiyor.

Kritik nokta şu: **hiçbir adım hızlanmadı.** A'nın işi yine aynı
sürede bitiyor. Değişen tek şey, boşta duran makinelerin
kullanılması.

Bunun işlemcideki karşılığı doğrudan Bölüm 65'in beş adımı:

```
IF (Instruction Fetch) → DEC (Decode) → EXE (Execute) → MEM (Memory) → WB (Writeback)
```

Beş aşama, beş farklı donanım kullanıyor. Öyleyse beş ayrı buyruk
aynı anda, farklı aşamalarda çalışabilir:

```
buyruk 1:  IF  DEC  EXE  MEM  WB
buyruk 2:      IF   DEC  EXE  MEM  WB
buyruk 3:           IF   DEC  EXE  MEM  WB
buyruk 4:                IF   DEC  EXE  MEM  WB
buyruk 5:                     IF   DEC  EXE  MEM  WB
```

Boru hattı dolduktan sonra **her saat çevriminde bir buyruk
tamamlanıyor** — CPI = 1.

## 66.2 Sayılarla: tek çevrimli vs boru hatlı

Slayt aşama sürelerini veriyor. Bu değerler Bölüm 64.5'tekilerden
farklı (daha yuvarlak, ders kitabı örneği), ama iç tutarlılığı var:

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

Slayttaki zaman çizelgesi üç `lw` buyruğunu iki mimaride
karşılaştırıyor:

```
Tek çevrimli:  |◄─ 800 ─►|◄─ 800 ─►|◄─ 800 ─►|      = 2400 ps

Boru hatlı:    IF  Reg ALU Mem Reg
                   IF  Reg ALU Mem Reg
                       IF  Reg ALU Mem Reg
               |◄────────── 1400 ps ──────────►|
```

Doğrulandı: `(5 + 3 − 1) × 200 = 1400 ps`, hızlanma **1.71 kat**.

### Hızlanma neden 42.71'de kalıyor?

Çünkü boru hattının **dolması** zaman alıyor. İlk buyruk beş aşamayı
da geçmek zorunda; kazanç ancak sonraki buyruklar örtüştüğünde
başlıyor.

Genel formül:

```
Boru hatlı süre = (aşama sayısı + buyruk sayısı − 1) × periyot
```

Buyruk sayısı arttıkça:

| Buyruk sayısı | Tek çevrimli | Boru hatlı | Hızlanma |
|---------------|--------------|------------|----------|
| 1 | 800 ps | 1000 ps | **0.80×** |
| 3 | 2 400 ps | 1 400 ps | 1.71× |
| 10 | 8 000 ps | 2 800 ps | 2.86× |
| 100 | 80 000 ps | 20 800 ps | 3.85× |
| 1 000 | 800 000 ps | 200 800 ps | 3.98× |
| → ∞ | | | **4.00×** |

İlk satır dikkat çekici: **tek buyruk için boru hattı daha yavaş.**
1000 ps'ye karşı 800 ps. Bu, hocanın sözlü olarak vurguladığı
noktanın sayısal kanıtı.

### Gecikme (latency) ve iş hacmi (throughput)

Slaydın birinci notu:

> Boru Hattı ile bir buyruğun tamamlanma süresi (**latency**) azalmaz,
> sistemin toplam başarımı (**throughput**) artar.

Hocanın sözlü olarak eklediği kısım daha da net: boru hattı tek bir
buyruğun süresini hızlandırmaz, hatta araya giren yazmaç gecikmeleri
yüzünden **biraz uzatır.** Kazanç, donanım bloklarının aynı anda
çalışmasından geliyor.

Yukarıdaki tablo bunun tam kanıtı: tek buyruk için 800 → 1000 ps
(latency kötüleşti), bin buyruk için 800 000 → 200 800 ps (throughput
4 kat iyileşti).

Hoca bu ayrımın sınavda çıkabileceğini de söylüyor ve beklediği cevabı
tarif ediyor: çamaşır (ya da yemekhane) örneğini verip latency ile
throughput farkını açıklamak.

## 66.3 Neden 5 kat değil?

Slaydın ikinci ve üçüncü notu bu soruyu ele alıyor.

**Teorik olarak** en iyi durumda başarım, aşama sayısı katı kadar
artar. Slaydın örneği: 1 ms süren bir program 5 aşamalı boru hattıyla
en iyi durumda 200 µs, 10 aşamalıyla 100 µs sürer. Bunun için saat
periyodunun **eşit bölünebilmesi** gerekir.

**Pratikte** bu neredeyse imkânsız, çünkü buyruğun veriyolunda geçtiği
aşamaları eşit süreli adımlara bölmek mümkün değil. Bu durumda saat
frekansı **en yavaş adıma** göre belirlenir.

Yukarıdaki tablo bunu sayıyla gösteriyor:

```
Aşamaların toplamı        : 800 ps
5'e eşit bölünseydi       : 160 ps/aşama  →  hızlanma 5.00×
Gerçek periyot            : 200 ps (en yavaş aşama)  →  hızlanma 4.00×
Her çevrimde israf        : 5 × 200 − 800 = 200 ps
```

Aşamalar dengesiz olduğu için her çevrimde 200 ps boşa gidiyor —
`Reg read` aşaması 100 ps sürüyor ama 200 ps'lik bir çevrim tutuyor.

Hocanın sözlü örneği aynı fikirde: bellek erişimi 300 ns, ALU 200 ns
sürüyorsa saat 300 ns'ye göre ayarlanmak zorunda.

Bu, **dengeli aşama (balanced stage)** tasarımının neden bir mühendislik
hedefi olduğunu açıklıyor. Boru hattı derinliğini artırmak da tek
başına çare değil: aşama sayısı arttıkça hem yazmaç yükü hem de bir
sonraki bölümün konusu olan tehlikeler artıyor.

## 66.4 CPI = 1 neden gerçekleşmiyor?

Slaydın dördüncü notu:

> Teorik olarak boru hatlı bir işlemcide her saat vuruşunda bir buyruk
> tamamlanır (commit), yani CPI 1 olur. Pratikte bu imkânsızdır.

İki sebep veriliyor ve ikisi de sonraki bölümün konusu:

1. **Dallanma buyruğu tamamlanmadan sonraki buyruk getirilemez.**
   `beq`'in nereye atlayacağı ancak EXE aşamasında belli oluyor, ama
   IF aşaması iki çevrim önce bir buyruk çekmiş olmalıydı.
2. **Bir buyruk, bir öncekinin yazmaç dosyasına yazacağı veriyi
   kullanacaksa**, o buyruğun WB aşamasının bitmesini beklemek zorunda.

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

Slaytlarda açıkça yazmıyor ama şemalardan ve Bölüm 65.2'deki
mantıktan çıkıyor: aşamalar farklı çevrimlerde çalıştığı için,
aralarına **boru hattı yazmaçları** konmak zorunda.

Çok çevrimli tasarımda `IR`, `MDR`, `A`, `B`, `ALUOut` vardı
(Bölüm 65.2). Boru hattında durum daha ağır: her aşama sınırında
**o anda boru hattında bulunan her buyruk için ayrı** bir yazmaç
takımı gerekiyor — IF/DEC, DEC/EXE, EXE/MEM, MEM/WB olmak üzere dört
sınır.

Bu yazmaçlar iki maliyet getiriyor:

- **Alan:** dört sınır × her sınırdan geçen bütün sinyaller.
- **Zaman:** her aşamaya `T_cq + T_setup` ekleniyor. 66.2'deki
  tabloda bu yük ihmal edildi; Bölüm 65.5'teki hesapta ise
  100 ps'lik bu yükün ne kadar belirleyici olabildiği görülmüştü.

İkinci maliyet, 66.2'deki "tek buyruk için boru hattı daha yavaş"
sonucunun asıl sebebi.

## 66.6 Üç mimarinin karşılaştırması

Bölüm 63–67'nin buraya kadarki üç tasarımı, aynı başarım denkleminin üç
farklı noktasında duruyor:

| | Periyot | CPI | Donanım | Denetim |
|---|---------|-----|---------|---------|
| **Tek çevrimli** | en yavaş **buyruk** (800 ps) | **1** | en çok (2 bellek, 3 toplayıcı) | kombinasyonel |
| **Çok çevrimli** | en yavaş **aşama** (200 ps) | 4.10 | en az (1 bellek, 1 ALU) | FSM |
| **Boru hatlı** | en yavaş **aşama** (200 ps) | **≈1** (tehlikeler hariç) | orta + aşama yazmaçları | kombinasyonel + tehlike birimleri |

Boru hattı, çok çevrimlinin kısa periyodunu alıp CPI'ı tekrar 1'e
indiriyor. Bölüm 47.7'deki denklemin üç çarpanından ikisi birden
iyileşiyor:

```
CPU zamanı = Buyruk sayısı × CPI × Saat periyodu
                              ≈1      200 ps
```

Modern işlemcilerin boru hattı kullanmasının sebebi bu. Bölüm 65.5'te
"çok çevrimli tasarım boru hattına köprüdür" denmişti; köprünün öbür
ucu burası.

Bir uyarıyla: tablodaki CPI ≈ 1 değeri **tehlikeler hesaba
katılmadan** geçerli. Gerçek değer daha yüksek olacak ve ne kadar
yüksek olacağı Bölüm 67'nin konusu.

---

**Bölüm 66 kaynak notu**

- **66.1** — `lecture12.pdf` s.5-6 (görsel olarak okundu). Çamaşır
  örneği Patterson-Hennessy'nin klasik şeklidir. Hoca videoda aynı
  fikri yemekhane/tabldot sırası analojisiyle de anlatıyor.
- **66.2** — s.7-8 (görsel olarak okundu). Aşama süreleri tablosu ve
  üç `lw` buyruğunun zaman çizelgesi slayttadır. **Hızlanma
  hesapları, buyruk sayısına göre hızlanma tablosu ve 4.00× limiti
  bu kitapta hesaplanmıştır**; slaytlar yalnızca üç buyrukluk örneği
  gösteriyor. "Tek buyruk için boru hattı daha yavaş" sonucu bu
  kitabın eklemesidir.
- **66.3** — s.9, madde 2 ve 3. 1 ms → 200 µs / 100 µs örneği
  slayttadır. Dengesizlik israfı hesabı (160 ps ideal vs 200 ps
  gerçek, çevrim başına 200 ps kayıp) bu kitapta yapılmıştır. Bellek
  300 ns / ALU 200 ns örneği **hocanın sözlü anlatımından**.
- **66.4** — s.9, madde 1 ve 4. Latency/throughput ayrımı ve CPI = 1'in
  neden gerçekleşmediği slayttadır. Sınavda çıkabileceği uyarısı
  **hocanın sözlü anlatımından**.
- **66.5** — Boru hattı yazmaçlarının maliyeti **bu kitabın
  eklemesidir**; slaytlarda ayrı bir başlık olarak geçmiyor,
  Bölüm 65.2 ve 65.5'teki mantığın devamıdır.
- **66.6** — Üç mimarinin karşılaştırma tablosu bu kitabın
  düzenlemesidir.
- **Kod durumu:** Depoda kod **yok** (—).

---
