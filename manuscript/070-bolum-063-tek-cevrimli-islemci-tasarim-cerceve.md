# Bölüm 63 — Tek Çevrimli İşlemci: Tasarım Çerçevesi ve İlk Bileşenler

Kitabın buraya kadarki yolu iki koldan ilerledi. Bölüm 48–52 ve III'te
donanım parçaları kuruldu: mux, toplayıcı, yazmaç, FSM, ALU. Bölüm 57–62'de ise o parçaların çalıştıracağı sözleşme yazıldı: RV32I buyruk
kümesi. Bu kısımda ikisi birleşiyor.

Bölüm 57.3'te bir tablo vardı: `add x9, x20, x21` buyruğunun karşılık
geldiği kontrol sinyali demeti. O tablonun donanımını bu kısımda
tasarlayacağız.

> **Kod uyarısı.** Yöntem ve Kaynaklar bölümündeki 0.4 ve 0.7'de belirtildiği gibi, deponun
> `verilog/` klasörü `week6`'da bitiyor. Bu bölümden itibaren Kısım
> V ve VI boyunca **çalıştırılabilir kod yok**; anlatım slaytlar ve
> video üzerine kuruludur. Bu, kitabın doğrulama düzeyinin
> değiştiği anlamına geliyor: buradaki iddialar derlenip
> koşturulamıyor, yalnızca kaynaklarla karşılaştırılabiliyor.

## 63.1 Hedef ve kapsam

Slaydın koyduğu hedef ve gerçekçi sınır:

> Amaç, RV32I'da mevcut **47 buyruğun hepsini** çalıştırabilen bir
> işlemci tasarımı. Tek dönem içerisinde gerçekleştirmek çok mümkün
> görünmüyor; aşama aşama ilerlemek daha makul.

İlk etapta gerçeklenecek yedi buyruk (Hennessy-Patterson'ın izlediği
yol):

```
lw   sw   add   sub   and   or   beq
```

Bu seçim rastgele değil. Bölüm 61.6'daki buyruk sıklığı tablosuna
bakalım:

| Buyruk sınıfı | Tamsayı programlarındaki pay | Buradaki temsilcisi |
|---------------|------------------------------|---------------------|
| Data transfer | %35 | `lw`, `sw` |
| Branch | %34 | `beq` |
| Arithmetic | %16 | `add`, `sub` |
| Logical | %12 | `and`, `or` |
| Jump | %2 | — (yok) |

Yedi buyruk, tamsayı programlarında yürütülen buyrukların **%97'sini
temsil eden dört sınıfı** kapsıyor. Kapsam dışı kalan tek sınıf,
%2'lik atlama.

Slaydın kendi ifadesiyle maksat, mikromimari tasarımı hakkında bilgi
sahibi olmak — eksiksiz bir işlemci üretmek değil.

Ayrıca buyruk tipi açısından da dört formatın dördü temsil ediliyor
(Bölüm 58):

```
add, sub, and, or  →  R-type
lw                 →  I-type
sw                 →  S-type
beq                →  B-type
```

Yani yedi buyruk, dört farklı kodlama biçiminin hepsini çözebilen bir
donanım gerektiriyor. Az sayıda buyrukla mümkün olan en geniş tasarım
alıştırması.

## 63.2 Mikromimari başarımı nasıl etkiler?

Slayt, tasarıma başlamadan önce Bölüm 47.7'deki denklemi hatırlatıyor
ve sorumlulukları paylaştırıyor:

> **Derleyici**, bilgisayarın başarım denkleminde **buyruk sayısını**
> ve **CPI** değerini etkiliyor.
> **Mikromimari** ise **CPI** ve **periyot** (clock cycle time)
> parametreleri üzerinde etkili oluyor.

```
CPU zamanı = Buyruk sayısı × CPI × Saat periyodu
             └── derleyici ──┘   └── mikromimari ──┘
                      └──── ikisi de ────┘
```

CPI ortak alan: derleyici hangi buyrukları ürettiğine göre, mikromimari
de o buyrukları kaç çevrimde bitirdiğine göre etkiliyor.

