# Bölüm 4 — Karnaugh Haritası (K-Map)

## 4.1 Neden K-Map?

Bölüm 3.4'teki cebirsel sadeleştirme (bir `x+x'=1` çarpanını sonradan
ekleyip fark etmek gibi) tahmin edilebilir, algoritmik bir süreç değil —
deneme yanılma gerektiriyor. K-Map bu boşluğu dolduran **görsel, adım
adım takip edilebilir** bir alternatif.

**Neden önemli, sadece akademik değil:** SKY130nm gibi açık kaynak
süreçlerdeki gerçek kapı yerleşimleri (layout, bkz. 3.1) gösteriyor ki
her fazladan kapı çipte fiziksel alan kaplıyor. Apple, Samsung gibi
firmalar aynı alana daha fazla özellik (Bluetooth, 5G) sığdırmak için
3nm'de yarışırken, 130nm/180nm gibi "eski" düğümler de otomotiv ve basit
sensör pazarında hâlâ milyarlarca dolarlık bir alan.

**Dürüst bir not — bugün gerçekten kullanılıyor mu?** 70'ler ve 80'lerde
hayati olan bu yöntem, günümüzde Vivado gibi EDA/CAD araçlarının otomatik
sentezlediği (synthesis) bir iş. Modern mühendisin odağı düşük seviyeli
kapı sadeleştirmesinden çok yüksek seviyeli RTL/mimari optimizasyonuna
kaymış durumda. K-Map'i burada öğrenmemizin sebebi elle günlük iş
akışında kullanacak olmamız değil — sentezleyicinin *aslında ne yaptığını*
ve sadeleştirmenin donanıma neden çevrildiğini kavramak.

## 4.2 Harita Yapısı: Gray Kod Sırası ve Torus Komşuluğu

**Kritik kural — sınavların en sık düştüğü tuzak:** satır/sütun başlıkları
`00, 01, 10, 11` sırasıyla DEĞİL, **Gray kod** sırasıyla dizilir:
`00, 01, 11, 10`. Ardışık iki başlık arasında sadece TEK bit değişir — bu,
haritada yan yana duran her iki hücrenin gerçekten de sadece 1 bit farklı
(yani gerçekten komşu) olmasını garanti eder.

**Harita bir düzlem değil, bir yüzey (torus):** ilk ve son sütun/satır da
birbirine komşudur — kağıdı silindir gibi kıvırıp uçlarını birbirine
yapıştırdığınızı hayal edin. Bu wraparound'u atlamak, gerçekte var olan
bir grubu (ve bir sadeleştirmeyi) kaçırmak demek.

**Her iki özelliği birden gösteren somut örnek — `F4 = y'z' + yz'`:**

```
x y z | F4        3-girişli K-Map (satır: x, sütun: yz, Gray sıralı)
0 0 0 |  1              yz= 00   01   11   10
0 0 1 |  0         x=0    1    0    0    1
0 1 0 |  1         x=1    1    0    0    1
0 1 1 |  0
1 0 0 |  1
1 0 1 |  0
1 1 0 |  1
1 1 1 |  0
```

Her satırdaki iki `1`, sütun 00 ve sütun 10'da — normal okumada aralarında
iki `0` var, yan yana değiller. Ama Gray kod + torus sayesinde **00 ile 10
gerçekte komşu** (harita kenardan kenara sarılıyor): ikisi birleşip `z'`
terimini verir (y hem 0 hem 1 için geçerli, y elenir). İki satır (x=0,
x=1) de aynı desende, yani x de elenir. Sonuç: `F4 = z'` — cebirle
bulduğumuz sonuçla aynı, ama burada deneme yapmadan doğrudan haritadan
okunuyor.

## 4.3 Gruplama Kuralları

- Gruplar (çember/elips) her zaman **2'nin kuvveti** büyüklüğünde olmalı:
  1, 2, 4, 8, 16 hücre. 3'lü veya 5'li gruplama yok — bir değişkenin tam
  iptali ancak grup büyüklüğü 2'nin kuvveti olduğunda cebirsel olarak
  garantilenir.
- Her zaman **mümkün olan en büyük grubu** seç — küçük bir grup da
  matematiksel olarak doğru sonuç verir ama daha fazla literal bırakır.
  Slaytın kendi karşılaştırması bunu net gösteriyor: `xy'+yz+yz'` önce
  `yz+yz'=y` ile `xy'+y`'ye iner; en büyük gruplamayı seçersek harita
  doğrudan `x+y`'yi veriyor (x=1 satırının tamamı tek bir grup, y=1
  sütunlarının tamamı ayrı bir grup — daha büyük gruplar, daha az terim).

2-girişli haritalardan hızlı referans (x satır, y sütun):

| Fonksiyon | Sadeleştirilmiş hâli | Ne olduğu |
|---|---|---|
| F1 | `xy` | AND |
| F2 | `xy'` | inhibition |
| F3 | `xy'+x'y` | XOR |
| F4 | `x` | doğrudan geçiş |
| F5 | `y'` | NOT |
| F6 | `x'+y'` | NAND — `(xy)'` |
| F7 | `1` | her zaman doğru |
| F8 | `0` | her zaman yanlış |

## 4.4 Önemsenmeyen Durumlar (Don't Cares)

Bazı giriş kombinasyonları donanımda **asla gerçekleşmez** ya da çıkışı
önemsizdir. Bu satırlar doğruluk tablosunda `X` ile işaretlenir ve
K-Map'te **istediğimiz değeri (0 ya da 1) seçmekte serbestiz** — hangisi
daha büyük bir gruplama sağlıyorsa o seçilir.

**Örnek:** `F2 = w'x'+xyz'+wy'z'` fonksiyonunda `(w,x,y,z)=(0,1,0,0)`
satırı don't-care (`X`) olarak işaretli. Bu hücreyi `1` kabul edip komşu
1'lerle birleştirince:
```
F2 = w'x' + xyz' + wy'z'        (don't-care kullanılmadan)
F2 = w'x' + xz' + y'z'          (don't-care 1 kabul edilip daha büyük
                                  gruplarla)
```
Aynı sayıda terim ama her terim artık daha az literal içeriyor — daha az
kapı, daha az giriş, daha hızlı ve daha ucuz devre. Don't-care'in gücü tam
olarak burada: fonksiyonu bozmadan gruplama özgürlüğü kazandırıyor.

---

*Bölüm 4 kaynağı: Ders 6 ve `hafta02.pdf`'in K-Map bölümü (Gray kod
sırası, F4 ve don't-care örneği slayttan doğrulandı). Layout/çip maliyeti
motivasyonu ve "günümüzde hâlâ kullanılıyor mu" değerlendirmesi tamamen
videoya özgü, slaytta yok. Bu bölümle Hafta 2 tamamlandı — sınav
formatı/pratiği notları (hocanın "sınavda böyle sorarım" uyarıları)
kalıcı referans değeri taşımadığı için alınmadı.*

---
