# Bölüm 67 — Boru Hattı Tehlikeleri (Hazards)

Bölüm 66 boru hattının teorik CPI'sını 1 olarak verdi ve sonunda bir
uyarı koydu: pratikte bu değere genellikle ulaşılamaz. Bu bölüm bunun
nedenini ve kaybın ne kadarının kurtarılabildiğini işliyor.

Slaydın açılışı: *"Boru hattı ile ideal olan CPI'nın 1 olmasıdır. Fakat
bazı boru hattı tehlikeleri yüzünden bu mümkün olmamaktadır."*

Üç tür tehlike var.

## 67.1 Üç tehlike türü

Slayttaki tanımlar (Patterson ve Hennessy'nin *Computer Organization and Design* kitabından):

**1) Structural Hazard (yapısal tehlike)** — Planlanan bir buyruk,
donanım o buyruk kombinasyonunu desteklemediği için doğru saat
çevriminde yürütülemez.

**2) Data Hazard (veri tehlikesi)** — Planlanan bir buyruk,
yürütülmesi için gereken veri henüz hazır olmadığı için doğru saat
çevriminde yürütülemez.

**3) Control Hazard (kontrol tehlikesi)** — Getirilen buyruk,
yürütülmesi gereken buyruk değildir; bu yüzden doğru buyruk doğru saat
çevriminde yürütülemez. Yani buyruk adresi akışı boru hattının
beklediği gibi değildir.

Üçünün ortak yanı: **hepsi örtüşmenin (Bölüm 66.1) yan ürünü.** Tek
çevrimli tasarımda hiçbiri yoktu, çünkü aynı anda tek buyruk vardı.

## 67.2 Yapısal tehlike ve çözümü

Slayt sorunu iki satırda özetliyor:

> Register File'a aynı saat vuruşunda paralel olarak yazma ve okuma
> yapılabilmeli.
> Memory'den aynı saat vuruşunda iki okuma ya da okuma ve yazma
> yapılabilmeli.

Sebep, boru hattı diyagramına bakınca görünüyor. Beş buyruk üst üste
bindiğinde aynı çevrimde şunlar oluyor:

```
buyruk 1:  IF  DEC  EXE  MEM  WB   ← WB: yazmaç dosyasına YAZIYOR
buyruk 2:      IF   DEC  EXE  MEM  ← MEM: belleğe erişiyor
buyruk 3:           IF   DEC  EXE
buyruk 4:                IF   DEC  ← DEC: yazmaç dosyasından OKUYOR
buyruk 5:                     IF   ← IF: bellekten OKUYOR
                              ▲
                         aynı çevrim
```

Aynı çevrimde yazmaç dosyasına hem yazılıyor (WB) hem okunuyor (DEC);
ve belleğe hem buyruk getirmek için (IF) hem veri erişimi için (MEM)
gidiliyor.

**Çözüm ikili:**

- **Yazmaç dosyası aynı çevrimde hem yazılıp hem okunabilmeli** — iki
  okuma ve bir yazma portu bulunur; o çevrimde yazılan değerin
  okunabilmesi için yaygın uygulama, yazmanın çevrimin ilk yarısında,
  okumanın ikinci yarısında yapılmasıdır.
- **Aynı çevrimde iki bellek erişimi sağlanmalı** — yaygın çözüm,
  Instruction Memory ve Data Memory'nin ayrı bloklar olmasıdır.

