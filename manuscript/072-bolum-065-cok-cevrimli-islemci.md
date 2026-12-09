# Bölüm 65 — Çok Çevrimli İşlemci

Bölüm 64.5 tek çevrimli tasarımın sorununu sayıyla gösterdi: periyot
en yavaş buyruğa (750 ps) kilitleniyor ve R-type buyruklar süresinin
%27'sini boş bekliyor.

Çok çevrimli (multi-cycle) tasarımın fikri basit: **buyruğu
adımlara böl, her adımı bir saat çevriminde yap.** Böylece periyot
en yavaş *buyruğa* değil, en yavaş *adıma* göre belirlenir.

Slaydın koyduğu çerçeve: her adım bir saat vuruşunda gerçekleşecek
ve RISC-V ISA'da buyruklar için **CPI 3, 4 veya 5** olabilecek.

## 65.1 Yeni bileşen: ara yazmaçlar

Tek çevrimli tasarımda bir buyruğun bütün işi tek çevrimde bittiği
için ara sonuçlar hiçbir yerde saklanmıyordu; sinyaller kombinasyonel
olarak akıp gidiyordu.

Çok çevrimli tasarımda durum değişiyor. Bir adımın sonucu, bir sonraki
saat çevriminde kullanılacaksa **saklanmak zorunda** — çünkü aradaki
saat kenarında kombinasyonel yollar yeni değerler taşımaya başlar.

Slayttaki şemada bu amaçla eklenen yazmaçlar:

| Yazmaç | Ne tutar |
|--------|----------|
| **IR** (Instruction Yazmaç) | Bellekten okunan 32 bitlik buyruk |
| **MDR** (Memory Data Yazmaç) | Veri belleğinden okunan değer |
| **A** | Yazmaç dosyasından okunan birinci operand |
| **B** | Yazmaç dosyasından okunan ikinci operand |
| **ALUOut** | ALU'nun ürettiği sonuç |

Hocanın bu maliyeti sözlü olarak bir ödünleşim (trade-off) olarak
sunması yerinde: aşamalar farklı saat vuruşlarında çalıştığı için,
bir önceki aşamanın sonucunu kaybetmemek adına aralara mecburen
saklama yazmaçları ekleniyor.

Bu yazmaçlar Bölüm 50.4'teki `register` modülünün ta kendisi —
kitapta kurulan yapı taşının işlemci ölçeğinde kullanımı.

## 65.2 Kazanç: donanım paylaşımı

Ara yazmaçların bedeli ödendikten sonra kazanç geliyor ve Bölüm 63.4'te kurulan ilkeyi tersine çeviriyor.

Tek çevrimli tasarımda "her iş için ayrı donanım" gerekiyordu, çünkü
her şey aynı çevrimde olmak zorundaydı. Çok çevrimli tasarımda ise
işler farklı çevrimlere yayıldığı için **aynı donanım birden çok kez
kullanılabiliyor.**

Hocanın sözlü olarak vurguladığı iki birleştirme:

**Tek bellek bloğu.** Tek çevrimli tasarımda aynı saat vuruşunda iki
kez belleğe gidilemediği için Instruction Memory ve Data Memory diye
iki ayrı blok konmuştu. Çok çevrimli tasarımda buyruk getirme
(1. adım) ve veri erişimi (4. adım) farklı çevrimlerde olduğundan
**tek bir bellek bloğu** ikisini de karşılıyor. Şemada bunu `IorD`
(Instruction or Data) sinyali seçiyor.

**Tek ALU.** Tek çevrimli tasarımda üç ayrı toplama birimi vardı
(Bölüm 63.5): ALU, PC+4 toplayıcısı, dallanma toplayıcısı. Çok
çevrimli tasarımda hepsi **aynı ALU'da** yapılıyor — farklı
çevrimlerde. Şemada ALU'nun girişlerini `ALUSrcA` ve `ALUSrcB`
çoklayıcıları seçiyor; `ALUSrcB`'nin üç seçeneği var (`B`, sabit `4`,
immediate).

Karşılaştırma:

| | Tek çevrimli | Çok çevrimli |
|---|---|---|
| Bellek bloğu | 2 (Instr + Data) | **1** |
| ALU / toplayıcı | 3 (ALU + 2 Add) | **1** |
| Ara yazmaç | yok | 5 (IR, MDR, A, B, ALUOut) |

