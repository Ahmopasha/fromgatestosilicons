# Bölüm 64 — Tek Çevrimli İşlemci: Denetim Birimi ve Başarım

Bölüm 63'te veriyolu kuruldu ve içine altı kontrol sinyali kondu:
`ALUSrc`, `MemtoReg`, `RegWrite`, `MemRead`, `MemWrite`, `PCSrc`.
Bu bölüm o sinyallerin **nereden geldiğini** kuruyor — yani Bölüm 57.3'teki tablonun donanımını.

## 64.1 Kontrol sinyalleri ne yapar?

Slayttaki tablo, her sinyalin iki durumunu tanımlıyor:

| Sinyal | Pasifken (0) | Aktifken (1) |
|--------|--------------|--------------|
| `RegWrite` | Hiçbir şey | Write register girişindeki yazmaca, Write data girişindeki değer yazılır |
| `ALUSrc` | ALU'nun ikinci operandı Read data 2'den gelir | ALU'nun ikinci operandı buyruğun işaret genişletilmiş 12 bitidir |
| `PCSrc` | PC, `PC+4` hesaplayan toplayıcının çıkışıyla değiştirilir | PC, dallanma hedefini hesaplayan toplayıcının çıkışıyla değiştirilir |
| `MemRead` | Hiçbir şey | Adres girişinin gösterdiği bellek içeriği Read data çıkışına konur |
| `MemWrite` | Hiçbir şey | Adres girişinin gösterdiği bellek içeriği, Write data girişindeki değerle değiştirilir |
| `MemtoReg` | Yazmaca yazılacak değer **ALU'dan** gelir | Yazmaca yazılacak değer **veri belleğinden** gelir |

Üç sinyalin "pasifken hiçbir şey" olması önemli: `RegWrite`,
`MemRead` ve `MemWrite` **yazma/okuma izinleridir.** Diğer üçü ise
çoklayıcı seçimleridir — pasif hâlleri de bir anlam taşır.

Bu ayrım, Bölüm 63.6'daki üç mux ile tam örtüşüyor: `ALUSrc`,
`MemtoReg` ve `PCSrc` mux seçimleri, kalan üçü izin sinyalleri.

## 64.2 Denetim tablosu

Slayt, dört buyruk sınıfı için sinyallerin alacağı değerleri tablo
hâlinde veriyor:

| Buyruk | `ALUSrc` | `MemtoReg` | `RegWrite` | `MemRead` | `MemWrite` | `Branch` | `ALUOp1` | `ALUOp0` |
|--------|----------|------------|------------|-----------|------------|----------|----------|----------|
| R-format | 0 | 0 | 1 | 0 | 0 | 0 | 1 | 0 |
| `lw` | 1 | 1 | 1 | 1 | 0 | 0 | 0 | 0 |
| `sw` | 1 | **X** | 0 | 0 | 1 | 0 | 0 | 0 |
| `beq` | 0 | **X** | 0 | 0 | 0 | 1 | 0 | 1 |

Tablodaki her satır Bölüm 63.5'teki veriyolu anlatımının doğrudan
sonucu. Birkaç satırı okuyalım:

**R-format:** `ALUSrc=0` çünkü ikinci operand `rs2`'den geliyor,
immediate'den değil. `MemtoReg=0` çünkü yazılacak değer ALU'dan
geliyor. `RegWrite=1` çünkü sonuç `rd`'ye yazılıyor. Belleğe
dokunulmuyor, dallanma yok.

**`lw`:** `ALUSrc=1` (adres hesabı için immediate gerekiyor),
`MemRead=1` (bellekten okuyoruz), `MemtoReg=1` (okunan değer yazmaca
gidiyor), `RegWrite=1`.

**`sw`:** `ALUSrc=1` (yine adres hesabı), `MemWrite=1`, ama
`RegWrite=0` — hiçbir yazmaca yazmıyor.

**`beq`:** `Branch=1`, geri kalan izinlerin hepsi 0.

### `X` işaretinin anlamı