Ayrı buyruk ve veri belleği, hocanın sözlü olarak vurguladığı
**Harvard mimarisi** kararıdır (tanımı Bölüm 57.2'de); aynı tehlike çift
portlu tek bir bellekle de giderilebilir.

Burada Bölüm 65.2'deki kazanç geri veriliyor. Orada çok çevrimli
tasarım iki belleği tek belleğe indirmişti. Boru hattında ise örtüşme
yüzünden iki bellek (ya da çift portlu bir bellek) tekrar gerekli
oluyor.

| | Bellek | Sebep |
|---|--------|-------|
| Tek çevrimli | 2 blok | Aynı çevrimde iki erişim |
| Çok çevrimli | **1 blok** | Erişimler farklı çevrimlerde |
| Boru hatlı | 2 blok (ya da çift portlu 1 blok) | Örtüşme yüzünden yine aynı çevrimde |

Boru hattının bedeli yalnızca aşama yazmaçları (Bölüm 66.5) değil;
çok çevrimlinin alan kazancından da vazgeçmek.

## 67.3 Veri tehlikesi

Slaydın tanımı: *"Boru hattındaki bir buyruk, daha önceden işlenmeye
başlayan ama hâlâ boru hattında olan başka bir buyruğa bağımlı ise veri
tehlikesi meydana gelir."*

Slayttaki örnek:

```asm
add x19, x0, x1
sub x2,  x19, x3
and x4,  x19, x3
or  x5,  x19, x3
```

`add` buyruğu `x19`'u üretiyor; sonraki üç buyruk da ona bağımlı.
Zamanlama şöyle:

```
add x19,x0,x1   IF(1) DEC(2) EXE(3) MEM(4) WB(5)   ← x19 ancak 5'te yazılıyor
sub x2,x19,x3         IF(2) DEC(3) ...             ← x19'u 3'te istiyor  (2 erken)
and x4,x19,x3               IF(3) DEC(4) ...       ← x19'u 4'te istiyor  (1 erken)
or  x5,x19,x3                     IF(4) DEC(5) ... ← x19'u 5'te istiyor  (tam zamanında)
```

`or` sorunsuz, çünkü yazmaç dosyası çevrimin ilk yarısında yazıp
ikinci yarısında okuyor (67.2); WB(5) ve DEC(5) aynı çevrimde
olabiliyor. Sorunlu olan `sub` ve `and`.

### En basit çözüm: bubble / stall

Slaydın gösterdiği ilk çözüm, bağımlı buyruğu bekletmek — araya boş
çevrimler (**bubble**) koymak:

```
add x19,x0,x1   IF  DEC  EXE  MEM  WB
sub x2,x19,x3                  IF  DEC  EXE  MEM  WB
and x4,x19,x3                       IF  DEC  EXE  MEM  WB
or  x5,x19,x3                            IF  DEC  EXE  MEM  WB
```

Çizim beklemeyi sadeleştirerek gösterir: `sub` aslında 2. çevrimde
getirilir, bağımlılık Decode aşamasında fark edilir ve buyruk orada
bekletilir; kayıp yine iki çevrimdir.

Çalışıyor ama bedeli ağır. Hoca sözlü olarak bunun kolaya kaçmak
olduğunu söylüyor: boru hattının kazancının önemli bir kısmı geri
veriliyor.

Sayıyla: buyrukların belirli bir oranı, iki bubble gerektiren bir
bağımlılık taşıyorsa,

| Bağımlılık oranı | CPI |
|------------------|-----|
| %10 | 1,20 |
| %20 | 1,40 |
| %30 | 1,60 |

Bölüm 66.2'deki 4,00× hızlanma tavanı, %20 bağımlılıkta 2,86×'e
düşer.

### Asıl çözüm: forwarding

Slayt asıl çözümü ayrı bir başlıkta veriyor: **forwarding** (veri
iletme, bypass).

Fikir şu: `add`'in sonucu aslında **EXE aşamasının sonunda (3.
çevrimde) hazır.** Yazmaç dosyasına yazılması iki çevrim sonra
oluyor, ama değer donanımda zaten var. Öyleyse beklemek yerine, ALU
çıkışındaki taze sonucu doğrudan bir sonraki buyruğun ALU girişine
**geri iletmek** mümkün.

```
add x19,x0,x1   IF  DEC  EXE  MEM  WB
                           └─┐ (forward)
sub x2,x19,x3       IF  DEC  EXE  MEM  WB
```

Beklemeye gerek kalmıyor:

```
add x19,x0,x1   IF  DEC  EXE  MEM  WB
sub x2,x19,x3       IF  DEC  EXE  MEM  WB
and x4,x19,x3           IF  DEC  EXE  MEM  WB
or  x5,x19,x3               IF  DEC  EXE  MEM  WB
```

`sub` değeri `add` MEM aşamasındayken, `and` ise `add` WB
aşamasındayken iletilen yoldan alır. Bu örnekte CPI tekrar 1'e
dönüyor.

