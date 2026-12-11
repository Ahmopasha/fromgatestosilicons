# Bölüm 55 — Sabit Noktalı Sayılar ve Bir DSP Uygulaması

Şimdiye kadarki bütün aritmetik tam sayılar üzerineydi. Slaydın açtığı
soru şu: doğal sayılar için `unsigned`, tam sayılar için `signed`
(2'ye tümleyen) var. Peki **reel sayılar için ne var?**

İki cevap var ve ikisi de bu ders haftasının konusu: sabit noktalı
(fixed-point) ve kayan noktalı (floating-point) gösterim. Bu bölüm
birincisini işliyor; ikincisi Bölüm 56'nın konusu.

## 55.1 Ondalıklı taban dönüşümü — kısa hatırlatma

Bu konu Bölüm 43.3 ve 43.4'te işlenmişti ve `lecture06.pdf`'in ilk
slaytları onu birebir tekrar ediyor: `0.6875 → 0.1011`, `0.513 →
0.10000011 → 0.51171875`, ve dört bitte 0.513'ün ancak 0.5 olarak
saklanabilmesi. Hoca da videoda bu hesabı yeniden elle yapıyor.

Buradan taşınacak tek fikir, Bölüm 43.4'te "bilgi kaybı" başlığıyla
kaydedilen tespittir: **sonlu bit sayısı, temsil edilebilecek değerler
kümesini de sonlu yapar.** Bu bölümün geri kalanı o kaybın nasıl
yönetileceğiyle ilgili.

> `lecture06.pdf` s.4'ün tablosunda küçük bir dizgi hatası var: son
> satırda "Elde" sütunu `0`, "Bit Değer" sütunu `1` yazıyor. Aynı
> tablonun `lecture01.pdf` s.41'deki hâlinde ikisi de `1`. Doğrusu
> ikincisi; `0.5 × 2 = 1.0` olduğu için elde 1'dir.

## 55.2 Q notasyonu: noktayı nereye koyacağız?

Sabit noktalı gösterimde bit sayısı sabittir, tek karar noktanın
nereye konacağıdır. Bunu ifade eden gösterim **Q notasyonu**:

```
 s i₂ i₁ i₀ . f₁ f₂ f₃ f₄        Q4.4
 └──────────┘ └──────────┘
  4 tamsayı    4 ondalık
  biti          biti
 (işaret dahil)
```

Değeri okumak, konumsal gösterimin ondalıklı kısma uzatılmasından
ibaret:

```
i₂·2² + i₁·2¹ + i₀·2⁰ + f₁·2⁻¹ + f₂·2⁻² + f₃·2⁻³ + f₄·2⁻⁴
```

2'ye tümleyen kullanılıyorsa tek fark, en anlamlı bitin ağırlığının
negatif olmasıdır — Bölüm 44.1'deki kısayolun aynısı:

```
−s·2³ + i₂·2² + i₁·2¹ + i₀·2⁰ + f₁·2⁻¹ + …
```

### İki gösterim, aynı sayı

Slayt `−2.375` sayısını iki yöntemle de kuruyor:

| Yöntem | Adımlar | Sonuç |
|--------|---------|-------|
| İşaretli büyüklük | `2.375 = 0010.0110`, sonra işaret bitini 1 yap | `1010.0110` |
| 2'ye tümleyen | `0010.0110` → tersle `1101.1001` → +1 | `1101.1010` |

İkincisinin doğruluğu, ağırlıkları toplayarak sınanıyor:

```
1101 = −8 + 4 + 1 = −3
.1010 = 0.5 + 0.125 = 0.625
−3 + 0.625 = −2.375   ✔
```

Doğrulandı. Bölüm 44.2'de görüldüğü gibi donanım ikinci yöntemi seçer,
çünkü aynı toplayıcı işaretten bağımsız çalışır.

### Toplama gerçekten tam sayı toplaması

Slaydın ikinci örneği bunu gösteriyor: `0.75 + (−0.625)`, Q4.4'te.

```
   0.750   →  0000.1100
  -0.625   →  0000.1010 → 1'e tüml. 1111.0101 → +1 → 1111.0110

     0000.1100
   + 1111.0110
   ───────────
     0000.0010   →  0.125     ✔  (0.75 − 0.625 = 0.125)
```

Doğrulandı. **Nokta hesaba hiç girmedi.** Toplayıcı bitleri topladı,
elde atıldı, sonuç doğru çıktı. Nokta yalnızca sonucu *okurken*
devreye girdi.

### Yaygın formatlar

Slayt, Harris & Harris'ten aktardığı bir bölümde sabit noktalı
sistemlerin neden DSP, grafik ve makine öğrenmesi uygulamalarında
tercih edildiğini açıklıyor: hesaplamalar kayan noktalıya göre daha
hızlı ve daha az güç tüketiyor. Sıkça kullanılan üç format:

| Format | Aralık | Kullanım |
|--------|--------|----------|
| **Q1.15** (Q15) | (−1, 1), 15 bit hassasiyet | En yaygın format |
| **Q1.31** (Q31) | (−1, 1), 31 bit | Ara sonuçlar için yüksek hassasiyet (örn. FFT) |
| **U8.8** | işaretsiz | ADC sensör okumaları |

Üçünün de ortak özelliği, 16 ya da 32 bitlik kelimelere tam
oturmasıdır — bilgisayar bellekleri ikinin kuvveti genişliklerde
verimli çalıştığı için.

Q1.15'in çözünürlüğü `2⁻¹⁵ = 0.0000305`, aralığı
`[−1, 0.999969482421875]`.

## 55.3 Verilog'da sabit nokta: yapılacak özel bir şey yok

Slaydın başlığı doğrudan: **"Özel bir şey yapmaya gerek yok."**

```
Toplama : +
Çıkarma : −
Çarpma  : *
```

Tek uyarı slaytta da var: çarpma yaparken giriş ve çıkışı `signed`
tanımlamayı unutmamak gerekir.

Hocanın sözlü olarak eklediği kısım bu sadeliğin *nedenini* veriyor ve
kaydetmeye değer: **Verilog'da fixed-point için özel bir sözdizimi ya
da kütüphane yoktur, çünkü ondalık noktanın donanımda fiziksel bir
karşılığı yoktur.** Nokta yalnızca tasarımcının zihnindedir. Donanım
32 bitlik bir sayı görür ve toplar; o sayının Q1.15 mi Q16.16 mı
olduğunu bilmez, bilmesine de gerek yoktur.

Bu, Bölüm 44.1'deki "aynı bitler, üç farklı sayı" tespitinin bir
adım ilerisi: bit örüntüsünün anlamı bitlerin içinde değil,
**yorumlayanın kafasındadır.**

İki pratik sonucu var:

**Toplama ve çıkarma bedava.** Aynı Q formatındaki iki sayı, sıradan
`signed` tam sayı gibi toplanır. 55.2'deki örnek tam olarak bunu
gösterdi.

**Çarpmada bit büyümesi var.** Bölüm 54.1'de gördüğümüz gibi
N bit × N bit = 2N bit. Sabit noktada bunun ek bir sonucu daha var:
**ondalık bit sayısı da ikiye katlanır.** Q1.15 × Q1.15 = Q2.30.
Sonucu tekrar Q1.15'e oturtmak için kaydırma ve kesme (slicing)
gerekir — ve bunu yapmak tamamen tasarımcının görevidir. Hocanın
uyarısı burada: derleyici bu hatayı yakalamaz, çünkü ortada hata
görmez.

Deponun `filter_fixed.v` dosyası bunun somut örneğini taşıyor: giriş
`sfix16_En15` (Q1.15), çıkış `sfix32_En30` (Q2.30). MATLAB'ın ürettiği
kod, ondalık nokta konumunu her sinyalin yanına yorum olarak yazmış —
tam da nokta kodda görünmediği için.

## 55.4 DSP örneği: alçak geçiren filtre

Dersin ikinci yarısı, sabit noktalı aritmetiğin neden önemli olduğunu
gerçek bir tasarımla gösteriyor. Hoca MATLAB'ın filtre tasarım aracıyla
bir alçak geçiren FIR filtre tasarlayıp Verilog'a çeviriyor.

### Tasarım özellikleri

Slayttaki arayüzden okunan tam spesifikasyon:

| Parametre | Değer |
|-----------|-------|
| Yapı | Direct-Form FIR |
| Derece (order) | 16 → **17 tap** |
| Tasarım yöntemi | FIR, Equiripple, minimum order |
| Örnekleme frekansı (Fs) | 20 000 Hz |
| Geçirme bandı (Fpass) | 2 400 Hz |
| Durdurma bandı (Fstop) | 4 800 Hz |
| Geçirme bandı dalgalanması (Apass) | 1 dB |
| Durdurma bandı bastırması (Astop) | 60 dB |

60 dB bastırma, durdurma bandındaki genliğin **1000 kat**
zayıflatılması demek. Geçiş bölgesi 2400 Hz genişliğinde, yani
örnekleme frekansının %12'si.

### Kuantalama: Q1.15'e indirmek

Filtre önce çift hassasiyetli (double, 64-bit) katsayılarla
tasarlanıyor, sonra donanıma uygun hâle getirmek için **Q1.15**'e
kuantalanıyor — MATLAB arayüzünde "Numerator word length: 16,
Numerator frac. length: 15".

Kuantalanmış 17 katsayı slaytta listeleniyor. Depodaki üretilmiş
Verilog'da ise aynı katsayılar 16 bitlik ikilik sabitler olarak
duruyor. İkisi karşılaştırıldı:

```
  #  Verilog (ikilik)     tamsayı   Q1.15 değeri        slayttaki değer
  1  0000000001001000          72   0.002197265625      0.002197265625
  2  1111111110101111         −81  −0.002471923828125  −0.002471923828125
  ...
  9  0010100100101001       10537   0.321563720703125   0.321563720703125
  ...
 17  0000000001001000          72   0.002197265625      0.002197265625

  -> 17 katsayının 17'si de slayttaki kuantalanmış değerlerle birebir aynı
```

Katsayı dizisi simetrik (`c₁ = c₁₇`, `c₂ = c₁₆`, …) — doğrusal fazlı
(linear phase) FIR filtrenin imzası. Katsayıların toplamı 0.9007, yani
DC kazancı yaklaşık birim.

Hocanın sözlü vurgusu bu adımla ilgili: 64 bitlik double yerine 16
bitlik fixed-point kullanılınca frekans tepkisinde küçük farklılıklar
oluşuyor, ama bu fark mühendislik açısından tolere edilebilir.
Küçük bir hata için devasa bir donanım kurmaya değmez.

Bu, Bölüm 47.10'daki Amdahl mantığının donanım kaynağı tarafındaki
karşılığı: iyileştirmenin maliyeti, kazancıyla orantılı olmalı.

### İki mimari, aynı filtre

Hoca aynı filtreyi **iki farklı donanım mimarisiyle** üretiyor ve
kaynak tahminlerini yan yana koyuyor.

**Fully parallel** (`filter_fixed`): katlama çarpanı (folding factor)
1, yani 17 çarpıcı aynı anda çalışıyor, örnek başına tek saat çevrimi.

**Distributed arithmetic** (`filter_da`): katlama çarpanı 16, adres
genişliği 6, toplam LUT boyutu 2336 bit. Çarpma işlemi hiç yok;
katsayı çarpımlarının olası tüm sonuçları önceden hesaplanıp LUT'lara
konuyor ve bitler sırayla işleniyor.

| Kaynak | Fully parallel | DA | Fark |
|--------|---------------|-----|------|
| LUT | 16 | 166 | +150 |
| LUTRAM | 0 | 16 | +16 |
| FF | 273 | 164 | **−109** |
| **DSP** | **19** | **0** | **−19** |
| IO | 51 | 51 | 0 |
| BUFG | 1 | 1 | 0 |

DA mimarisi **19 DSP bloğunun tamamını ortadan kaldırıyor**, üstelik
%40 daha az flip-flop kullanıyor. Bedeli 166 LUT ve 16 LUTRAM — ve
asıl bedel kaynak değil, **zaman**: örnek başına 1 çevrim yerine
16 çevrim.

Örnekleme frekansı 20 kHz olduğuna göre:

- Fully parallel: 20 kHz saat yeter.
- DA: 320 kHz saat gerekir.

İkisi de kolay; bu filtre için DA'nın zaman maliyeti pratikte bedava.
Buna karşılık cihazdaki 240 DSP bloğu düşünülürse, fully parallel
sürümden en fazla 12 filtre sığarken DA sürümü bu sınıra hiç
takılmıyor.

### İkisi gerçekten aynı sonucu mu veriyor?

Bu soruyu slayt ve video cevaplamıyor. Bu kitap için ikisi de
çalıştırıldı.

**Birincisi, MATLAB'ın ürettiği kendi kendini denetleyen testbench.**
`filter_tb.v` 6755 satırlık, dürtü/basamak/rampa/çırp/gürültü
uyarımları içeren ve beklenen çıkışları gömülü olarak taşıyan bir
dosya. `filter_fixed` ile çalıştırıldı:

```
**************TEST COMPLETED (PASSED)**************
```

Sıfır hata.

**İkincisi, iki mimarinin karşılaştırması.** DA'nın 16 çevrimlik
penceresi hizalanıp aynı örnek dizisi ikisine birden verildi ve
çıkışlar farklı gecikme kaymalarında karşılaştırıldı:

```
  offset 0 -> 35 fark
  offset 1 -> 0 fark        <--
  offset 2 -> 35 fark
  ...
  EŞLEŞTİ: DA çıkışı, direct-form çıkışına 1 örnek gecikmeyle birebir aynı
```

**Hiç çarpıcı kullanmayan, 16 saat çevrimine yayılmış dağıtık aritmetik
mimarisi, 17 çarpıcıyla tek çevrimde çalışan tam paralel mimariyle
bit-bit aynı çıktıyı üretiyor** — yalnızca bir örnek fazla gecikmeyle.

Bu, Bölüm 53.3 ve 54.3'teki alan/hız takaslarının en temiz örneği:
aynı matematiksel fonksiyon, iki tamamen farklı donanım, birebir aynı
sayısal sonuç.

## 55.5 Videoya özgü notlar

**Otomatik HDL üretimi.** Hoca kodu kendisi yazmıyor; MATLAB'ın
"Generate HDL" özelliği Verilog'u üretiyor. Ürettiği modülleri
GitHub deposuna yükleyeceğini söylüyor — nitekim `week6` klasöründeki
`filter_fixed.v`, `filter_da.v` ve `filter_tb.v` bu sözün karşılığı.

**IEEE standartlarının doğası.** IEEE-754 gibi standartların yalnızca
akademisyenlerin işi olmadığını, sektörden mühendislerin bir araya
gelip donanım seviyesindeki gecikme, bit dizilimi ve iletişim
kurallarını ortak bir dille belirlediği uluslararası bir uzlaşma
olduğunu anlatıyor. Bu, Bölüm 56'ya giriş niteliğinde.

---

**Bölüm 55 kaynak notu**

- **55.1** — `lecture06.pdf` s.2-6. İçerik `lecture01.pdf` s.38-43'ün
  tekrarıdır; ayrıntı Bölüm 43.3-43.4'tedir. s.4'teki "Elde" sütunu
  dizgi hatası, aynı tablonun `lecture01.pdf` s.41'deki hâliyle
  karşılaştırılarak saptandı.
- **55.2** — s.7-8. Q notasyonu, `−2.375` ve `0.75 + (−0.625)`
  örneklerinin tamamı slayttadır ve bu kitapta bağımsız olarak
  yeniden hesaplandı. Q1.15/Q1.31/U8.8 formatlarına dair bilgi
  slaytta Harris & Harris'ten alıntı olarak veriliyor; burada
  özetlenmiştir. Q1.15 aralık ve çözünürlük değerleri bu kitapta
  hesaplandı.
- **55.3** — s.14. "Özel bir şey yapmaya gerek yok" ve `signed`
  uyarısı slayttadır. Noktanın yalnızca tasarımcının zihninde olduğu,
  çarpmada ondalık bit sayısının da ikiye katlandığı ve sonucu geri
  oturtmanın tasarımcının görevi olduğu **hocanın sözlü
  anlatımından**. `sfix16_En15 → sfix32_En30` gözlemi depodaki
  `filter_fixed.v` dosyasından.
- **55.4** — s.9-13 (MATLAB ekran görüntüleri, görsel olarak okundu).
  Tasarım spesifikasyonu, kuantalanmış katsayı listesi ve iki
  mimarinin kaynak tahmin tabloları slayttan okunmuştur; kaynak
  tahminleri **bu ortamda doğrulanamamıştır** (MATLAB ve Vivado yok).
  17 katsayının depodaki Verilog sabitleriyle birebir eşleştiği,
  simetri ve DC kazancı bu kitapta hesaplandı. MATLAB testbench'inin
  çalıştırılması ve iki mimarinin bit düzeyinde karşılaştırılması bu
  ortamda yapıldı; ikinci deney tamamen bu kitaba özgüdür.
- **55.5** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** `week6/filter_fixed.v`, `filter_da.v` ve
  `filter_tb.v` derlendi ve çalıştırıldı ✔.
