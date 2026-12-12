# Bölüm 4 — Karnaugh Haritası (K-Map)

## 4.1 Neden K-Map?

Bölüm 3.4'teki cebirsel sadeleştirmeyi elle yaparken bir sonraki yararlı
özdeşlik (ör. bir terimi, değeri 1 olan `(x+x')` ile çarpmak) her adımda hemen
görünmez; çoğu zaman deneme gerektirir. K-Map olası sadeleştirmeleri
**görsel ve adım adım izlenebilir** kılar.

**Neden önemli, sadece akademik değil:** SkyWater SKY130 (130 nm) gibi
açık kaynak PDK'lerdeki gerçek kapı yerleşimleri (layout, bkz. 3.1)
her kapının çipte fiziksel alan kapladığını gösteriyor. İleri düğümlerde
(3 nm sınıfı) de olgun düğümlerde (130/180 nm) de silikon alanı
maliyettir; her fazladan kapı alan ve güç demektir. Olgun düğümler
otomotiv ve basit sensör uygulamalarında hâlâ kullanılıyor.

**Dürüst bir not — bugün gerçekten kullanılıyor mu?** Mantık tasarımının
büyük ölçüde elle yapıldığı dönemde bu yöntem yaygın kullanılıyordu;
günümüzde mantık sadeleştirme işini sentez araçları (ör. Vivado) otomatik
yapıyor. Modern mühendisin odağı düşük seviyeli kapı sadeleştirmesinden çok
yüksek seviyeli yazmaç transfer düzeyi (RTL, register transfer level) ve
mimari optimizasyonuna kaymış durumda. K-Map'i burada öğrenmemizin
sebebi elle günlük iş akışında kullanacak olmamız değil — sentezleyicinin
çözdüğü problemin özünü, yani bir Boole fonksiyonunu daha az donanım
kaynağıyla gerçeklemeyi, iki seviyeli (önce AND kapıları, ardından tek bir
OR; yani çarpımların toplamı biçiminde) küçük bir örnekte elle görmek ve
sadeleştirmenin donanıma nasıl yansıdığını kavramak. Sentez araçları bunu
K-Map ile yapmaz; çok daha büyük fonksiyonlara ölçeklenen algoritmalar
kullanır. Terim ya da literal sayısı bu araçlarda en fazla ara adımlarda
yaklaşık bir maliyet ölçüsüdür; sonuçta gözetilen, hedef teknolojideki alan
ve gecikme gibi ölçütlerdir.

## 4.2 Harita Yapısı: Gray Kod Sırası ve Torus Komşuluğu

**Kritik kural — sık yapılan bir hata:** satır/sütun başlıkları
`00, 01, 10, 11` sırasıyla DEĞİL, **Gray kod** sırasıyla dizilir:
`00, 01, 11, 10`. Ardışık iki başlık arasında sadece TEK bit değişir — bu,
haritada yan yana duran her iki hücrenin gerçekten de sadece 1 bit farklı
(yani gerçekten komşu) olmasını garanti eder.

**Harita düz bir tablo değil, kapalı bir yüzeydir (torus):** Gray kod sırası
döngüseldir; son başlık `10` ile ilk başlık `00` arasında da yalnızca tek bit
değişir. Bu nedenle ilk ve son sütun ile ilk ve son satır da birbirine
komşudur — kâğıdı önce silindir
gibi kıvırıp sol ve sağ kenarı, sonra silindiri halka gibi bükerek üst ve
alt kenarı birleştirdiğinizi düşünün. Bu yüzden 4 değişkenli haritada her
köşe hücresi, aynı satırdaki ve aynı sütundaki öbür köşeyle komşudur; çapraz
köşeler iki bit farklıdır ve komşu değildir. Dördü de `1` ise dört köşe
birlikte 2×2'lik tek bir 4'lü grup oluşturur. Bu kenar sarmasını (wraparound) atlamak, gerçekte var olan
bir grubu (ve bir sadeleştirmeyi) kaçırmak demek.

**Her iki özelliği birden gösteren somut örnek — `F4 = y'z' + yz'`:**

```
x y z | F4        3 değişkenli K-Map (satır: x, sütun: yz, Gray sıralı)
0 0 0 |  1              yz= 00   01   11   10
0 0 1 |  0            x=0   1    0    0    1
0 1 0 |  1            x=1   1    0    0    1
0 1 1 |  0
1 0 0 |  1
1 0 1 |  0
1 1 0 |  1
1 1 1 |  0
```

Her satırdaki iki `1`, sütun 00 ve sütun 10'da — normal okumada aralarında
iki `0` var, yan yana değiller. Ama Gray kod + torus sayesinde **00 ile 10
gerçekte komşu** (harita kenardan kenara sarılıyor): x=0 satırında bu
çift `x'z'` terimini verir (y hem 0 hem 1, y elenir). x=1 satırında da
aynı çift bulunduğundan dört hücre tek bir 4'lü grup oluşturur; x de
elenir ve sonuç `F4 = z'` olur. Cebirle de aynı sonuç çıkar
(`y'z' + yz' = (y'+y)z' = z'`); haritada ise doğrudan okunuyor.

## 4.3 Gruplama Kuralları

- Gruplar (çember/elips) **dikdörtgen** biçimli olmalı (ilk/son satır ve
  sütun komşu sayılır) ve **2'nin kuvveti** kadar hücre içermeli: 1, 2, 4,
  8, 16. `2^k` hücrelik dikdörtgen bir grup `k` değişkeni eler; çapraz iki
  hücre, 3'lü ya da L biçimli 4'lü gruplar tek bir çarpım terimine
  karşılık gelmez.