Bedeli donanım: ALU'nun her girişine bir **mux** eklenmesi ve o
mux'ları yöneten bir **Forwarding Unit**. Bu birim, EXE aşamasındaki
buyruğun kaynak yazmaçlarını (`rs1`, `rs2`) MEM ve WB aşamalarındaki
buyrukların hedef yazmaçlarıyla (`rd`) sürekli karşılaştırıyor;
eşleşme varsa, öndeki buyruk yazmaca yazıyorsa (`RegWrite`) ve hedef
`x0` değilse mux'u çeviriyor. Hem MEM hem WB eşleşirse daha yeni olan
MEM değeri seçiliyor.

Hocanın değerlendirmesi: donanımsal karmaşıklık yaratmasına rağmen
forwarding, başarım açısından çok değerli bir tasarım hilesi.

### Forwarding'in yetmediği yer: load-use hazard

Slayt bir sonraki adımda soruyu tersine çeviriyor: *"LOAD DATA
HAZARDS – FORWARDING ??"*

```asm
lw  x19, 0(x1)
sub x2,  x19, x3
```

Fark kritik. `add`'in sonucu EXE'de (3. çevrim) hazırdı. Ama `lw`'nin
verisi **bellekten geliyor** ve ancak MEM aşamasının sonunda
(4. çevrim) hazır oluyor. `sub` ise onu EXE aşamasının başında, yani
aynı 4. çevrimin başında istiyor; veri ancak o çevrimin sonunda hazır
olduğu için bir çevrim geç kalıyor.

```
lw  x19,0(x1)   IF(1) DEC(2) EXE(3) MEM(4) ← veri 4. çevrimin sonunda hazır
sub x2,x19,x3         IF(2) DEC(3) EXE(4)  ← veriyi 4. çevrimin başında istiyor
```

Hocanın sözlü benzetmesi zaman makinesi üzerine: iletme burada işe
yaramaz, çünkü veriyi geçmişe göndermek gerekirdi.

Bu duruma **load-use hazard** denir ve buyruk sırası değişmediği
sürece donanımdaki çözümü **bir çevrim stall**:

```
lw  x19,0(x1)   IF  DEC  EXE  MEM  WB
                                └─┐ (forward)
sub x2,x19,x3       IF  DEC  ···  EXE  MEM  WB
                             bubble
```

Bir çevrim beklendikten sonra forwarding devreye girebiliyor.

Yani forwarding veri tehlikelerinin çoğunu çözüyor ama **hepsini
değil.** Bu beş aşamalı düzende, yüklenen değeri hemen sonraki buyruk
EXE aşamasında kullanıyorsa bir çevrim kaybedilir.

### Derleyicinin katkısı

Slaytlar son bir çözüm gösteriyor: **buyrukları yeniden sıralamak.**

Örnek program:

```asm
lw  x1, 0(x31)
lw  x2, 4(x31)
add x3, x1, x2     ← x2'ye bağımlı, bir önceki lw'den hemen sonra
sw  x3, 12(x31)
lw  x4, 8(x31)
add x5, x1, x4     ← x4'e bağımlı, bir önceki lw'den hemen sonra
sw  x5, 16(x31)
```

İki load-use hazard var. Derleyici üçüncü `lw`'yi yukarı taşırsa:

```asm
lw  x1, 0(x31)
lw  x2, 4(x31)
lw  x4, 8(x31)     ← yukarı taşındı
add x3, x1, x2     ← artık araya bir buyruk girdi
sw  x3, 12(x31)
add x5, x1, x4
sw  x5, 16(x31)
```

Her iki load-use çiftinin arasına da en az bir buyruk girdi ve stall
gereksiz hâle geldi. Program aynı işi yapıyor, yalnızca sıra değişti;
taşınan `lw`'nin okuduğu adres (`8(x31)`) ile önüne geçtiği `sw`'nin
yazdığı adres (`12(x31)`) farklı olduğu için taşıma sonucu
değiştirmiyor.

Bu, kitabın birkaç yerinde geçen fikrin en net örneği: **derleyici
mikromimariyi bilirse daha iyi kod üretir.** Bölüm 57.7'de hocanın
"yazılımcı neden donanım bilsin" argümanı, Bölüm 63.2'deki
derleyici/mikromimari sorumluluk paylaşımı ve burası aynı şeyi
söylüyor. Bölüm 47.7'deki denklemde derleyici buyruk sayısını
değiştirmeden **CPI'yı** iyileştiriyor.

