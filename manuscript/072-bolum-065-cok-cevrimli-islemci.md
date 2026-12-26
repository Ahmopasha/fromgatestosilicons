# Bölüm 65 — Çok Çevrimli İşlemci

Bölüm 64.5 tek çevrimli tasarımın sorununu sayıyla gösterdi: periyot
en yavaş buyruğa (750 ps) kilitleniyor ve R-type buyruklar süresinin
%23'ünü boş bekliyor.

Çok çevrimli (multi-cycle) tasarımın fikri basit: **buyruğu
adımlara bölmek ve her adımı bir saat çevriminde yapmak.** Böylece periyot
en yavaş *buyruğa* değil, en yavaş *adıma* göre belirlenir.

Slaydın koyduğu çerçeve: her adım bir saat vuruşunda gerçekleşecek
ve bu gerçeklemede ele alınan RISC-V buyrukları (`lw`, `sw`, R-type,
`beq`) **3, 4 veya 5** çevrim sürecek.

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
| **IR** (Instruction Register, buyruk yazmacı) | Bellekten okunan 32 bitlik buyruk |
| **MDR** (Memory Data Register, bellek veri yazmacı) | Bellekten okunan veri (`lw` için) |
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

Tek çevrimli tasarımda "aynı çevrimde birlikte yapılacak işler için
ayrı donanım" gerekiyordu, çünkü her şey aynı çevrimde olmak zorundaydı. Çok çevrimli tasarımda ise
işler farklı çevrimlere yayıldığı için **aynı donanım birden çok kez
kullanılabiliyor.**

Hocanın sözlü olarak vurguladığı iki birleştirme:

**Tek bellek bloğu.** Tek çevrimli tasarımda aynı saat vuruşunda iki
kez belleğe gidilemediği için Instruction Memory ve Data Memory diye
iki ayrı blok konmuştu. Çok çevrimli tasarımda buyruk getirme
(1. adım) ve veri erişimi (4. adım) farklı çevrimlerde olduğundan
**tek bir bellek bloğu** ikisini de karşılıyor. Çok çevrimli
veriyolunda `IorD` (Instruction or Data) sinyali bellek adresini PC ile
`ALUOut` arasından seçer.

**Tek ALU.** Tek çevrimli tasarımda üç ayrı toplama birimi vardı
(Bölüm 63.5): ALU, PC+4 toplayıcısı, dallanma toplayıcısı. Çok
çevrimli tasarımda hepsi **aynı ALU'da** yapılıyor — farklı
çevrimlerde. `ALUSrcA` ALU'nun birinci girişini PC ile `A` arasından
seçer; ikinci girişi seçen `ALUSrcB`'nin üç seçeneği var (`B`, sabit
`4`, immediate).

Karşılaştırma:

| | Tek çevrimli | Çok çevrimli |
|---|---|---|
| Bellek bloğu | 2 (Instr + Data) | **1** |
| ALU / toplayıcı | 3 (ALU + 2 Add) | **1** |
| Ara yazmaç | yok | 5 (IR, MDR, A, B, ALUOut) |

Bellek bloğu ve toplayıcı sayısı azalır; buna karşılık ara yazmaçlar,
çoklayıcılar ve daha karmaşık bir denetim eklenir. Net alan kazancı
gerçeklemeye bağlıdır.

