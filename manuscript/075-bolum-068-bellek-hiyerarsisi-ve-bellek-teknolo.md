# Bölüm 68 — Bellek Hiyerarşisi ve Bellek Teknolojileri

Bölüm 63–67 boyunca sessiz bir varsayım vardı ve slayt onu doğrudan
açığa çıkarıyor:

> Multi-cycle ve boru hattına ayrılmış işlemci tasarımında instruction ve data
> memory erişimlerini **1 saat vuruşu** olarak kabul ettik.
> Peki gerçekte bu mümkün müdür?

Bölüm 64.5'teki gecikme tablosunda `Mem_Read` 200 ps'ti ve boru
hattının tek bir aşamasına sığıyordu. Bu bölüm o varsayımın neden
gerçekçi olmadığını ve çözümün ne olduğunu işliyor.

## 68.1 Varsayım neden tutmuyor

Slaydın cevabı net: veri ana bellekten (main memory) getirilecekse
mümkün değil.

Ana bellek bugün **DRAM** teknolojisiyle üretiliyor ve yüksek
kapasiteli (kişisel bilgisayarlarda tipik olarak 8–128 GB). Ama bu
kadar büyük bir bellekten veri getirmek, işlemci saat hızına göre
**10-100 kat daha yavaş** kalabiliyor. Slayttaki grafik farkın yıllar
içinde nasıl açıldığını gösteriyor: 1980 düzeyi 1 alındığında işlemci
başarımı 2005'te yaklaşık 10 000'e ulaşıyor, bellek erişim
gecikmesindeki iyileşme ise 2010'da hâlâ 10 katın altında kalıyor.
Grafik iki birimin mutlak hız oranını değil, her birinin 1980'deki
kendi düzeyine göre artışını gösterir; bu yüzden yukarıdaki 10-100 kat
ile doğrudan karşılaştırılmaz. Bazı programlar için ana bellek bile
yetmiyor ve ondan çok daha yavaş olan sabit diskten veri getirmek
gerekiyor.

Hocanın sözlü olarak verdiği sayı bunu somutlaştırıyor: 2 GHz'lik bir
işlemcinin periyodu 0.5 ns; DRAM'dan bir veri getirmek 50 ns sürüyor.

```
50 ns / 0.5 ns = 100 saat çevrimi
```