## 67.4 Kontrol tehlikesi

Slaydın tanımı: *"Boru hattındaki bir buyruğun sonucuna göre bir
sonraki saat vuruşunda hangi buyruğun fetch edileceği belirsizse
kontrol tehlikesi mevcuttur."*

```asm
add x4, x5, x6
beq x1, x0, 40
or  x7, x8, x9      ← beq atlarsa bu buyruk çalışmamalıydı
```

Sorun zamanlamada: `beq`'in getirildiği çevrim 1 sayılırsa, sonucu
EXE aşamasında (3. çevrim) belli oluyor. Ama IF aşaması durmuyor —
2. ve 3. çevrimde zaten iki buyruk çekilmiş oluyor.

En basit çözüm yine **bubble**: `beq`'in sonucu belli olana kadar
beklemek. Bedeli, dallanmanın hangi aşamada karara bağlandığına göre
değişir:

- **EXE'de karar:** karşılaştırmayı ALU yapar. Sonuç EXE'nin sonunda belli
  olur ve sonraki çevrimde kullanılır; kayıp **iki çevrimdir.** Bu kitabın
  işlemcisi böyledir ve aşağıdaki hesaplar bunu temel alır.
- **DEC'te karar:** yazmaç dosyasının çıkışına ayrı bir karşılaştırıcı
  konur, hedef adres de bu aşamada hesaplanır; kayıp **bir çevrimdir.**
  Slayttaki çizim tek bubble gösterir ve doğru buyruğu `beq`'in EXE
  çevrimiyle aynı çevrimde getirir; bu zamanlama böyle bir tasarıma karşılık
  gelir.

Kararı öne almanın da bedeli var. Ek donanım gerekir ve DEC aşaması uzadığı
için saat periyodu büyüyebilir. Veri tehlikesi de ağırlaşır: `beq`'in
karşılaştıracağı değeri hemen önceki buyruk üretiyorsa iletme (forwarding)
bile yetmez, `beq` DEC'te bir çevrim bekler; önceki buyruk `lw` ise iki
çevrim bekler.

Bölüm 61.6'daki tabloya göre dallanma buyrukları tamsayı programlarının
**%34'ünü** oluşturuyor. Her dallanmada iki çevrim kaybedilirse:

```
CPI = 1 + 0,34 × 2 = 1,68
```

Bu durumda Bölüm 66.2'deki 4,00× hızlanma tavanı yaklaşık 2,38×'e
düşer. Bölüm 61.6'daki notta belirtildiği gibi başka kaynaklar dallanma
payını bunun yarısı kadar veriyor; %17 ile CPI 1 + 0,17 × 2 = 1,34, tavan
yaklaşık 2,99× olur.

### Tahmin etmek

Slaydın çözümü: **beklemek yerine tahmin etmek.**

> Branch buyruğunun doğru olduğunu kabul ederek bir sonraki buyruğu
> ilgili bellek adresinden getiriyoruz. Doğru tahminde bulunduysak
> sorun yok, işlemci hiç beklemeden işleyişe devam etmiş oldu.
> Peki ya yanlış tahminde bulunulduysa?
> Bu durumda boru hattı boşaltılır (**flush**) ve yanlış getirilen
> buyruk için yapılan işlemler iptal edilir. Doğru buyruk fetch edilip
> işleme devam edilir.

Boşaltılan, yalnızca `beq`'ten sonra yanlış yoldan getirilen
buyruklardır (bu bölümün hesabında iki buyruk); `beq` ve ondan önceki
buyruklar yoluna devam eder.

Tahmin edilen hedef adresin buyruk getirme aşamasında hazır olduğu
varsayılırsa (bunu sağlayan yapı bu alt bölümün sonunda anlatılıyor) ceza
yalnızca **yanlış tahminde** ödenir:

```
CPI = 1 + (dallanma oranı) × (yanılma oranı) × 2
```

Yanılma oranı = 1 − tahmin isabeti; 2 = yanlış tahmin cezası (çevrim).

Tahmin isabetinin ne kadar belirleyici olduğu buradan görünüyor:

| Tahmin isabeti | CPI (dallanma oranı %34) | CPI (dallanma oranı %17) |
|----------------|--------------------------|--------------------------|
| %0 (hep yanlış) | 1,68 | 1,34 |
| %50 | 1,34 | 1,17 |
| %90 | 1,07 | 1,03 |
| %95 | 1,03 | 1,02 |