Çok çevrimli veriyolunda ayrıca yeni kontrol sinyalleri beliriyor:
`IRWrite` (IR ne zaman güncellensin), `PCWrite` ve `PCWriteCond` (PC
koşulsuz mu koşullu mu yazılsın), `PCSource`. `PCSource`, PC'ye ALU
çıkışının (PC + 4) mı yoksa `ALUOut`'taki dallanma hedefinin mi
yazılacağını seçer.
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
ALUOut <= PC + immediate;      // olası dallanma hedefi (PC için alttaki nota bkz.)
```

**Not:** RISC-V'te dallanma ofseti buyruğun kendi adresine eklenir. Oysa
PC 1. adımda PC + 4 olarak güncellenmiştir; satır yazıldığı gibi
uygulanırsa hedef 4 bayt ileri kayar. Bu nedenle gerçeklemede getirme
adımındaki PC değeri ayrı bir yazmaçta (ör. `OldPC <= PC;`) saklanır ve
`ALUOut <= OldPC + immediate;` hesaplanır. Slayttaki gösterim bu
ayrıntıyı atlar; bu, 65.1'deki beş ara yazmaca ek bir yazmaç ve
`ALUSrcA` çoklayıcısına üçüncü bir seçenek (`OldPC`) demektir. 65.2'deki
iki seçenekli anlatım slayttaki veriyoluna aittir. Kitap için yazılan
çok çevrimli işlemcide iki yazım da denendi: slayttaki satırla
dallanma, hedef buyruğu atlayıp bir sonrakine gitti; `OldPC` ile doğru
buyruğa gitti.

Üçüncü satır dikkate değer: buyruğun ne olduğu **henüz
bilinmiyorken** dallanma hedefi peşinen hesaplanıyor. Buyruk dallanma
çıkmazsa bu hesap boşa gider, ama ALU zaten o çevrimde başka bir işle
meşgul değil — yani ek çevrim ya da ek toplayıcı gerektirmez.

Bu, **spekülatif hesaplama** fikrinin en yalın biçimi. Bölüm 67'de
dallanma tahmini (branch prediction) işlenirken aynı mantığın çok
daha gelişmiş hâli ele alınır.

`IR[19:15]` ve `IR[24:20]` alan konumlarının Bölüm 58.1'deki
şemayla birebir uyuştuğuna dikkat: `rs1` ve `rs2`, bulundukları her
buyruk biçiminde aynı bitlerdedir; alanı içermeyen buyruklarda okunan
değer kullanılmaz. Buyruk daha çözülmeden yazmaç dosyasına adres
verilebilmesinin sebebi bu — RISC felsefesinin üçüncü maddesinin
(Bölüm 57.5) somut kazancı.

### 3. Adım — Execution / Address Computation / Branch Completion

Buraya kadar buyruktan bağımsız işler yapıldı. Bu adımda yollar
ayrışıyor:

| Buyruk | İşlem |
|--------|-------|
| `lw`, `sw` | `ALUOut <= A + immediate` (bellek adresi) |
| R-type | `ALUOut <= A op B` |
| `beq` | `if (A == B) PC <= ALUOut` |

`beq` satırındaki incelik slaytta özellikle vurgulanmış: `ALUOut`
yazmacına **bir önceki çevrimde** (2. adım) dallanma hedefi
(buyruğun adresi + immediate) yazılmıştı. Yani dallanma hedefi hazır bekliyor; bu adımda yalnızca
karşılaştırma yapılıp PC güncelleniyor.

Sonuç olarak **`beq` üçüncü adımda biter** — CPI = 3.

### 4. Adım — Memory Access / R-type Completion

| Buyruk | İşlem |
|--------|-------|
| `lw` | `MDR <= Memory[ALUOut]` |
| `sw` | `Memory[ALUOut] <= B` |
| R-type | `Reg[IR[11:7]] <= ALUOut` |

`lw` okuduğu değeri aynı çevrimde yazmaç dosyasına yazmaz; bellek okuma
ile yazmaca yazma tek adıma konsaydı o adım, dolayısıyla periyot
uzardı. Bu yüzden değer önce `MDR`'ye alınır ve bir sonraki çevrimde
yazılır.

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
açıklıyor: çok çevrimli gerçeklemede, mevcut buyruk biter bitmez
yenisi başlatılır. Yani boş adımlar diye bir şey yoktur — `beq`
üçüncü adımda bitince dördüncü ve beşinci adımlar beklenmez.

## 65.4 CPI hesabı

Slayttaki soru:

> Çok çevrimli bir işlemcide bir program derlendiğinde %20 load, %8
> store, %10 branch ve geri kalan %62 ALU (R-type) buyruklarından
> oluşuyor. Bu buyrukların saat çevrim sayıları sırasıyla 5, 4, 3 ve
> 4 ise bu program için CPI değeri nedir?

```
CPI = 0,20 × 5 + 0,08 × 4 + 0,10 × 3 + 0,62 × 4
    = 1,00   + 0,32   + 0,30   + 2,48
    = 4,10