Hocanın sözlü olarak eklediği örnek bunu somutlaştırıyor: aynı C
kodu Microsoft'un derleyicisiyle ve GCC ile derlendiğinde farklı
assembly buyruklarına çevrilir ve biri diğerinden hızlı çalışır.
Yazılımcı kodunun hangi donanımda koştuğunu bilmezse bu farkı
göremez.

Bu, Bölüm 57.8'deki "yazılımcı neden donanım bilsin" argümanının
mikromimari tarafındaki karşılığı. Ve Bölüm 63–67'nin tamamının gerekçesi:
Bölüm 63-65'te aynı ISA'yı üç farklı mikromimariyle
gerçekleyeceğiz — tek çevrimli, çok çevrimli, boru hatlı — ve üçünün
CPI ile periyot değerleri farklı çıkacak.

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
| PC bir sonraki buyruğun adresini gösterecek | hepsi |
| Register File, **2 okuma 1 yazma portlu** küçük bir bellek olacak | hepsi |

Son satır dikkat çekici. Neden iki okuma portu? Çünkü R-type
buyruklar aynı anda `rs1` ve `rs2`'yi okumak zorunda (Bölüm 58.2).
Neden bir yazma portu? Çünkü hiçbir buyruk aynı anda iki yazmaca
yazmıyor. Yazmaç dosyasının port sayısı, doğrudan buyruk formatının
sonucu.

Ve "ALU'da `beq` için eşitlik kontrolü" satırı Bölüm 53.1'e
bağlanıyor: eşitlik, çıkarmanın sonucunun sıfır olup olmadığına
bakarak anlaşılır. Ayrı bir karşılaştırıcı devresine gerek yok — tıpkı
ayrı bir çıkarıcıya gerek olmadığı gibi.

**Denetim**, veriyolundaki bu bileşenlere ne yapacaklarını söyleyen
sinyalleri üretir. Slaydın tanımı:

> Kontrol sinyalleri, buyruk bellekten getirildikten sonra (**fetch**),
> opcode ve function alanlarının (field) çözümlenmesiyle (**decode**)
> oluşturulur.

Bu cümle, Bölüm 58'in tamamının neden anlatıldığını açıklıyor.
`opcode`, `funct3` ve `funct7` alanları donanımda bir yerlere gidiyor
— gittikleri yer denetim birimi.

Slayttaki blok şemada denetim biriminden çıkan sinyaller
adlandırılmış: **Branch**, **ALU operation**, **MemWrite**,
**MemRead**, **RegWrite**. Ve ALU'dan denetime geri dönen bir sinyal
var: **Zero**.

> **`Zero` sinyali.** ALU'daki `Zero` çıkışı, `beq` buyruğu için iki
> yazmaç içeriğinin eşit olduğunu bildirir. Bu, veriyolundan denetime
> giden tek geri besleme yolu: karar donanımda hesaplanır, denetim
> ona göre PC'yi yönlendirir.
>
> RISC-V'in bu noktada ilginç bir tercihi var: `Zero` bir **bayrak
> yazmacı (flag yazmaç) değildir.** x86 ve ARM'da karşılaştırma
> sonuçları kalıcı bayraklara yazılır ve sonraki buyruklar onları
> okur. RISC-V'de böyle bir yazmaç yoktur; `beq` karşılaştırmayı ve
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
artırılır.** Sebebi Bölüm 58.1'de kurulmuştu: RISC-V'de bütün
buyruklar eşit uzunlukta ve 4 bayt.

Slaydın kırmızıyla yazdığı not bu kararın bedelini gösteriyor:

> RISC yerine CISC ISA kullanılsaydı, PC her zaman 4 artmayacaktı,
> çünkü CISC'de buyruklar farklı uzunlukta olabiliyor.

Hocanın sözlü genişletmesi daha da somut: Intel gibi bir CISC işlemci
tasarlansaydı buyrukların bazısı 1 bayt, bazısı 15 bayt olurdu. PC'nin
kaç artacağını hesaplamak için devasa bir kontrol mantığı kurmak
gerekirdi. RISC-V'de her buyruk sabit 4 bayt olduğu için donanım
tasarımcısının işi çok kolaylaşıyor.

