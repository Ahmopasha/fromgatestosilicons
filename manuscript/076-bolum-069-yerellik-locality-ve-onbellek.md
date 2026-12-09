# Bölüm 69 — Yerellik (Locality) ve Önbellek

Bölüm 68 sorunu ortaya koydu: DRAM erişimi 100 saat çevrimi sürüyor.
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
| **Temporal** | "Şimdi okuduğum değişkene az sonra tekrar ihtiyacım olacak" | Döngü sayacı, toplam biriktiren değişken |
| **Spatial** | "Şimdi 1000 numaralı adresi okuyorsam, birazdan 1004'ü de okuyacağım" | Dizi (array) üzerinde dolaşmak |

Bellek hiyerarşisi bu iki eğilimi ayrı ayrı **sömürüyor**:

- **Temporal locality için:** yakın zamanda erişilen veriler
  işlemciye yakın tutulur.
- **Spatial locality için:** bellekten tek kelime değil, **ardışık
  kelimelerden oluşan bloklar** üst katmanlara taşınır.

İkinci madde önemli: önbellek bir kelime istendiğinde onun
komşularını da getiriyor, çünkü büyük ihtimalle birazdan onlar da
istenecek.

Hocanın sözlü olarak açtığı çerçeve bunu tamamlıyor: bugünün oyunları
ya da 4K video düzenleme programları gigabaytlarca veri kullanıyor,
ama işlemci içindeki önbellek yalnızca kilobayt-megabayt seviyesinde.
Bu küçük belleğin devasa veriyi hızlandırabilmesinin tek sebebi,
yazılımların **isteseler de istemeseler de** genelde sıralı bellek
bölgelerine erişmesi. Önbellek mimarisi tam olarak bu davranışı
sömürmek üzere tasarlanmış.

## 69.2 Yerelliğin bedeli: matris çarpımı

Slayt fikri bir örnekle sınıyor ve bu örnek, kitabın "yazılımcı neden
donanım bilsin" temasının (Bölüm 57.8, 63.2, 67.3) en somut hâli.

İki matrisi çarpan üçlü döngünün iki yazımı:

**Yavaş sürüm (i-j-k):**

```c
for i in 0..n
  for j in 0..m
    for k in 0..p
      C[i][j] = C[i][j] + A[i][k] * B[k][j];
```

**Hızlı sürüm (i-k-j):**

```c
for i in 0..n
  for k in 0..p
    for j in 0..m
      C[i][j] = C[i][j] + A[i][k] * B[k][j];
```

**Matematiksel olarak ikisi birebir aynı.** Toplama sırası değişmiyor,
sonuç değişmiyor. Değişen tek şey **bellek erişim sırası**.

Slaydın kendi açıklaması:

> **YAVAŞ:** `A[i][k]` önbellekte ama `B[k][j]` değil. `C[i][j]` önemli
> değil, son döngüde tek değişken durumunda.
>
> **HIZLI:** `B[k][j]` ve `C[i][j]` önbellekte, `A[i][k]` önemli değil,
> son döngüde tek değişken durumunda.

Sebep, hocanın sözlü olarak açtığı ayrıntıda: **C dili matrisleri
bellekte satır satır tutar (row-major).** Yani `B[k][j]` ve
`B[k][j+1]` bellekte komşu, ama `B[k][j]` ve `B[k+1][j]` bir satır
uzunluğu kadar uzakta.

İçteki döngü `k` üzerindeyse (`yavaş` sürüm), `B[k][j]` erişimi her
turda bir satır atlıyor — **spatial locality yok, her erişim cache
miss.** İçteki döngü `j` üzerindeyse (`hızlı` sürüm), hem `B[k][j]`
hem `C[i][j]` ardışık ilerliyor ve getirilen blok tamamen
kullanılıyor.

Hocanın uyarısı: aynı program, sırf donanım bilgisizliği yüzünden
**yüzlerce kat** yavaş çalışabilir.

Bu, Bölüm 47.7'deki denklemin ilginç bir köşesi. Buyruk sayısı aynı,
CPI'ın "ideal" kısmı aynı — değişen tek şey bellek erişimlerinin ne
kadarının önbellekten karşılandığı. Yazılımcının donanımı bilerek
yazdığı kod, hiçbir buyruk eklemeden ya da çıkarmadan kat kat hızlı
oluyor.

## 69.3 Önbellek ve seviyeleri

Slaydın tanımı:

> Önbellekler, çip içerisinde işlemciye en yakın bellek tipidir.
> İşlemci, `load` veya `store` buyruğu yürüteceği zaman ilk olarak
> önbellekte bu adresi, dolayısıyla veriyi arar.

Ve tasarımın temel gerilimi:

> Önbelleğin, hızlı erişim için **yeterince küçük**, daha fazla veriyi
> aynı anda bulundurabilmek adına da **yeterince büyük** olması
> gerekmektedir.

Bu iki koşul birbiriyle çelişiyor. Mikromimari tasarımcılarının
benchmark analizleri sonrası bulduğu çözüm, önbelleği **birden çok
seviyeye bölmek**:

| Seviye | Konum | Hız | Boyut |
|--------|-------|-----|-------|
| **L1** | İşlemciye en yakın | en hızlı | en küçük |
| **L2** | Daha uzak | daha yavaş | daha büyük |
| **L3** | En uzak | en yavaş | en büyük |

Yani Bölüm 68.2'deki hiyerarşi fikri, önbelleğin *içinde* bir kez daha
uygulanıyor. Aynı ödünleşim, daha küçük ölçekte tekrarlanıyor.

Slaydın "benchmark analizleri sonrasında" ifadesi de dikkate değer:
kaç seviye olacağı teorik bir karar değil, Bölüm 46'teki ölçütlerle
yapılan ampirik bir karar.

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
mekanizması bu ikisini cevaplıyor. İlk dördü ise yazma politikaları
ve yerleştirme stratejileriyle ilgili; ders bunları Bölüm 71'de ele
alıyor.

---

**Bölüm 69 kaynak notu**

- **69.1** — `lecture13.pdf` s.9. Temporal/spatial locality tanımları
  slaytta İngilizce alıntı olarak veriliyor; çeviri bu kitaba aittir.
  Somut örnekler (döngü sayacı, 1000/1004 adresleri) **hocanın sözlü
  anlatımından**.
- **69.2** — s.9 alt kısım (görsel olarak okundu). İki döngü sürümü
  ve slaydın kendi açıklamaları slayttadır. **Row-major açıklaması ve
  "yüzlerce kat" uyarısı hocanın sözlü anlatımından**; Bölüm 47.7 ile
  bağlantı bu kitabın eklemesidir.
- **69.3** — s.10. Tanım, "küçük ama büyük" gerilimi ve üç seviye
  slayttadır. Hiyerarşinin kendi içinde tekrarlanması yorumu bu
  kitabın eklemesidir.
- **69.4** — s.11. Altı soru slayttan birebir alınmıştır.
- **Kod durumu:** Depoda kod **yok** (—). Slayttaki C kodu yalnızca
  gösterim amaçlı; derste derlenmiyor veya ölçülmüyor.

---
