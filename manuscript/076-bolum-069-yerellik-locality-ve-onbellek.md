# Bölüm 69 — Yerellik (Locality) ve Önbellek

Bölüm 68 sorunu ortaya koydu: DRAM erişimi 100 saat çevrimi
mertebesinde sürüyor.
Çözüm olarak hiyerarşi önerildi — ama hiyerarşi neden işe yarasın?
İşlemciye yakın olan bellek küçük; büyük veriyi nasıl hızlandırsın?

Cevap, programların davranışında saklı.

## 69.1 İki tür yerellik

Slaydın tanımı (Hennessy-Patterson'dan):

> Programlar hem **temporal locality** (zamansal yerellik) — yakın
> zamanda erişilen veri ögelerini yeniden kullanma eğilimi — hem de
> **spatial locality** (alansal yerellik) — yakın zamanda erişilen
> ögelere komşu ögelere erişme eğilimi — gösterir.

Hocanın sözlü olarak verdiği somut karşılıklar:

| Yerellik türü | Anlamı | Tipik örnek |
|---------------|--------|-------------|
| **Temporal** | "Şimdi okuduğum değişkene az sonra tekrar ihtiyacım olacak" | Bellekte tutulan döngü sayacı ya da toplam biriktiren değişken; döngü gövdesindeki buyrukların her turda yeniden okunması |
| **Spatial** | "Şimdi 1000 numaralı adresi okuyorsam, birazdan 1004'ü de okuyacağım" | Dizi (array) üzerinde dolaşmak |

Bellek hiyerarşisi bu iki eğilimi ayrı ayrı **sömürüyor**:

- **Temporal locality için:** yakın zamanda erişilen veriler
  işlemciye yakın tutulur.
- **Spatial locality için:** bellekten tek kelime değil, **ardışık
  kelimelerden oluşan bloklar** üst katmanlara taşınır.

İkinci madde önemli: istenen kelime önbellekte bulunamadığında,
önbellek onu içeren bloğun tamamını, yani komşu kelimeleri de
getiriyor; çünkü büyük ihtimalle birazdan onlar da istenecek.

Hocanın sözlü olarak açtığı çerçeve bunu tamamlıyor: bugünün oyunları
ya da 4K video düzenleme programları gigabaytlarca veri kullanıyor,
ama işlemci içindeki önbellek yalnızca kilobayt-megabayt seviyesinde.
Bu küçük belleğin büyük veriyle çalışan programları hızlandırabilmesinin
temel sebebi, programların çoğunlukla yerellik göstermesi: yakın zamanda
kullandıkları verilere yeniden, bu verilerin komşularına da kısa süre
sonra erişmeleri. Önbellek mimarisi bu davranıştan yararlanmak üzere
tasarlanmış.

## 69.2 Yerelliği gözetmemenin bedeli: matris çarpımı

Slayt fikri bir örnekle sınıyor ve bu örnek, kitabın "yazılımcı neden
donanım bilsin" temasının (Bölüm 57.7, 63.2, 67.3) en somut hâli.

n×p boyutlu `A` ile p×m boyutlu `B` matrisini çarpıp sonucu n×m
boyutlu `C`'ye yazan üçlü döngünün iki yazımı:

**Yavaş sürüm (i-j-k):**

```c
for (int i = 0; i < n; i++)
  for (int j = 0; j < m; j++)
    for (int k = 0; k < p; k++)
      C[i][j] = C[i][j] + A[i][k] * B[k][j];
```

**Hızlı sürüm (i-k-j):**

```c
for (int i = 0; i < n; i++)
  for (int k = 0; k < p; k++)
    for (int j = 0; j < m; j++)
      C[i][j] = C[i][j] + A[i][k] * B[k][j];
```

`C` matrisinin başlangıçta sıfırlandığı varsayılır.

**Matematiksel olarak ikisi birebir aynı.** Her `C[i][j]` için toplama
sırası da aynı (`k` artıyor), sonuç değişmiyor. Kaynak
kodda değişen tek şey döngülerin, dolayısıyla **bellek erişimlerinin
sırası**.

Slaydın kendi açıklaması:

> **YAVAŞ:** `A[i][k]` önbellekte ama `B[k][j]` değil. `C[i][j]` önemli
> değil, son döngüde tek değişken durumunda.
>
> **HIZLI:** `B[k][j]` ve `C[i][j]` önbellekte, `A[i][k]` önemli değil,
> son döngüde tek değişken durumunda.

Buradaki "tek değişken", en içteki döngü boyunca indisleri değişmeyen,
yani hep aynı adrese karşılık gelen ögedir (temporal locality): yavaş
sürümde `C[i][j]`, hızlı sürümde `A[i][k]`.

Sebep, hocanın sözlü olarak açtığı ayrıntıda: **C dili matrisleri
bellekte satır satır tutar (row-major).** Yani `B[k][j]` ve
`B[k][j+1]` bellekte komşu, ama `B[k][j]` ve `B[k+1][j]` bir satır
uzunluğu kadar uzakta.

İçteki döngü `k` üzerindeyse (yavaş sürüm), `B[k][j]` erişimi her
turda bir satır atlıyor; `B`'nin bir satırı önbelleğe getirilen bir
bloktan uzunsa ardışık `B` erişimleri farklı bloklara düşüyor ve
aralarında **spatial locality kalmıyor.** Matrisler, `B`'nin tek bir sütunu dolaşılırken
dokunulan bloklar bile önbellekte birlikte tutulamayacak kadar büyükse
bu erişimlerin büyük bölümü **cache miss** ile, yani aranan verinin
önbellekte bulunamamasıyla sonuçlanıyor. Aynı döngüde `A[i][k]` ise bir
satır boyunca ardışık ilerliyor; onun spatial locality'si korunuyor.
İçteki döngü `j` üzerindeyse (hızlı sürüm), hem `B[k][j]`
hem `C[i][j]` ardışık ilerliyor ve getirilen blok tamamen
kullanılıyor. Bu, hiç cache miss olmadığı anlamına gelmez: yeni bir
bloğa ilk erişimde cache miss yine yaşanabilir, ancak aynı bloktaki
sonraki ögeler önbellekten karşılanır.

Hocanın uyarısı: matrisler önbelleğe sığmayacak kadar büyük olduğunda
aynı hesap, yalnızca döngü sırası yüzünden **kat kat** yavaş
çalışabilir. Ölçülmüş bir örnek MIT'nin 6.172 kodlu başarım mühendisliği
(Performance Engineering of Software Systems) dersinden (Güz 2018, Ders 1):
4.096×4.096'lık iki matrisin çarpımı, derleyici eniyilemesi olmadan i-j-k
sırasıyla yaklaşık 1.156 saniye, i-k-j sırasıyla yaklaşık 178 saniye
sürüyor: 6,5 kat fark. Aynı kaynakta verilen, Cachegrind önbellek
benzetimiyle elde edilmiş değerlere göre son seviye önbelleğin
(işlemciye en uzak önbellek; seviyeler 69.3'te anlatılıyor) cache miss
oranı %7,7'den %1,0'a iniyor. Bu oran yalnızca `B` erişimlerine değil,
programın bellek erişimlerinin geneline aittir. Farkın büyüklüğü matris
boyutuna, önbellek yapısına ve derleyiciye bağlıdır.

Aynı iki döngü kitap için de çalıştırıldı (gcc 13.3, eniyileme kapalı,
bulutta bir Intel Xeon sunucu). 1.024×1.024'lük matrislerde i-j-k sırası
yaklaşık 7,0 saniye, i-k-j sırası 2,9 saniye sürdü: 2,4 kat fark. Sonuç
matrisleri bit düzeyinde aynıydı. Farkın MIT ölçümünden küçük olması,
matrislerin 16 kat daha küçük, sunucunun önbelleğinin ise çok büyük
olmasıyla uyumludur. Önbelleğin payını yalıtmak için iki sürüm
Cachegrind'de de yürütüldü (300×300 matris, 16 kB'lık 8-way L1, 64
baytlık blok): i-j-k sırasında L1 veri önbelleğinde 30,6 milyon, i-k-j
sırasında 3,4 milyon cache miss sayıldı. Bu, yukarıdaki açıklamanın
öngördüğü sonuçtur: yavaş sürümde 27 milyon `B` erişiminin her biri
ıskalar, hızlı sürümde ise 64 baytlık blokta sekiz sayı bulunduğu için
sekiz erişimde bir.

Bu, Bölüm 47.7'deki CPU zamanı denkleminin (buyruk sayısı × CPI × saat
periyodu) ilginç bir köşesi: cache miss'lerde belleği beklerken geçen
çevrimler CPI terimini büyütüyor. Yapılan çarpma ve toplama sayısı aynı.
Eniyileme açıkken derleyicinin ürettiği buyruklar belirgin biçimde
farklılaşabilir; yukarıdaki eniyilemesiz ölçümde ise farkın ana kaynağı,
bellek erişimlerinin ne kadarının önbellekten karşılandığı. Yazılımcının
donanımı bilerek yazdığı kod, yapılan hesabı değiştirmeden kat kat hızlı
olabiliyor.

