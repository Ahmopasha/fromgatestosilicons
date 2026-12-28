# Bölüm 71 — Yazma Politikaları ve Önbellek İlişkilendirmesi

Bölüm 69.4'te altı soru sıralanmıştı. Bölüm 70 son ikisini
cevapladı — adres önbellekte mi, nerede? Bu bölüm kalan dördünü
cevaplıyor: `load` ıskalamasında ne olacağı (71.1), `store`
ıskalamasında ne olacağı (71.2), `store` isabetinde ne olacağı (71.2)
ve yeni bloğun hangi bloğun yerine yazılacağı (71.3).

## 71.1 Iskalamanın bedeli

Slaydın sorusu: CPU'nun erişmek istediği adres önbellekte yoksa
(**cache miss**) ne olacak?

Cevap doğrudan Bölüm 63–67'ye bağlanıyor: boru hattında **bekleme durumu
(pipeline stall)** oluşur. Bu sırada ana belleğe (çok seviyeli önbellekte
bir alt seviyeye) okuma isteği gönderilir ve veri önbelleğe getirilene
kadar beklenir. Burada anlatılan `load` ıskalamasıdır; `store` ıskalaması
71.2'de ele alınır.

Bölüm 67'deki tehlike tartışmasına benzer bir durum: boru hattı,
elinde olmayan bir veriyi bekliyor. İki fark var. Load-use tehlikesinde
yalnızca `load`'u izleyen buyruklar bir çevrim tutulur (stall), `load`'un
kendisi ve ondan önceki buyruklar ilerlemeyi sürdürür; basit bir sıralı
boru hattında önbellek ıskalaması ise veri gelene kadar bütün aşamaları
durdurur. İkinci fark bekleme süresinde. Bölüm 67.3'teki load-use hazard **bir çevrim** sürüyordu; cache miss,
Bölüm 68.1'deki hesaba göre **yüz çevrim** sürebilir.

Slaydın iki çözümü:

- Cache miss oranını en aza indirecek bir **önbellek topolojisi**
  seçmek — 71.3'ün konusu.
- Her ıskalamada ana bellek gecikmesini ödememek için **seviyeli
  önbellek** (L1, L2, L3) kullanarak ortalama ıskalama cezasını
  düşürmek — Bölüm 69.3'te tanıtılmıştı.

### Ortalama bellek erişim süresi

Slaytlarda formülü verilmeyen bir ölçü, bu iki çözümü tek satırda
birleştirir: **ortalama bellek erişim süresi (average memory access time,
AMAT)**.

```
ortalama erişim süresi = isabet süresi + ıskalama oranı × ıskalama cezası
```

İsabet süresi her erişimde ödenir; ıskalama cezası, ıskalamada buna eklenen
süredir. Temsilî sayılarla: isabet 1 çevrim, ceza Bölüm 68.1'deki gibi 100
çevrim ve ıskalama oranı %5 ise

```
1 + 0,05 × 100 = 6 çevrim
```

Önbellek olmasaydı her erişim 100 çevrim sürecekti. Araya, isabet süresi 10
çevrim olan ve kendisine gelen erişimlerin %20'sini ıskalayan bir L2
konursa L1'in ıskalama cezası da aynı formülle bulunur:

```
L1'in ıskalama cezası  = 10 + 0,20 × 100 = 30 çevrim
ortalama erişim süresi =  1 + 0,05 × 30  = 2,5 çevrim
```

Formül, önbellek tasarımındaki üç hedefi ayrı ayrı gösterir. Önbellek
topolojisi ıskalama oranını, seviyeli önbellek ıskalama cezasını düşürür.
İsabet süresi ise önbellek büyüdükçe ve yol sayısı arttıkça uzar (71.3); bu yüzden ıskalama oranını düşüren her değişiklik
ortalamayı iyileştirmez.

## 71.2 Yazma politikaları

Slaydın sorusu: İşlemci `store` buyruğu yürüttüğünde veri nasıl
yazılacak?

Sorun şu: veri yalnızca önbelleğe yazılıp ana belleğe yazılmazsa,
ikisi arasında **tutarsızlık (inconsistency)** oluşur.

### Write-through

En basit çözüm: önbelleğe yazılırken **ana belleğe de** yazmak.