Beş büyük birim ikiye iniyor. Hocanın ifadesiyle bu, silikon alanı
israfını devasa oranda azaltıyor.

Şemada ayrıca yeni kontrol sinyalleri beliriyor: `IRWrite` (IR ne
zaman güncellensin), `PCWrite` ve `PCWriteCond` (PC koşulsuz mu
koşullu mu yazılsın), `PCSource` (PC'ye hangi değer gitsin).
`PCWriteCond`, `Zero` ile AND'lenerek koşullu dallanmayı gerçekliyor —
Bölüm 63.6'daki `PCSrc = Branch AND Zero` ilişkisinin çok çevrimli
karşılığı.

## 65.3 Beş yürütme adımı

Slaytlar buyruk yürütmeyi beş adıma bölüyor ve her adımı RTL
notasyonuyla veriyor. İlk iki adım **buyruk tipinden bağımsızdır**;
sonrasında yollar ayrışır.

### 1. Adım — Instruction Fetch

Bellekten 32 bitlik buyruk okunur ve bir sonraki buyruğun adresi
hesaplanır.

```
IR <= Memory[PC];
PC <= PC + 4;
```

İkisi aynı çevrimde oluyor: bellek `PC` adresiyle okunurken ALU aynı
anda `PC + 4` hesaplıyor. Bölüm 63.4'te ayrı bir toplayıcı gerektiren
iş, burada ALU'nun boş anını kullanıyor.

### 2. Adım — Instruction Decode and Register Fetch

Birinci adımda hangi buyruğun geldiği henüz bilinmiyor; bunun
anlaşılması için buyruk alanlarının (`opcode`, `funct3`, `funct7`)
çözülmesi gerekiyor. Aynı çevrimde yazmaç dosyasından okuma da
yapılıyor.

```
A      <= Reg[IR[19:15]];      // rs1
B      <= Reg[IR[24:20]];      // rs2
ALUOut <= PC + immediate;      // olası dallanma hedefi
```

Üçüncü satır dikkate değer: buyruğun ne olduğu **henüz
bilinmiyorken** dallanma hedefi peşinen hesaplanıyor. Buyruk dallanma
çıkmazsa bu hesap boşa gider, ama ALU zaten o çevrimde başka bir işle
meşgul değil — yani bedava.

Bu, **spekülatif hesaplama** fikrinin en yalın biçimi. Bölüm 67'de
dallanma tahmini (branch prediction) işlenirken aynı mantığın çok
daha gelişmiş hâlini göreceğiz.

`IR[19:15]` ve `IR[24:20]` alan konumlarının Bölüm 58.1'deki
şemayla birebir uyuştuğuna dikkat: `rs1` ve `rs2` her buyruk tipinde
aynı bitlerde. Buyruk daha çözülmeden yazmaç dosyasına adres
verilebilmesinin sebebi bu — RISC felsefesinin üçüncü maddesinin
(Bölüm 57.6) somut kazancı.

### 3. Adım — Execution / Address Computation / Branch Completion

Buraya kadar buyruktan bağımsız işler yapıldı. Bu adımda yollar
ayrışıyor:

| Buyruk | İşlem |
|--------|-------|
| `lw`, `sw` | `ALUOut <= A + immediate` (bellek adresi) |
| R-type | `ALUOut <= A op B` |
| `beq` | `if (A == B) PC <= ALUOut` |

`beq` satırındaki incelik slaytta özellikle vurgulanmış: `ALUOut`
yazmacında **bir önceki çevrimde** (2. adım) `PC + immediate` değeri
yazılmıştı. Yani dallanma hedefi hazır bekliyor; bu adımda yalnızca
karşılaştırma yapılıp PC güncelleniyor.

Sonuç olarak **`beq` üçüncü adımda biter** — CPI = 3.

### 4. Adım — Memory Access / R-type Completion

| Buyruk | İşlem |
|--------|-------|
| `lw` | `MDR <= Memory[ALUOut]` |
| `sw` | `Memory[ALUOut] <= B` |
| R-type | `Reg[IR[11:7]] <= ALUOut` |

`lw` okuduğu değeri doğrudan yazmaca yazamıyor; önce `MDR`'ye
alıyor ki bir sonraki çevrimde kullanılabilsin.

**R-type ve `sw` dördüncü adımda biter** — CPI = 4.

### 5. Adım — Memory Read Completion

Bu adıma yalnızca `lw` gelir:

```
Reg[IR[11:7]] <= MDR;
```

**`lw` beşinci adımda biter** — CPI = 5.

### Özet

| Buyruk | Adım sayısı |
|--------|------------|
| `beq` | 3 |
| R-type, `sw` | 4 |
| `lw` | 5 |

Slaydın altındaki Patterson-Hennessy notu önemli bir noktayı
açıklıyor: çok çevrimli gerçeklenmede, mevcut buyruk biter bitmez
yenisi başlatılır. Yani boş adımlar diye bir şey yoktur — `beq`
üçüncü adımda bitince dördüncü ve beşinci adımlar beklenmez.

## 65.4 CPI hesabı

Slayttaki soru:

> Çok çevrimli bir işlemcide bir program derlendiğinde %20 load, %8
> store, %10 branch ve geri kalan %62 ALU (R-type) buyruklarından
> oluşuyor. Bu buyrukların saat çevrim sayıları sırasıyla 5, 4, 3 ve
> 4 ise bu program için CPI değeri nedir?

```
CPI = 0.20 × 5 + 0.08 × 4 + 0.10 × 3 + 0.62 × 4
    = 1.00   + 0.32   + 0.30   + 2.48
    = 4.10
```

Doğrulandı.

| Sınıf | Oran | Çevrim | Katkı |
|-------|------|--------|-------|
| load | %20 | 5 | 1.00 |
| store | %8 | 4 | 0.32 |
| branch | %10 | 3 | 0.30 |
| R-type | %62 | 4 | 2.48 |
| **Toplam** | %100 | | **45.10** |

Bu, Bölüm 47.8'deki CPI hesabının aynı kalıbı; farklı olan, çevrim
sayılarının artık **mikromimarinin bir tasarım kararı** olması.

Karşılaştırma için: Bölüm 61.6'daki gerçek buyruk dağılımı
kullanılsaydı CPI **44.87** çıkardı. Slayttaki örnek dağılım biraz
daha ALU ağırlıklı, ama sonuç aynı mertebede.

## 65.5 Peki gerçekten kazandık mı?

Ders bu soruyu sormuyor, ama Bölüm 64.5'teki gecikme değerleriyle
sormak mümkün. Sonuç öğretici.

Çok çevrimli tasarımda periyot, **en yavaş tek adıma** göre
belirlenir. Her adım bir yazmaçla başlayıp bir yazmaçla bittiğine
göre, Bölüm 52.3'ün formülü geçerli:

```
T_period = T_cq + (en yavaş adım bileşeni) + T_setup
         =  40  +          200             +   60    = 300 ps
```

En yavaş adım bileşeni bellek erişimi (200 ps).

| | Tek çevrimli | Çok çevrimli |
|---|---|---|
| Periyot | 750 ps | **300 ps** |
| f_max | 1.33 GHz | **3.33 GHz** |
| CPI | **42.00** | 4.10 |
| Buyruk başına süre | **750 ps** | 1230 ps |

**Frekans 2.5 kat arttı, ama buyruk başına süre %64 kötüleşti.**

Bu şaşırtıcı değil, sebebi hesapta görünüyor: `lw` tek çevrimli
tasarımda 750 ps sürerken, çok çevrimli tasarımda 5 × 300 = 1500 ps
sürüyor. Adımlara bölmenin bedeli, her adıma eklenen
`T_cq + T_setup = 100 ps`'lik yazmaç yükü. Beş adım için bu
500 ps ek maliyet demek.

Çok çevrimli tasarım ne zaman kazanır? Bileşen gecikmeleri çok daha
dengesiz olduğunda — örneğin bellek erişimi diğer her şeyden çok daha
yavaşsa. Klasik ders kitabı örneklerinde durum böyledir. Bu sayılarla
kazanabilmesi için CPI'ın **43.50'nin altında** kalması gerekirdi;
ara yazmaç yükü sayılmasa bile (periyot 200 ps) sınır **44.75**
olurdu.

> **Bu karşılaştırmanın sınırı.** İki sayı kümesi farklı
> slaytlardan geliyor: 750 ps'lik gecikme dökümü `lecture11.pdf`
> s.10'dan, %20/%8/%10/%62 dağılımı ise s.19'dan. İkisi aynı örneğin
> parçası değil ve slaytlar bu karşılaştırmayı yapmıyor. Sonuç,
> seçilen gecikme değerlerine duyarlıdır.

> **O hâlde çok çevrimli tasarımın asıl faydası nedir?**
>
> **Birincisi alan.** 65.2'de görüldüğü gibi beş büyük birim ikiye
> iniyor. Gömülü bir sistemde bu belirleyici olabilir.
>
> **İkincisi, ve asıl önemlisi: boru hattına köprü.** Hocanın sözlü
> vurgusu tam bu: modern işlemcilerin asıl sırrı boru hattı
> (pipeline) mimarisidir, ama tek çevrimli tasarımdan doğrudan boru
> hattına geçmek mümkün değildir. Boru hattı kurabilmek için
> buyrukların önce **aşamalara bölünmüş olması** gerekir. Çok çevrimli
> tasarım, o bölmeyi yapan adımdır.
>
> Bölüm 66'da göreceğimiz gibi boru hattı, çok çevrimli tasarımın
> kısa periyodunu korurken CPI'ı tekrar 1'e yaklaştırır — yani iki
> mimarinin iyi yanlarını birleştirir.

Bu hesap ve yorum bu kitabın eklemesidir; ders bu karşılaştırmayı
yapmıyor.

## 65.6 Denetim artık bir FSM

Bölüm 64.3'te tek çevrimli denetimin **kombinasyonel** bir devre
olduğu, çünkü "hangi aşamadayız" sorusunun bulunmadığı söylenmişti.

Çok çevrimli tasarımda o soru var. Aynı buyruk beş çevrime yayıldığına
göre, denetim biriminin hangi adımda olunduğunu **hatırlaması**
gerekiyor. Yani denetim artık bir **sonlu durum makinesidir**.

Bölüm 51.3'te Moore ve Mealy makinelerini kurmuştuk; çok çevrimli
denetim birimi tam olarak o yapının bir örneği:

- **Durumlar** = yürütme adımları (fetch, decode, execute, memory,
  write-back)
- **Girişler** = buyruğun opcode'u ve `Zero` sinyali
- **Çıkışlar** = kontrol sinyalleri (`IorD`, `IRWrite`, `ALUSrcA`,
  `ALUSrcB`, `PCWrite`, `PCWriteCond`, `PCSource`, …)

Durum geçişleri buyruk tipine bağlı: fetch ve decode her buyrukta
ortak, sonra opcode'a göre farklı dallara ayrılıyor ve buyruk bitince
fetch durumuna dönülüyor.

Kitabın Bölüm 48–52'de kurduğu iki yapı taşı — yazmaç (Bölüm 50.4) ve FSM
(Bölüm 51.3) — çok çevrimli işlemcide birlikte kullanılıyor.

---

**Bölüm 65 kaynak notu**

- **24.1-24.2** — `lecture11.pdf` s.12-13 (s.13 görsel olarak
  okundu; Patterson-Hennessy Şekil e4.5.4). Ara yazmaçlar ve kontrol
  sinyalleri şemadan okunmuştur. Donanım paylaşımı vurgusu ve ara
  yazmaç maliyeti **hocanın sözlü anlatımından**; karşılaştırma
  tablosu bu kitabın düzenlemesidir.
- **65.3** — s.14-18 (s.18 görsel olarak okundu; Şekil e4.5.6).
  Beş adımın tamamı ve RTL ifadeleri slayttadır. Spekülatif dallanma
  hedefi hesabı yorumu ve `rs1`/`rs2` alan konumlarının Bölüm 57.6
  ile bağlantısı bu kitabın eklemesidir.
- **65.4** — s.19. Soru ve `4.10` cevabı slayttadır; hesap bu kitapta
  yeniden yapılmıştır.
- **65.5** — **Tamamen bu kitabın eklemesidir.** Ders bu
  karşılaştırmayı yapmıyor. Periyot hesabı Bölüm 52.3'ün formülüyle,
  gecikme değerleri Bölüm 64.5'ten (yani `lecture11.pdf` s.10)
  alınmıştır. "Boru hattına köprü" gerekçesi **hocanın sözlü
  anlatımından**.
- **65.6** — Denetimin FSM'ye dönüştüğü tespiti bu kitabın
  eklemesidir; slaytlarda çok çevrimli denetim FSM'i ayrıca
  çizilmemiştir.
- **Kod durumu:** Depoda kod **yok** (—).

---