İsabet %50'den %95'e çıktığında CPI, %34'lük payla 1,34'ten 1,03'e, %17'lik
payla 1,17'den 1,02'ye iniyor; yanlış tahmin cezası büyüdükçe bu fark da
büyür. Slaydın ifadesi: *"Branch
tahmin algoritmaları işlemci başarımında çok önemli bir rol
oynamaktadır. Bu konuda çok detaylı araştırmalar yapılmıştır ve
yapılmaya devam etmektedir."*

Bu, Bölüm 65.3'te çok çevrimli tasarımın 2. adımında görülen
spekülatif hesabın çok daha agresif hâli: orada dallanma hedefi
"ihtimale karşı" hesaplanıyordu, burada dallanmanın sonucu tahmin
edilip **üzerine iş yapılıyor.**

### Statik ve dinamik tahmin

Slayt iki yöntem tanıtıyor.

**Statik tahmin.** Dallanma baştan "taken" (dallanma gerçekleşir, hedef
adrese atlanır; kısaca T) ya da "not taken" (gerçekleşmez, sıradaki
buyrukla devam edilir; kısaca NT) kabul edilir ve hep öyle davranılır. Slaydın notu: genel olarak
**not taken** almak daha isabetli olur — *"bir for döngüsünü
düşünün."*

> Slaydın bu notu ilk bakışta ters görünebilir, çünkü bir döngü çoğu
> turda geri atlar. Sonuç, Bölüm 59.4'teki gibi çıkış koşulu döngü
> başında sınanan kalıp için geçerlidir; koşul döngü sonunda
> sınanırsa geriye dallanma çoğu turda alınır ve "taken" tahmini daha
> isabetli olur. Yaygın statik kural, geriye dallanmayı taken, ileriye
> dallanmayı not taken saymaktır. Bölüm 59.4'teki döngü kalıbında
> koşul ters çevrilip döngü **çıkışı** dallanmaya konuyor (başta
> `bge s0, t0, done`, sonda koşulsuz `j for`). O dallanma N turun her
> birinde "not taken" olur, yalnızca döngüden çıkarken bir kez
> "taken". Gövdesi N kez çalışan bir döngüde dallanma N+1 kez
> yürütülür; isabet oranı `N/(N+1)`.
>
> Bu kalıbın dışında slaydın genellemesi tutmaz. Onur Mutlu'nun *Digital
> Design and Computer Architecture* slaytlarına göre (Bahar 2026, Ders 17,
> s. 17) koşullu dallanmalarda hep "not taken" demek yaklaşık %30–40, hep
> "taken" demek yaklaşık %60–70 isabet sağlar. "Not taken" tahmininin
> üstünlüğü isabette değil, kolaylıktadır: hedef adresi önceden bilmek
> gerekmez.

**Dinamik tahmin.** Dallanmaların geçmiş sonuçları (taken / not taken)
küçük bir bellekte tutulur ve sonraki tahmin bu geçmişe göre yapılır. Slaydın
sorduğu soru: son üç dallanma "taken" tahmin edilip hatalı çıktıysa,
dördüncüyü yine taken mı alırsınız?

Slaytta bunun bir örneği veriliyor: **2 bitlik bir
dallanma tahmin durum makinesi.** İki bit son iki sonucu değil,
geçmişi özetleyen dört durumdan birini kodlar:

```
          not taken             not taken              not taken
Güçlü T  ──────────►  Zayıf T  ──────────►  Zayıf NT  ──────────►  Güçlü NT
         ◄──────────           ◄──────────            ◄──────────
            taken                 taken                  taken
```

Güçlü T "taken" sonucunda, Güçlü NT "not taken" sonucunda kendinde
kalır.

| Durum | Tahmin | Sonuç taken ise | Sonuç not taken ise |
|-------|--------|-----------------|---------------------|
| Güçlü T | taken | Güçlü T | Zayıf T |
| Zayıf T | taken | Güçlü T | Zayıf NT |
| Zayıf NT | not taken | Zayıf T | Güçlü NT |
| Güçlü NT | not taken | Zayıf NT | Güçlü NT |

