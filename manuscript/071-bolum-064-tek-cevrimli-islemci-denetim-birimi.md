# Bölüm 64 — Tek Çevrimli İşlemci: Denetim Birimi ve Başarım

Bölüm 63'te veriyolu kuruldu ve içine altı kontrol sinyali kondu:
`ALUSrc`, `MemtoReg`, `RegWrite`, `MemRead`, `MemWrite`, `PCSrc`.
Bunlardan `PCSrc` dışındakiler doğrudan denetim biriminden gelir; denetim birimi ayrıca `Branch` ve `ALUOp` üretir.
Bu bölüm o sinyallerin **nereden geldiğini** kuruyor — yani Bölüm 57.2'deki tablonun donanımını.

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

`PCSrc` tabloda yoktur; doğrudan opcode'dan üretilmez, çünkü dallanma
kararı ALU sonucuna da bağlıdır. Ana denetim birimi yalnızca buyruğun
`beq` olduğunu bildiren `Branch` sinyalini üretir;
`PCSrc = Branch AND Zero` bir VE kapısıyla elde edilir.
`ALUOp1`/`ALUOp0` bitleri 64.4'te ele alınıyor.

Tablodaki her satır Bölüm 63.5'teki veriyolu anlatımının doğrudan
sonucu. Birkaç satırın okunuşu şöyledir:

**R-format:** `ALUSrc=0` çünkü ikinci operand `rs2`'den geliyor,
immediate'den değil. `MemtoReg=0` çünkü yazılacak değer ALU'dan
geliyor. `RegWrite=1` çünkü sonuç `rd`'ye yazılıyor. Belleğe
dokunulmuyor, dallanma yok.

**`lw`:** `ALUSrc=1` (adres hesabı için immediate gerekiyor),
`MemRead=1` (bellekten okunuyor), `MemtoReg=1` (okunan değer yazmaca
gidiyor), `RegWrite=1`.

**`sw`:** `ALUSrc=1` (yine adres hesabı), `MemWrite=1`, ama
`RegWrite=0` — hiçbir yazmaca yazmıyor.

**`beq`:** `Branch=1`; `ALUSrc=0` çünkü iki yazmaç (`rs1` ve `rs2`) karşılaştırılıyor. Üç izin sinyalinin (`RegWrite`, `MemRead`, `MemWrite`) hepsi 0.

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

Giriş satırları RISC-V standardındaki opcode'larla aynıdır (`add`, `lw` ve `sw` için Bölüm 58.4):

| Buyruk | Tablodaki `I[6:0]` | Standarttaki opcode | |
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
Bölüm 49'da Bool fonksiyonlarından devre kurma ele alınmıştı — denetim
birimi tam olarak o işin bir örneği, sadece daha büyük ölçekte.

Tek çevrimli tasarımda denetimin FSM olmamasının sebebi budur:
her buyruk tek çevrimde bittiği için hangi aşamada olunduğunu
izlemek gerekmez. Bölüm 65'te çok çevrimli tasarıma geçildiğinde denetim
birimi bir **FSM'ye dönüşecek** (Bölüm 51.3) — çünkü orada aynı
buyruk birden çok çevrime yayılacak ve hangi adımda olunduğunun
takip edilmesi gerekecek.

## 64.4 ALU denetimi: iki kademeli çözme

Denetim tablosundaki `ALUOp1` ve `ALUOp0` da ana denetim biriminin çıkışlarıdır, ama veriyolundaki bir öğeyi doğrudan sürmez; ALU'ya ne yapacağını söyleyen **ikinci bir denetim biriminin** girişidir.

Neden iki kademe? Slaydın gerekçesi:

> `beq`, `lw` ve `sw` opcode'dan anlaşılıyor.
> `add`, `sub`, `or` ve `and` için `funct3` ve `funct7`'ye bakılması
> lazım.
> `or` ve `and` `funct3`'ten ayrışıyor.
> `add` ve `sub` ise `funct3` ve `funct7`'den ayrışıyor.