```

Sonuç, slayttaki 4,10 cevabıyla aynıdır.

| Sınıf | Oran | Çevrim | Katkı |
|-------|------|--------|-------|
| load | %20 | 5 | 1,00 |
| store | %8 | 4 | 0,32 |
| branch | %10 | 3 | 0,30 |
| R-type | %62 | 4 | 2,48 |
| **Toplam** | %100 | | **4,10** |

Bu, Bölüm 47.8'deki CPI hesabının aynı kalıbı; farklı olan, çevrim
sayılarının artık **mikromimarinin bir tasarım kararı** olması.

Karşılaştırma için: Bölüm 61.6'daki dağılım kullanılsaydı CPI, `lw`
ile `sw`'nin payına göre **3,65 ile 4,01 arasında** çıkardı. Atlama
buyrukları (%2) hesaba katılmamıştır; veri transferlerinin (%35) tamamı
`sw` ise 3,65, tamamı `lw` ise 4,01 bulunur. Aralığın 4,10'un altında
kalması, o dağılımda 3 çevrimlik dallanmaların payının (%34'e karşı
%10) daha büyük olmasından gelir.

## 65.5 Peki gerçekten kazanç var mı?

Ders bu soruyu sormuyor; aşağıdaki hesap ve yorum bu kitabın
eklemesidir. Soruyu Bölüm 64.5'teki gecikme değerleriyle sormak mümkün,
sonuç da öğretici.

Çok çevrimli tasarımda periyot, **en yavaş tek adıma** göre
belirlenir. Her adım bir yazmaçla başlayıp bir yazmaçla bittiğine
göre, Bölüm 52.3'ün formülü geçerli:

```
T_period = T_cq + Mux + Mem_Read + T_setup
         =  40  + 30  +   200    +   50    = 320 ps
