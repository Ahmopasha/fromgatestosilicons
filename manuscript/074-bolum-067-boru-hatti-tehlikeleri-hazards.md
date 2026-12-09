# Bölüm 67 — Boru Hattı Tehlikeleri (Hazards)

Bölüm 66 boru hattının teorik CPI'ını 1 olarak verdi ve sonunda bir
uyarı koydu: pratikte bu imkânsız. Bu bölüm neden imkânsız olduğunu
ve ne kadar kurtarılabildiğini işliyor.

Slaydın açılışı: *"Boru hattı ile ideal olan CPI'nın 1 olmasıdır. Fakat
bazı boru hattı tehlikeleri yüzünden bu mümkün olmamaktadır."*

Üç tür tehlike var.

## 67.1 Üç tehlike türü

Slayttaki tanımlar (Hennessy-Patterson'dan):

**1) Structural Hazard (yapısal tehlike)** — Planlanan bir buyruk,
donanım o buyruk kombinasyonunu desteklemediği için doğru saat
çevriminde yürütülemez.

**2) Data Hazard (veri tehlikesi)** — Planlanan bir buyruk,
yürütülmesi için gereken veri henüz hazır olmadığı için doğru saat
çevriminde yürütülemez.

**3) Control Hazard (kontrol tehlikesi)** — Getirilen buyruk,
ihtiyaç duyulan buyruk olmadığı için doğru buyruk doğru çevrimde
yürütülemez; yani buyruk adresi akışı boru hattının beklediği gibi
değildir.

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

- **Yazmaç dosyası çift portlu olmalı** — aynı çevrimde yazma ve
  okuma yapabilmeli. Yaygın uygulama, yazmanın çevrimin ilk yarısında,
  okumanın ikinci yarısında yapılmasıdır.
- **Bellek ayrılmalı** — Instruction Memory ve Data Memory fiziksel
  olarak ayrı bloklar olmalı.

İkinci madde, hocanın sözlü olarak vurguladığı **Harvard mimarisi**
kararıdır: buyruk ve veri bellekleri ayrı olmalı, ya da tek bellek
çift portlu olmalı.

Ve burada Bölüm 65.2 ile bir çelişki ortaya çıkıyor. Orada çok
çevrimli tasarımın en büyük kazancı, iki belleği tek belleğe
indirmekti. Boru hattı o kazancı **geri veriyor**: örtüşme yüzünden
iki bellek tekrar gerekli oluyor.

| | Bellek | Sebep |
|---|--------|-------|
| Tek çevrimli | 2 blok | Aynı çevrimde iki erişim |
| Çok çevrimli | **1 blok** | Erişimler farklı çevrimlerde |
| Boru hatlı | 2 blok | Örtüşme yüzünden yine aynı çevrimde |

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

Dördü de `x19`'a bağımlı. Zamanlamaya bakalım:

```
add x19,x0,x1   IF(1) DEC(2) EXE(3) MEM(4) WB(5)   ← x19 ancak 5'te yazılıyor
sub x2,x19,x3         IF(2) DEC(3) ...             ← x19'u 3'te istiyor  (2 erken)
and x4,x19,x3               IF(3) DEC(4) ...       ← x19'u 4'te istiyor  (1 erken)
or  x5,x19,x3                     IF(4) DEC(5) ... ← x19'u 5'te istiyor  (tam zamanında)
```

`or` sorunsuz, çünkü 67.2'deki çift portlu yazmaç dosyası sayesinde
WB(5) ve DEC(5) aynı çevrimde olabiliyor. Sorunlu olan `sub` ve `and`.

### En basit çözüm: bubble / stall

Slaydın gösterdiği ilk çözüm, bağımlı buyruğu bekletmek — araya boş
çevrimler (**bubble**) koymak:

```
add x19,x0,x1   IF  DEC  EXE  MEM  WB
sub x2,x19,x3                  IF  DEC  EXE  MEM  WB
and x4,x19,x3                       IF  DEC  EXE  MEM  WB
or  x5,x19,x3                            IF  DEC  EXE  MEM  WB
```

Çalışıyor ama bedeli ağır. Hocanın sözlü ifadesiyle bu "kolaycılık",
boru hattı yapmanın bütün esprisini çöpe atıyor.

Sayıyla: her bağımlılıkta iki bubble gerekiyorsa,

| Bağımlılık oranı | CPI |
|------------------|-----|
| %10 | 1.20 |
| %20 | 1.40 |
| %30 | 1.60 |

Bölüm 66.2'deki 4.00× hızlanma tavanı, %20 bağımlılıkta 2.86×'e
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
add x19,x0,x1   IF  DEC  EXE ─┐  MEM  WB
                              │ (forward)
