# Bölüm 57 — ISA Nedir? Donanım ile Yazılımın Arayüzü

Bu kısmın ilk on beş bölümünde (Bölüm 42–56) bir işlemcinin temel yapı
taşları kuruldu: çoklayıcılar, toplayıcılar, çarpıcılar, yazmaçlar,
sonlu durum makineleri. Çalışan donanım blokları hazır. Sıradaki soru,
bu blokların **ne yapacağını kimin söyleyeceği**.

Bu bölüm o sorunun cevabını kuruyor ve Bölüm 42.2'deki katman
yığınının tam ortasındaki halkaya — SW/HW Interface'e — geliyor.

## 57.1 Sorunu inşa etmek: kontrol sinyalinden buyruğa

Slaytlar cevabı doğrudan vermek yerine, adım adım bir veri yolu kurup
sorunu ortaya çıkarıyor. Bu kurgu izlemeye değer, çünkü Bölüm 63–67'de
tasarlanacak işlemcinin iskeletini de veriyor.

**Adım 1 — Sabit donanım, değişken işlev.** Bölüm 53.4'teki
`add_sub` devresi hatırlansın: tek bir `op` biti, aynı donanıma hem
toplama hem çıkarma yaptırıyordu.

```
op = 0 : Add
op = 1 : Sub
```

**Adım 2 — Daha fazla işlem.** `op` iki bite çıkarılırsa dört işlem
seçilebilir:

```
op = 0: Add    op = 1: Sub    op = 2: And    op = 3: Or
```

**Adım 3 — Yazmaç dosyası.** Girişler artık sabit iki yazmaç değil,
32 yazmaçlık bir dosyadan seçiliyor. Seçim için üç adres gerekiyor:
iki okuma (`rd_addr0`, `rd_addr1`) ve bir yazma (`wr_addr`). Her biri
**5 bit**, çünkü 32 yazmacı adreslemek için log₂32 = 5 bit yeterli.

**Adım 4 — Bellek.** 4 GB'lık bir RAM ekleniyor. Yazmaç dosyasına
yazılacak veri artık ya ALU'dan ya bellekten gelebiliyor; hangisi
olduğunu bir `dst_sel` sinyali ve bir MUX belirliyor. Belleğe yazma
için `wr_mem` sinyali ekleniyor. Bellek adresi birinci okuma portundan
(`rd_addr0` ile seçilen yazmaçtan), belleğe yazılacak veri ikinci okuma
portundan (`rd_addr1` ile seçilen yazmaçtan) gelir.
Bu şema basitleştirilmiştir; RISC-V'in `load` ve `store` buyruklarında bellek adresi, bir yazmacın değerine buyruktaki sabitin (immediate) eklenmesiyle bulunur.

Ortaya çıkan sinyaller aşağıdaki tabloda toplanmıştır:

| Sinyal | Genişlik | İşi |
|--------|----------|-----|
| `dst_sel` | 1 | Yazmaca yazılacak veri ALU'dan mı (1) bellekten mi (0) |
| `rd_addr0` | 5 | Birinci okuma yazmacının adresi |
| `rd_addr1` | 5 | İkinci okuma yazmacının adresi |
| `wr_addr` | 5 | Yazma yazmacının adresi |
| `wr_reg` | 1 | Yazmaç dosyasına yazma etkin mi |
| `op` | 2 | ALU işlemi |
| `wr_mem` | 1 | Belleğe yazma etkin mi |
| **Toplam** | **20 bit** | |

**Ve şimdi slaydın sorduğu soru:** Bu kontrol sinyallerini yazılım
geliştirici nasıl ayarlayacak? Donanımın bütün ayrıntılarına hâkim
olması mı gerekiyor?