## 69.3 Önbellek ve seviyeleri

Slaydın tanımı:

> Önbellekler, çip içerisinde işlemciye en yakın bellek tipidir.
> İşlemci, `load` veya `store` buyruğu yürüteceği zaman ilk olarak
> önbellekte bu adresi, dolayısıyla veriyi arar.

Bu tanım işlemcinin yazmaçlarını ayrı tutuyor; hiyerarşide yazmaçlardan
sonraki ilk basamak önbellektir. Tanım önbelleklenebilir bellek
bölgeleri için geçerlidir; çevre birimi yazmaçları gibi önbelleklenemez
(non-cacheable) bölgelere yapılan erişimler önbellekten karşılanmaz.

Ve tasarımın temel gerilimi:

> Önbelleğin, hızlı erişim için **yeterince küçük**, daha fazla veriyi
> aynı anda bulundurabilmek adına da **yeterince büyük** olması
> gerekmektedir.

Bu iki koşul birbiriyle çelişiyor. Slayda göre mikromimari
tasarımcılarının benchmark analizleri sonrasında bulduğu çözüm,
önbelleği **birden çok seviyeye bölmek**:

| Seviye | Konum | Hız | Boyut | Örnek (slayttaki dört çekirdekli Intel işlemci) |
|--------|-------|-----|-------|-------------------------------------------------|
| **L1** | İşlemciye en yakın | en hızlı | en küçük | çekirdek başına 32 KB veri + 32 KB buyruk |
| **L2** | Daha uzak | daha yavaş | daha büyük | çekirdek başına 256 KB |
| **L3** | En uzak | en yavaş | en büyük | 8 MB, dört çekirdek ortak |