sub x2,x19,x3       IF  DEC  EXE  MEM  WB
```

Beklemeye gerek kalmıyor:

```
add x19,x0,x1   IF  DEC  EXE  MEM  WB
sub x2,x19,x3       IF  DEC  EXE  MEM  WB
and x4,x19,x3           IF  DEC  EXE  MEM  WB
or  x5,x19,x3               IF  DEC  EXE  MEM  WB
```

CPI tekrar 1'e dönüyor.

Bedeli donanım: ALU'nun her girişine bir **mux** eklenmesi ve o
mux'ları yöneten bir **Forwarding Unit**. Bu birim, EXE aşamasındaki
buyruğun kaynak yazmaçlarını (`rs1`, `rs2`) MEM ve WB aşamalarındaki
buyrukların hedef yazmaçlarıyla (`rd`) sürekli karşılaştırıp eşleşme
varsa mux'u çeviriyor.

Hocanın değerlendirmesi: donanımsal karmaşıklık yaratmasına rağmen
başarımı kurtaran en değerli tasarım hilesi.

### Forwarding'in yetmediği yer: load-use hazard

Slayt bir sonraki adımda soruyu tersine çeviriyor: *"LOAD DATA
HAZARDS – FORWARDING ??"*

```asm
lw  x19, 0(x1)
sub x2,  x19, x3
```

Fark kritik. `add`'in sonucu EXE'de (3. çevrim) hazırdı. Ama `lw`'nin
verisi **bellekten geliyor** ve ancak MEM aşamasının sonunda
(4. çevrim) hazır oluyor. `sub` ise onu EXE'de (3. çevrim) istiyor.

```
lw  x19,0(x1)   IF(1) DEC(2) EXE(3) MEM(4) ← veri burada hazır
sub x2,x19,x3         IF(2) DEC(3) EXE(4)  ← veriyi burada istiyor
```

Hocanın ifadesiyle: zaman makinesi olmadan mümkün değil. Veriyi
geçmişe göndermek gerekirdi.

Bu duruma **load-use hazard** denir ve tek çözümü **bir çevrim
stall**:

```
lw  x19,0(x1)   IF  DEC  EXE  MEM ─┐ WB
                                   │ (forward)
sub x2,x19,x3       IF  DEC  ···  EXE  MEM  WB
                             bubble