Slayttaki üç senaryo, ayarlanması gereken sinyallerle birlikte şöyle
(slayt, okumada `wr_addr`'ı, toplamada `op`'u atlar; `wr_mem`'i de
`wr_ram` adıyla anar; sinyal değerleri yukarıdaki tabloya ve Adım 2'ye göre eklenmiştir):

- Belleğe bir yazmaç içeriği yazılacaksa: `rd_addr0`, `rd_addr1`, `wr_mem` = 1, `wr_reg` = 0 ayarlanmalı.
- Bellekten veri okunacaksa: `rd_addr0`, `wr_addr`, `dst_sel` = 0, `wr_mem` = 0, `wr_reg` = 1.
- İki yazmaç toplanıp üçüncüsüne yazılacaksa: `rd_addr0`, `rd_addr1`, `wr_addr`, `op` = 0, `wr_mem` = 0, `wr_reg` = 1, `dst_sel` = 1.

Her işlem için yirmi bitlik bir kontrol örüntüsü elle kurulacak.
Program yazmak bu demek olsaydı, büyük programlar yazmak son derece
zahmetli ve hataya açık olurdu.

## 57.2 Assembly: insanın anlayabileceği katman

Slaydın cevabı: sıfır ve birlerden oluşan bir dizi yazmak yerine,
insanın anlayabileceği bir dil kullanmak. Bunun adı **assembly**.

RISC-V destekleyen bir işlemcide iki yazmacı toplayıp üçüncüsüne
yazmak:

```
add x9, x20, x21
```

Okunuşu: 20 ve 21 numaralı yazmaçların değerlerini topla, sonucu 9
numaralı yazmaca yaz. Hedef yazmaç (destination register) `x9`,
kaynak yazmaçlar `x20` ve `x21`.

Ve slaydın kritik eşleştirmesi — bu tek satırın 57.1'deki kontrol
sinyallerine karşılığı:

| | `dst_sel` | `rd_addr0` | `rd_addr1` | `wr_addr` | `wr_reg` | `op` | `wr_mem` |
|---|---|---|---|---|---|---|---|
| `add x9, x20, x21` | 1 | 20 | 21 | 9 | 1 | 0 | 0 |

Yazılımcı `add x9, x20, x21` yazar; çevirici (assembler) bu satırı 32
bitlik bir makine buyruğuna dönüştürür; donanım da bu buyruğu çözerek
kontrol sinyallerini üretir. **Hangi buyrukların bulunduğunu, ne
yaptıklarını ve nasıl kodlandıklarını belirleyen sözleşme, buyruk
kümesi mimarisidir (Instruction Set Architecture, ISA).**

57.1'deki 20 kontrol bitinin yalnızca bir bölümü buyruğun içinde aynen taşınır: üç yazmaç adresi (15 bit) buyrukta doğrudan yer alır, öteki sinyaller ise donanımda üretilir. RISC-V'in
temel buyrukları (RV32I) 32 bit genişliğindedir. `add` buyruğunun 32 bitinin 15'i üç
yazmaç numarasına, kalan 17'si hangi işlemin yapılacağını belirten
opcode ve funct alanlarına ayrılır; `dst_sel`, `wr_reg`, `wr_mem` ve
`op` gibi sinyalleri donanımdaki kod çözücü bu alanlardan üretir.
Kodlamanın tam yapısı Bölüm 58'de ele alınır.

## 57.3 ISA'nın tanımı ve kimin işine yaradığı

Slaydın formel tanımı:

> Donanım yazılımdan, yazılım donanımdan bağımsız düşünülemez ve
> tasarlanamaz. İkisi arasında haberleşmeyi sağlayacak, her iki tarafın
> da anlayabileceği bir yapıya ihtiyaç vardır. Bu yapının adı
> **instruction set architecture (ISA)**'dır.

Buradaki bağımlılık ortak sözleşme üzerindendir: ISA sabit kaldığı sürece donanım ve yazılım ayrı ayrı geliştirilebilir; aynı ISA'yı uygulayan farklı işlemciler aynı programları çalıştırır.

ISA'nın bu bölümde öne çıkan iki bileşeni donanımın anlamlandıracağı
**buyruklar** ve **yazmaçlardır**; tam bir ISA belirtimi bunların
yanında buyruk kodlamasını, bellek erişim kurallarını ve kural dışı
durum davranışını da tanımlar.

İki tarafın da ona ihtiyacı var:

**Derleyicinin.** Yüksek seviyeli bir dilde yazılan programı derlemek
için derleyicinin ISA bilgisine ihtiyacı vardır: kaç yazmaç var,
genişlikleri kaç bit, iki sayıyı toplamak için hangi buyruklar
mevcut. Yöntem ve Kaynaklar bölümündeki `rv32i` / `rv32imc` deneyi bunun canlı
örneğiydi — aynı C kodu, farklı ISA bilgisi, farklı makine kodu.

**Donanım tasarımcısının.** İşlemci donanımı ISA baz alınarak
tasarlanır; bu sayede işlemcinin hangi programları çalıştırabileceği
önceden bilinir. Bölüm 63–67'de yapılacak olan tam olarak budur.

## 57.4 İki mimari ailesi: register-memory ve register-register

Slayt, operandların nereden alınabildiğine göre iki ISA ailesini öne
çıkarıyor:

| Aile | Operand kaynağı | Örnekler |
|------|-----------------|----------|
| **Register-Memory** | Yazmaç, bellek ya da buyruğun içindeki sabit (immediate) | Intel x86 |
| **Register-Register** (load-store) | Yazmaç ya da buyruğun içindeki sabit (immediate); belleğe erişim için ayrı `load`/`store` buyrukları | MIPS, RISC-V, SPARC, ARM |

Bu ayrım Bölüm 63–67'de kritik olacak: load-store mimarisinde temel
aritmetik ve mantık buyrukları belleğe doğrudan erişmez, dolayısıyla
bir buyruğun kaç adımdan oluştuğu öngörülebilir ve boru hattı kurmak
kolaylaşır.

## 57.5 CISC ve RISC: neden ve ne zaman

Slaydın anlattığı tarih, teknolojinin mimariyi nasıl etkilediğinin
ders kitabı örneği.

**CISC dönemi (Complex Instruction Set Computer).** 1970'lerin
mikroişlemcilerinde (Intel x86, Motorola 6800, Zilog Z80) ve VAX gibi
mini bilgisayarlarda bir programı az sayıda buyrukla ifade etmek
hedeflendi. Sebebi teknikti: o yıllarda bellek küçük ve pahalıydı;
mikroişlemcilerde henüz önbellek yoktu. Buyruk sayısını ve bellek
erişimini az tutmak, başarımı artırmanın yoluydu.

**RISC dönemi (Reduced Instruction Set Computer).** 1980'lerden
itibaren bellek kapasitesi arttı ve önbellekler gelişti. Bu kısıt
gevşeyince buyruklarda sadeliğe gidildi; aritmetik ve mantık buyrukları
operandlarını bellekten değil, yazmaçlardan (ya da buyruktaki sabitten)
almaya başladı. Kazanç iki yönlü: buyruk çözme (instruction decoding) basitleşti ve boru hattı kurma imkânı arttı.

Slaydın sıraladığı RISC felsefesi dört maddede:

1. Buyrukların hepsi **eşit uzunlukta** olsun (RISC-V'in taban
   kümesinde 32 bit; C uzantısı kod boyutunu küçültmek için 16 bitlik
   buyruklar da ekler).
2. Yazmaç sayısı **sınırlı** tutulsun — örneğin 32: bellek erişimini
   azaltacak kadar çok, yazmaç dosyasını yavaşlatmayacak kadar az.
3. **Az sayıda buyruk tipi** olsun ve alanlar **aynı bit
   konumlarında** dursun.
4. **ALU işlemleri yazmaçlar arasında** olsun, doğrudan bellekten
   değil.

Bu ilkeler yukarıdaki iki kazancı sağlar; ayrıca yazmaç dosyası belleğe göre çok küçük olduğu için erişim hızlıdır.

Bu dört madde, izleyen kodlama ve işlemci tasarımı bölümlerinin teknik
gerekçesidir. Üçüncü madde Bölüm 58'de kodlama tablolarına, dördüncü madde Bölüm 63–67'deki
veri yolu tasarımına doğrudan dönüşecek.

Bugün en yaygın RISC ISA, ARM firmasının ARM mimarisidir (ARMv7,
ARMv8, ARMv9). RISC-V ise hızla yaygınlaşıyor. Bölüm 42.4'teki MCU üretici
tablosu bu iki tespitin pazar tarafındaki karşılığıydı.

## 57.6 Geriye dönük uyumluluğun bedeli: x86 örneği

Bölüm 48.7'de hocanın sözlü olarak değindiği konu, burada slayt
düzeyinde ve iki kanıtla geliyor.

**Birinci kanıt — bir buyruk.** Slayt, x86-32'nin `aaa` (ASCII Adjust
after Addition) buyruğunun tanımını gösteriyor. Bu buyruk, İkilik
Kodlanmış Onluk (Binary Coded Decimal, BCD) aritmetiği için
tasarlanmıştı. `AL` yazmacının alt dört biti 9'dan büyükse ya da
yardımcı elde bayrağı 1 ise, alt dört bite 6 ekliyor, `AH`
yazmacını (`AX`'in üst baytı) bir artırıyor, yardımcı elde (AF) ve elde
(CF) bayraklarını 1 yapıyor; değilse bu iki bayrağı sıfırlıyor. Her
durumda `AL`'nin üst dört biti sıfırlanıyor.

Slayt, BCD aritmetiğini bugün büyük ölçüde terk edilmiş bir yöntem
olarak niteliyor; onluk aritmetik bazı alanlarda sürse de `aaa` gibi
buyruklara günümüz yazılımlarında neredeyse hiç rastlanmaz. Ama buyruk
16 ve 32 bit kiplerinde hâlâ destekleniyor; yalnızca 64 bit kipte
geçersiz.

**İkinci kanıt — bir grafik.** Slaytta x86 buyruk kümesinin zaman
içindeki büyümesi, Patterson ve Hennessy'nin ders kitabındaki bir
şekilden (slaytta Şekil 2.46) gösteriliyor:

| Yıl | Buyruk sayısı (yaklaşık) |
|-----|--------------------------|
| 1978 | ~80 |
| 2018 | ~1.400 |

Buyruk sayısı kırk yılda yaklaşık **17,5 katına** çıkmış; bu, yılda
ortalama %7,4 büyüme demektir. Yani x86'nın buyruk kümesi yaklaşık **her on yılda bir ikiye katlanmış**. Ve bu artışın
neredeyse tamamı eklemedir; buyruk çıkarmak eski programları bozacağı
için çok seyrek yapılır.

Karşılaştırma için: güncel belirtimde RV32I taban kümesi **40
buyruktur** (2019 öncesi sürümde 47 idi; CSR (denetim ve durum yazmacı) buyrukları `Zicsr`,
`FENCE.I` ise `Zifencei` uzantısına ayrıldı). x86'nın 2018'deki
yaklaşık 1.400 buyruğu bunun yaklaşık **35 katıdır**; ancak bu sayı
x86'nın bütün uzantılarını içerir, RV32I ise yalnızca taban tamsayı
kümesidir.

Slaydın altındaki not, bunun rekabetçi sonucunu da söylüyor: bu hızlı
değişim, başka şirketlerin uyumlu işlemci üretmesini giderek
zorlaştırıyor. Uyumlu bir işlemci hem yeni eklenen hem de korunan eski
buyrukları desteklemek zorunda olduğundan, büyüyen ve geriye dönük
uyumlu kalan bir buyruk kümesi yeni üreticiler için bir **giriş engeli**
de oluşturabilir.

Slayt ayrıca 8086'nın mimarı Stephen P. Morse'un bir
değerlendirmesini aktarıyor. Özeti şu: 8086 aslında geçici bir çözüm
olarak, Zilog'a karşı bir ara ürün olarak tasarlanmıştı; kısa ömürlü
olması ve ardılı olmaması bekleniyordu. Asıl hedeflenen üst seviye
işlemci geç kaldı ve çıktığında yavaş kaldı. Böylece 8086 mimarisi
yaşamaya devam etti — önce 32 bite, sonra 64 bite evrildi. İsimler
değişti (80186, 80286, i386, i486, Pentium), buyruk kümesi genişledi;
ama her yeni nesil 8086 ile geriye dönük uyumlu kaldı.

Bu öykü, RISC-V'in çekiciliğinin nedenlerinden birini gösterir: geçmişe
uyumluluk yükü taşımayan, sıfırdan tasarlanmış ve açık bir ISA.

## 57.7 Derste sözlü olarak eklenenler

**Bilgisayar mimarı kimdir?** Hoca tanımı bir inşaat mimarı
benzetmesiyle veriyor: bina mimarı yalnızca temel ve kapı çizen kişi
değildir. Bilgisayar mimarı da estetiği, başarımı, güç tüketimini ve
alan optimizasyonunu bir bütün olarak gören, bütün yapı taşlarına hâkim
ama sistem seviyesinden bakabilen mühendistir.

**Yazılımcı neden donanım mimarisi öğrenir?** Hocanın sınıfa sorduğu
soru — "büyük kısmınız yazılımcı olacak, o hâlde bu dersi neden
alıyorsunuz?" — ve cevabı, doğrudan kitabın 68–71. bölümlerine
bağlanıyor. Hocanın ifadesiyle, donanımı bilmeyen yazılımcı ezbere kod
yazar. Verdiği örnekte donanım mimarisini bilen biri `for` döngüsünü
önbellek isabet/ıskalama (hit/miss) oranını iyileştirecek biçimde
kurar; böylece aynı iş 20 dolarlık bir işlemci yerine 5 dolarlık bir
mikrodenetleyiciye sığdırılabilirse, milyon adetlik üretimde fark
milyonlarca doları bulabilir.

Bu örnek, yazılımcının Bölüm 47.7'deki başarım denkleminde yalnızca
buyruk sayısını değil, bellek erişim düzeni üzerinden CPI'yı da
etkileyebildiğini gösterir. Önbellek konusu Bölüm 68–71'de işlenecek.

**TEKNOFEST 2023 değerlendirmesi.** Dersin ilk yarısı, Çip Tasarım
Yarışması'nın ardından yapılan bir değerlendirmeye ayrılmış. Slaytlar
üç kategoriyi anıyor: Sayısal İşlemci, Sayısal Görüntü İşleme ve
Analog. Hoca sözlü olarak, Türkiye'de çip tasarımı farkındalığının
arttığını, bunun yalnızca savunma sanayisiyle sınırlı kalmadığını,
beyaz eşya (Arçelik) ve otomotiv firmalarının da kendi çiplerini üretme
vizyonuna geçtiğini ekliyor.

Bu değerlendirme, Bölüm 42.6'daki TEKNOFEST anlatısının devamıdır.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 13. dersine (57.5'teki CISC/RISC anlatımı için 14. dersine) dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture07.pdf ders notundandır. Bu derste kod yoktur.*
