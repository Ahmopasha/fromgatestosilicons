# Bölüm 63 — Tek Çevrimli İşlemci: Tasarım Çerçevesi ve İlk Bileşenler

Kitabın buraya kadarki yolu iki koldan ilerledi. Bölüm 49–56'da
donanım parçaları kuruldu: mux, toplayıcı, yazmaç, FSM, ALU. Bölüm 57–62'de ise o parçaların çalıştıracağı sözleşme yazıldı: RV32I buyruk
kümesi. Bölüm 63–67'de ikisi birleşiyor.

Bölüm 57.2'de bir tablo vardı: `add x9, x20, x21` buyruğunun karşılık
geldiği kontrol sinyali demeti. O tablonun donanımı bu bölümlerde tasarlanacak.

> **Kod uyarısı.** Yöntem ve Kaynaklar bölümündeki 0.4 ve 0.7'de belirtildiği gibi, deponun
> `verilog/` klasörü `week6`'da bitiyor. Bölüm 63–71'in konuları için
> **dersin deposunda kod yok**; anlatım slaytlar ve video üzerine
> kuruludur. Bu boşluğu kapatmak için Bölüm 63–67'de anlatılan üç
> işlemci (tek çevrimli, çok çevrimli, boru hatlı) kitap için Verilog'a
> çevrilip çalıştırıldı. Kod dersin değil bu kitabındır; kitabın GitHub
> deposunda `dogrulama/kisim-3/islemci.v` dosyasındadır.

## 63.1 Hedef ve kapsam

Slaydın koyduğu hedef ve gerçekçi sınır:

> Amaç, RV32I'da mevcut **47 buyruğun hepsini** çalıştırabilen bir
> işlemci tasarımı. Tek dönem içerisinde gerçekleştirmek çok mümkün
> görünmüyor; aşama aşama ilerlemek daha makul.

Slayttaki 47 sayısı RV32I temel kümesinin 2.0 sürümüne göredir.
Temel kümenin güncel 2.1 sürümünde RV32I 40 buyruktur; `FENCE.I` Zifencei, altı CSR buyruğu Zicsr uzantısına taşınmıştır.