Yani önbellek (cache; sık kullanılan verinin kopyasını tutan küçük ve
hızlı bellek) olmasaydı işlemci **her bellek okumasında yüz çevrim
boş bekleyecekti.** Bölüm 47.7'deki denklemin diliyle: belleğe erişen
tek bir buyruk 1 yerine yaklaşık 101 çevrim sürer; yalnızca veri
erişimleri sayılırsa (Bölüm 61.6'daki tabloya göre tamsayı
programlarında yürütülen buyrukların yaklaşık **%35'i**) ortalama CPI
1 + 0.35 × 100 = 36 olur; buyruk getirme de DRAM'dan yapılırsa
1 + 100 + 35 = 136'ya çıkar.

Her üç buyruktan yaklaşık biri yüz çevrim beklerse boru hattının
sağladığı kazancın (Bölüm 66.2'deki 4.00×) büyük bölümü bellek
beklemelerinin gölgesinde kalır.

**Çözüm → bellek hiyerarşisi.**

## 68.2 Hiyerarşi

Fikir basit: tek bir bellek yerine, hızdan kapasiteye doğru
sıralanmış katmanlar kullanmak. İşlemciye yakın olan hızlı ve küçük,
uzak olan yavaş ve büyük. Sık kullanılan veri hızlı katmanda
tutulduğunda erişimlerin çoğu ana belleğe gitmeden karşılanır; bunun
neden mümkün olduğu (yerellik) sonraki bölümlerde ele alınır.

```
        ┌──────────────────────────────┐
        │      Processor Chip          │
        │   ┌─────┐      ┌───────┐     │      ┌──────────┐      ┌──────────┐
        │   │ CPU │ ◄──► │ Cache │     │ ◄──► │   Main   │ ◄──► │   Hard   │
        │   └─────┘      └───────┘     │      │  Memory  │      │  Drive   │
        └──────────────────────────────┘      └──────────┘      └──────────┘
             hızlı, küçük, pahalı  ──────────────────────►  yavaş, büyük, ucuz
```

Şemada soldan sağa gidildikçe hız azalır, kapasite artar.

Slayttaki karşılaştırma tablosu bu ödünleşimi sayıya döküyor; değerler
yaklaşıktır ve yıla, ürüne göre değişir, önemli olan aralarındaki
büyüklük farkıdır:

| Teknoloji | Fiyat / GB | Erişim süresi | Bant genişliği |
|-----------|-----------|---------------|----------------|
| SRAM | $100 | 0.2–3 ns | 100+ GB/s |
| DRAM | $3 | 10–50 ns | 30 GB/s |
| SSD | $0.10 | 20 000 ns | 0.05–3 GB/s |
| HDD | $0.03 | 5 000 000 ns | 0.001–0.1 GB/s |

Bu tablodan çıkan oranlar, hiyerarşiye neden ihtiyaç duyulduğunu
gösteriyor. Gecikme oranlarında aralıkların orta değerleri
(SRAM ~1.6 ns, DRAM ~30 ns) kullanılmıştır.

| Karşılaştırma | Fiyat oranı (ilki kaç kat pahalı) | Gecikme oranı (ikincisi kaç kat yavaş) |
|---------------|-------------|---------------|
| SRAM / DRAM | 33× | ~19× |
| DRAM / SSD | 30× | ~670× |
| SSD / HDD | 3.3× | 250× |
| **SRAM / HDD** | **3 333×** | **~3 000 000×** |

En üst ile en alt katman arasında fiyatta üç bin kat, gecikmede üç
milyon kat fark var. Tablodaki teknolojilerin hiçbiri hem ucuz hem
hızlı değil; hiyerarşi bu ödünleşimin mühendislik cevabı.

2 GHz'lik bir işlemci için erişim sürelerinin çevrim karşılığı:

| Teknoloji | Erişim | Erişim süresinin çevrim karşılığı |
|-----------|--------|------------------|
| SRAM | ~1.6 ns | ~3 |
| DRAM | ~30 ns | ~60 |
| SSD | 20 000 ns | 40 000 |
| HDD | 5 000 000 ns | 10 000 000 |

68.1'deki 100 çevrim, DRAM aralığının üst ucu olan 50 ns ile
hesaplanmıştı; bu tabloda orta değer olan 30 ns kullanılmıştır. SRAM
aralığının alt ucundaki küçük ve hızlı bellekler (0.5 ns ve altı) tek
çevrime sığar; baştaki 1 çevrim varsayımı, veri böyle bir önbellekte
bulunduğunda geçerli olabilir.

Bir sabit disk erişimi **on milyon çevrime** karşılık gelir; bu yüzden
işletim sistemi bu sırada genellikle işlemciyi başka bir işe verir.

**Sanal bellek (virtual memory)**, programların gördüğü adresleri fiziksel
adreslere çeviren düzenektir; ana bellek yetmediğinde verinin bir
bölümünün diskte tutulmasına da olanak verir. Bu ders sanal belleği
kapsamıyor.

## 68.3 Dört bellek teknolojisi

Slayt dördünü de ayrı ayrı tanıtıyor.

### SRAM — Static Random Access Memory

Burada ele alınan dört teknoloji içinde bit başına en pahalı ve en
hızlı olanı. DRAM'a göre bit başına daha fazla alan kaplar. **İşlemci
içindeki yazmaç dosyası ve çip içindeki önbellek genellikle SRAM'dan
yapılır.**

Bu cümle kitabın önceki bölümlerine bağlanıyor: Bölüm 63.3'te
"Register File, 2 okuma 1 yazma portlu küçük bir bellek olacak"
denmişti — yüksek başarımlı işlemcilerde bu yapı genellikle çok portlu
SRAM hücreleriyle kurulur; küçük tasarımlarda ve FPGA'da flip-flop ya
da dağıtık RAM da kullanılabilir.

Slayttaki SRAM hücresi **6 transistörlüdür (6T)**; hücre `WL` (word
line) ile seçilir, `BL` (bit line) hatları üzerinden okunur ve
yazılır. Slayttaki Apple A8X (iPad Air 2) yonga fotoğrafında SRAM
bloğu, CPU ve GPU çekirdeklerinin yanında ayrı bir alan olarak
görülür.

### DRAM — Dynamic Random Access Memory

SRAM'a göre daha ucuz ama daha yavaş. Bit başına daha az alan kaplar.
**Kişisel bilgisayar ve sunucu gibi sistemlerde ana bellek DRAM ile
yapılır**; küçük gömülü sistemlerde yonga içi SRAM da bu görevi
üstlenebilir.

DRAM hücresi biti bir kapasitörde yük olarak tutar. Bu yük sızdığı
için içeriğin belirli aralıklarla okunup geri yazılması, yani
**refresh** edilmesi gerekir; "dinamik" adı buradan gelir. SRAM besleme gerilimi sürdükçe değerini korur ve refresh
gerektirmez; besleme kesildiğinde iki bellek de içeriğini kaybeder.

Hocanın sözlü olarak açtığı gerekçe, iki teknoloji arasındaki
farkların önemli bir bölümünü hücre yapısına bağlıyor:

| | Hücre yapısı | Alanın sonucu | Saklama biçiminin sonucu |
|---|-------------|-------|-------|
| SRAM | **6 transistör** (6T) | Çok yer kaplar → pahalı, düşük kapasite | Besleme sürdükçe değer korunur → refresh gerekmez, hızlı |
| DRAM | **1 transistör + 1 kapasitör** (1T1C) | Az yer kaplar → ucuz, yüksek kapasite | Yük kapasitörde tutulur → refresh gerekir, okuma daha yavaş |

DRAM'ın yavaşlığının asıl nedeni, kapasitördeki çok küçük yükün
algılanıp yükseltilmesinin zaman almasıdır. Okuma hücredeki yükü
bozduğu için verinin hücreye geri yazılması da gerekir; bu, art arda
gelen erişimlerin arasını uzatır. Ana belleğin işlemciden ayrı bir
yongada olması da süreyi uzatır.

Altı transistöre karşı bir transistör ve bir kapasitör: hücre
alanındaki bu fark, 68.2'deki oran tablosunda görülen 33 katlık fiyat
farkının başlıca nedenlerinden biridir; üretim süreci ve üretim hacmi de fiyatı
etkiler.

### Flash Memory

USB bellekler ve SSD'ler flash teknolojisiyle üretilir. SRAM ve
DRAM'dan farklı olarak flash, manyetik disk gibi, besleme kesildiğinde
de içeriğini korur. Flash tabanlı SSD'ler, kişisel bilgisayarlarda
manyetik sabit disklerin yerini büyük ölçüde almış durumda; yüksek
kapasiteli ve ucuz depolamada sabit diskler hâlâ kullanılıyor. Slaytta SSD'lerin farklı biçimleri (2.5 inç SATA ve
U.2, M.2, PCIe kart) gösteriliyor.

### Magnetic Disk

Flash'ın ucuzlamasıyla kullanım alanı azalmış. Slaydın önemli notu:
**RAM değildir** — yani erişim süresi verinin disk üzerindeki konumuna
bağlıdır. Veriye, hareketli bir kolun ucundaki okuma/yazma kafasının
dönen disk yüzeyindeki manyetik izleri algılamasıyla erişilir.

Mekanik erişimin bedeli tabloda görünüyor: SSD 20 µs, HDD 5 ms. Aradaki 250 katlık
fark mekanik hareketten geliyor; kafanın doğru iz üzerine gitmesi ve
diskin dönmesi gerekiyor.

"RAM değildir" ifadesi terminolojik olarak da öğretici: **Random
Access Memory**, herhangi bir adrese, konumundan büyük ölçüde bağımsız
bir sürede ve mekanik konumlanma olmadan erişilebilmesi demek. SRAM ve DRAM bunu sağlıyor, manyetik disk sağlamıyor.
Flash'ta mekanik hareket yoktur, ancak veri sayfa ve blok birimleriyle
işlendiği için flash tabanlı SSD'ler de genellikle RAM olarak
sınıflandırılmaz.

## 68.4 Derste sözlü olarak eklenenler

Bellek pazarına ilişkin bu sektörel arka plan, Bölüm 63.7'deki notun
genişletilmiş hâli.

Hoca, yaklaşık 500 milyar dolarlık yarı iletken pazarının önemli bir
payının bellek sektörüne ait olduğunu vurguluyor. Yarı İletken
Endüstrisi Birliği'nin (SIA) verilerine göre 2022'de toplam satış
574 milyar $, bellek satışı yaklaşık 130 milyar $ oldu: pazarın dörtte
birine yakını. Hoca bellek pazarının başlıca ülkeleri olarak Japonya (Kioxia),
Güney Kore (Samsung), ABD (Micron) ve Tayvan'ı sayıyor. Bellekte en
büyük üreticilerden biri de Güney Koreli SK hynix'tir; Tayvan'ın
ağırlığı ise bellekten çok mantık yongası üretimindedir. Derste,
ABD'nin Çinli bellek üreticilerine yönelik ticaret kısıtlamaları da
sektörün siyasi önemine örnek olarak anılır.

Bölüm 42.5'teki dikey entegrasyon ve Bölüm 57.6'daki giriş engeli
tartışmalarıyla aynı çizgide: teknolojik hâkimiyet yalnızca
mühendislik değil, aynı zamanda pazar ve politika meselesi.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 24. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture13.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
