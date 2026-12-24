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
aynı index'e düşmekten doğan çakışmalar ortadan kalkıyor; ilk
erişimlerdeki ve kapasite yetmediğindeki ıskalamalar ise kalıyor.

Ama bedeli arama maliyeti. Direct-mapped'te bir verinin önbellekte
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

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 26. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture14.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