```

En yavaş bileşen bellek erişimidir (200 ps). Denetim mantığının
gecikmesi sayılmamıştır; gerçek periyot daha uzun olur. Bellek adresi
`IorD` çoklayıcısından geçer (30 ps); sonuç IR ya da MDR'ye yazıldığı
için setup süresi 50 ps'dir (60 ps yazmaç dosyasına aittir). Bellekten
okuyan adımlar (buyruk getirme ve `lw`'nin bellek okuması) bu nedenle en
uzun adımlardır; karşılaştırma için PC + 4 yolu
40 + 30 + 120 + 30 + 50 = 270 ps sürer.

| | Tek çevrimli | Çok çevrimli |
|---|---|---|
| Periyot | 750 ps | **320 ps** |
| f_max | 1,33 GHz | **3,13 GHz** |
| CPI | **1,00** | 4,10 |
| Buyruk başına süre | **750 ps** | 1.312 ps |

**Frekans 2,34 katına çıktı, ama buyruk başına süre %75 uzadı.**

Bu şaşırtıcı değil; nedenleri en açık biçimde `lw` örneğinde görülür:
`lw` tek çevrimli tasarımda 750 ps sürerken, çok çevrimli tasarımda 5 × 320 = 1.600 ps
sürüyor. 850 ps'lik farkın 350 ps'si yazmaç yükünden gelir
(`T_cq + T_setup` için 100 ps yerine 5 × 90 = 450 ps), 500 ps'si ise
eklenen çoklayıcıların (ör. `IorD`) gecikmesinden ve her adımın en uzun
adıma eşitlenmesinden gelir (650 ps mantık gecikmesi yerine
5 × 230 = 1.150 ps; 230 ps = 30 ps çoklayıcı + 200 ps bellek).

Çok çevrimli tasarım ne zaman kazanır? Adımların gecikmeleri birbirine
yakın, yazmaç yükü küçük ve buyrukların gerektirdiği toplam iş
birbirinden çok farklı olduğunda — örneğin seyrek kullanılan çok uzun
bir buyruk tek çevrimli periyodu uzatıyorsa. Bu sayılarla
kazanabilmesi için CPI'nın **2,34'ün altında** kalması gerekirdi.
Çok çevrimli tasarım lehine iyimser bir varsayımla, yani tek çevrimli
periyot 750 ps'de bırakılıp çok çevrimli periyotta yalnızca bellek
erişimi (200 ps) sayılsa bile sınır **3,75** olurdu; 4,10'luk CPI bunun
da üstündedir. En kısa buyruk bile 3 çevrim sürdüğü için 2,34 sınırına bu
tasarımda ulaşılamaz.

> **Bu karşılaştırmanın sınırı.** İki sayı kümesi dersin farklı
> örneklerinden geliyor: gecikme değerleri Bölüm 64.5'teki örnekten,
> %20/%8/%10/%62 dağılımı ise 65.4'teki sorudan. İkisi aynı örneğin
> parçası değil ve slaytlar bu karşılaştırmayı yapmıyor. Sonuç,
> seçilen gecikme değerlerine duyarlıdır.

> **O hâlde çok çevrimli tasarımın asıl faydası nedir?**
>
> **Birincisi alan.** 65.2'de görüldüğü gibi donanım paylaşımı alan
> tasarrufu sağlayabilir; gömülü bir sistemde bu belirleyici olabilir.
>
> **İkincisi boru hattına köprü.** Hoca, boru hattının (pipeline)
> modern işlemciler için önemini vurguluyor. Çok çevrimli tasarım,
> buyruğu aşamalara bölme ve ara sonuçları yazmaçta tutma fikrini
> tanıttığı için boru hattına öğretici bir geçiş sağlar; boru hattı tek
> çevrimli veriyolu aşamalara bölünerek de kurulabilir.
>
> Bölüm 66'da görüleceği gibi boru hattı, kısa periyodu 1'e yakın bir
> CPI ile birleştirir; buna karşılık donanım paylaşımı büyük ölçüde
> geri verilir.

## 65.6 Denetim artık bir FSM

Bölüm 64.3'te tek çevrimli denetimin **kombinasyonel** bir devre
olduğu, çünkü hangi aşamada olunduğunu izlemenin gerekmediği söylenmişti.

Çok çevrimli tasarımda ise bu gerekiyor. Bir buyruk üç ila beş çevrime
yayıldığı için denetim birimi hangi adımda olunduğunu **hatırlamak** zorundadır. Yani denetim artık bir **sonlu durum makinesidir**.

Bölüm 51.3'te Moore ve Mealy makineleri kurulmuştu; çok çevrimli
denetim birimi tam olarak o yapının bir örneği:

- **Durumlar** = fetch ve decode için birer ortak durum; sonraki
  adımlar Moore gerçeklemesinde buyruk tipine göre ayrı durumlara
  bölünür (ör. adres hesabı, R-type yürütme, dallanma, bellek okuma,
  bellek yazma). Durum sayısı adım sayısından fazladır.
- **Girişler** = buyruğun opcode'u
- **Çıkışlar** = kontrol sinyalleri (`IorD`, `IRWrite`, `ALUSrcA`,
  `ALUSrcB`, `PCWrite`, `PCWriteCond`, `PCSource`, …)

`Zero` ise FSM dışında, PC yazma izni mantığında
`PCWrite OR (PCWriteCond AND Zero)` biçiminde kullanılır.

Durum geçişleri buyruk tipine bağlı: fetch ve decode her buyrukta
ortak, sonra opcode'a göre farklı dallara ayrılıyor ve buyruk bitince
fetch durumuna dönülüyor.

Kitabın Bölüm 49–52'de kurduğu iki yapı taşı — yazmaç (Bölüm 50.4) ve FSM
(Bölüm 51.3) — çok çevrimli işlemcide birlikte kullanılıyor.

> **Çalıştırma sonucu.** 65.2–65.6'da anlatılan tasarım, tek bellek ve
> tek ALU ile, dokuz durumlu bir FSM olarak kitap için Verilog'a çevrildi
> (`cok_cevrim`). Bölüm 63.6'daki 300 rastgele programda yazmaçlar ve
> bellek yorumlayıcıyla aynı çıktı; çevrim sayıları da 65.3'teki 3, 4 ve
> 5'lik adımların toplamına eşitti. 65.4'teki karışımla yazılan 100
> buyrukluk program 410 çevrim sürdü: CPI = 4,10.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 21. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture11.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
