# Bölüm 57 — ISA Nedir? Donanım ile Yazılımın Arayüzü

İlk on beş bölümde bir işlemcinin bütün yapı taşları kuruldu:
çoklayıcılar, toplayıcılar, çarpıcılar, yazmaçlar, sonlu durum
makineleri. Elimizde çalışan donanım blokları var. Eksik olan tek şey,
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
için `wr_mem` sinyali ekleniyor.

Ortaya çıkan tabloyu toplayalım:

| Sinyal | Genişlik | İşi |
|--------|----------|-----|
| `dst_sel` | 1 | Yazmaca yazılacak veri ALU'dan mı bellekten mi |
| `rd_addr0` | 5 | Birinci okuma yazmacının adresi |
| `rd_addr1` | 5 | İkinci okuma yazmacının adresi |
| `wr_addr` | 5 | Yazma yazmacının adresi |
| `wr_reg` | 1 | Yazmaç dosyasına yazma etkin mi |
| `op` | 2 | ALU işlemi |
| `wr_mem` | 1 | Belleğe yazma etkin mi |
| **Toplam** | **20 bit** | |

**Ve şimdi slaydın sorduğu soru:** Bu kontrol sinyallerini yazılım
geliştirici nasıl ayarlayacak? Donanımın bütün ayrıntılarına hakim
olması mı gerekiyor?

Slayt bunu üç senaryoyla somutlaştırıyor:

- Belleğe bir yazmaç içeriği yazılacaksa: `rd_addr0`, `rd_addr1`,
  `wr_mem`, `wr_reg` ayarlanmalı.
- Bellekten veri okunacaksa: `rd_addr0`, `dst_sel`, `wr_mem`,
  `wr_reg`.
- İki yazmaç toplanıp üçüncüsüne yazılacaksa: `rd_addr0`, `rd_addr1`,
  `wr_addr`, `wr_mem`, `wr_reg`, `dst_sel`.

Her işlem için yirmi bitlik bir kontrol örüntüsü elle kurulacak.
Program yazmak bu demekse, kimse program yazamaz.

## 57.2 Assembly: insanın anlayabileceği katman

Slaydın cevabı: sıfır ve birlerden oluşan bir dizi yazmak yerine,
insanın anlayabileceği bir dil kullanmak. Bunun adı **assembly**.

RISC-V destekleyen bir işlemcide iki yazmacı toplayıp üçüncüsüne
yazmak:

```
add x9, x20, x21
```

Okunuşu: 20 ve 21 numaralı yazmaçların değerlerini topla, sonucu 9
numaralı yazmaca yaz. Hedef yazmaç (destination yazmaç) `x9`,
kaynak yazmaçlar `x20` ve `x21`.

Ve slaydın kritik eşleştirmesi — bu tek satırın 57.1'deki kontrol
sinyallerine karşılığı:

| | `dst_sel` | `rd_addr0` | `rd_addr1` | `wr_addr` | `wr_reg` | `op` |
|---|---|---|---|---|---|---|
| `add x9, x20, x21` | 1 | 20 | 21 | 9 | 1 | 0 |

İşte ISA budur. Yazılımcı `add x9, x20, x21` yazar; donanım o satırı
yirmi bitlik bir kontrol örüntüsüne çevirir. **Arada duran sözleşme,
buyruk kümesi mimarisidir.**

Bir hesap, bu sözleşmenin neden 32 bite sığdığını gösteriyor:
yukarıdaki kontrol kümesi 20 bit. RISC-V buyrukları 32 bit
genişliğinde. Geriye kalan 12 bit, hangi buyruk olduğunu belirten
opcode alanı ve sabit değerler (immediate) için kullanılabiliyor.
Bölüm 58'de kodlamanın tam yapısını göreceğiz.

## 57.3 ISA'nın tanımı ve kimin işine yaradığı

Slaydın formel tanımı:

> Donanım yazılımdan, yazılım donanımdan bağımsız düşünülemez ve
> tasarlanamaz. İkisi arasında haberleşmeyi sağlayacak, her iki tarafın
> da anlayabileceği bir yapıya ihtiyaç vardır. Bu yapının adı
> **instruction set architecture (ISA)**'dır.

ISA ile iki şey tanımlanır: donanımın anlamlandıracağı **buyruklar**
ve **yazmaçlar**.

İki tarafın da ona ihtiyacı var:

**Derleyicinin.** Yüksek seviyeli bir dilde yazılan programı derlemek
için derleyicinin ISA bilgisine ihtiyacı vardır: kaç yazmaç var,
genişlikleri kaç bit, iki sayıyı toplamak için hangi buyruklar
mevcut. Yöntem ve Kaynaklar bölümü'daki `rv32i` / `rv32imc` deneyi bunun canlı
örneğiydi — aynı C kodu, farklı ISA bilgisi, farklı çıktı.

**Donanım tasarımcısının.** İşlemci donanımı ISA baz alınarak
tasarlanır; bu sayede işlemcinin hangi programları çalıştırabileceği
önceden bilinir. Bölüm 63–67'de yapacağımız tam olarak bu.

## 57.4 İki mimari ailesi: register-memory ve register-register

Slayt ISA'ları operandlarını nereden alabildiklerine göre ikiye
ayırıyor:

| Aile | Operand kaynağı | Örnekler |
|------|-----------------|----------|
| **Register-Memory** | Hem yazmaç hem bellek | Intel x86 |
| **Register-Yazmaç** (load-store) | Yalnızca yazmaç; belleğe erişim için ayrı `load`/`store` buyrukları | MIPS, RISC-V, SPARC, ARM |

Bu ayrım Bölüm 63–67'de kritik olacak: load-store mimarisinde ALU
işlemleri asla belleğe dokunmaz, dolayısıyla bir buyruğun kaç adımdan
oluştuğu öngörülebilir ve boru hattı kurmak kolaylaşır.

## 57.5 CISC ve RISC: neden ve ne zaman

Slaydın anlattığı tarih, teknolojinin mimariyi nasıl belirlediğinin
ders kitabı örneği.

**CISC dönemi (Complex Instruction Set Computer).** İlk mikroişlemci
mimarilerinde — Intel x86, VAX, Motorola 6800, Zilog Z80 — az buyrukla
çok iş yapmaya çalışıldı. Sebebi teknikti: o yıllarda bellek kapasitesi
azdı ve önbellek gibi birimler yoktu. Buyruk sayısını ve bellek
erişimini az tutmak, başarımı artırmanın yoluydu.

**RISC dönemi (Reduced Instruction Set Computer).** 1980'lerden
itibaren bellek kapasitesi arttı ve önbellekler gelişti. Kısıt
ortadan kalkınca buyruklarda sadeliğe gidildi; operand olarak yalnızca
yazmaçlar kullanılmaya başlandı. Kazanç iki katlı: buyruk çözme
(instruction decoding) basitleşti ve boru hattı kurma imkânı arttı.

Slaydın sıraladığı RISC felsefesi dört maddede:

1. Buyrukların hepsi **eşit uzunlukta** olsun.
2. **Az sayıda yazmaç** yeterli — örneğin 32 adet.
3. **Az sayıda buyruk tipi** olsun ve alanlar **aynı bit
   konumlarında** dursun.
4. **ALU işlemleri yazmaçlar arasında** olsun, doğrudan bellekten
   değil.

Sonuç: buyruk çözme kolaylaşır, boru hattı imkânı artar, yazmaç
dosyası küçük olduğu için erişim hızlıdır.

Bu dört madde, kitabın geri kalanının teknik gerekçesidir. Üçüncü
madde Bölüm 58'de kodlama tablolarına, dördüncü madde Bölüm 63–67'deki
veri yolu tasarımına doğrudan dönüşecek.

