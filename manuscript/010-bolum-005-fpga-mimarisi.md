# Bölüm 5 — FPGA Mimarisi

## 5.1 Programlanabilir Mantık Aileleri: PLA → PAL → CPLD → FPGA

FPGA tek programlanabilir mantık ailesi değildir; aşağıdaki aileler kesin bir tarih sırasıyla değil, basit iki düzeyli aygıtlardan (PLA, PAL) daha yüksek kapasiteli aygıtlara (CPLD, FPGA) doğru verilmiştir:

- **PLA (Programmable Logic Array):** Hem AND hem OR düzlemi programlanabilir.
  PLA'nın giriş, çarpım terimi ve çıkış sayısı elverdiği ölçüde SoP biçimindeki herhangi bir fonksiyon gerçekleştirilebilir.
  Örnek: üç değişkenli (a, b, c) `F1 = m0+m1+m6 = a'b' + abc'` ve `F2 = m3+m7 = bc` fonksiyonları toplam üç çarpım terimi (`a'b'`, `abc'`, `bc`) kullanır.
  Bu iki fonksiyon, 3 evirici (INV), 3 AND hattı ve 2 OR kapısı kullanan bir PLA'ya "sigorta" (fuse) bağlantılarıyla, yani programlama sırasında yakılarak istenmeyen bağlantıların kalıcı olarak koparılmasını sağlayan küçük elemanlarla programlanır.
- **PAL (Programmable Array Logic):** Yalnızca AND düzlemi programlanabilir, OR düzlemi sabittir (fixed). Bu yapı PLA'ya göre daha basittir ve genellikle daha ucuzdur, ancak daha az esnektir.
- **CPLD (Complex Programmable Logic Device):** Klasik mimaride, birden çok PAL benzeri bloğun bir ara bağlantı (interconnect) matrisiyle bir araya getirilmesinden oluşur.
- **FPGA (Field Programmable Gate Array; ilk ticari FPGA 1985):** Bu aygıtlar arasında genellikle en esnek ve en yüksek mantık kapasiteli olanıdır: iki düzeyli AND/OR düzlemleri yerine çok sayıda küçük mantık bloğu (yaygın mimarilerde LUT tabanlı ve yeniden yapılandırılabilir) ile zengin bir ara bağlantı ağından oluşur.

## 5.2 FPGA'nın Yapı Taşı: Look-Up Table (LUT)

**Kilit fikir:** Bir LUT, mantıksal olarak küçük bir RAM'dır. Giriş
sinyalleri RAM'ın *adres* bitleri olarak davranır; RAM'ın içeriği ise
gerçekleştirilecek fonksiyonun *doğruluk tablosu*dur. FPGA konfigüre
edilirken bu RAM içeriği, fonksiyonun doğruluk tablosuna göre yüklenir.

```
3 girişli bir fonksiyon → 2^3 = 8 satırlık doğruluk tablosu
                        → 3 girişli bir LUT'a (8 bitlik bir RAM'a) doğrudan sığar

 a  b  c | x
 0  0  0 | 0
 0  0  1 | 1
 0  1  0 | 0        LUT içeriği (adresten veriye): 0,1,0,0,0,1,1,1
 0  1  1 | 0           (satır sırasıyla, abc = adres, x = o adresteki veri)
 1  0  0 | 0
 1  0  1 | 1
 1  1  0 | 1
 1  1  1 | 1
```

**Sonuç:** Tek çıkışlı, N girişli herhangi bir Bool fonksiyonu, ne kadar karmaşık olursa olsun, N girişli tek bir LUT'a sığar; çünkü LUT'un içeriği fonksiyonun `2^N` bitlik doğruluk tablosudur. Gerçek FPGA'larda LUT'un giriş sayısı (K) sabittir; içerik giriş sayısıyla üstel büyüdüğü için küçük tutulur (güncel aygıtlarda tipik olarak 4–6). N ≤ K olduğu sürece fonksiyon, içeriğinden bağımsız olarak tek bir LUT'a sığar. N > K ise birden fazla LUT ve aralarında yönlendirme gerekir; bu durumda gereken LUT sayısı fonksiyonun yapısına ve sentez aracının eşlemesine de bağlıdır.

## 5.3 Stratejik Teknoloji Olarak FPGA