- Gruplar yalnızca `1` içerir, `0` içermez (4.4'te anlatılan önemsenmeyen
  `X` hücreleri de gruba alınabilir).
- Her `1` en az bir grupta yer almalıdır.
- Gruplar örtüşebilir.
- Tüm `1`'leri zaten başka gruplarca örtülen yedekli grup alınmaz;
  olabildiğince az grup seçilir.
- Terim şöyle okunur: grupta sabit kalan değişkenler (değeri 1 ise
  kendisi, 0 ise tümleyeni) çarpılır; grup terimleri VEYA ile birleştirilir.
- Seçtiğin her grubu **büyütülebildiği kadar büyüt** — daha büyük bir
  geçerli grubun içinde kalan küçük bir grup da matematiksel olarak doğru
  sonuç verir ama daha fazla literal bırakır. Bu, haritadaki en büyük
  grubun mutlaka seçileceği anlamına gelmez: tüm `1`'leri başka gruplarca
  örtülüyorsa o da yedeklidir.
  Bir grubu büyütmek o terimin literal sayısını azaltır. Terim sayısını
  ise tüm `1`'leri örten grupların birlikte seçimi belirler: önce en az
  sayıda grup, eşitlik varsa en az toplam literal tercih edilir.
  Bir grubu büyütmenin literal sayısını nasıl azalttığını şu karşılaştırma
  gösteriyor: `xy'+yz+yz'` önce
  `yz+yz'=y` ile `xy'+y`'ye iner; haritada `xy'`, x=1 satırının yalnızca
  00 ve 01 hücrelerini örten 2'li gruptur. Bu grubu x=1 satırının tamamını
  alan 4'lü gruba büyütünce terim `x`'e iner ve harita doğrudan `x+y`'yi
  verir (y=1 sütunlarının tamamı ayrı bir 4'lü grup — daha büyük gruplar,
  daha az literal).

  ```
        yz= 00   01   11   10
  x=0       0    0    1    1
  x=1       1    1    1    1
  ```

2 değişkenli haritalardan hızlı referans (x satır, y sütun):

| Haritadaki 1 hücreleri (xy) | Sadeleştirilmiş hâli | Ne olduğu |
|---|---|---|
| 11 | `xy` | AND |
| 10 | `xy'` | engelleme (inhibition) |
| 01, 10 | `xy'+x'y` | XOR — çapraz `1`'ler gruplanamaz |
| 10, 11 | `x` | doğrudan geçiş |
| 00, 10 | `y'` | NOT |
| 00, 01, 10 | `x'+y'` | NAND — `(xy)'` |
| hepsi | `1` | her zaman doğru |
| hiçbiri | `0` | her zaman yanlış |

## 4.4 Önemsenmeyen Durumlar (Don't Cares)

Bazı giriş kombinasyonları donanımda **asla gerçekleşmez** ya da çıkışı
önemsizdir. Bu satırlar doğruluk tablosunda `X` ile işaretlenir ve
K-Map'te **istediğimiz değeri (0 ya da 1) seçmekte serbestiz**. Bu seçim
hücre hücre önceden değil, gruplar seçilirken yapılır: `X` hücrelerinin
örtülmesi zorunlu değildir; bir `X`, `1` içeren bir grubu büyütüyorsa o
gruba alınabilir. Seçilen grupların içinde kalan `X`'ler `1`, dışında
kalanlar `0` değerini alır. Yalnızca `X`'lerden oluşan bir grup kurulmaz.

**Örnek:** `1` veren satırları `w'x'+xyz'+wy'z'` ile ifade edilen ve
`(w,x,y,z)=(0,1,0,0)` girişi don't-care (`X`) olan `F2` fonksiyonu
(satırlar wx, sütunlar yz, ikisi de Gray sıralı):

```
        yz= 00   01   11   10
wx=00       1    1    1    1
wx=01       X    0    0    1
wx=11       1    0    0    1
wx=10       1    0    0    0
```

Gruplar: `w'x'` (ilk satırın tamamı), `xz'` (wx=01 ve wx=11 satırlarının
00 ve 10 sütunları, kenar sarmasıyla), `y'z'` (00 sütununun tamamı, X
dahil). `X` hücresini `1` kabul edip komşu 1'lerle birleştirince:

```
F2 = w'x' + xyz' + wy'z'        (don't-care kullanılmadan)
F2 = w'x' + xz' + y'z'          (don't-care 1 kabul edilip daha büyük
                                  gruplarla)
```

Terim sayısı üçte kalıyor; `w'x'` değişmiyor, diğer iki terim birer
literal kaybediyor (`xyz'` → `xz'`, `wy'z'` → `y'z'`) ve toplam literal
sayısı 8'den 6'ya iniyor. İki seviyeli gerçeklemede kapı sayısı aynı
kalır, ama iki AND kapısı üç yerine iki girişli olur; bu daha az kapı
girişi ve genellikle daha küçük bir devre demektir. İki yazım yalnızca
`X` işaretli (0,1,0,0) girişinde farklı değer üretir; çıkışı tanımlı
diğer 15 satırda aynıdır. Don't-care'in gücü burada: tanımlı davranışı
bozmadan gruplama özgürlüğü kazandırıyor.

*Kaynak notu: Bu bölüm Ders 6 videolarına ve hafta 2 slaytlarına dayanır.
Gray kod sırası, F4 ve don't-care örneği slayttan doğrulanmıştır; çip
alanı maliyeti motivasyonu ve K-Map'in günümüzdeki yeri videoda anlatılan
konulardır.*