Bu, Bölüm 57.6'daki RISC felsefesinin birinci maddesinin —
"buyrukların hepsi eşit uzunlukta olsun" — donanımdaki ilk somut
karşılığı. Kitapta o madde iki kez daha karşılığını bulacak: Bölüm 65
ve 25'te boru hattı kurulurken.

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
  ──>│ PC │─────┴────> ┌──────────────────┐
     └────┘            │ Read address     │
                       │                  │  Instruction ──>
                       │ Instruction      │
                       │    memory        │
                       └──────────────────┘
```

- **PC** — 32 bitlik bir yazmaç. Bölüm 50.4'teki `register` modülünün
  ta kendisi: saat kenarında yeni değeri alır, aralarda korur.
- **Instruction Memory** — yeterli büyüklükte, **salt okunur** bir
  bellek. Yazma portu yok, çünkü program çalışırken kendini
  değiştirmiyor.
- **Adder** — PC'ye 4 ekleyen ayrı bir toplayıcı. Bölüm 53–56'daki
  toplayıcılardan biri (Bölüm 53).

Neden ayrı bir toplayıcı? ALU zaten toplama yapabiliyor. Ama tek
çevrimli tasarımda **ALU aynı çevrimde başka bir işle meşgul**:
`add` için aritmetik, `lw` için adres hesabı, `beq` için karşılaştırma
yapıyor. PC+4 hesabı bunlarla aynı anda olmak zorunda olduğundan ayrı
donanım gerekiyor.

Bu, tek çevrimli tasarımın karakteristik özelliğinin ilk örneği:
**her iş için ayrı donanım.** Bölüm 65'te çok çevrimli tasarıma
geçildiğinde aynı ALU'nun farklı çevrimlerde farklı işler için
kullanılabildiğini ve bu toplayıcının ortadan kalkabildiğini
göreceğiz. Alan ile çevrim sayısı arasındaki takas, tam olarak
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

Hocanın sözlü vurgusu bunu bir zorunluluk olarak koyuyor: RISC-V'de
32 yazmaç bulunduğu için donanımda bir adresi ifade etmek adına
mecburen `log₂(32) = 5` bitlik bir adres çözücüye ihtiyaç var. Bu
matematiksel zorunluluk buyruk kodlamasını da şekillendirmiş — Bölüm 58.1'deki `rs1`, `rs2`, `rd` alanlarının neden tam olarak 5 bit
olduğunun cevabı bu.

Yani zincir şöyle: **32 yazmaç → 5 bitlik adres → buyruktaki 5 bitlik
alanlar.** Donanım kararı, ISA kodlamasını belirlemiş.

### I-type (`lw`): bellekten okuma

Gereken yol: Register File'dan **bir yazmaç okunacak** (`rs1`), bu
değerle immediate toplanarak **bellek adresi hesaplanacak**, o
adresteki değer hedef yazmaca (`rd`) yazılacak.

Buradaki yeni bileşen, buyruğun içindeki immediate alanını çıkarıp
32 bite genişleten birim. Slayttaki şemada adı **Imm Gen**.

Neden ayrı bir birim gerekiyor? Bölüm 58.4'te görüldüğü gibi
immediate alanı buyruk tipine göre farklı yerlerde duruyor: I-type'ta
tek parça `imm[11:0]`, S-type'ta ikiye bölünmüş, B-type'ta başka
biçimde. Imm Gen bu parçaları toplayıp doğru sırayla dizmek ve
işaret genişletmek (sign extension) zorunda.

İşaret genişletme Bölüm 44.1'deki kısayolun donanım karşılığı: 12
bitlik bir immediate 32 bite çıkarılırken üst 20 bit, immediate'in
en anlamlı bitiyle doldurulur. Böylece negatif offset'ler
(`lw x9, -8(x22)` gibi) doğru çalışır.

### B-type (`beq`): koşullu dallanma

Gereken yol: Register File'dan **iki yazmaç okunacak** (`rs1`, `rs2`),
karşılaştırma sonucuna göre (`Zero`) PC değeri ya `+4` ya da
**+Branch Target** olacak.

Bu, veriyoluna ikinci bir toplayıcı daha ekliyor: dallanma hedefini
hesaplayan `Add`. Yani tek çevrimli tasarımda **üç ayrı toplama
birimi** var:

| Birim | İşi |
|-------|-----|
| ALU | Aritmetik, adres hesabı, eşitlik kontrolü |
| PC+4 Adder | Sıradaki buyruğun adresi |
| Branch Adder | Dallanma hedefi (PC + offset) |

Üçü de aynı çevrimde çalışmak zorunda olduğu için paylaşılamıyor.
Bölüm 63.4'te söylenen "her iş için ayrı donanım" ilkesi burada
iyice belirginleşiyor.

Ve PC'nin iki kaynaktan birini seçmesi için bir **Mux** gerekiyor —
seçim sinyali `PCSrc`.

### S-type (`sw`): belleğe yazma

Gereken yol: Register File'dan **iki yazmaç okunacak** (`rs1`, `rs2`),
`rs1` içeriğiyle immediate toplanarak bellek adresi hesaplanacak, o
adrese `rs2` içeriği yazılacak.

`lw` ile `sw` arasındaki fark, veriyolunda küçük ama anlamlı:
`lw` bellekten okuyup yazmaca yazıyor, `sw` yazmaçtan okuyup belleğe
yazıyor. İkisi de aynı adres hesabını kullanıyor. Bu yüzden Data
Memory'ye hem `MemRead` hem `MemWrite` sinyali gerekiyor.

Ayrıca `sw` yazmaç dosyasına **hiçbir şey yazmıyor** — Bölüm 58.4'te
S-type'ın neden `rd` alanına ihtiyaç duymadığı buradan anlaşılıyor.

## 63.6 Birleşik veriyolu

Dört adımın sonunda ortaya çıkan şema, yedi buyruğun hepsini
çalıştırabilen tek bir veriyolu. Bileşenler ve aralarındaki
çoklayıcılar:

```
        ┌────────────────── PCSrc Mux ◄── Branch Adder
        │                       ▲
        ▼                       │
     ┌────┐   ┌──────────┐      │      ┌───────────┐
  ┌─►│ PC ├──►│ Instr.   ├──────┴─────►│  Imm Gen  │
  │  └────┘   │ Memory   │             └─────┬─────┘
  │     │     └────┬─────┘                   │
  │     │          │  ┌──────────────┐       ▼
  │     └─► +4 Add │  │  Registers   │   ALUSrc Mux
  │                └─►│  rs1 rs2 rd  ├──────►│
  │                   └──────┬───────┘       ▼
  │                          │            ┌─────┐   ┌──────────┐
  │                          └───────────►│ ALU ├──►│ Data Mem │
  │                                       └──┬──┘   └────┬─────┘
  │                                     Zero │           │
  └──────────────────────────────────────────┘    MemtoReg Mux ──► Registers