`sw` ve `beq` satırlarındaki `MemtoReg` değeri `X` yazılmış —
**don't care**, yani "fark etmez".

Sebebi mantıklı: `MemtoReg`, yazmaca hangi değerin yazılacağını seçen
mux'u kontrol eder. Ama bu iki buyrukta `RegWrite = 0`, yani zaten
hiçbir yazmaca yazılmıyor. Mux ne seçerse seçsin sonuç değişmez.

Bunun pratik faydası sentez tarafında: `X` değerleri, denetim
mantığını kuran devrenin sadeleştirilmesine izin verir. Sentez aracı
`X` yerine hangisi daha az kapı gerektiriyorsa onu koyabilir.

## 64.3 Denetim birimi bir kombinasyonel devredir

İkinci tablo, denetim birimini bir doğruluk tablosu olarak veriyor:
girişler buyruğun `I[6:0]` bitleri, çıkışlar sekiz kontrol sinyali.

| Giriş/Çıkış | Sinyal | R-format | `lw` | `sw` | `beq` |
|-------------|--------|----------|------|------|-------|
| **Girişler** | `I[6]` | 0 | 0 | 0 | 1 |
| | `I[5]` | 1 | 0 | 1 | 1 |
| | `I[4]` | 1 | 0 | 0 | 0 |
| | `I[3]` | 0 | 0 | 0 | 0 |
| | `I[2]` | 0 | 0 | 0 | 0 |
| | `I[1]` | 1 | 1 | 1 | 1 |
| | `I[0]` | 1 | 1 | 1 | 1 |
| **Çıkışlar** | `ALUSrc` | 0 | 1 | 1 | 0 |
| | `MemtoReg` | 0 | 1 | X | X |
| | `RegWrite` | 1 | 1 | 0 | 0 |
| | `MemRead` | 0 | 1 | 0 | 0 |
| | `MemWrite` | 0 | 0 | 1 | 0 |
| | `Branch` | 0 | 0 | 0 | 1 |
| | `ALUOp1` | 1 | 0 | 0 | 0 |
| | `ALUOp0` | 0 | 0 | 0 | 1 |

**Giriş satırları gerçek RISC-V opcode'larıdır.** Bu kitapta
doğrulandı:

| Buyruk | Tablodaki `I[6:0]` | Bölüm 58'deki gerçek opcode | |
|--------|-------------------|----------------------------|---|
| R-format | `0110011` | `0110011` | ✔ |
| `lw` | `0000011` | `0000011` | ✔ |
| `sw` | `0100011` | `0100011` | ✔ |
| `beq` | `1100011` | `1100011` | ✔ |

Dördü de tutuyor. Bölüm 58.2 ve 59.3'teki kodlama tabloları ile bu
denetim tablosu arasındaki zincir kapanıyor: assembler'ın ürettiği
opcode bitleri, doğrudan denetim biriminin girişleri.

Ve buradan çıkan asıl sonuç şu: **denetim birimi, yedi girişli
sekiz çıkışlı bir kombinasyonel devredir.** Hafızası yoktur, durumu
yoktur; buyruğun opcode'unu görür ve kontrol sinyallerini üretir.
Bölüm 49'da Bool fonksiyonlarından devre kurmayı öğrenmiştik — denetim
birimi tam olarak o işin bir örneği, sadece daha büyük ölçekte.

Tek çevrimli tasarımda denetimin FSM olmamasının sebebi budur:
her buyruk tek çevrimde bittiği için "hangi aşamadayız" diye bir
soru yok. Bölüm 65'te çok çevrimli tasarıma geçildiğinde denetim
birimi bir **FSM'ye dönüşecek** (Bölüm 51.3) — çünkü orada aynı
buyruk birden çok çevrime yayılacak ve hangi adımda olunduğunun
takip edilmesi gerekecek.

## 64.4 ALU denetimi: iki kademeli çözme

