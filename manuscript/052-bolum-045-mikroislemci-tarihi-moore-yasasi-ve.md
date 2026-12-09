# Bölüm 45 — Mikroişlemci Tarihi, Moore Yasası ve Power Wall

Dersin ikinci yarısı sayılardan donanım tarihine geçiyor. Bu bölüm
teknik bir hesap içermiyor ama kitabın geri kalanının *neden* böyle
olduğunu açıklıyor: modern işlemcilerin neden çok çekirdekli olduğu,
neden boru hattı gibi mimari numaralara başvurulduğu, sorunun neden
artık "daha hızlı saat" olmadığı.

## 45.1 Transistörden tümleşik devreye

Slayt iki tarihle başlıyor:

- **1947** — ilk transistör. John Bardeen, Walter Brattain ve William
  Shockley; 1956 Nobel Fizik Ödülü.
- **1958** — ilk çalışan tümleşik devre. Jack Kilby'nin 12 Eylül 1958'de gösterdiği ilk devre bir faz kaydırmalı osilatördü; tümleşik flip-flop aynı ay içinde, 19 Eylül'de gerçeklendi. Jack Kilby;
  2000 Nobel Fizik Ödülü.

Ardından kapı (gate), transistör ve yerleşim (layout) düzeyleri
gösteriliyor: aynı mantık kapısının şematik gösterimi, transistör
karşılığı ve fiziksel yerleşimi. Bölüm 42.2'deki katman yığınının en alt
üç basamağı — Logic, Devices, Electrons — burada somutlaşıyor.

Mikroişlemciler bölümünde Intel 4004'ün (1971) ve sonraki kuşakların
kalıp (die) fotoğrafları var. 4004'ün fotoğrafında devre tek tek
izlenebiliyor; birkaç kuşak sonrasında aynı ölçekte hiçbir şey seçmek
mümkün değil. Slayt bunu söylemeden gösteriyor.

## 45.2 Moore Yasası

> **1965 — Moore Yasası:** transistör sayısı her 18 ayda bir ikiye
> katlanıyor.

Slaytın kendi ifadesi bu. (Moore'un 1965'teki özgün öngörüsü yıllıktı,
1975'te iki yıla revize edildi; "18 ay" sonradan yaygınlaşan bir
formülasyondur. Ders bu ayrıntıya girmiyor.)

İkinci slayt, 1971-2008 arası Intel işlemcilerinin **saat hızını**
logaritmik ölçekte gösteriyor: 4004, 8008, 8080, 8086, 80286,
Intel386, Intel486, Pentium, Pentium Pro/II/III, Pentium 4,
Pentium M, Core 2 Duo. Eğri 1971'de 1 MHz'in altından başlayıp
2000'lerin başında 3000 MHz'e çıkıyor — sonra **düzleşiyor**.

Bu düzleşme, bir sonraki slaydın konusu.

## 45.3 Power Wall: sayılarla

Dersin en çarpıcı grafiği bu. Aynı eksende hem saat hızı hem güç
tüketimi veriliyor:

| İşlemci | Yıl | Saat (MHz) | Güç (W) |
|---------|-----|-----------|---------|
| 80286 | 1982 | 12.5 | 3.3 |
| 80386 | 1985 | 16 | 4.1 |
| 80486 | 1989 | 25 | 4.9 |
| Pentium | 1993 | 66 | 10.1 |
| Pentium Pro | 1997 | 200 | 29.1 |
| Pentium 4 Willamette | 2001 | 2000 | 75.3 |
| **Pentium 4 Prescott** | **2004** | **3600** | **103** |
| Core 2 Kentsfield | 2007 | 2667 | 95 |
| Core i5 Clarkdale | 2010 | 3300 | 87 |
| Core i5 Haswell | 2013 | 3500 | 84 |
| Core i5 Skylake | 2016 | 3500 | 91 |
| Core i5 Coffee Lake | 2018 | 3600 | 95 |

Tablodan çıkan üç sayı, hocanın anlattığı hikâyeyi tek başına
özetliyor:

- **1982 → 2004 (22 yıl):** saat hızı 288 kat, güç 31 kat arttı.
- **2004 → 2018 (14 yıl):** saat hızı **1.00 kat** — yani hiç artmadı.
  2004'teki 3600 MHz'e ancak 2018'de geri dönülebildi. Arada
  2007'de 2667 MHz'e **düşüldü**.
- 2004 sonrası güç, 84-103 W bandında sıkışıp kaldı.

Hocanın sözlü anlattığı hikâye tam da bu: 2004 civarında Pentium 4
serisinde frekans 3-4 GHz'e itilmeye çalışılırken 100 W barajı aşıldı,
işlemciler soğutulamaz hâle geldi — "Power Wall'a toslandı". Soğutma
sorunu aşılamayınca **saat frekansını artırmaktan vazgeçildi** ve
endüstri zorunlu olarak çok çekirdekli (multi-core) mimarilere geçti.

Tablodaki 2007 satırı bu geçişin tam da kendisidir: Core 2 Kentsfield,
2667 MHz ile bir önceki kuşaktan **daha yavaş** ama dört çekirdeklidir.
Yani saat hızından vazgeçilip çekirdek sayısına yatırım yapılmıştır.
(Yaygın bir yanılgıya düşmemek gerekir: "Core 2"deki 2, çekirdek sayısı
değil, Intel'in ürün ailesi adıdır — Kentsfield dört çekirdeklidir.)

Bu, bu kitabın geri kalanının gerekçesidir. Saat hızını artırarak
başarım kazanmak masadan kalktığında geriye kalan yol, aynı saat
hızında **çevrim başına daha çok iş** yapmaktır — boru hattı
(Bölüm 65-66), önbellek (Bölüm 67-69) ve paralellik. Bölüm 46'da
kuracağımız başarım denklemi, bu üç parametrenin (buyruk sayısı, CPI,
saat periyodu) hangisine dokunulabildiğini formel hâle getirecek.

> **Kapsam notu.** Yöntem ve Kaynaklar bölümünde anlatıldığı gibi, çok çekirdekli
> mimariler dersin syllabus'ından düşmüştür. Power Wall'un sonucu olan
> multi-core geçişi burada motivasyon olarak anlatılıyor, ama derste
> ayrıca işlenmiyor.

## 45.4 Videoya özgü: TOGG ve ekosistem meselesi

Hoca çip üretimi ve *know-how* sahibi olmanın önemini anlatırken TOGG
örneğini veriyor. Argümanı şu: Türkiye'de yıllardır başka markaların
montajı yapıldı, ama asıl katma değer ve yan sanayi oluşumu, mülkiyet
haklarına sahip olunan tasarımlarla mümkün. Bir çip üretim fabrikası
da benzer bir ekosistem yaratır.

Bu kısım slaytlarda yok. Bölüm 42.5'teki Apple örneğiyle aynı argümanın
yerel versiyonu: dikey entegrasyon, birikmiş bilginin sonucudur ve
etrafında bir ekosistem büyütür.

---

**Bölüm 45 kaynak notu**

- **45.1** — `lecture02.pdf` s.5-8. Tarihler, isimler ve Nobel yılları
  slayttan.
- **45.2** — s.9-10. "Her 18 ayda ikiye katlanma" ifadesi slaytın kendi
  ifadesidir; parantez içindeki tarihsel not bu kitaba aittir.
  Saat hızı grafiği s.10, 4004'ten Core 2 Duo'ya.
- **45.3** — s.11. Tablodaki 12 satırın tamamı grafik üzerinden
  okundu. Kat hesapları (288×, 1.00×, 84-103 W bandı) bu kitapta
  yapıldı. Power Wall hikâyesinin anlatımı — 100 W barajı,
  soğutulamama, multi-core'a mecburi geçiş — **hocanın sözlü
  anlatımından**; slaytta yalnızca grafik var.
- **45.4** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- Bu bölümde de kod yok.

---