İki bit kullanmanın mantığı: güçlü bir durumdayken tahminin yön
değiştirmesi için **iki ardışık yanılma** gerekiyor; zayıf durumda tek
yanılma yeter. Tek bitlik bir tahminci, tekrar tekrar çalıştırılan
bir döngünün son turunda yanılıp yön değiştirir ve aynı döngüye
yeniden girildiğinde ilk turda tekrar yanılır — iki bit, döngünün her
çalıştırılışındaki iki hatayı bire indiriyor. Koşulu döngü sonunda
sınanan, 10 turluk bir döngü 20 kez çalıştırılarak yapılan hesapta bir
bitlik tahminci 39, iki bitlik tahminci 20 kez yanıldı.

Bu, Bölüm 51.3'te kurulan Moore makinesinin işlemci tasarımındaki bir
uygulamasıdır.

### Hedef adres nereden geliyor?

Dallanmanın yönünü tahmin etmek tek başına yetmez. "Taken" tahmin
edildiğinde hedef adres, dallanma buyruğu daha getirilirken gerekir. Oysa o
sırada getirilen buyruğun dallanma olup olmadığı bile belli değildir; hedef
adres ancak buyruk çözüldükten sonra hesaplanır. Slaytlar bu soruyu
işlemiyor.

Yaygın çözüm **dallanma hedef tamponudur (branch target buffer, BTB)**: PC
ile aranan küçük bir önbellek. Her satırında daha önce yürütülmüş bir
dallanmanın adresi ve hedefi durur. Buyruk getirilirken PC burada da aranır:

- PC tamponda varsa getirilen buyruk bir dallanmadır. Yön tahmini "taken"
  ise bir sonraki buyruk, tamponda yazılı hedeften getirilir.
- PC tamponda yoksa ya da tahmin "not taken" ise `PC + 4` ile devam edilir.

`beq` gibi dallanmalarda hedef, buyruğun kendi adresine sabit bir ofset
eklenerek bulunur ve her yürütmede aynıdır; bu yüzden bir kez kaydedilen
hedef sonraki sefer de geçerlidir. Tamponda henüz bulunmayan bir dallanma
alınırsa (örneğin ilk yürütülüşünde) yanlış tahmindeki gibi ceza ödenir.
Yukarıdaki CPI tablosu bu kaybı saymaz.

## 67.5 Boru hatlı veriyolunda gözden kaçan bir ayrıntı

Slaytların son ikisi "A PIPELINE PROBLEM!" başlığını taşıyor ve
boru hatlı veriyolu şemasında ince ama kritik bir eksiği gösteriyor.

Beş aşamalı şemada Writeback, sonucu yazmaç dosyasının `WD3` (write
data) girişine geri gönderiyor. Ama bir sorun var: **hangi yazmaca
yazılacağı bilgisi nerede?**

Hedef yazmaç adresi (`rd`, buyruğun `[11:7]` bitleri) Decode
aşamasında okunuyor. Ama Writeback üç çevrim sonra gerçekleşiyor ve
o sırada Decode aşamasında **bambaşka bir buyruk** var. `rd` alanı
çoktan kaybolmuş.

Çözüm, slaytlardaki ikinci şemanın gösterdiği gibi, `rd` adresinin de
aşama yazmaçları boyunca taşınması.

```
RdD → RdE → RdM → RdW
```

Yani buyruğun hedef yazmaç adresi, buyrukla birlikte boru hattında
yolculuk ediyor ve Writeback'te doğru adres elde hazır oluyor.

Bu ayrıntı, Bölüm 66.5'te söylenen "aşama yazmaçlarının maliyeti"
konusunu somutlaştırıyor: boru hattı yazmaçları yalnızca veriyi
değil, **hedef yazmaç adresini de** taşımak zorunda. Aynı şey
kontrol sinyalleri için de geçerli — ana kontrol biriminin buyruktan
çözdüğü sinyaller Decode'da üretiliyor ve kullanılacakları aşamaya
kadar taşınıyor; örneğin `MemWrite` MEM aşamasına, `RegWrite` ve
`MemtoReg` ise WB aşamasına kadar gidiyor.

### Kuralların çalıştırılarak sınanması