Denetim tablosundaki `ALUOp1` ve `ALUOp0`, doğrudan bir kontrol
sinyali değil; ALU'ya ne yapacağını söyleyen **ikinci bir denetim
biriminin** girişi.

Neden iki kademe? Slaydın gerekçesi:

> `beq`, `lw` ve `sw` opcode'dan anlaşılıyor.
> `add`, `sub`, `or` ve `and` için `funct3` ve `funct7`'ye bakılması
> lazım.
> `or` ve `and` `funct3`'ten ayrışıyor.
> `add` ve `sub` ise `funct3` ve `funct7`'den ayrışıyor.

Bu, Bölüm 58.2'deki bulgunun donanımdaki karşılığı. Orada on R-type
buyruğun hepsinin aynı opcode'u (`0110011`) paylaştığını,
`funct3`'ün onları ayırdığını, `add`/`sub` ve `srl`/`sra`
çiftlerini ise `funct7`'nin tek bir bitinin ayırdığını bulmuştuk.

Sonuç: opcode tek başına ALU işlemini belirleyemez. İki kademeli
çözüm şöyle çalışıyor:

| `ALUOp` | Anlamı |
|---------|--------|
| `00` | Her zaman **toplama** (adres hesabı — `lw`, `sw`) |
| `01` | Her zaman **çıkarma** (eşitlik kontrolü — `beq`) |
| `10` | **`funct3`/`funct7`'ye bak** (R-type) |

Ana denetim birimi yalnızca opcode'a bakıp bu iki biti üretiyor; ALU
denetim birimi ise `ALUOp` ile birlikte `funct3` ve `funct7`'yi
alıp asıl ALU işlem kodunu çıkarıyor.

Slayttaki ALU işlem kodları:

| Buyruk | ALU işlemi | Kod |
|--------|-----------|-----|
| `beq`, `sub` | subtract | `0110` |
| `lw`, `sw`, `add` | add | `0010` |
| `and` | AND | `0000` |
| `or` | OR | `0001` |

Dikkat: `beq` ve `sub` aynı ALU işlemini kullanıyor. Bölüm 53.1'deki
tespitin son halkası bu — çıkarma devresi hem aritmetik çıkarma hem
eşitlik kontrolü için kullanılıyor, ve `Zero` çıkışı ikisini
ayırıyor.

Aynı şekilde `lw`, `sw` ve `add` de aynı işlemi paylaşıyor:
adres hesabı da bir toplamadır.

> **Neden iki kademe daha iyi?** Tek kademeli bir denetim birimi,
> opcode'un yanı sıra `funct3` (3 bit) ve `funct7` (7 bit) girişlerini
> de almak zorunda kalırdı: 17 girişli bir kombinasyonel devre. İki
> kademeye bölünce ana denetim 7 girişli, ALU denetimi ise 2+3+7 = 12
> girişli ama çok daha basit bir devre oluyor. Bölüm 52.3'teki
> mantığa göre: kritik yolu kısaltmak için mantığı katmanlara
> bölmek — Bölüm 53.2'deki CLA hiyerarşisiyle aynı fikir.

## 64.5 Tek çevrimli tasarımın bedeli: gecikme hesabı

Bölüm 63.4'te "her iş için ayrı donanım" ilkesi konmuştu. Bunun bir
maliyeti var ve slaytlar bu maliyeti **piko-saniye düzeyinde**
hesaplıyor.

Tek çevrimli tasarımın tanımı gereği her buyruk tam olarak bir saat
çevriminde tamamlanmalıdır. Yani **CPI = 1**. Bölüm 47.5'teki
denklemde bu, ikinci çarpanın alabileceği en iyi değer.

Ama saat periyodu, **en yavaş buyruğa göre** belirlenmek zorundadır.
Hangisi olduğunu bulmak için her buyruğun veriyolunda izlediği yolu
adım adım takip etmek gerekiyor.

### Dört buyruğun yolu

Slaytlar dört yolu ayrı ayrı çıkarıyor:

**R-type** (`add`, `sub`, `and`, `or`):