Bugün en yaygın RISC ISA, ARM firmasının ARM mimarisidir (ARMv7,
ARMv8). RISC-V ise hızla yaygınlaşıyor. Bölüm 42.4'teki MCU üretici
tablosu bu tespitin pazar tarafındaki karşılığıydı.

## 57.6 Geriye dönük uyumluluğun bedeli: x86 örneği

Bölüm 48.7'de hocanın sözlü olarak değindiği konu, burada slayt
düzeyinde ve iki kanıtla geliyor.

**Birinci kanıt — bir buyruk.** Slayt, x86-32'nin `aaa` (ASCII Adjust
after Addition) buyruğunun tanımını gösteriyor. Bu buyruk, İkilik
Kodlanmış Onluk (Binary Coded Decimal, BCD) aritmetiği için
tasarlanmıştı. `AL` yazmacının alt dört biti 9'dan büyükse ya da
yardımcı elde bayrağı 1 ise, alt dört bite 6 ekliyor, üst baytı bir
artırıyor, iki bayrağı 1 yapıyor; değilse bayrakları sıfırlıyor. Her
durumda `AL`'nin üst dört biti sıfırlanıyor.

Slaydın kendi değerlendirmesi açık: BCD aritmetiği bilişim tarihinin
çöp kutusuna düşmüş bir yöntemdir. Ama buyruk hâlâ orada.

**İkinci kanıt — bir grafik.** Slaytta x86 buyruk kümesinin zaman
içindeki büyümesi gösteriliyor (Patterson-Hennessy, Şekil 2.46):

| Yıl | Buyruk sayısı (yaklaşık) |
|-----|--------------------------|
| 1978 | ~80 |
| 2018 | ~1400 |

Kırk yılda **17.5 kat** artış, yılda ortalama %7.4. Yani x86'nın buyruk
kümesi yaklaşık **her dokuz yılda bir ikiye katlanmış**. Ve bu artışın
neredeyse tamamı eklemedir — çıkarma yok, çünkü çıkarmak eski
programları bozar.

Karşılaştırma için: RV32I temel buyruk kümesinde **47 buyruk** var (bu sayı eski spesifikasyona göredir; 2019 sürümünde CSR buyrukları `Zicsr`, `FENCE.I` ise `Zifencei` uzantısına ayrıldı ve taban küme **40 buyruğa** indi)
(Yöntem ve Kaynaklar bölümü). x86'nın 2018'deki buyruk sayısı bunun yaklaşık **30
katı**.

Slaydın altındaki not, bunun rekabetçi sonucunu da söylüyor: bu hızlı
değişim, başka şirketlerin uyumlu işlemci üretmesini giderek
zorlaştırıyor. Yani geriye dönük uyumluluk yalnızca bir tasarım yükü
değil, aynı zamanda bir **giriş engelidir**. RISC-V'in açık ve temiz
bir ISA olarak çekiciliğinin bir kısmı buradan geliyor.

Slayt ayrıca 8086'nın mimarı Stephen P. Morse'un bir
değerlendirmesini aktarıyor. Özeti şu: 8086 aslında geçici bir çözüm
olarak, Zilog'a karşı bir ara ürün olarak tasarlanmıştı; kısa ömürlü
olması ve ardılı olmaması bekleniyordu. Asıl hedeflenen üst seviye
işlemci geç kaldı ve çıktığında yavaş kaldı. Böylece 8086 mimarisi
yaşamaya devam etti — önce 32 bite, sonra 64 bite evrildi. İsimler
değişti (80186, 80286, i386, i486, Pentium) ama alttaki buyruk kümesi
olduğu gibi kaldı.

Bu, RISC-V'in var oluş gerekçesinin en net ifadesi: kırk yıllık
bagajı olmayan, sıfırdan tasarlanmış bir ISA.

## 57.7 Videoya özgü notlar

**Bilgisayar mimarı kimdir?** Hocanın tanımı, bir inşaat mimarı
benzetmesiyle: temel ve kapı çizen kişi değil; estetiği, başarımı,
güç tüketimini ve alan optimizasyonunu bir bütün olarak gören, bütün
yapı taşlarına hâkim ama sistem seviyesinden bakabilen mühendis.