Dezavantajı ağır. Slayda göre ana belleğe yazmak **en az 100 saat
vuruşu** gecikmeye yol açıyor (Bölüm 68.1'deki örnekle aynı mertebe)
ve bu sırada işlemci beklemek zorunda kalıyor. Her `store` buyruğunda.

Bölüm 61.6'ya göre tamsayı programlarında yürütülen buyrukların
%35'i veri transferi buyruğu. Bunların bir kısmı `store` ise, her birinde yüz çevrim
beklemek kabul edilemez.

### Write Buffer

Slaydın önerdiği ara çözüm: **yazma tamponu (write buffer)**. Yazma
tamponu ayrı bir politika değil, write-through'nun bekleme sorununu
azaltan ek donanımdır.

`store` yürütüldüğünde veri hem önbelleğe hem yazma tamponuna yazılır
ve **işlemci beklemeden devam eder.** Ana belleğe yazma işlemi arka planda
tamamlandıktan sonra tampondaki veri silinir.

Sınırı da slaytta yazıyor: program sürekli `store` içeriyorsa tampon
bir süre sonra dolar ve yer açılana kadar işlemci yine bekler.
Belirleyici olan `store`'ların ortalama geliş hızıdır: bu hız tamponun
boşalma hızını aşıyorsa tampon ne kadar büyük olursa olsun sonunda dolar;
tampon yalnızca kısa süreli yığılmaları karşılar.

Yazma tamponu, hızlı üretici (işlemci) ile yavaş tüketiciyi (ana
bellek) birbirinden ayırır.

### Write-back

Alternatif yöntem: yazılacak veri **yalnızca önbellekteki ilgili
bloğa** yazılır. Blok önbellekte durduğu sürece ana belleğe yazma
yapılmaz. Ancak o blok başka bir blokla değiştirileceği zaman ana
belleğe (çok seviyeli önbellekte bir alt seviyeye) yazılır. Değiştirilmiş
blok önbellekte durduğu sürece ana bellekteki kopya eski kalır. Ana
belleği bu işlemciden başka okuyan bir birim (ör. ikinci bir çekirdek)
yoksa bu geçici tutarsızlık kabul edilir, çünkü işlemci güncel veriyi
önbellekten okur; tutarsızlık, blok çıkarılırken geri yazılarak giderilir.

Slaydın değerlendirmesi: write-back, write-through'ya göre başarım
iyileşmesi sağlar ama **gerçeklenmesi donanımsal olarak daha
karmaşıktır.** Kazanç, aynı bloğa yapılan birden çok yazmanın ana belleğe
tek seferde aktarılmasından gelir; bu yüzden miktarı programa bağlıdır.

Karmaşıklığın bir sebebi slaytta açıkça yazmıyor ama mantıktan çıkıyor:
donanımın, bir bloğun önbelleğe geldiğinden beri değiştirilip
değiştirilmediğini bilmesi gerekir. Değişmemişse çıkarılırken yazmaya
gerek yok. Bunun için her satıra bir **dirty biti** daha eklenir —
yani Bölüm 70.4'teki ek yük hesabına bir bit daha katılır. Ayrıca denetim
mantığının, değiştirilmiş bir bloğu yerine yenisi konmadan önce ana
belleğe ya da bir alt seviyeye yazması gerekir.

### Üçünün karşılaştırması

Üç durumda verinin izlediği yol aşağıdaki tabloda özetlenmiştir:

| Yöntem | `store` nereye gider | İşlemci bekler mi | Karmaşıklık |
|--------|---------------------|-------------------|-------------|
| **Write-through (tamponsuz)** | L1 ve bir alt seviye; bütün seviyeler write-through ise L1 → L2 → L3 → MEM | **Evet**, her `store`'da | En basit |
| **Write-through + write buffer** | L1 + tampon; tampon arka planda bir alt seviyeye (alt seviye yoksa MEM'e) | Tampon dolana kadar hayır | Orta |
| **Write-back** | Yalnızca L1 | İsabette hayır; değiştirilmiş (dirty) blok çıkarılırken bekleyebilir | En karmaşık |

Tablo, yazılan adresin önbellekte bulunduğu durumu gösterir.

### Adres önbellekte yoksa

Buraya kadarki anlatım yazılacak adresin önbellekte bulunduğunu
varsayıyor; slaytlar öbür durumu işlemiyor. Adres önbellekte yoksa iki
seçenek vardır: blok önce önbelleğe getirilip orada güncellenir
(**write-allocate**) ya da önbelleğe alınmadan doğrudan alt seviyeye
yazılır (**no-write-allocate**). Write-back önbellekler genellikle
ilkini, write-through önbellekler genellikle ikincisini kullanır.

## 71.3 İlişkilendirme (associativity)

Bölüm 70'teki direct-mapped önbellekte bir adresteki veri, önbellekte
**yalnızca index'inin gösterdiği tek bloğa** yazılabiliyordu. Bölüm 70.3'teki sekizinci erişim bunun bedelini göstermişti: önbellek dolu
olmamasına rağmen çakışma yaşandı.

Slayt karşı ucu tanıtıyor.

### Fully-associative

Ana bellekteki bir veri, önbellekteki **herhangi bir bloğa**
yazılabilir. Bu, direct-mapped'e göre çok daha esnek bir yerleşim sağlıyor —
aynı index'e düşmekten doğan çakışmalar (conflict miss) ortadan kalkıyor;
ilk erişimlerdeki (compulsory miss) ve kapasite yetmediğindeki
(**capacity miss**) ıskalamalar ise kalıyor.

Bölüm 70.3'te adı geçen ilk iki türle birlikte ıskalamalar böylece üçe
ayrılır. Capacity miss, programın o sırada kullandığı veri önbelleğe
sığmadığı için oluşur; yerleşim kuralını değiştirmek onu gidermez, daha
büyük bir önbellek ya da veriyi daha küçük parçalar hâlinde işleyen bir
program gerekir.

Fully-associative yerleşimin bedeli arama maliyetidir. Direct-mapped'te bir verinin önbellekte
olup olmadığı **tek bir bloktaki** tag kontrol edilerek anlaşılıyordu.
Fully-associative'de **bütün blokların** kontrol edilmesi gerekiyor.

Slaydın notu: başarım açısından bu karşılaştırma bütün bloklarda
**aynı anda paralel** yapılmalı. Bu da donanımsal karmaşıklığı
artırıyor; dolayısıyla fully-associative bir önbelleğin çok büyük
olması beklenemez.

### Set-associative

İkisinin arası. Önbellek setlere bölünür; adresin index alanı tek bir
seti seçer ve veri o setin içindeki **yol (way) sayısı kadar bloktan**
birinde yer alabilir. Örneğin **2-way set-associative** bir önbellekte
bir veri kendi setindeki iki bloktan birinde olabilir.

```
Direct-mapped  ────────────────────────────────  Fully-associative
   1 yer                2-way, 4-way, 8-way…          her yer
 en basit arama                                   en esnek yerleşim
 en çok çakışma                                   en pahalı arama
```

### Hangi blok çıkarılacak?

Direct-mapped'te seçim yoktur: yeni blok, index'inin gösterdiği
satırdaki bloğun yerini alır. Set-associative ve fully-associative'de
ise dolu bir sette hangi bloğun çıkarılacağına **yer değiştirme
politikası (replacement policy)** karar verir. Yaygın seçimler, en uzun
süredir kullanılmayan bloğu çıkaran **LRU** (least recently used) ya da
onun yaklaşık biçimleri ve rastgele seçimdir. Slaytlar bu politikaları
adlandırıp bırakıyor; ayrıntısı Patterson ve Hennessy'nin *Computer
Organization and Design RISC-V Edition* kitabındadır.

### Esnekliğin bit maliyeti

Slaytlar aynı önbelleği (16 kB veri, 4 word blok, 64-bit adres; kB,
Bölüm 70.4'teki gibi 1.024 bayttır) üç farklı ilişkilendirmeyle
boyutlandırıyor. Üçü de bu kitapta yeniden hesaplandı:

| | Set sayısı | Index | Tag | Toplam bit | Boyut |
|---|-----------|-------|-----|-----------|-------|
| **Direct-mapped** | 1.024 | 10 bit | 50 bit | 183.296 | 22,375 kB |
| **8-way set-assoc.** | 128 | 7 bit | **53 bit** | 186.368 | 22,750 kB |
| **Fully-associative** | 1 | **0 bit** | **60 bit** | 193.536 | 23,625 kB |

Tag = 64 − index − 4 bit byte offset (blok içi ofset). Byte offset 4
bittir, çünkü blok 4 word × 4 bayt = 16 bayt = 2⁴ bayttır. Toplam bit = 1.024
blok × (128 veri + tag + 1 valid); word 32 bit alınmıştır, dirty biti ve
yer değiştirme politikasının (ör. LRU) tutacağı bitler hesaba
katılmamıştır. Direct-mapped için: 1.024 × (128 + 50 + 1) = 183.296 bit.

Tablodaki mekanizma net: **set sayısı azaldıkça index kısalıyor, tag
uzuyor.** Toplam adres genişliği sabit (64 bit) olduğu için index'ten
düşen her bit tag'e ekleniyor.

Blok sayısı 16 kB / 16 bayt = 1.024'tür; set sayısı = blok sayısı / yol sayısı.

- Direct-mapped: 1.024 / 1 = 1.024 set → 10 bit index → 50 bit tag
- 8-way: 1.024 / 8 = 128 set → 7 bit index → 53 bit tag
- Fully-associative: 1.024 / 1.024 = 1 set → 0 bit index → 60 bit tag

Fully-associative'de index alanı **tamamen kayboluyor**, çünkü
seçilecek bir set yok — veri her yerde olabilir.

Maliyet karşılaştırması:

| | Direct-mapped'e göre ek bit maliyeti |
|---|-------------------------------------|
| 8-way | +%1,68 |
| Fully-associative | +%5,59 |

Yani bu hesapta, tag'in uzamasından doğan ek bit maliyeti küçük: 8-way
için %2'nin, fully-associative için %6'nın altında. **Asıl maliyet
bitlerde değil, karşılaştırma donanımında.** Fully-associative'de
1.024 tag'in aynı anda karşılaştırılması gerekiyor; bu, 1.024 adet
60-bit karşılaştırıcı demek. Aynı önbellekte direct-mapped için bir adet
50-bit, 8-way için seçilen setteki sekiz tag'i aynı anda karşılaştıran
sekiz adet 53-bit karşılaştırıcı yeterlidir. Karşılaştırmalar paralel yapılsa da
adresin 1.024 karşılaştırıcıya dağıtılması ve sonuçlardan doğru bloğun
seçilmesi isabet süresini uzatır; Bölüm 52'deki gecikme mantığıyla bu
yol kritik yolu belirleyebilir.

Bu yüzden L1'de isabet süresi ilişkilendirme derecesini sınırlar; L2 ve
L3'te isabet oranı daha ağır basar. Kesin değerler tasarımdan tasarıma
değişir ve seviyeyle birlikte düzenli artmak zorunda değildir: Intel'in
Skylake masaüstü çekirdeğinde L1 veri önbelleği 8-way, L2 ise 4-way'dir.

## 71.4 Adres eşleme örneği

Slayttaki son önbellek örneği, Bölüm 70.1'deki mod kuralını somut bir
adresle sınıyor:

> Direct-mapped ve 64 bloktan oluşan bir önbellekte blok büyüklüğü 16
> bayt ise, **1200 adresindeki** veri kaçıncı blokta yer alır?

İki yoldan çözülüyor.

**Aritmetik yol:**

```
1200 / 16 = 75          (bellekteki blok numarası; kalan atılır)
75 mod 64 = 11          (önbellekteki blok numarası = index)
```

**Bit yolu:**

```
1200 = 0100 1011 0000₂

  01      001011      0000
  ↑         ↑           ↑
 tag      index    byte offset
          6 bit       4 bit
        = 001011₂ = 11
```

Şemada adresin yalnızca alt 12 biti gösterilmiştir; tag, index alanının
üstünde kalan bütün bitlerdir ve gösterilmeyen üst bitlerin hepsi 0'dır.

İki yol da **11** veriyor: bloklar 0'dan numaralandığında veri önbelleğin
11 numaralı bloğundadır. Doğrulandı.

Byte offset'in 4 bit olması blok boyutundan (16 bayt = 2⁴), index'in
6 bit olması blok sayısından (64 = 2⁶) geliyor. Bu, Bölüm 70.1'deki "mod
işlemi aslında alt bitleri almaktır" tespitinin sayısal bir örneği:
`75 mod 64` ile adresin `[9:4]` bitleri (en düşük anlamlı bit 0
sayılarak) aynı sonucu veriyor. Bu eşitlik, blok boyutu ve blok sayısı
2'nin kuvveti olduğunda geçerlidir.

Bölüm 71.5'teki önbellek modülüne aynı adres verildiğinde de veri 11
numaralı bloğa yerleşti.

## 71.5 Önbelleğin kendisi: ölçüm

Bölüm 70 ve 71'de anlatılan önbellek bu kitap için Verilog'la yazıldı
(`dogrulama/kisim-3/rv32i/onbellek.v`, 95 satır) ve Bölüm 67.7'deki RV32I
işlemcisine bağlandı. Set sayısı, yol sayısı, blok boyutu ve yazma politikası
parametredir. Modül, Bölüm 70.3'teki dokuz erişimlik izi verince tablodaki
sonucun aynısını üretti: 4 hit, 5 miss.

Dört küçük C programı `gcc` ile RV32I için derlendi ve çalıştırıldı. Sonuçları
bilgisayarda çalışan hâllerininkiyle aynıdır. İlk üçü 16 kB'lık bir dizi
ya da onun bir bölümü üzerinde çalışır. Bellek, bir bloğu 100 çevrimde
verir. Başlangıç ayarı 1 kB'lık (64 satır, 4 word'lük blok) direct-mapped,
write-back bir önbellektir. Tablodaki sayılar CPI'dır:

| Önbellek | Satır satır toplama | Sütun sütun toplama | Hızlı sıralama | Çakışan iki dizi |
|---|---|---|---|---|
| **1 kB, direct-mapped** | **9,21** | **24,19** | **3,52** | **24,62** |
| 1 kB, 2-way | 9,21 | 24,19 | 3,34 | 10,72 |
| 1 kB, 4-way | 9,21 | 24,19 | 3,40 | 10,72 |
| 1 kB, fully-associative | 9,21 | 9,19 | 3,42 | 10,72 |
| 1 kB, blok 1 word | 31,78 | 31,69 | 9,05 | 38,50 |
| 1 kB, blok 8 word | 5,45 | 22,94 | 2,61 | 22,30 |
| 4 kB, direct-mapped | 9,21 | 24,19 | 1,81 | 24,62 |
| 16 kB, direct-mapped | 2,95 | 2,95 | 1,58 | 3,79 |
| 1 kB, write-through + tampon | 11,43 | 26,40 | 7,90 | 28,73 |
| 1 kB, write-through | 11,73 | 26,70 | 8,96 | 29,27 |

Tablo, bu iki bölümdeki kuralların çoğunu tek tek gösterir:

- **Uzamsal yerellik.** Aynı 4.096 sayının aynı toplamı, dizi satır satır
  gezildiğinde 2,6 kat daha hızlı bulunur. Bölüm 69.2'deki döngü sırası
  deneyinin küçük bir benzeridir. Blok 1 word olunca fark kaybolur, çünkü
  yararlanılacak komşu veri gelmez.
- **Çakışma.** Son sütundaki program, aralarında 8 kB bulunan iki diziyi
  sırayla okur; direct-mapped önbellekte ikisi hep aynı satıra düşer ve
  birbirini çıkarır. İkinci yol bu çakışmayı bitirir, dördüncü yol bir şey
  eklemez.
- **İlişkilendirmenin sınırı.** Sütun sütun gezişte 2-way ve 4-way işe
  yaramaz: bir sütunun 64 bloğu, yol sayısı kaç olursa olsun, önbellekte
  yalnızca dört yere eşlenir. Fully-associative önbellek 64 bloğun
  hepsini tutar ve program satır satır gezişle aynı hıza ulaşır.
- **Kapasite.** Boyut 16 kB olunca dizinin tamamı sığar ve gezme sırası
  önemini yitirir.
- **Yazma politikası.** En büyük fark çok yazan programda, sıralamadadır:
  write-back 3,52, write-through 8,96. Dört girişli tampon bunu ancak 7,90'a
  indirir; `store`'lar tamponun boşalma hızından sık geldiği için tampon
  çoğu zaman doludur (71.2).

Bu sayılar belli bir düzene aittir. Buyruk önbelleğinin boyutu ve yol sayısı
da veri önbelleğininkiyle birlikte değişir. Bellek, blok ne kadar büyük olursa
olsun 100 çevrimde cevap verir. Bu varsayım büyük blokları gerçekte olduğundan
iyi gösterir, çünkü daha uzun bir bloğun taşınması da daha uzun sürer
(Bölüm 70.4). İsabet süresi de her ayarda bir çevrim alınmıştır; 71.3'te
anlatılan, yol sayısı arttıkça uzayan isabet süresi bu tabloda görünmez.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 26. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture14.pdf ders notundandır. Depoda bu bölümün kodu yoktur. 71.1'deki ortalama erişim süresi ve 71.3'teki capacity miss açıklaması, Onur Mutlu'nun "Digital Design and Computer Architecture" (Bahar 2026, Ders 22) slaytlarıyla karşılaştırılarak eklendi; 71.5'teki önbellek ve ölçümler bu kitabın eklemesidir.*
