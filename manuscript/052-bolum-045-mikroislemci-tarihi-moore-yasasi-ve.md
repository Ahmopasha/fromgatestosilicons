# Bölüm 45 — Mikroişlemci Tarihi, Moore Yasası ve Power Wall

Bu bölümün konusu, transistörden çok çekirdekli işlemcilere uzanan
donanım tarihidir. Bölüm teknik bir hesap içermiyor ama sonraki
bölümlerdeki konuların arka planını veriyor: modern işlemcilerin neden
çok çekirdekli olduğu, boru hattı ve önbellek gibi mimari tekniklerin
neden bu kadar önem kazandığı, başarım artışının neden artık yalnızca
"daha hızlı saat" ile sağlanamadığı.

## 45.1 Transistörden tümleşik devreye

Bu geçişin iki kilometre taşı vardır:

- **1947** — ilk transistör. John Bardeen, Walter Brattain ve William
  Shockley; 1956 Nobel Fizik Ödülü.
- **1958** — ilk çalışan tümleşik devre. Jack Kilby'nin 12 Eylül'de
  gösterdiği devre bir faz kaydırmalı osilatördü. Kilby, 2000 Nobel
  Fizik Ödülü'nü paylaştı.

Bir mantık kapısı üç düzeyde gösterilebilir: kapı (gate) düzeyinde
şematik simgesiyle, transistör düzeyinde onu oluşturan transistörler ve
bağlantılarla, yerleşim (layout) düzeyinde katmanların geometrik
çizimiyle. Bölüm 42.2'deki katman yığınının Logic ve Devices basamakları
burada somutlaşır; yerleşim ise bu devrelerin silikon üzerindeki
fiziksel karşılığıdır.

Intel 4004 mikroişlemcisinin (1971) kalıp (die) fotoğrafında devrenin
parçaları seçilebilir; sonraki kuşaklarda aynı büyütmede tek tek
transistörler ve bağlantılar ayırt edilemez.

## 45.2 Moore Yasası