```

Bir çevrim beklendikten sonra forwarding devreye girebiliyor.

Yani forwarding veri tehlikelerinin çoğunu çözüyor ama **hepsini
değil.** Load buyruğundan hemen sonra gelen bağımlı buyruk her zaman
bir çevrim kaybettiriyor.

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

Her iki bağımlılık da bir buyruk uzaklaştı ve stall gereksiz hâle
geldi. Program aynı işi yapıyor, yalnızca sıra değişti.

Bu, kitabın birkaç yerinde geçen fikrin en net örneği: **derleyici
mikromimariyi bilirse daha iyi kod üretir.** Bölüm 57.8'de hocanın
"yazılımcı neden donanım bilsin" argümanı, Bölüm 63.2'deki
derleyici/mikromimari sorumluluk paylaşımı ve burası aynı şeyi
söylüyor. Bölüm 47.7'deki denklemde derleyici buyruk sayısını
değiştirmeden **CPI'ı** iyileştiriyor.

## 67.4 Kontrol tehlikesi

Slaydın tanımı: *"Boru hattındaki bir buyruğun sonucuna göre bir
sonraki saat vuruşunda hangi buyruğun fetch edileceği belirsizse
kontrol tehlikesi mevcuttur."*

```asm
add x4, x5, x6
beq x1, x0, 40
or  x7, x8, x9      ← beq atlarsa bu buyruk çalışmamalıydı
```

Sorun zamanlamada: `beq`'in sonucu EXE aşamasında (3. çevrim) belli
oluyor. Ama IF aşaması durmuyor — 2. ve 3. çevrimde zaten iki buyruk
çekilmiş oluyor.

En basit çözüm yine **bubble**: `beq`'in sonucu belli olana kadar
beklemek. Bedeli her dallanmada iki çevrim.

Bölüm 61.6'ya göre dallanma buyrukları tamsayı programlarının
**%34'ünü** oluşturuyor. Her dallanmada iki çevrim kaybedilirse:

```
CPI = 1 + 0.34 × 2 = 1.68
```

Kabul edilemez.

### Tahmin etmek

Slaydın çözümü: **beklemek yerine tahmin etmek.**

> Branch buyruğunun doğru olduğunu kabul ederek bir sonraki buyruğu
> ilgili bellek adresinden getiriyoruz. Doğru tahminde bulunduysak
> sorun yok, işlemci hiç beklemeden işleyişe devam etmiş oldu.
> Peki ya yanlış tahminde bulunulduysa?
> Bu durumda boru hattı boşaltılır (**flush**) ve yanlış getirilen
> buyruk için yapılan işlemler iptal edilir. Doğru buyruk fetch edilip
> işleme devam edilir.

Yani ceza yalnızca **yanlış tahminde** ödeniyor:

```
CPI = 1 + (dallanma oranı) × (yanılma oranı) × 2
```

Tahmin isabetinin ne kadar belirleyici olduğu buradan görünüyor:

| Dallanma oranı | Tahmin isabeti | CPI |
|----------------|----------------|-----|
| %34 | %0 (hep yanlış) | 1.68 |
| %34 | %50 | 1.34 |
| %34 | %90 | **42.07** |
| %34 | %95 | 1.03 |

Bu tablo, dallanma tahmininin neden bu kadar araştırılan bir konu
olduğunu açıklıyor. Slaydın kendi ifadesi de aynı yönde: *"Branch
tahmin algoritmaları işlemci başarımında çok önemli bir rol
oynamaktadır. Bu konuda çok detaylı araştırmalar yapılmıştır ve
yapılmaya devam etmektedir."*

Bu, Bölüm 65.1'de çok çevrimli tasarımın 2. adımında gördüğümüz
spekülatif hesabın çok daha agresif hâli: orada dallanma hedefi
"ihtimale karşı" hesaplanıyordu, burada tahmin edilip **üzerine iş
yapılıyor.**

### Statik ve dinamik tahmin

Slayt iki yöntem tanıtıyor.

**Statik tahmin.** Dallanma baştan "taken" ya da "not taken" kabul
edilir ve hep öyle davranılır. Slaydın notu: genel olarak
**not taken** almak daha isabetli olur — *"bir for döngüsünü
düşünün."*

> Bu parantez ilk bakışta ters görünebilir, çünkü bir döngü çoğu
> turda geri atlar. Ama Bölüm 59.4'teki döngü kalıbına bakalım:
> derleyici koşulu ters çevirip döngü **çıkışını** dallanmaya
> koyuyor (`bge s0, t0, done`). O dallanma her turda "not taken"
> olur, yalnızca son turda "taken". N turluk bir döngüde isabet
> oranı `(N−1)/N`.

**Dinamik tahmin.** Yapılan tahminlerin başarı oranı bir bellekte
tutulur ve geçmiş isabetlere göre sonraki tahmin değişir. Slaydın
sorduğu soru: son üç dallanma "taken" tahmin edilip hatalı çıktıysa,
dördüncüyü yine taken mı alırsınız?

Slaytta bunun bir örneği veriliyor: **2 bitlik geçmiş tutan bir
dallanma tahmin durum makinesi.** Dört durum:

```
   ┌──────────────┐  not taken   ┌──────────────┐
   │ Predict taken│─────────────►│ Predict taken│
   │   (güçlü)    │◄─────────────│   (zayıf)    │
   └──────────────┘    taken     └──────────────┘
         ▲ taken                        │ not taken
         └─(kendine)                    ▼        ▲ taken
   ┌──────────────┐  not taken   ┌──────────────┐
   │Predict not tk│◄─────────────│Predict not tk│
   │   (güçlü)    │─────────────►│   (zayıf)    │
   └──────────────┘    taken     └──────────────┘
         │ not taken (kendine)
         └─