67.2–67.5'teki kurallar kitap için Verilog'a çevrilen beş aşamalı
işlemcide (`boru_hatti`) sınandı. İletme (forwarding) ve dallanma tahmini
açılıp kapatılabiliyor. Bölüm 63.6'daki 300 rastgele program üç ayarda da
yorumlayıcıyla aynı sonucu verdi. Her programın çevrim sayısı ayrıca bu
bölümdeki kurallarla elle hesaplandı; hesap ile simülasyon hiçbir
programda ayrışmadı. Bölümdeki örneklerin çevrim sayıları:

| Örnek | İletme yok | İletme var |
|-------|-----------|-----------|
| `add`/`sub`/`and`/`or` (4 buyruk) | 10 | **8** (bekleme yok) |
| `lw` ve onu izleyen `sub` (2 buyruk) | 8 | 7 (bir bekleme) |
| Derleyici örneği, özgün sıra (7 buyruk) | 19 | 13 (iki bekleme) |
| Derleyici örneği, yeniden sıralanmış (7 buyruk) | 16 | **11** (bekleme yok) |

Beklemesiz bir akışta çevrim sayısı buyruk sayısı + 4'tür. Alınan her
dallanma iki çevrim ekledi. %34'ü alınan dallanma olan 100 buyrukluk
programda CPI, boru hattının dolduğu ilk 4 çevrim çıkarıldığında
67.4'teki gibi 1,68 oldu.

## 67.6 Toplam tablo: boru hattı gerçekte ne kazandırıyor?

Bölüm 66.2'deki ideal hızlanma 4,00×'ti. Tehlikeler bunu ne kadar
aşağı çekiyor?

Bölüm 61.6'daki dallanma payıyla (tabloda %34, aynı bölümdeki nota göre
%17) kaba bir tahmin; load'ların
bütün buyrukların %21'i olduğu (veri transferlerinin toplam payı
%35'tir) ve load'ların yarısında load-use hazard görüldüğü
varsayılıyor:

```
CPI = 1 + (dallanma payı) × (yanılma oranı) × 2 + 0,21 × 0,5 × 1
hızlanma = 4,00 / CPI
```

| Dallanma tahmin isabeti | CPI (%34) | Hızlanma (%34) | CPI (%17) | Hızlanma (%17) |
|-------------------------|-----------|----------------|-----------|----------------|
| %50 | 1,45 | 2,77× | 1,28 | 3,14× |
| %90 | 1,17 | 3,41× | 1,14 | 3,51× |
| %95 | 1,14 | 3,51× | 1,12 | 3,57× |

İdeal 4,00× ile bu tahmin arasındaki fark, tehlikelerin bedeli.
Hızlanma, yuvarlanmamış CPI ile hesaplanmıştır.

> Bu hesap **bu kitabın tahminidir**; slaytlar bu birleştirmeyi
> yapmıyor. Varsayımlar (load'ların bütün buyrukların %21'i olduğu,
> load'ların yarısında load-use, forwarding'in diğer bütün veri
> tehlikelerini çözdüğü, tahmin edilen hedef adresin buyruk getirme
> aşamasında hazır olduğu, yanlış tahmin cezasının iki çevrim olduğu)
> yalnızca örnek niteliğindedir, ölçüme dayanmaz; bellek gecikmeleri
> gibi başka kayıp kaynakları hesaba katılmamıştır.

Yine de mesaj net: boru hattı tasarımının başarımı **dallanma
tahmininin isabetine** duyarlı. Dallanma payı ne kadar büyükse bu
duyarlılık da o kadar artar.

Yöntem ve Kaynaklar bölümünde görüldüğü gibi superscalar ve out-of-order execution
konuları dönem içinde syllabus'tan düşmüştü. Superscalar tasarım
çevrim başına birden çok buyruk başlatarak CPI'yı 1'in altına
indirmeyi, out-of-order execution ise tehlikelerden doğan beklemeleri
azaltmayı amaçlar.

## 67.7 Yedi buyruktan tam RV32I'ya

Bu kısımda kurulan işlemciler yedi buyruğu destekler ve her belleğin tek
çevrimde cevap verdiğini varsayar. İki sınırın da kalkabileceğini göstermek
için kitapta beş aşamalı işlemcinin genişletilmiş bir hâli yazıldı. Yapı
aynıdır: iletme, load-use beklemesi ve EX aşamasında çözülen dallanma. İki şey
değişti:

- **Buyruk kümesi.** RV32I'nın 40 buyruğu ve `fence.i` desteklenir. Yeni
  gelenler ALU'nun kalan işlemleri, `lui`/`auipc`, `jal`/`jalr`, altı
  dallanma, bayt ve yarım word erişimleridir. `ecall` ve `ebreak`
  işlemciyi durdurur; kesme, CSR ve ayrıcalık düzeyi yoktur.
- **Bellek sinyali.** İki bellek de birer `hazir` sinyali verir. Biri 0 iken
  bütün aşamalar durur; önbellek bu sayede bağlanır (Bölüm 71.5).

Denetim birimi büyüse de çekirdek 86 satırdır. `dogrulama/kisim-3/rv32i`
klasöründeki `cekirdek.v`, 67.2–67.5'teki kuralların hangi satırda
uygulandığını yorumlarla gösterir.

### Resmî sınamalar

RISC-V topluluğunun `riscv-tests` deposunda her buyruk için ayrı bir sınama
programı bulunur. RV32I'yı kapsayan `rv32ui` kümesinde 43 program vardır.
İşlemci, denenen yedi önbellek ayarının hepsinde bunların 42'sini geçti.
Geçmeyen `ma_data`, hizasız bellek erişimini donanımın yapmasını bekler;
belirtim bunu zorunlu tutmaz ve bu işlemci desteklemez.

Sınamalar iki hatayı yakaladı; ikisi de öğreticidir.

**İşaretli kaydırma.** `sra`, `srai` ve `lui` ilk denemede kaldı. ALU'daki
satır şöyleydi:

```verilog
y = altE ? $signed(s1) >>> s2[4:0] : s1 >> s2[4:0];
```

Verilog'da bir ifadenin işaretli sayılması için bütün işlenenlerinin
işaretli olması gerekir. `?:` işlecinin iki kolu aynı ifadenin
işlenenleridir; ikinci kol işaretsiz olduğundan birincideki `>>>` de
işaretsiz kaydırmaya dönüşür. `$signed` yazılı olduğu hâlde işaret biti
çoğaltılmaz. Çözüm, işaretli kaydırmayı ayrı bir `wire` satırına almaktır.

**`fence.i`.** Bu buyruk, belleğe yeni yazılmış kodun çalıştırılmasından önce
gelir: veri önbelleğindeki değişiklikleri belleğe indirir, buyruk önbelleğini
geçersiz kılar. İlk yazımda, geçersiz kılma sürerken buyruk önbelleğinin
çıkışı boru hattına alınıyordu. Resmî `fence_i` sınaması, varsayılan
direct-mapped önbellekle bu hatayı görmeden geçti; hata, önbellek ayarı
değiştirilince ortaya çıktı. Hatayı her ayarda yakalayan on altı satırlık ek
bir sınama yazıldı (`fence_i_bitisik.S`). Çıkan ders şudur: **bir sınamayı
geçmek, sınamanın denediği durum için geçerlidir.** Aynı sınamaları farklı
donanım ayarlarıyla yinelemek ucuz ve etkili bir yoldur.

### Kaç MHz?

Çekirdek, önbellekler olmadan, açık kaynak akışla (Bölüm 17.5) bir Artix-7
XC7A100T'ye yerleştirildi. Sekiz yerleştirmede en uzun yol 15,8 ile 18,1 ns
arasında, ortancası 16,5 ns çıktı; bu yaklaşık 60 MHz'dir. Yolun %86'sı
hücrelerde değil bağlantılarda geçer. Çekirdeğin kendisi 408 flip-flop
kullanır; yazmaç dosyası flip-flop'lara değil LUT belleğine (`RAM32M`)
yerleşir. Tasarım kartta çalıştırılmadı.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 23. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture12.pdf ders notundandır. Depoda bu bölümün kodu yoktur. 67.4'teki EXE/DEC karşılaştırması, statik tahmin isabetleri ve dallanma hedef tamponu, Oğuz Ergin'in "Bilgisayar Mimarisi" ve Onur Mutlu'nun "Digital Design and Computer Architecture" (Bahar 2026) ders slaytlarıyla karşılaştırılarak eklendi. 67.7 bu kitabın eklemesidir; sınamalar github.com/riscv-software-src/riscv-tests deposundandır.*