```

Şemadaki **üç çoklayıcı**, tasarımın esnekliğini sağlayan yerler:

| Mux | Seçim sinyali | Ne seçiyor |
|-----|---------------|------------|
| ALU'nun ikinci girişi | `ALUSrc` | `rs2` içeriği **veya** immediate |
| Data Memory sonrası | `MemtoReg` | ALU sonucu **veya** bellekten okunan |
| PC girişi | `PCSrc` | PC+4 **veya** dallanma hedefi |

Bu üç seçim, yedi buyruğun birbirinden farklılaştığı bütün noktaları
kapsıyor. Geri kalan her şey ortak.

Şemada dikkat çeken bir ayrıntı daha var: `Zero` sinyali ile denetimden
gelen `Branch` sinyali bir **AND kapısında** birleşip `PCSrc`'yi
üretiyor. Hocanın sözlü olarak "mimari bir numara" diye anlattığı
kısım bu:

```
PCSrc = Branch AND Zero
```

Dallanma ancak iki koşul birden sağlanırsa alınır: buyruk gerçekten
bir dallanma buyruğu olmalı (`Branch = 1`, denetimden gelir) **ve**
karşılaştırma tutmalı (`Zero = 1`, ALU'dan gelir). Tek bir AND kapısı,
"koşullu dallanma" kavramının tamamını gerçekliyor.

Bölüm 53.1'e geri bağlanıyor: `Zero`, ALU'nun çıkarma sonucunun sıfır
olup olmadığını söylüyor. `beq` için ayrı bir karşılaştırıcı yok;
zaten var olan çıkarma donanımı kullanılıyor.

## 63.7 Videoya özgü notlar

**İşletim sistemi sınırı.** Hocanın koyduğu kapsam uyarısı: bu
tasarımda işlemci buyrukları bellekten sırayla çekiyor. Gerçek
hayatta, çok görevli (multi-tasking) sistemlerde işletim sistemi
araya girip **context switch** yaparak PC'yi bambaşka adreslere
atlatabilir. Ders bu detaylara girmiyor; tamamen **bare-metal**
(çıplak donanım) seviyesinde kalıyor.

Bu uyarı kitabın kapsamı açısından önemli: buradan sonraki bütün
tasarım, kesme (interrupt), ayrıcalık seviyeleri ve sanal bellek
olmadan düşünülüyor.

**Bellek pazarı ve jeopolitik.** İşlemci-bellek ilişkisine girerken
hoca sektörel bir arka plan veriyor: DDR5, Flash ve SSD pazarı
işlemci pazarı kadar büyük, milyarlarca dolarlık ciro dönüyor ve
Samsung, Kioxia (Toshiba), Micron gibi şirketler sektöre hâkim.
ABD'nin Çin menşeli bellek çiplerine getirdiği kısıtlamaları da yarı
iletken sektörünün güncel bir ticaret savaşı örneği olarak
aktarıyor.

Bu, Bölüm 42.5'teki dikey entegrasyon anlatımının bellek tarafındaki
uzantısı.

---

**Bölüm 63 kaynak notu**

- **63.1** — `lecture09.pdf` s.11 ve `lecture10.pdf` s.2 (aynı slayt
  tekrarlanıyor). Hedef, yedi buyruk listesi ve Hennessy-Patterson
  atfı slayttadır. Bölüm 61.6 ile kapsam hesabı (%97) ve dört
  formatın temsil edildiği gözlemi bu kitabın eklemesidir.
- **63.2** — Aynı slayt. Derleyici/mikromimari ayrımı slayttadır;
  Microsoft derleyicisi ile GCC karşılaştırması **hocanın sözlü
  anlatımından**.
- **63.3** — `lecture10.pdf` s.3-4 (görsel olarak okundu). Veriyolu
  gereklilikleri listesi ve denetim tanımı slayttadır. Blok şemadaki
  sinyal adları (Branch, ALU operation, MemWrite, MemRead, RegWrite,
  Zero) şemadan okunmuştur. Port sayısı yorumu ve RISC-V'de bayrak
  yazmacı bulunmadığına dair not bu kitabın eklemesidir.
- **63.4** — s.5 (görsel olarak okundu). PC+4 gerekçesi ve CISC notu
  slayttadır (kırmızıyla yazılmış). 1 bayt / 15 bayt örneği ve
  kontrol mantığı yorumu **hocanın sözlü anlatımından**. Ayrı
  toplayıcının neden gerektiği ve Bölüm 65 ile bağlantı bu kitabın
  eklemesidir.
- **63.5** — `lecture10.pdf` s.6-10. Dört buyruk tipinin veriyolu
  gereksinimleri slayttadır. 5 bitlik adres zorunluluğu ve adres
  çözücü vurgusu **hocanın sözlü anlatımından**; "donanım kararı ISA
  kodlamasını belirlemiş" yorumu ve Imm Gen'in işaret genişletme
  görevi bu kitabın eklemesidir.
- **63.6** — s.11 (görsel olarak okundu). Birleşik şema ve sinyal
  adları (`PCSrc`, `ALUSrc`, `MemtoReg`, `RegWrite`, `MemRead`,
  `MemWrite`) şemadan okunmuştur. Üç toplama birimi ve üç çoklayıcı
  tablosu bu kitabın düzenlemesidir. `PCSrc = Branch AND Zero`
  ilişkisi şemadaki AND kapısından okunmuş, gerekçesi **hocanın
  sözlü anlatımıyla** birleştirilmiştir.
- **63.7** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** Bu bölüm ve Bölüm 63–67'nin tamamı için depoda kod
  **yok** (—). Doğrulama slayt ve video karşılaştırmasıyla sınırlıdır.

---
