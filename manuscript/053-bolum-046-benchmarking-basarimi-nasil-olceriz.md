# Bölüm 46 — Benchmarking: Başarımı Nasıl Ölçeriz?

Bölüm 45 saat hızının 2004'te duvara tosladığını gösterdi. Peki saat
hızı tek başına başarımı göstermiyorsa, "bu işlemci şundan hızlı"
iddiası neye dayanacak? Bu bölümün konusu o.

## 46.1 Sorunun kendisi

Mesele üç satırda özetlenebilir:

> **Soru:** Hangi işlemci daha hızlı?
>
> **Cevap:** Neye göre, kime göre?
>
> **Çözüm:** Benchmarking

Benchmark, farklı sistemlerin başarımını ortak ve tekrarlanabilir iş
yükleriyle ölçüp karşılaştırmaya yarayan standart test programıdır.
Hocanın derste eklediği gerekçe, sorunun neden ciddi olduğunu anlatıyor.
İki tarafı var:

**Ticari taraf.** Intel, AMD, ARM gibi şirketlerin hepsi "benim
işlemcim daha iyi" diyor. Bu iddiaların bağımsız, ortak bir ölçüte
oturtulması gerekir; standart benchmark'lar bu ihtiyaca yanıt verir.

**Akademik taraf.** "Yeni bir işlemci mimarisi geliştirdim" diyen
birinin bu iddiayı desteklemesinin en yaygın yolu, standart testleri
çalıştırıp sonucu daha önce yayımlanmış çalışmalarla kıyaslamaktır. Ortak
bir ölçüt olmadan yapılan karşılaştırma güvenilir olmaz.

## 46.2 SPECint eğrisi: başarım artışının tarihi

Bu alt bölümün verileri, Patterson ve Hennessy'nin 1978'den 2018'e
işlemci başarımını SPECint temelinde, 1977 model DEC VAX-11/780
bilgisayarına göre normalize ederek gösteren şeklinden alınmıştır.
SPECint, SPEC CPU paketinin tamsayı programlarından elde edilen, bir
referans makineye oranlanan puandır; eğride değerler DEC VAX-11/780'e
göre verilir.
46.3'te tanıtılan SPEC kuruluşu 1988'de kurulmuştur; 1988 öncesi noktalar
daha eski makinelere ait olduğundan eğri, farklı dönemlerin ölçümlerini
VAX-11/780'e göre göreli başarım ekseninde birleştiren bir derlemedir.
Dönemlere göre yıllık artış oranları şöyledir:

| Dönem | Yıllık başarım artışı | İkiye katlanma süresi |
|-------|----------------------|----------------------|
| 1978 – 1986 | %25 | 3,1 yıl |
| 1986 – 2003 | **%52** | **1,7 yıl** |
| 2003 – 2011 | %23 | 3,3 yıl |
| 2011 – 2015 | %12 | 6,1 yıl |
| 2015 – 2018 | **%3,5** | **20,1 yıl** |

İkiye katlanma süreleri yıllık artış oranından hesaplanmıştır: yıllık
oran r ise süre ln 2 / ln(1 + r) yıldır (ör. r = 0,52 için yaklaşık 1,7
yıl).

Tablo, başarım artışının 2003'ten sonra nasıl yavaşladığını gösteriyor. 1986–2003 arası
altın çağda başarım her 1,7 yılda ikiye katlanıyordu. 2015–2018
dönemindeki hız sürerse ikiye katlanma yaklaşık **20 yıl** alır. Kırılma
noktası 2003'tür; bu, Bölüm 45'te anlatıldığı gibi saat hızı artışının
güç duvarına dayandığı 2004'ün hemen öncesidir ve güç duvarıyla yakından
ilişkilidir. Hoca da dersin girişinde SPECint grafiğini gösterip Bölüm
45'teki güç duvarına geri atıf yapıyor.

Eğrinin son dönemindeki iki işlemci de aynı yavaşlamaya işaret ediyor:
2015'ten 2017'ye Intel Core i7'ler 4,0 GHz'ten 4,2 GHz'e çıkıyor ve
VAX-11/780'e göre normalize edilmiş başarım değeri 49.870'ten 49.935'e
geliyor. İki yılda yaklaşık binde 1,3. Bu değerler dönem ortalaması
değil, iki tekil işlemcinin değeridir; iki yıllık toplam artış bile
%3,5'lik yıllık ortalamanın altındadır.