Yüksek performanslı FPGA'lar, savunma ve istihbarat uygulamalarındaki rolleri nedeniyle ihracat kontrollerine konu olabilen stratejik ürünler arasındadır; denetimin kapsamı ürünün teknik sınıfına, alıcıya ve son kullanıma göre değişir.
Örneğin ABD, 2019'da Huawei'yi ihracat kısıtlama listesine (Entity List) aldı ve 2020'de kısıtlamaları genişletti; bu kısıtlamalar, FPGA'lar dahil ABD kökenli yarı iletkenlere erişimi de sınırladı.[^huawei-bis]
FPGA pazarının iki büyük üreticisi uzun süredir ABD kökenli iki şirket olmuştur: Xilinx (2022'den beri AMD bünyesinde) ve Altera (2015'te Intel'e katıldı, 2024'te yeniden ayrı şirket oldu, 2025'te çoğunluk hissesi Silver Lake'e geçti).

[^huawei-bis]: ABD Ticaret Bakanlığı Sanayi ve Güvenlik Bürosu (BIS), Huawei ve bağlı kuruluşlarının Entity List'e eklenmesine ilişkin Mayıs 2019 kuralı ve Ağustos 2020 tarihli genişletme kuralı (Federal Register): BIS, "Addition of Entities to the Entity List", 84 FR 22961–22968, 21 Mayıs 2019 (yürürlük 16 Mayıs 2019), <https://www.govinfo.gov/content/pkg/FR-2019-05-21/html/2019-10616.htm>; BIS, "Addition of Huawei Non-U.S. Affiliates to the Entity List, the Removal of Temporary General License, and Amendments to General Prohibition Three (Foreign-Produced Direct Product Rule)", 85 FR 51596, 20 Ağustos 2020, <https://www.federalregister.gov/documents/2020/08/20/2020-18213>.

## 5.4 Önemli Not: Kapı Sayısını Azaltmak FPGA'da Neden Belirleyici Değil (ASIC'te Daha Belirleyici)

Bölüm 3–4'teki "sadeleştirme = daha az alan/güç" motivasyonu SKY130/OpenLane (bkz. 3.1) üzerinden, yani **ASIC** bağlamında verilmişti. FPGA'da durum farklıdır: kombinasyonel mantığın kapladığı kaynağın temel ölçüsü kapı sayısı değil LUT sayısıdır; ASIC'te ise ölçü, kullanılan standart hücrelerin toplam alanıdır.

Bölüm 3.4'teki `F2 = x'y'z+x'yz+xy'` (3 AND + 1 OR; eviriciler hariç 4 kapı) ile sadeleştirilmiş hâli `x'z+xy'` (2 AND + 1 OR; eviriciler hariç 3 kapı) sentezlendiğinde **FPGA hedefinde aynı tek LUT'u kaplar**: sentezleyici ikisini de aynı 8 satırlık doğruluk tablosuna, dolayısıyla aynı LUT içeriğine indirger; bu tablo en az 3 girişli bir LUT'a, yani 5.2'de anlatılan sabit boyutlu fiziksel LUT'lardan birine sığar.
Kitap için bu sonuç Yosys 0.33 ile sınandı (`synth_xilinx -family xc7`; Bölüm 6.2'deki `ornek2.v` ve `ornek3.v`): iki yazım da tek bir LUT3 hücresine eşlendi. 6 girişli LUT'lu aygıtlarda (ör. 7 serisi) bu, tek bir fiziksel LUT'un yalnızca 3 girişini kullanır. Vivado çalıştırılmadı.
Aynı girişleri kullanan ve tek bir LUT'a sığan eşdeğer ifadelerde elle sadeleştirme LUT sayısını değiştirmez. Sadeleştirme bir giriş değişkenini tümüyle ortadan kaldırıyorsa ya da fonksiyon tek bir LUT'un giriş sayısını aşıp birden fazla LUT ve aralarında yönlendirme gerektiriyorsa kaynak kullanımı değişebilir; ancak bu durumda da sonucu sentez aracının mantık optimizasyonu ve LUT eşlemesi belirler, elle sadeleştirme tek başına tasarruf garantisi değildir.
ASIC'te ise maliyet birimi standart hücre alanıdır; mantığın sadeleşmesi alanı ve gücü doğrudan etkileyebilir. Ancak orada da sadeleştirmenin büyük bölümünü sentez aracı yapar ve sonuç, mantığın kütüphanedeki hücrelere nasıl eşlendiğine bağlıdır; ifadedeki kapı sayısı fiziksel alanın kesin bir ölçüsü değildir. Bölüm 3–4'teki elle yöntemler, aracın ne yaptığını anlamak ve sonucunu yorumlamak için önemini korur.