İlk etapta gerçeklenecek yedi buyruk (Patterson ve Hennessy'nin *Computer Organization and Design* kitabının RISC-V baskısında izlenen yol):

```
lw   sw   add   sub   and   or   beq
```

Seçilen buyruklar, Bölüm 61.6'daki buyruk sıklığı tablosunda en sık görülen sınıflardan örnekler içeriyor:

| Buyruk sınıfı | Tamsayı programlarındaki pay | Buradaki temsilcisi |
|---------------|------------------------------|---------------------|
| Data transfer | %35 | `lw`, `sw` |
| Branch | %34 | `beq` |
| Arithmetic | %16 | `add`, `sub` |
| Logical | %12 | `and`, `or` |
| Jump | %2 | — (yok) |

Yedi buyruk, payları toplamı %97 olan dört sınıftan birer ya da ikişer temsilci içeriyor.
Bu oran sınıfların payıdır; aynı sınıflardaki diğer buyruklar (ör. `addi`, `bne`) henüz desteklenmediği için yedi buyruğun kendi payı daha düşüktür.
Yedi buyruk arasında temsilcisi olmayan tek sınıf, %2'lik atlama.

Slaydın kendi ifadesiyle maksat, mikromimari tasarımı hakkında bilgi
sahibi olmak — eksiksiz bir işlemci üretmek değil.

Buyruk tipi açısından RV32I'nın altı buyruk biçiminden dördü (R, I, S, B) temsil ediliyor; U-type ve J-type bu aşamada kapsam dışı (Bölüm 58):

```
add, sub, and, or  →  R-type
lw                 →  I-type
sw                 →  S-type
beq                →  B-type
```

Yani yedi buyruk, bu dört kodlama biçimini çözebilen bir
donanım gerektiriyor.

## 63.2 Mikromimari başarımı nasıl etkiler?

Slayt, tasarıma başlamadan önce Bölüm 47.7'deki denklemi hatırlatıyor
ve sorumlulukları paylaştırıyor:

> **Derleyici**, bilgisayarın başarım denkleminde **buyruk sayısını**
> ve **CPI** değerini etkiliyor.
> **Mikromimari** ise **CPI** ve **periyot** (clock cycle time)
> parametreleri üzerinde etkili oluyor.

```
CPU zamanı = Buyruk sayısı × CPI × Saat periyodu
```

| Terim | Kim etkiliyor |
|-------|---------------|
| Buyruk sayısı | derleyici |
| CPI | derleyici ve mikromimari |
| Saat periyodu | mikromimari |

Tablo yalnızca slaydın karşılaştırdığı iki etkeni gösterir; program (algoritma) ile ISA buyruk sayısını, üretim teknolojisi de saat periyodunu ayrıca etkiler.

CPI ortak alan: derleyici hangi buyrukları ürettiğine göre, mikromimari
de o buyrukları kaç çevrimde bitirdiğine göre etkiliyor.

Hocanın sözlü olarak eklediği örnek bunu somutlaştırıyor: aynı C
kodu Microsoft'un derleyicisiyle ve GCC ile derlendiğinde farklı
assembly buyruklarına çevrilebilir ve çalışma süreleri farklı olabilir.
Bu farkın nedenini açıklamak için üretilen buyrukların, kodun çalıştığı donanımda kaç çevrim sürdüğünü bilmek gerekir.

Bu, Bölüm 57.7'deki "yazılımcı neden donanım bilsin" argümanının
mikromimari tarafındaki karşılığı. Ve Bölüm 63–67'nin tamamının gerekçesi:
bu bölümlerde aynı ISA üç farklı mikromimariyle
gerçeklenecek — tek çevrimli, çok çevrimli, boru hatlı.
Tek çevrimli işlemcide her buyruk, getirilmesinden sonucun yazılmasına kadar tek bir saat çevriminde tamamlanır; CPI 1'dir ve saat periyodu en uzun süren buyruğa göre belirlenir.
Üç tasarım CPI ile periyot arasında farklı dengeler kuracak: tek çevrimlide periyot uzun, çok çevrimlide periyot kısa ama CPI yüksek, boru hatlıda periyot kısa, ideal CPI 1; gerçek CPI ise duraklamalar (stall) nedeniyle bunun üzerinde.

## 63.3 İkiye bölünmüş tasarım: veriyolu ve denetim

Slaydın ilk yapısal kararı:

> İşlemci mikromimari tasarımı **datapath (veriyolu)** ve **control
> (denetim)** olarak ikiye ayrılır.

Bölüm 42.3'teki sistem ağacında bu iki kutu zaten vardı; şimdi
içleri doluyor.

**Veriyolu**, verinin üzerinden aktığı donanımdır: yazmaçlar,
ALU, bellekler, çoklayıcılar, toplayıcılar. Slaydın veriyolu için
sıraladığı gereklilikler, doğrudan yedi buyruğun ihtiyaçlarından
çıkıyor:

| Gereklilik | Hangi buyruk yüzünden |
|------------|----------------------|
| `lw` ve `sw` **Data Memory**'ye erişecek | `lw`, `sw` |
| **Bütün** buyruklar ALU'ya uğrayacak | hepsi |
| `add`, `sub`, `and`, `or`, `lw` **Register File**'a yazacak | beşi |
| PC, `beq` sonrası `+4` dışında bir değer alabilecek | `beq` |
| ALU'da `lw`/`sw` için **adres hesaplanacak** | `lw`, `sw` |
| ALU'da `add`/`sub`/`and`/`or` için aritmetik-mantık işlemi yapılacak | dördü |
| ALU'da `beq` için **eşitlik kontrolü** yapılacak | `beq` |
| PC yürütülen buyruğun adresini tutacak, çevrim sonunda bir sonraki buyruğun adresiyle güncellenecek | hepsi |
| Register File, **2 okuma 1 yazma portlu** küçük bir bellek olacak | hepsi |

Son satır dikkat çekici. Neden iki okuma portu? Çünkü R-type
buyruklar aynı anda `rs1` ve `rs2`'yi okumak zorunda (Bölüm 58.2).
Neden bir yazma portu? Çünkü hiçbir buyruk aynı anda iki yazmaca
yazmıyor.
Bu tasarımda port sayısı, buyruk biçimindeki iki kaynak ve bir hedef alanıyla her buyruğun tek çevrimde tamamlanması koşulunun ortak sonucu.

Ve "ALU'da `beq` için eşitlik kontrolü" satırı Bölüm 53.1'e
bağlanıyor: eşitlik, çıkarmanın sonucunun sıfır olup olmadığına
bakarak anlaşılır. Ayrı bir karşılaştırıcı devresine gerek yok — tıpkı
ayrı bir çıkarıcıya gerek olmadığı gibi.

**Denetim**, veriyolundaki bu bileşenlere ne yapacaklarını söyleyen
sinyalleri üretir. Slaydın tanımı:

> Kontrol sinyalleri, buyruk bellekten getirildikten sonra (**fetch**),
> opcode ve function alanlarının (field) çözümlenmesiyle (**decode**)
> oluşturulur.

Bu cümle, Bölüm 58'deki `opcode`, `funct3` ve `funct7` alanlarının donanımda ne işe yaradığını açıklıyor: gittikleri yer denetim birimi.
Yazmaç ve immediate alanlarının gittiği yer 63.5'te görülecek.

Slayttaki blok şemada denetim biriminden çıkan sinyaller
adlandırılmış: **Branch**, **ALU operation**, **MemWrite**,
**MemRead**, **RegWrite**. ALU'dan çıkan bir durum sinyali de
var: **Zero**.

> **`Zero` sinyali.** ALU'daki `Zero` çıkışı, `beq` buyruğu için iki
> yazmaç içeriğinin eşit olduğunu bildirir.
> Bu tasarımda, buyruk alanları dışında veriyolundan gelen tek durum sinyali `Zero`'dur; 63.6'da görüleceği gibi `Branch` sinyaliyle bir AND kapısında birleşerek PC seçimini belirler.
>
> RISC-V'in bu noktada ilginç bir tercihi var: `Zero` bir **bayrak
> yazmacı (flag register) değildir.**
> x86 ve ARM'da karşılaştırma sonuçları genellikle bir durum yazmacındaki bayraklara yazılır ve sonraki koşullu buyruklar bu bayrakları okur.
> RISC-V'te böyle bir yazmaç yoktur; `beq` karşılaştırmayı ve
> dallanmayı **tek buyrukta** yapar. Bölüm 44.3'te taşma (overflow)
> için de aynı durum geçerliydi: RV32I taşma bayrağı üretmez, taşma
> denetimini yazılıma bırakır.

Slaydın kapanış uyarısı da dürüst: bu tasarım yedi buyruk için
yeterli, ama desteklenecek buyruk sayısı ve çeşidi arttıkça eklemeler
gerekiyor.

## 63.4 İlk üç bileşen: PC, buyruk belleği, toplayıcı

Slayt tasarıma en baştan başlıyor: her buyruğun ortak yaptığı iş
nedir?

Cevap: **buyruğu bellekten getirmek ve bir sonrakine geçmek.**

Yedi buyruğun altısında (`beq` hariç) PC her seferinde **4
artırılır.** Sebebi Bölüm 58.1'de kurulmuştu:
RV32I temel buyruk kümesinde bütün buyruklar eşit uzunlukta ve 4 bayt.
C uzantısı 2 baytlık buyruklar da tanımlar; bu tasarımda desteklenmiyor.

Slaydın kırmızıyla yazdığı not bu kararın kazancını gösteriyor:

> RISC yerine CISC ISA kullanılsaydı, PC her zaman 4 artmayacaktı,
> çünkü CISC'te buyruklar farklı uzunlukta olabiliyor.

Hoca bunu şöyle açıyor: buyrukların biri tek bayt, bir başkası onlarca
bayt olsaydı bellekten kaç bayt çekileceği bile baştan bilinemezdi. Gerçek
bir örnek x86'dır; orada buyruk uzunluğu 1 ile 15 bayt arasında değişir.
Böyle bir işlemcide PC'nin kaç artacağını hesaplamak için buyruk uzunluğunu çözen, belirgin biçimde daha karmaşık bir mantık kurmak gerekirdi.
RV32I temel kümesinde her buyruk sabit 4 bayt olduğu için donanım
tasarımcısının işi çok kolaylaşıyor.

Bu, Bölüm 57.5'teki RISC felsefesinin birinci maddesinin —
"buyrukların hepsi eşit uzunlukta olsun" — donanımdaki ilk somut
karşılığı. Kitapta o madde bir kez daha karşılığını bulacak: Bölüm 66'da
boru hattı kurulurken.

Veriyolunun ilk üç bileşeni:

```
        ┌─────────────────────────────────┐
        │                                 │
        │            ┌──────┐             │
        │      4 ──> │ Add  │ ────────────┘
        │       ┌──> │      │
        │       │    └──────┘
        ▼       │
     ┌────┐     │
     │ PC │─────┴────> ┌──────────────────┐
     └────┘            │ Read address     │
                       │                  │  Instruction ──>
                       │ Instruction      │
                       │    memory        │
                       └──────────────────┘
```

- **PC** — 32 bitlik bir yazmaç. Bölüm 50.4'teki `register` modülünün
  ta kendisi: saat kenarında yeni değeri alır, aralarda korur.
- **Instruction Memory** — yeterli büyüklükte, **salt okunur** bir
  bellek. Yazma portu yok; bu tasarımda programın çalışırken buyruk belleğini değiştirmediği varsayılıyor.
  Bu tasarımda bellek ve yazmaç dosyası okumalarının kombinasyonel olduğu, yazmaların ise saat kenarında yapıldığı varsayılır (Bölüm 64.5).
- **Adder** — PC'ye 4 ekleyen ayrı bir toplayıcı. Bölüm 53'teki
  toplayıcılardan biri.

Neden ayrı bir toplayıcı? ALU zaten toplama yapabiliyor. Ama tek
çevrimli tasarımda **ALU aynı çevrimde başka bir işle meşgul**:
`add` için aritmetik, `lw` için adres hesabı, `beq` için karşılaştırma
yapıyor. PC+4 hesabı bunlarla aynı anda olmak zorunda olduğundan ayrı
donanım gerekiyor.

Bu, tek çevrimli tasarımın karakteristik özelliğinin ilk örneği: **aynı çevrimde birlikte yapılacak işler için ayrı donanım.**
Bölüm 65'te çok çevrimli tasarıma
geçildiğinde aynı ALU'nun farklı çevrimlerde farklı işler için
kullanılabildiği ve bu toplayıcının ortadan kalkabildiği
görülecek. Alan ile çevrim sayısı arasındaki takas, tam olarak
buradan başlıyor.

## 63.5 Veriyolunu buyruk tipi kurmak

Slaytlar veriyolunu tek hamlede vermiyor; her buyruk tipinin
ihtiyacını ayrı ayrı ekleyerek büyütüyor. Dört adımın her biri,
Bölüm 58'deki bir kodlama biçimine karşılık geliyor.

```
add, sub, and, or  →  R-type
lw                 →  I-type
beq                →  B-type
sw                 →  S-type
```

### R-type: yazmaçtan yazmaca

Gereken yol: Register File'dan **iki yazmaç okunacak** (`rs1`, `rs2`),
ALU'da işlem yapılacak, sonuç hedef yazmaca (`rd`) yazılacak.

Slaydın not düştüğü ayrıntı: yazmaç dosyası 32 adet 32-bitlik
yazmaçtan oluşacak ve 32 yazmaç olduğu için adresler **5 bit** ile
ifade edilecek.
`x0` bunların içinde özel bir durumdur: her zaman sıfır okunur, ona yapılan yazma yok sayılır (Bölüm 60.2).

Bu bir zorunluluktur: RV32I'da 32 yazmaç bulunduğu için donanımda bir yazmacı seçmek için mecburen `log₂(32) = 5` bitlik bir adrese ihtiyaç var.
Aynı zorunluluk buyruk kodlaması için de geçerli: Bölüm 58.1'deki `rs1`, `rs2`, `rd` alanları da bu yüzden tam olarak 5 bit.

Yani ISA'nın 32 yazmaç tanımlaması hem buyruktaki 5 bitlik alanları hem de yazmaç dosyasının 5 bitlik adres girişlerini belirliyor.

### I-type (`lw`): bellekten okuma

Gereken yol: Register File'dan **bir yazmaç okunacak** (`rs1`), bu
değerle immediate toplanarak **bellek adresi hesaplanacak**, o
adresteki değer hedef yazmaca (`rd`) yazılacak.

Bu adımda veriyoluna iki yeni bileşen giriyor: verinin okunduğu Data Memory ve buyruğun içindeki immediate alanını çıkarıp 32 bite genişleten birim (slayttaki şemada adı **Imm Gen**).

Neden ayrı bir birim gerekiyor? Bölüm 58.4'te görüldüğü gibi
immediate alanı buyruk tipine göre farklı yerlerde duruyor: I-type'ta
tek parça `imm[11:0]`, S-type'ta ikiye bölünmüş, B-type'ta başka
biçimde. Imm Gen bu parçaları toplayıp doğru sırayla dizmek ve
işaret genişletmek (sign extension) zorunda.
Hangi dizilişin kullanılacağı buyruğun tipine bağlıdır; tip `opcode` alanından anlaşılır.

İşaret genişletme Bölüm 44.1'deki kısayolun donanım karşılığı: 12
bitlik bir immediate 32 bite çıkarılırken üst 20 bit, immediate'in
en anlamlı bitiyle doldurulur. Böylece negatif offset'ler
(`lw x9, -8(x22)` gibi) doğru çalışır.

R-type yoluyla birleştirildiğinde ALU'nun ikinci girişi (`rs2` içeriği ya da immediate) ve yazmaca yazılacak veri (ALU sonucu ya da bellekten okunan) artık iki kaynaktan gelebiliyor; bu iki noktaya birer çoklayıcı konur (63.6).

### B-type (`beq`): koşullu dallanma

Gereken yol: Register File'dan **iki yazmaç okunacak** (`rs1`, `rs2`),
karşılaştırma sonucuna göre (`Zero`) PC'nin yeni değeri ya `PC + 4` ya da dallanma hedefi (`PC + offset`) olacak.

Bu, veriyoluna ikinci bir toplayıcı daha ekliyor: dallanma hedefini
hesaplayan `Add`. Yani tek çevrimli tasarımda **üç ayrı toplama
birimi** var:

| Birim | İşi |
|-------|-----|
| ALU | Aritmetik, adres hesabı, eşitlik kontrolü |
| PC+4 Adder | Sıradaki buyruğun adresi |
| Branch Adder | Dallanma hedefi (PC + offset) |

Üçü de aynı çevrimde çalışmak zorunda olduğu için paylaşılamıyor.
Bölüm 63.4'te söylenen "aynı çevrimde birlikte yapılacak işler için ayrı donanım" ilkesi burada
iyice belirginleşiyor.

B-type'ta buyrukta saklanan 12 bit, ofsetin 12–1. bitleridir; en düşük bit buyrukta yer almaz ve her zaman 0 kabul edilir, bu 0 biti Imm Gen'in içinde eklenir ve oluşan 13 bitlik değer 32 bite işaret genişletilerek PC'ye eklenir.

Ve PC'nin iki kaynaktan birini seçmesi için bir **Mux** gerekiyor —
seçim sinyali `PCSrc`.

### S-type (`sw`): belleğe yazma

Gereken yol: Register File'dan **iki yazmaç okunacak** (`rs1`, `rs2`),
`rs1` içeriğiyle immediate toplanarak bellek adresi hesaplanacak, o
adrese `rs2` içeriği yazılacak.

`lw` ile `sw` arasındaki fark, veriyolunda küçük ama anlamlı:
`lw` bellekten okuyup yazmaca yazıyor, `sw` yazmaçtan okuyup belleğe
yazıyor.
İkisi de aynı adres hesabını kullanıyor; biri belleği okuyup diğeri belleğe yazdığı için Data Memory'ye ayrı `MemRead` ve `MemWrite` sinyalleri gerekiyor.

Ayrıca `sw` yazmaç dosyasına **hiçbir şey yazmıyor** — Bölüm 58.4'te
S-type'ın neden `rd` alanına ihtiyaç duymadığı buradan anlaşılıyor.

## 63.6 Birleşik veriyolu

Dört adımın sonunda, yedi buyruğun hepsini
çalıştırabilen tek bir veriyolu ortaya çıkıyor.
Bileşenler arasındaki bağlantılar (kaynak → hedef; Mux'ların yanındaki 0 ve 1, o girişi seçen sinyal değeridir):

```
PC                             → Instruction Memory (adres), PC+4 Adder, Branch Adder
Buyruk: rs1, rs2, rd           → Register File (adresler)
Buyruk (32 bitin tamamı)       → Imm Gen
Buyruk: opcode, funct3, funct7 → Denetim birimi
Imm Gen                        → ALUSrc Mux [1], Branch Adder
Read data 1                    → ALU (birinci giriş)
Read data 2                    → ALUSrc Mux [0], Data Memory (yazma verisi)
ALUSrc Mux                     → ALU (ikinci giriş)
ALU sonucu                     → Data Memory (adres), MemtoReg Mux [0]
Data Memory (okunan)           → MemtoReg Mux [1]
MemtoReg Mux                   → Register File (yazma verisi)
Branch, Zero                   → AND kapısı → PCSrc
PC+4 Adder                     → PCSrc Mux [0]
Branch Adder                   → PCSrc Mux [1]
PCSrc Mux                      → PC
```

Listedeki **üç çoklayıcı**, tasarımın esnekliğini sağlayan yerler:

| Mux | Seçim sinyali | Ne seçiyor |
|-----|---------------|------------|
| ALU'nun ikinci girişi | `ALUSrc` | `rs2` içeriği **veya** immediate |
| Data Memory sonrası | `MemtoReg` | ALU sonucu **veya** bellekten okunan |
| PC girişi | `PCSrc` | PC+4 **veya** dallanma hedefi |

Bu üç seçim, verinin izlediği yolun buyruğa göre değiştiği noktalardır.
Bunların dışında ALU işlemi (ALU operation) ile `RegWrite`, `MemRead` ve `MemWrite` sinyalleri de buyruğa göre değişir.
`ALUSrc` ve `MemtoReg` de denetim biriminin ürettiği sinyallerdir; `PCSrc` ise aşağıda görüleceği gibi `Branch` ile `Zero`'dan türetilir.

Denetim birimini gösteren slaytta dikkat çeken bir ayrıntı daha var: `Zero` sinyali ile denetimden
gelen `Branch` sinyali bir **AND kapısında** birleşip `PCSrc`'yi
üretiyor. Hocanın sözlü olarak üzerinde durduğu mimari ayrıntı bu:

```
PCSrc = Branch AND Zero
```

Dallanma ancak iki koşul birden sağlanırsa alınır: buyruk gerçekten
bir dallanma buyruğu olmalı (`Branch = 1`, denetimden gelir) **ve**
karşılaştırma tutmalı (`Zero = 1`, ALU'dan gelir).
Bu tasarımda `beq` için dallanma kararını tek bir AND kapısı üretiyor; `bne` ve `blt` gibi buyruklar eklendiğinde bu mantığın genişlemesi gerekir.

`Zero` sinyali Bölüm 53.1'e geri bağlanıyor: ALU'daki çıkarmanın sonucunun sıfır olup olmadığını söylüyor.
`beq` için ayrı bir karşılaştırıcı yok;
zaten var olan çıkarma donanımı kullanılıyor.

> **Bu veriyolu gerçekten çalışıyor mu?** Yukarıdaki bağlantı listesi ile
> 64.2 ve 64.4'teki denetim tabloları kitap için olduğu gibi Verilog'a
> çevrildi (`tek_cevrim`). Yedi buyruktan rastgele üretilen 300 program
> (toplam 15.880 yürütülen buyruk) hem bu işlemcide hem Ek G.2'deki
> yorumlayıcıda yürütüldü; program sonunda bütün yazmaçlar ve veri
> belleği aynıydı. Denetim tablosundaki `X` değerleri de simülasyonda
> `x` (bilinmeyen) olarak bırakıldı ve sonucu etkilemedi.

## 63.7 Derste sözlü olarak eklenenler

**İşletim sistemi sınırı.** Hocanın koyduğu kapsam uyarısı: bu
tasarımda işlemci buyrukları bellekten sırayla çekiyor. Gerçek
hayatta, çok görevli (multi-tasking) sistemlerde işletim sistemi
araya girip **context switch** yaparak PC'yi bambaşka adreslere
atlatabilir. Ders bu detaylara girmiyor; tamamen **bare-metal**
(çıplak donanım) seviyesinde kalıyor.

Bu uyarı kapsam açısından önemli: Bölüm 63–67'deki işlemci tasarımı, kesme (interrupt), ayrıcalık seviyeleri ve sanal bellek olmadan düşünülüyor.

**Bellek pazarı ve jeopolitik.** İşlemci-bellek ilişkisine girerken
hoca, dersin verildiği 2022-2023 dönemine ait sektörel bir arka plan veriyor.
DRAM (ör. DDR5) ile flash (ör. SSD) pazarlarında milyarlarca euroluk ciro döndüğünü söylüyor; andığı üreticiler arasında Samsung ve flash üreticisi Kioxia (eski Toshiba bellek birimi) var.
Pazarın Güney Kore, Japonya ve ABD şirketlerinin elinde olduğunu, Çinli
bir üreticinin belleklerinin ise iPhone'da kullanılacakken ABD yasağı
yüzünden elendiğini de anlatıyor. Bu üretici büyük olasılıkla YMTC'dir:
Apple'ın, ABD'nin ihracat kısıtlamalarından sonra YMTC belleklerini
kullanma planını dondurduğu Ekim 2022'de basında yer almıştı.

Yarı iletken sektörünün yapısına Bölüm 42.5'te dikey entegrasyon anlatılırken de değinilmişti.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 18. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture10.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