```

İki bit kullanmanın mantığı: tahminin değişmesi için **iki ardışık
yanılma** gerekiyor. Tek bitlik bir tahminci, bir döngünün her son
turunda yanılıp yön değiştirir ve bir sonraki döngünün ilk turunda
tekrar yanılır — iki bit bu çift hatayı önlüyor.

Bu, Bölüm 51.3'te kurduğumuz Moore makinesinin gerçek dünyadaki en
yaygın uygulamalarından biri.

## 67.5 Boru hatlı veriyolunda gözden kaçan bir ayrıntı

Slaytların son ikisi "A PIPELINE PROBLEM!" başlığını taşıyor ve
boru hatlı veriyolu şemasında ince ama kritik bir eksiği gösteriyor.

Beş aşamalı şemada Writeback, sonucu yazmaç dosyasının `WD3` (write
data) girişine geri gönderiyor. Ama bir sorun var: **hangi yazmaca
yazılacağı bilgisi nerede?**

Hedef yazmaç adresi (`rd`, buyruğun `[11:7]` bitleri) Decode
aşamasında okunuyor. Ama Writeback dört çevrim sonra gerçekleşiyor ve
o sırada Decode aşamasında **bambaşka bir buyruk** var. `rd` alanı
çoktan kaybolmuş.

Çözüm, ikinci şemada mavi renkle işaretlenmiş: `rd` adresinin de
aşama yazmaçları boyunca taşınması.

```
RdD → RdE → RdM → RdW
```

Yani buyruğun hedef yazmaç adresi, buyrukla birlikte boru hattında
yolculuk ediyor ve Writeback'te doğru adres elde hazır oluyor.

Bu ayrıntı, Bölüm 66.5'te söylenen "aşama yazmaçlarının maliyeti"
konusunu somutlaştırıyor: boru hattı yazmaçları yalnızca veriyi
değil, **kontrol bilgisini de** taşımak zorunda. Aynı şey bütün
kontrol sinyalleri için de geçerli — `RegWrite`, `MemWrite`,
`MemtoReg` gibi sinyaller Decode'da üretiliyor ama MEM ve WB
aşamalarında kullanılıyor, dolayısıyla onlar da boru hattı boyunca
taşınıyor.

## 67.6 Toplam tablo: boru hattı gerçekte ne kazandırıyor?

Bölüm 66.2'deki ideal hızlanma 4.00×'ti. Tehlikeler bunu ne kadar
aşağı çekiyor?

Bölüm 61.6'daki buyruk dağılımıyla kaba bir tahmin — dallanma %34,
load %21, load'ların yarısında load-use hazard varsayımıyla:

| Dallanma tahmin isabeti | Yaklaşık CPI | Gerçekleşen hızlanma |
|-------------------------|--------------|---------------------|
| %50 | 1.45 | 2.77× |
| %90 | 1.17 | 3.41× |
| %95 | 1.14 | 3.51× |

İdeal 4.00× ile gerçek arasındaki fark, tehlikelerin bedeli.

> Bu hesap **bu kitabın tahminidir**; slaytlar bu birleştirmeyi
> yapmıyor. Varsayımlar (load'ların yarısında load-use, forwarding'in
> diğer bütün veri tehlikelerini çözdüğü, yanlış tahmin cezasının iki
> çevrim olduğu) kabaca gerçekçi ama örnek niteliğindedir.

Yine de mesaj net ve dersin geri kalanına bağlanıyor: boru hattı
tasarımının başarımı, **dallanma tahmininin isabetine** çok duyarlı.
Yöntem ve Kaynaklar bölümünde görüldüğü gibi superscalar ve out-of-order execution
konuları dönem içinde syllabus'tan düşmüştü; o konuların tamamı bu
tablodaki CPI'ı 1'in altına indirme çabasıdır.

---

**Bölüm 67 kaynak notu**

- **67.1** — `lecture12.pdf` s.10. Üç tehlike tanımı slaytta İngilizce
  olarak Hennessy-Patterson'dan alıntıdır; buradaki çeviri bu kitaba
  aittir.
- **67.2** — s.11. İki gereklilik slayttadır. Harvard mimarisi
  vurgusu **hocanın sözlü anlatımından**. Bölüm 65.2 ile çelişki
  tablosu bu kitabın eklemesidir.
- **67.3** — s.12-19. Dört buyrukluk örnek, bubble/stall,
  forwarding, load-use hazard ve derleyicinin yeniden sıralaması
  slayttadır. Çevrim çevrim zamanlama analizi (`sub` 2 erken, `and`
  1 erken, `or` tam zamanında) ve CPI tabloları bu kitapta
  hesaplanmıştır. "Stall kolaycılığı" ve "forwarding en değerli
  hile" değerlendirmeleri **hocanın sözlü anlatımından**.
- **67.4** — s.20-23 (s.23 görsel olarak okundu). Tanım, bubble
  çözümü, tahmin mantığı, flush açıklaması, statik/dinamik ayrımı ve
  2 bitlik durum makinesi slayttadır. CPI tablosu ve "not taken
  neden daha isabetli" açıklaması (Bölüm 59.4'teki döngü kalıbıyla)
  bu kitabın eklemesidir.
- **67.5** — s.28-29 (görsel olarak okundu). Şemalar Harris &
  Harris'in boru hatlı veriyoludur; ikinci şemada `RdD → RdE → RdM →
  RdW` yolu mavi renkle vurgulanmıştır. Kontrol sinyallerinin de
  taşınması gerektiği yorumu bu kitabın eklemesidir.
- **67.6** — **Tamamen bu kitabın tahminidir**; varsayımları metinde
  belirtilmiştir.
- **Not.** s.24-27 (`PIPELINED DATAPATH`, `PIPELINED CONTROL`,
  `FORWARDING UNIT`, `HAZARD DETECTION UNIT`) yalnızca şekillerden
  oluşuyor ve yukarıdaki anlatımı görselleştiriyor.
- **Kod durumu:** Depoda kod **yok** (—).

---