L1'in iki parçasından biri `load`/`store` buyruklarının eriştiği
verileri, diğeri işlemcinin bellekten getirip yürüttüğü buyrukları
tutar.

Yani Bölüm 68.2'deki hiyerarşi fikri, önbelleğin *içinde* bir kez daha
uygulanıyor. Aynı ödünleşim, daha küçük ölçekte tekrarlanıyor.

Slaydın "benchmark analizleri sonrasında" ifadesi de dikkate değer:
kaç seviye olacağı yalnızca kuramsal bir hesapla değil, Bölüm 46'daki
ölçütlerle yapılan ölçümlerle de belirleniyor.

## 69.4 Cevaplanması gereken sorular

Slayt, önbellek tasarımının çözmesi gereken problemleri liste hâlinde
sıralıyor:

1. İşlemci `load` buyruğunda aradığı adresi önbellekte bulamazsa ne
   olacak?
2. İşlemci `store` buyruğunda aradığı adresi önbellekte bulamazsa ne
   olacak?
3. İşlemci `store` buyruğunda aradığı adresi önbellekte bulursa ne
   olacak?
4. Önbelleğe getirilecek veri hangi verinin yerine yerleştirilecek
   (**replacement policy**)?
5. İstenilen adresin önbellekte olup olmadığı nasıl anlaşılacak?
6. İstenilen adres önbellekte varsa tam olarak nerede?

Son iki soru Bölüm 70'in konusu — direct-mapped eşleme ve tag
mekanizması bu ikisini cevaplıyor. İlk dördü ise cache miss durumunda
yapılacaklar, yazma politikaları ve yer değiştirme (replacement)
politikasıyla ilgili; bunlar Bölüm 71'de ele alınıyor.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 25. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture13.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