**Yazılımcı neden donanım mimarisi öğrenir?** Hocanın sınıfa sorduğu
soru — "büyük kısmınız yazılımcı olacak, o hâlde bu dersi neden
alıyorsunuz?" — ve cevabı, kitabın Bölüm 68–71'e doğrudan bağlanıyor:
donanımı bilmeyen yazılımcı ezbere kod yazar. Donanım mimarisini bilen
biri `for` döngüsünü öyle kurar ki önbellek isabet/ıskalama (hit/miss)
oranını iyileştirir, belleğe daha az gider ve aynı işi 20 dolarlık bir
işlemci yerine 5 dolarlık bir mikrodenetleyiciye sığdırır. Milyon adet
üretilen bir üründe bu fark firmaya yılda milyonlarca dolar kazandırır.

Bu, Bölüm 47.7'deki başarım denkleminin ilk çarpanının — buyruk
sayısının — kimin elinde olduğunun cevabıdır. Önbellek konusu Bölüm 68-70'da işlenecek.

**TEKNOFEST 2023 değerlendirmesi.** Dersin ilk yarısı, Çip Tasarım
Yarışması'nın ardından yapılan bir değerlendirmeye ayrılmış. Slaytlar
üç kategoriyi anıyor: Sayısal İşlemci, Sayısal Görüntü İşleme ve
Analog. Hocanın sözlü eklediği kısım, Türkiye'de çip tasarımı
farkındalığının arttığı ve bunun yalnızca savunma sanayisiyle sınırlı
kalmadığı: beyaz eşya (Arçelik) ve otomotiv firmalarının da kendi
donanım çiplerini üretme vizyonuna geçtiğini söylüyor.

Bu, Bölüm 42.6'daki TEKNOFEST anlatısının bir dönem sonraki hâli.

---

**Bölüm 57 kaynak notu**

- **57.1** — `lecture07.pdf` s.8-14. Veri yolunun adım adım kuruluşu
  ve üç senaryo slayttadır (şemalar s.9-13'ten görsel olarak okundu).
  Kontrol sinyali genişlikleri tablosu ve 20 bitlik toplam bu kitapta
  derlendi; 5 bit adres ve 2 bit `op` genişlikleri doğrulandı.
- **57.2** — s.15-16. `add x9, x20, x21` örneği ve kontrol sinyali
  eşleştirme tablosu slayttadır. Buyruğun gerçekten `0x015A04B3`
  olarak kodlandığı bu ortamda `riscv64-unknown-elf-as` ile
  doğrulandı (ayrıntısı Bölüm 58'de). 20 bit / 32 bit karşılaştırması
  bu kitabın eklemesidir.
- **57.3** — s.17. Tanım slayttan özetlenmiştir.
- **57.4** — s.18 üst kısım.
- **57.5** — s.18-19. Video özetlerine göre bu konu fiilen Ders 14'te işlenmiştir; burada slayt sırası izlenmiştir. CISC/RISC tarihi ve dört maddelik RISC felsefesi
  slayttadır.
- **57.6** — s.20 (görsel olarak okundu). `aaa` buyruğunun tanımı,
  x86 buyruk sayısı grafiği ve Morse değerlendirmesi slayttadır;
  ikisi de burada özetlenerek aktarılmıştır. Grafikten okunan uç
  değerler (~80 → ~1400) üzerinden kat ve ikiye katlanma hesapları bu
  kitapta yapılmıştır ve yaklaşıktır.
- **57.7** — TEKNOFEST kategorileri s.2-7'de (görsel), geri kalanı
  tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- Bu bölümde kod yok.
- **Kapsam notu.** `lecture07.pdf` s.21-27 buyruk tiplerine ve
  kodlamaya geçiyor; bunlar Bölüm 58'in konusudur.

---