## 46.3 Üç benchmark

Yaygın üç ölçüt şunlardır: Dhrystone, CoreMark ve SPEC CPU.

### Dhrystone

1984'te **Reinhold Weicker** tarafından geliştirildi. Kayan noktalı
işlem içermez; tamsayı (integer) başarımını ölçer. Referans
noktası 1977 model **DEC VAX-11/780** minicomputer'dır; sonuçlar
**DMIPS** (Dhrystone Millions of Instructions per Second) ya da bu
değerin MHz cinsinden saat hızına bölünmesiyle bulunan **DMIPS/MHz**
biçiminde verilir. MHz'e bölünmüş değer saat hızından arındırılmış
verimliliği gösterir; toplam hız için saat hızıyla çarpılması gerekir.
Saniyedeki Dhrystone sayısı, test döngüsünün bir saniyede kaç kez
yinelendiğidir; DMIPS = (saniyedeki Dhrystone sayısı) / 1.757'dir ve 1 DMIPS,
DEC VAX-11/780'in başarımına karşılık gelir. Adındaki MIPS'e karşın
DMIPS, saniyede yürütülen komutların sayısı değil, DEC VAX-11/780'e göre
göreli bir puandır.

Örnek: **PicoRV32 → 0,516 DMIPS/MHz** (`ENABLE_FAST_MUL`, `ENABLE_DIV` ve
`BARREL_SHIFTER` seçeneklerinin açık olduğu yapılandırma).

### CoreMark

Dört tür iş yükünden oluşur:

- **List processing** — arama ve sıralama
- **Matrix manipulation** — yaygın matris işlemleri
- **State machine** — bir giriş akışının geçerli sayı içerip
  içermediğinin belirlenmesi
- **CRC** — çevrimsel artıklık denetimi

8-bit mikrodenetleyicilerden 64-bit mikroişlemcilere kadar geniş bir cihaz
yelpazesinde çalışacak biçimde tasarlanmıştır. CoreMark puanı saniyedeki yineleme
sayısıdır; DMIPS/MHz'te olduğu gibi, MHz'e bölünmüş değer
(**CoreMark/MHz**) saat hızından arındırılmış verimliliği gösterir.

Örnek: **Ibex RV32IMC → 2,47 CoreMark/MHz** (`small` yapılandırması).

> PicoRV32 ve Ibex, yaygın bilinen açık kaynak RISC-V
> çekirdeklerindendir; ikisi de küçük, gömülü kullanıma yönelik
> tasarımlardır. İki örnek farklı benchmark'lara aittir (biri Dhrystone,
> öteki CoreMark), bu yüzden birbirine oranlanamaz; iki çekirdeği
> kıyaslamak için ikisinde de aynı benchmark, benzer derleyici ve
> ayarlarla çalıştırılmalıdır.

### SPEC

SPEC (Standard Performance Evaluation Corporation), 1988'de kurulan bir
kuruluştur. İşlemci başarımına yönelik paketi SPEC CPU'dur; 46.2'de
tanımlanan SPECint puanı bu paketin tamsayı programlarından elde edilir.
Paketin derste anılan sürümü **SPEC CPU2017**'dir. Genel amaçlı işlemci mimarisi çalışmalarında
en yaygın kullanılan benchmark paketlerinden biridir.

### Kaynaklar

Derste verilen bağlantılar:

| Benchmark | Kaynak |
|-----------|--------|
| Dhrystone | `github.com/sifive/benchmark-dhrystone` (SiFive'ın deposundaki uyarlama) |
| CoreMark | `github.com/eembc/coremark` |
| SPEC CPU | `spec.org` |

Derste gösterilen C kodlarında, ölçülecek kodun başında zamanlayıcı
başlatılır (start timer), sonunda durdurulur (stop timer); yineleme
sayısı geçen süreye bölünerek saniyedeki yineleme sayısı bulunur; DMIPS ve
CoreMark puanları bu değerden hesaplanır.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin
4. dersinin ilk kısmına dayanır; slaytlar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture02.pdf ders notundandır; SPECint grafiği Patterson ve
Hennessy'nin Computer Organization and Design RISC-V Edition
kitabındandır. Bu derste kod yazılmaz.*