> **Moore Yasası:** bir tümleşik devredeki transistör sayısı yaklaşık
> her iki yılda bir ikiye katlanır (Moore'un 1965'te bileşen sayısı için
> yaptığı ilk öngörü yıllıktı; 1975'te iki yıla güncellendi).

Derste de kullanılan "her 18 ayda bir" biçimi sonradan yaygınlaşmıştır;
bu süre, Intel yöneticisi David House'a atfedilen ve transistör sayısını
değil yonga başarımını konu alan bir öngörüden gelir.

Transistör sayısı artarken saat hızı da uzun süre arttı.
1971-2008 arası Intel işlemcilerinin (4004, 8008, 8080, 8086, 80286,
Intel386, Intel486, Pentium, Pentium Pro/II/III, Pentium 4,
Pentium M, Core 2 Duo) **saat hızı** 1971'de 1 MHz'in altından başlayıp
2000'lerin başında 3.000 MHz'in üzerine çıktı — sonra **düzleşti**.
Düzleşmeden önceki artış, logaritmik dikey eksende yaklaşık bir doğru
boyunca yükselir; bu, üstel artış anlamına gelir. Düzleşen, transistör sayısı değil saat
hızıdır; transistör sayısı bu dönemde artmayı sürdürdü ve ek
transistörler giderek daha çok çekirdek ve önbellek için kullanıldı.

Saat hızındaki düzleşmenin başlıca nedeni olan güç sınırı, 45.3'ün
konusudur.

## 45.3 Power Wall: sayılarla

Aşağıdaki tablo, 1982-2018 arasından seçilmiş Intel işlemcilerinin saat
hızını ve güç tüketimini yan yana verir:

| İşlemci | Yıl | Saat (MHz) | Güç (W) |
|---------|-----|-----------|---------|
| 80286 | 1982 | 12,5 | 3,3 |
| 80386 | 1985 | 16 | 4,1 |
| 80486 | 1989 | 25 | 4,9 |
| Pentium | 1993 | 66 | 10,1 |
| Pentium Pro | 1997 | 200 | 29,1 |
| Pentium 4 Willamette | 2001 | 2.000 | 75,3 |
| **Pentium 4 Prescott** | **2004** | **3.600** | **103** |
| Core 2 Kentsfield | 2007 | 2.667 | 95 |
| Core i5 Clarkdale | 2010 | 3.300 | 87 |
| Core i5 Haswell | 2013 | 3.500 | 84 |
| Core i5 Skylake | 2016 | 3.500 | 91 |
| Core i5 Coffee Lake | 2018 | 3.600 | 95 |

*Değerler ders notundaki grafikten alınmıştır ve seçilmiş 12 Intel
modelini temsil eder; aynı grafik Patterson ve Hennessy'nin Computer
Organization and Design RISC-V Edition kitabında yer alır. Saat ve güç
sütunları grafikteki değerleri (MHz ve W) verir; yıllar grafikteki örnek modellere aittir.*

Tablodan üç sonuç çıkar:

- **1982 → 2004 (22 yıl):** saat hızı 288 kat, güç 31 kat arttı.
- **2004 → 2018 (14 yıl):** tablodaki örneklerde 2004 ile 2018
  satırlarının saat hızı aynıdır (3.600 MHz); aradaki satırlar bu değerin
  altındadır. 2007 örneğinde saat hızı 2.667 MHz'e **düştü**. Başka
  modellerde 4 GHz ve üzerine çıkılmıştır, ama 1982-2004 arasındaki üstel
  tırmanış sürmemiştir.
- Tabloda 2004'teki 103 W'lık tepeden sonraki örneklerin gücü 84-95 W
  aralığında kaldı.

İlk sonuç bir soru doğurur: saat hızı 288 kat artarken güç neden yalnızca
31 kat arttı? Yanıt gerilimdedir. Transistörlerin açılıp kapanmasından
doğan güç (dinamik güç) yaklaşık olarak şu çarpımla orantılıdır:

```
Dinamik güç ∝ Sığa × Gerilim² × Frekans
```

Sığa (capacitance), her çevrimde doldurulup boşaltılan transistör ve
bağlantıların toplam yük kapasitesidir. Gerilim çarpıma karesiyle girdiği
için, gücü azaltmanın en etkili yolu onu düşürmektir. Bu dönemde yapılan da
buydu: bir ders notundaki tabloya göre 1985'in 386'sı 5 V, 2001'in
Pentium 4'ü 1,7 V ile çalışır. Yalnızca bu düşüş, gerilim terimini
yaklaşık 8,7 kat küçültür.

2000'lerin ortasında bu yol daraldı. Gerilimi düşürürken hızı korumak
için transistörün eşik gerilimini de düşürmek gerekir; bu ise transistör
kapalıyken bile akan sızıntı (leakage) akımını hızla artırır. Gerilim
eskisi gibi düşürülemeyince, frekanstaki her artış güce doğrudan yansımaya
başladı.

Derste anlatıldığı üzere, 2004 civarında Pentium 4 serisinde frekans
3-4 GHz'e itilmeye çalışılırken güç tüketimi 100 W düzeyine ulaştı; bu
ısıyı makul maliyetle uzaklaştırmak giderek zorlaştı — "Power Wall"a
(güç duvarı) toslandı. **Saat frekansını aynı hızla artırmak
sürdürülemedi**; bu, endüstrinin çok çekirdekli (multi-core) mimarilere
yönelmesinin başlıca nedenlerinden biri oldu.

Tablodaki 2007 satırı bu geçişi yansıtan bir örnektir: Core 2 Kentsfield,
2.667 MHz ile tablodaki bir önceki örnekten daha düşük saat frekansında
çalışır. Düşük frekans düşük başarım demek değildir: yeni mikromimari
çevrim başına daha çok iş yapar ve işlemcide dört çekirdek vardır.
(Yaygın bir yanılgıya düşmemek gerekir: "Core 2" adındaki 2 çekirdek
sayısını göstermez; "Core 2" Intel'in ürün ailesinin adıdır — Kentsfield
dört çekirdeklidir.)

Saat hızındaki bu sınır, sonraki bölümlerde işlenen mimari tekniklerin
neden önemli olduğunu anlamaya yardımcı olur. Saat hızını artırmak tek
başına yeterli bir yol olmaktan çıkınca mimari tekniklerin ve
paralelliğin önemi arttı. Boru hattı (Bölüm 66-67) ve önbellek
(Bölüm 68-71) Power Wall'dan çok önce de kullanılıyordu. Boru hattı
kritik yolu bölerek saat periyodunu kısaltır; önbellek, bellek
beklemelerini azaltarak buyruk başına çevrim sayısını (cycles per
instruction, CPI) düşürür. Saat hızı dışındaki kazanç yolları CPI'yı
düşürmek, paralellikten yararlanmak ve buyruk sayısını azaltmaktır.
Bölüm 47'de kurulan başarım denklemi üç parametre içerir: buyruk sayısı,
CPI ve saat periyodu. Denklem, tek bir işlemcide çalışan bir program
için, bir tekniğin bu parametrelerden hangisini etkilediğini incelemeye
yarayan bir çerçeve sunar.

> **Kapsam notu.** Yöntem ve Kaynaklar bölümünde anlatıldığı gibi, çok çekirdekli
> mimariler dersin izlencesinden düşmüştür. Power Wall'un başlıca
> nedenlerinden biri olduğu çok çekirdekli mimarilere geçiş burada
> motivasyon olarak anlatılıyor, ama derste ayrıca işlenmiyor.

## 45.4 Videoya özgü: TOGG ve ekosistem meselesi

Hoca çip üretimi ve *know-how* sahibi olmanın önemini anlatırken TOGG
örneğini veriyor. Derste savunulan görüşe göre, Türkiye'de yıllardır
başka markaların montajı yapıldı; tasarımın mülkiyetine sahip olmak ise
katma değeri ve yan sanayiyi güçlendirir. Aynı görüşe göre bir çip üretim
fabrikası da benzer bir ekosistem yaratabilir.

Tasarım mülkiyeti açısından benzer bir durum Bölüm 42.5'teki Apple
örneğinde de görülür: Apple çiplerinin üretimini dışarıya yaptırır, ama
tasarım bilgisi ve fikrî mülkiyet kendi bünyesinde birikir.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin
3. dersinin ikinci kısmına dayanır; slaytlar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture02.pdf ders notundandır. Bu derste kod yoktur.
45.3'teki güç bağıntısı bu kitabın eklemesidir; bağıntı Oğuz Ergin'in
Bilgisayar Mimarisi dersinin "Başarım" sunumunda (s. 25) da vardır. Gerilim
değerleri ve sızıntı açıklaması Pennsylvania Üniversitesi'nin CIS 371 dersinin
güç sunumundandır (Bahar 2013,
acg.cis.upenn.edu/milom/cis371-Spring13/lectures/13_power.pdf).*