Bu, yalnızca burada ele alınan yedi buyruk (`add`, `sub`, `and`, `or`, `lw`, `sw`, `beq`) için geçerlidir.
RV32I'nın tamamında aynı opcode'u paylaşan load, store ve dallanma
buyruklarını da `funct3` ayırır; kalan R-type buyruklar ise bu
basitleştirilmiş ALU denetiminde yer almaz.

Slayttaki ayrım, Bölüm 58.2'deki bulgunun donanımdaki karşılığı. Orada on R-type
buyruğun hepsinin aynı opcode'u (`0110011`) paylaştığı,
`funct3`'ün onları ayırdığı, `add`/`sub` ve `srl`/`sra`
çiftlerini ise `funct7`'nin tek bir bitinin ayırdığı gösterilmişti.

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

`ALUOp = 10` olduğunda ALU denetim biriminin çözdüğü eşleme (`funct` değerleri Bölüm 58.2'dekilerle aynıdır):

| Buyruk | `funct7` | `funct3` | ALU kodu |
|--------|----------|----------|----------|
| `add` | `0000000` | `000` | `0010` |
| `sub` | `0100000` | `000` | `0110` |
| `and` | `0000000` | `111` | `0000` |
| `or` | `0000000` | `110` | `0001` |

Dikkat: `beq` ve `sub` aynı ALU işlemini kullanıyor. Bölüm 53.1'deki
tespitin son halkası bu: çıkarma devresi hem aritmetik çıkarma hem
eşitlik kontrolü için kullanılıyor. Sonucun nasıl kullanılacağını denetim sinyalleri belirliyor:
`sub`'da sonuç yazmaca yazılır (`RegWrite=1`); `beq`'te sonuç
yazılmaz, yalnızca `Zero` çıkışı `Branch` ile birlikte dallanma
kararını verir.

Aynı şekilde `lw`, `sw` ve `add` de aynı işlemi paylaşıyor:
adres hesabı da bir toplamadır.

> **Neden iki kademe daha iyi?** Tek kademeli bir denetim birimi,
> opcode'un yanı sıra `funct3` (3 bit) ve `funct7` (7 bit) girişlerini
> de almak zorunda kalırdı: 17 girişli bir kombinasyonel devre. İki
> kademeye bölünce ana denetim 7 girişli, ALU denetimi ise 2+3+7 = 12
> girişli ama çok daha basit bir devre oluyor.
> Kazanç sadeliktedir: ana denetim birimi küçülür, `funct3`/`funct7` çözümü yalnızca gerektiği yerde yapılır.
> Gecikmenin azalıp azalmayacağı gerçeklemeye bağlıdır.

## 64.5 Tek çevrimli tasarımın bedeli: gecikme hesabı

Tek çevrimli tasarımın, Bölüm 63.4'teki "aynı çevrimde birlikte yapılacak işler için ayrı donanım" ilkesinin getirdiği donanım maliyetinden ayrı bir bedeli daha var: zaman.
Slaytlar bu bedeli **pikosaniye düzeyinde** hesaplıyor.

Tek çevrimli tasarımın tanımı gereği her buyruk tam olarak bir saat
çevriminde tamamlanmalıdır. Yani **CPI = 1**.
Bölüm 47.7'deki denklemde bu, çevrim başına en çok bir buyruk yürüten bir işlemcide ikinci çarpanın alabileceği en düşük değer.

Ama saat periyodu, **en yavaş buyruğa göre** belirlenmek zorundadır.
Hangisi olduğunu bulmak için her buyruğun veriyolunda izlediği yolu
adım adım takip etmek gerekiyor.

### Dört buyruğun yolu

Slaytlar dört yolu ayrı ayrı çıkarıyor; aşağıda geçen sayısal değerler "Sayılarla" başlığındaki bileşen gecikmeleri tablosundan alınmıştır.

**R-type** (`add`, `sub`, `and`, `or`):

1. Saat kenarından sonra PC yazmacının değeri güncellenir →
   `tcq_PC` (PC flip-flop'unun clock-to-Q gecikmesi)
2. Güncel PC, buyruk belleğinin adres girişi olur, buyruk okunur →
   `Mem_Read`
3. Yazmaç dosyasından iki yazmaç okunur, ikincisi ayrıca mux'tan
   geçer → `RF_Read + Mux`
4. ALU'da aritmetik/mantıksal işlem yapılır → `ALU`
5. Sonuç `MemtoReg` mux'undan geçip (`Mux`) yazmaç dosyasına gider;
   yazma bir sonraki saat kenarında olacağı için verinin o kenardan en az setup süresi kadar önce hazır ve kararlı olması gerekir → `RF_Setup`

```
R-type → tcq_PC + Mem_Read + RF_Read + Mux + ALU + Mux + RF_Setup
```

Slayt, `MemtoReg` mux'unu formülde ihmal ettiği için 580 ps yerine 550 ps bulur.

**`lw`** — üçüncü adımda tek yazmaç okunur ama adres offset'i Imm
Gen'den gelip mux'tan geçer. Slaydın notu ilginç: *"memory okumak imm
hesaplamaktan daha uzundur"*. Buradaki okuma yazmaç dosyası okumasıdır.
Yazmaç okuma ile immediate üretimi paralel yürüdüğü için uzun olan alınır: MAX(`RF_Read`, `Imm + Mux`) = MAX(100, 35 + 30) = 100 ps.
Sonra ALU adresi hesaplar, veri
belleğinden okunur, mux'tan geçip yazmaca yazılır:

```
lw → tcq_PC + Mem_Read + RF_Read + ALU + Mem_Read + Mux + RF_Setup
```

**`beq`** — iki yazmaç okunur, ALU çıkarma yapar, `Zero` sinyaline
göre PC'ye ya `PC+4` ya `PC+IMM` yazılır.
Imm Gen ile dallanma toplayıcısı, yazmaç okuma ve ALU ile aynı anda çalışır: hedef adres 365 ps'de (40 + 200 + 35 + 90), `Zero` 490 ps'de (40 + 200 + 100 + 30 + 120) hazır olur; uzun kol `Zero` koludur:

```
beq → tcq_PC + Mem_Read + MAX(RF_Read + Mux + ALU + AND, Imm + Add) + Mux + PC_Setup
```

> Slayt iki kolu art arda toplayıp 645 ps bulur; PC'nin setup süresini
> (slayt tablosunda "Register setup", 50 ps) ve AND kapısını ise
> saymaz. En yavaş buyruk `lw` olduğundan 750 ps sonucu değişmez.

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
| `PC_Setup` (Register setup) | 50 ps |
| `AND` (AND-OR gate) | 20 ps |

Bu hesapta denetim biriminin (ana denetim ve ALU denetimi) gecikmesi, her kontrol sinyalinin denetlediği birime (mux, ALU) veriden önce ulaştığı varsayımıyla sayılmamıştır.
Slayt da `ALUSrc` için aynı varsayımı yapar; `Add` (90 ps) ve
`Mem_Write` (200 ps) değerleri ise slaydın gecikme tablosunda değil,
buyruk toplamlarının içinde geçer; hoca derste bunlar için kendi tahminini
kullandığını söylüyor.

Dört buyruğun toplam gecikmesi:

| Buyruk | Hesap | Toplam |
|--------|-------|--------|
| R-type | 40 + 200 + 100 + 30 + 120 + 30 + 60 | **580 ps** |
| `beq` | 40 + 200 + MAX(100 + 30 + 120 + 20, 35 + 90) + 30 + 50 | **590 ps** |
| `sw` | 40 + 200 + 100 + 120 + 200 | **660 ps** |
| **`lw`** | 40 + 200 + 100 + 120 + 200 + 30 + 60 | **750 ps** |

```
Min periyot = 750 ps
f_max = 1 / 750 ps = 1 / (750 × 10⁻¹² s) ≈ 1,33 × 10⁹ Hz = 1,33 GHz
```

Slayt da `lw` için aynı sonucu verir.

**`lw` neden en yavaş?** `lw` belleğe **iki kez** erişir (buyruk
getirme ve veri okuma; toplam 400 ps, gecikmenin **%53'ü**) ve üstüne
okuduğu değeri yazmaca geri yazar (`Mux + RF_Setup` = 90 ps).
`sw` de iki bellek erişimi yapar, ama geri yazma adımı olmadığı için 90 ps daha kısadır.

Slaydın genel kuralı da bu: *"RISC mimarisinde load buyrukları en
fazla aşamadan geçen ve en fazla gecikmeye sahip buyruklardır."*
Bu, buradaki temel tamsayı buyrukları ve bu veriyolu için geçerlidir.

### İsraf

Periyot 750 ps'ye sabitlendiğine göre, daha hızlı biten buyruklar
kalan süreyi **boş bekliyor**:

| Buyruk | Süresi | Boşa geçen | İsraf |
|--------|--------|-----------|-------|
| `lw` | 750 ps | 0 ps | %0 |
| `sw` | 660 ps | 90 ps | %12 |
| `beq` | 590 ps | 160 ps | %21 |
| R-type | 580 ps | **170 ps** | **%23** |

Slaydın ifadesiyle: bu buyruklar *"işlerini daha önce bitirseler dahi
periyot boyunca beklemek durumundadırlar."*

Bölüm 61.6'daki oranlar: R-type %28 (aritmetik %16 + mantıksal %12), `beq` (dallanma) %34, veri transferi %35; atlama (%2) dışarıda bırakılınca toplam %97.
Bu kaba hesapta aritmetik ve mantıksal buyrukların tümü R-type süresinde, dallanmaların tümü `beq` süresinde sayılmıştır.
Veri transferi payı `lw` ve `sw` arasında ayrılmadığı için ağırlıklı
ortalama bir aralık olarak çıkıyor:

```
tamamı sw ise: (28·580 + 34·590 + 35·660) / 97 ≈ 612 ps
tamamı lw ise: (28·580 + 34·590 + 35·750) / 97 ≈ 645 ps
```

Yani buyrukların ihtiyaç duyduğu ortalama süre yaklaşık **610–645 ps**,
ortalama israf **%14–18**.
750 ps'nin bu ortalamaya oranı (**1,16–1,22**), her buyruk yalnızca kendi süresi kadar sürseydi elde edilecek varsayımsal, ideal hızlanmanın üst sınırıdır.

Slaydın kendi özeti:

> Single-cycle CPU'larda CPI değeri 1'dir. Başarım denkleminde bu
> güzel bir şey olsa da, yine aynı denklemdeki periyot bileşenini
> artırdığı için single-cycle CPU başarımı düşüktür.

Bölüm 47.7'deki denklemle:

```
CPU zamanı = Buyruk sayısı × CPI × Saat periyodu
                              ↑        ↑
                           düşük    en kötü
                           (= 1)    (en yavaş buyruğa göre)
```

Tek çevrimli tasarım, denklemin ikinci çarpanını 1'e indirip
üçüncüsünü feda ediyor.

### Bölüm 52 ile bağlantı

Bu hesap, Bölüm 52.3'teki setup analizinin bir işlemci ölçeğindeki
uygulamasıdır. Orada formül şuydu:

```
T_period(min) = T_cq + T_comb + T_setup
```

Periyodu belirleyen `lw` yolunda `tcq_PC` = `T_cq`, aradaki bileşenler (`Mem_Read`, `RF_Read`, `ALU`, `Mem_Read`, `Mux`) = `T_comb`, `RF_Setup` = `T_setup`.
`beq` yolunda setup terimi `PC_Setup`'tır; `sw` yolunda yazma öncesi süreyi `Mem_Write` terimi temsil eder.
Yani işlemcinin saat frekansı, sıradan bir flip-flop'tan
flip-flop'a yolun analiziyle aynı kuralla belirleniyor — yalnızca
aradaki kombinasyonel mantık çok daha büyük.

Hocanın sözünü ettiği overclocking de bu formüle bağlıdır: saat
hızlandırıldığında tek bir buyruk değil, bütün buyruklar birlikte
hızlandırılmış olur. Sınır yine en yavaş yoldur. Donanım 750 ps gerektirirken
saat 600 ps'ye zorlanırsa, yolu bundan uzun olan buyruklarda (`lw`, `sw`) işlem bitmeden kenar gelir ve yazmaca ya da belleğe yanlış veri yazılabilir.
Bölüm 52.3'ün diliyle: **setup slack negatife
düşer.**

### Asenkron okuma, senkron yazma

Hocanın bu bölümde hatırlattığı bir kural, yukarıdaki bütün hesabın
sessiz varsayımı:

> Bellek ve yazmaç dosyası **okumaları** saat kenarını beklemeden,
> belirli bir kombinasyonel gecikmeyle (asenkron olarak) gerçekleşir.
> **Yazmalar** ise yalnızca saat sinyalinin yükselen kenarında
> (senkron) yapılır.

Bu, tek çevrimli ders modelinin varsayımıdır; gerçek bellekler (örneğin FPGA'lardaki blok RAM'lar) çoğunlukla senkron okunur.

Bu varsayımla hesapta `Mem_Read` ve `RF_Read` birer kombinasyonel gecikme
olarak toplama giriyor. Yazmaç dosyasına yazma, hesapta yalnızca `RF_Setup` olarak görünür.
`sw` için veri belleğine yazma bu modelde `Mem_Write` = 200 ps
terimiyle hesaba girer; bu, adres ve verinin yazmanın yapılacağı, çevrim sonundaki saat kenarından önce hazır olması için ayrılan süredir.

Bölüm 50.2'deki flip-flop tanımının işlemci ölçeğindeki karşılığı bu:
saat kenarında `D`'yi `Q`'ya kopyala, diğer bütün zamanlarda durumu
koru.

### Çıkış yolu

Çözüm, hocanın dersi kapatırken duyurduğu yol: işlemi daha küçük
parçalara bölmek. Bu, iki farklı mikromimariye çıkıyor:

- **Çok çevrimli (multi-cycle)** — her buyruk kendi ihtiyacı kadar
  çevrim kullanır. CPI 1'in üzerine çıkar, periyot ise kısalır; net kazanç bu ikisinin çarpımına bağlıdır.
  Ayrıntısı Bölüm 65'te.
- **Boru hatlı (pipelined)** — buyruklar aşamalara bölünür ve
  aşamalar örtüşür. Hem kısa periyot hem de ideal durumda CPI ≈ 1; ayrıntısı Bölüm 66'da.

## 64.6 Derste sözlü olarak eklenenler

**Bu şemalar yalnızca ders örneği değil.** Hocanın aktardığına göre TEKNOFEST Çip Tasarım Yarışması'na katılan öğrenciler de benzer blok şemalardan yola çıkarak işlemcilerini Verilog ile tasarlıyor.
Yarışmadan Bölüm 42.6 ve 57.7'de de söz ediliyor.

**RISC mimarilerinin ortak temeli.** Hocanın ikinci vurgusu:
MIPS, ARM, PowerPC ve RISC-V **load/store** yaklaşımını paylaşır
(Bölüm 57.4). Bu yüzden Bölüm 63'te kurulan veriyolunun temel öğeleri (yazmaç dosyası, ALU, veri belleği, immediate üretimi) bu mimarilerin basit, ders amaçlı gerçeklemelerinde benzer biçimde görülür; gerçek çekirdeklerin mikromimarisi çok daha karmaşıktır.

Yani bu bölümdeki temel öğeler yalnızca RISC-V'e özgü değil. Bölüm 57.5'teki
RISC felsefesi maddeleri — temel buyruk kümesinde eşit uzunlukta
buyruklar, sabit konumlu alanlar, ALU işlemlerinin bellek operandı almaması (operandlar yazmaçtan ya da immediate'ten gelir) — hepsi bu ortak temeli mümkün kılan kararlar.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 19. ve 20. derslerine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture10.pdf ve lecture11.pdf ders notlarındandır. Depoda bu bölümün kodu yoktur.*