1. Saat kenarından sonra PC yazmacının değeri güncellenir →
   `tcq_PC` (PC flip-flop'unun clock-to-Q gecikmesi)
2. Güncel PC, buyruk belleğinin adres girişi olur, buyruk okunur →
   `Mem_Read`
3. Yazmaç dosyasından iki yazmaç okunur, ikincisi ayrıca mux'tan
   geçer → `RF_Read + Mux`
4. ALU'da aritmetik/mantıksal işlem yapılır → `ALU`
5. Sonuç `MemtoReg` mux'undan geçip yazmaç dosyasına gider; yazma bir
   sonraki saat kenarında olacağı için verinin setup time öncesinde
   hazır olması gerekir → `RF_Setup`

```
R-type → tcq_PC + Mem_Read + RF_Read + Mux + ALU + RF_Setup
```

**`lw`** — üçüncü adımda tek yazmaç okunur ama adres offset'i Imm
Gen'den gelip mux'tan geçer. Slaydın notu ilginç: *"memory okumak imm
hesaplamaktan daha uzundur"*, dolayısıyla
`MAX(RF_Read, Imm + Mux) = RF_Read`. Sonra ALU adresi hesaplar, veri
belleğinden okunur, mux'tan geçip yazmaca yazılır:

```
lw → tcq_PC + Mem_Read + RF_Read + ALU + Mem_Read + Mux + RF_Setup
```

**`beq`** — iki yazmaç okunur, ALU çıkarma yapar, `Zero` sinyaline
göre PC'ye ya `PC+4` ya `PC+IMM` yazılır. Yavaş olan yol ikincisi:

```
beq → tcq_PC + Mem_Read + RF_Read + Mux + ALU + Imm + Add + Mux
```

**`sw`** — `lw` gibi adres hesaplanır, ama sonuç yazmaca dönmediği
için `Mux` ve `RF_Setup` yok:

```
sw → tcq_PC + Mem_Read + RF_Read + ALU + Mem_Write
```

### Sayılarla

Slayt her bileşene bir gecikme değeri atıyor:

| Bileşen | Gecikme |
|---------|---------|
| `tcq_PC` (PC clock-to-Q) | 40 ps |
| `Mem_Read` / `Mem_Write` | 200 ps |
| `RF_Read` | 100 ps |
| `ALU` | 120 ps |
| `Mux` | 30 ps |
| `RF_Setup` | 60 ps |
| `Imm` (Imm Gen) | 35 ps |
| `Add` (branch adder) | 90 ps |

Dört buyruğun toplam gecikmesi — hepsi bu kitapta yeniden hesaplandı:

| Buyruk | Hesap | Toplam |
|--------|-------|--------|
| R-type | 40 + 200 + 100 + 30 + 120 + 60 | **550 ps** |
| `beq` | 40 + 200 + 100 + 30 + 120 + 35 + 90 + 30 | **645 ps** |
| `sw` | 40 + 200 + 100 + 120 + 200 | **660 ps** |
| **`lw`** | 40 + 200 + 100 + 120 + 200 + 30 + 60 | **750 ps** |

```
Min periyot = 750 ps  →  f_max = 1 / 750 ps = 1.33 GHz
```

Doğrulandı; slayttaki değerle aynı.

**`lw` neden en yavaş?** Çünkü tek buyruk içinde **belleğe iki kez**
gidiyor: bir kez buyruğu getirmek için (`Mem_Read`), bir kez veriyi
okumak için (yine `Mem_Read`). 200'er ps'lik iki erişim, toplam
gecikmenin 400 ps'sini yani **%53'ünü** tek başına oluşturuyor.

Slaydın genel kuralı da bu: *"RISC mimarisinde load buyrukları en
fazla aşamadan geçen ve en fazla gecikmeye sahip buyruklardır."*

### İsraf

Periyot 750 ps'ye sabitlendiğine göre, daha hızlı biten buyruklar
kalan süreyi **boş bekliyor**:

| Buyruk | Süresi | Boşa geçen | İsraf |
|--------|--------|-----------|-------|
| `lw` | 750 ps | 0 ps | %0 |
| `sw` | 660 ps | 90 ps | %12 |
| `beq` | 645 ps | 105 ps | %14 |
| R-type | 550 ps | **200 ps** | **%27** |

Slaydın ifadesiyle: bu buyruklar *"işlerini daha önce bitirseler dahi
periyot boyunca beklemek durumundadırlar."*

Bölüm 61.6'daki buyruk dağılımıyla ağırlıklı ortalama alınırsa,
buyrukların gerçekte ihtiyaç duyduğu ortalama süre **642 ps** çıkıyor.
Tek çevrimli tasarımda her buyruk 750 ps sürdüğüne göre ortalama
israf **%14**; yani kaybedilen başarım yaklaşık **1.17 kat**.

Slaydın kendi özeti:

> Single-cycle CPU'larda CPI değeri 1'dir. Başarım denkleminde bu
> güzel bir şey olsa da, yine aynı denklemdeki periyot bileşenini
> artırdığı için single-cycle CPU başarımı düşüktür.

Bölüm 47.7'deki denklemle:

```
CPU zamanı = Buyruk sayısı × CPI × Saat periyodu
                              ↑        ↑
                           en iyi   en kötü
                           (= 1)    (en yavaş buyruğa göre)
```

Tek çevrimli tasarım, denklemin ikinci çarpanını mükemmelleştirip
üçüncüsünü feda ediyor.

### Bölüm 52 ile bağlantı

Bu hesap, Bölüm 52.3'teki setup analizinin bir işlemci ölçeğindeki
uygulamasıdır. Orada formül şuydu:

```
T_period(min) = T_cq + T_comb + T_setup
```

Buradaki `tcq_PC` = `T_cq`, aradaki bütün bileşenler (`Mem_Read`,
`RF_Read`, `Mux`, `ALU`, …) = `T_comb`, ve `RF_Setup` = `T_setup`.
Yani işlemcinin saat frekansı, sıradan bir flip-flop'tan
flip-flop'a yolun analiziyle aynı kuralla belirleniyor — yalnızca
aradaki kombinasyonel mantık çok daha büyük.

Hocanın sözlü olarak eklediği overclocking uyarısı da doğrudan bu
formüle dayanıyor: donanım 750 ps gerektirirken saat 600 ps'ye
zorlanırsa, işlem bitmeden kenar gelir ve yazmaçlara anlamsız
(garbage) veri yazılır. Bölüm 52.3'ün diliyle: **setup slack negatife
düşer.**

### Asenkron okuma, senkron yazma

Hocanın bu bölümde hatırlattığı bir kural, yukarıdaki bütün hesabın
sessiz varsayımı:

> Bellek ve yazmaç dosyası **okumaları** saat sinyalini beklemeden,
> anında (asenkron, kombinasyonel olarak) gerçekleşir.
> **Yazmalar** ise yalnızca saat sinyalinin yükselen kenarında
> (senkron) yapılır.

Bu yüzden hesapta `Mem_Read` ve `RF_Read` birer kombinasyonel gecikme
olarak toplama giriyor, ama yazma işlemi hiç görünmüyor — yerine
yalnızca `RF_Setup` var. Yazma, çevrimin sonundaki saat kenarında
oluyor; hesaplanan şey verinin o kenardan önce hazır olup olmadığı.

Bölüm 50.2'deki flip-flop tanımının işlemci ölçeğindeki karşılığı bu:
saat kenarında `D`'yi `Q`'ya kopyala, diğer bütün zamanlarda durumu
koru.

### Çıkış yolu

Çözüm, hocanın dersi kapatırken duyurduğu yol: işlemi daha küçük
parçalara bölmek. Bu iki farklı mimariye çıkıyor:

- **Çok çevrimli (multi-cycle)** — her buyruk kendi ihtiyacı kadar
  çevrim kullanır. CPI 1'in üzerine çıkar ama periyot çok kısalır.
  Bölüm 65.
- **Boru hatlı (pipelined)** — buyruklar aşamalara bölünür ve
  aşamalar örtüşür. Hem kısa periyot hem CPI ≈ 1. Bölüm 66.

## 64.6 Videoya özgü notlar

**Bu şemalar gerçekten çipe dönüşüyor.** Hoca dersin sonlarına doğru,
anlattığı bu blok diyagramların akademik bir tatbikat olmadığını
vurguluyor: TEKNOFEST Çip Tasarım Yarışması'ndaki öğrenciler tam
olarak bu şemaları alıp Verilog'a döküyor, sentezleyip gerçek
işlemci hâline getiriyor.

Bu, Bölüm 42.6 ve 57.8'deki TEKNOFEST anlatımlarının tamamlayıcısı:
orada yarışmanın varlığından söz ediliyordu, burada yarışmada fiilen
yapılan işin bu ders olduğu söyleniyor.

**RISC mimarilerinin evrensel benzerliği.** Hocanın ikinci vurgusu:
MIPS, ARM, PowerPC ve RISC-V'in hepsi **load/store mimarisi**
kullanıyor (Bölüm 57.5). Bu yüzden ekranda gösterilen blok diyagram,
ufak farklarla bütün bu işlemcilerin genel çekirdek şemasıdır.

Yani bu bölümde öğrenilen şey RISC-V'e özgü değil. Bölüm 57.6'daki
RISC felsefesi maddeleri — eşit uzunlukta buyruklar, sabit konumlu
alanlar, yalnızca yazmaçlar üzerinde ALU işlemi — hepsi bu ortak
şemayı mümkün kılan kararlar.

---

**Bölüm 64 kaynak notu**

- **64.1** — `lecture10.pdf` s.15 (görsel olarak okundu). Sinyal
  tablosu slayttan birebir çevrilmiştir. İzin sinyali / mux seçimi
  ayrımı bu kitabın eklemesidir.
- **23.2-23.3** — s.17 (görsel olarak okundu). Her iki tablo da
  slayttadır. **`I[6:0]` giriş satırlarının gerçek RISC-V
  opcode'larıyla birebir uyuştuğu bu kitapta doğrulanmıştır.**
  `X` (don't care) yorumu ve denetim biriminin kombinasyonel olduğu
  tespiti, ayrıca Bölüm 65'te FSM'ye dönüşeceği öngörüsü bu kitabın
  eklemesidir.
- **64.4** — s.12. ALU işlem kodları ve `funct3`/`funct7`'ye bakma
  gerekçesi slayttadır. `ALUOp` kodlaması s.17'deki tablodan
  çıkarılmıştır. İki kademeli çözmenin giriş sayısı üzerinden
  gerekçelendirilmesi bu kitaba aittir.
- **64.5** — `lecture11.pdf` s.4-11. Dört buyruğun veriyolu adımları
  ve gecikme formülleri slayttadır (s.4-9). Bileşen gecikme
  değerleri ve `lw` için 750 ps / 1.33 GHz sonucu s.10'da, diğer üç
  buyruğun periyotları s.11'de. **Dört toplamın hepsi bu kitapta
  yeniden hesaplanmış ve slaytla karşılaştırılmıştır.** İsraf
  tablosu, Bölüm 61.6 dağılımıyla ağırlıklı ortalama (642 ps, %14
  israf) ve Bölüm 52.3 ile kurulan bağlantı bu kitabın eklemesidir.
  Overclocking uyarısı ve asenkron okuma / senkron yazma kuralı
  **hocanın sözlü anlatımından**.
- **64.6** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Not.** `lecture10.pdf` s.18-20, Patterson-Hennessy'nin
  "datapath in operation" şekilleridir (örn. Şekil 4.24, load
  buyruğu için etkin yollar renklendirilmiş). Bu şekiller yukarıdaki
  anlatımı görselleştiriyor, yeni bilgi eklemiyor.
- **Kod durumu:** Depoda kod **yok** (—).

---
