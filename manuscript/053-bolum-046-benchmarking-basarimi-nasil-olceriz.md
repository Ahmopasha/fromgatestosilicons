# Bölüm 46 — Benchmarking: Başarımı Nasıl Ölçeriz?

Bölüm 45 saat hızının 2004'te duvara tosladığını gösterdi. Peki saat
hızı artık ölçüt değilse, "bu işlemci şundan hızlı" iddiası neye
dayanacak? Bu bölümün konusu o.

## 46.1 Sorunun kendisi

Slayt meseleyi üç satırda kuruyor:

> **Soru:** Hangi işlemci daha hızlı?
> **Cevap:** Neye göre, kime göre?
> **Çözüm:** Benchmarking

Hocanın sözlü eklediği gerekçe, sorunun neden ciddi olduğunu anlatıyor.
İki tarafı var:

**Ticari taraf.** Intel, AMD, ARM gibi şirketlerin hepsi "benim
işlemcim daha iyi" diyor. Bu iddiaların bağımsız, ortak bir standarda
oturtulması gerekiyordu; benchmark'lar bunun için icat edildi.

**Akademik taraf.** "Yeni bir işlemci mimarisi geliştirdim" diyen
birinin bu iddiayı ispatlamasının tek yolu, standart testleri koşturup
sonucu daha önce yayımlanmış çalışmalarla kıyaslamaktır. Ortak bir
ölçüt olmadan karşılaştırma yapılamaz.

## 46.2 SPECint eğrisi: başarım artışının tarihi

Bölümün en öğretici tek görseli, 1978'den 2018'e SPECint sonuçlarını
DEC VAX-11/780'e göre normalize eden logaritmik grafik. Grafik dönemlere
ayrılmış ve her dönemin yıllık büyüme oranı üzerine yazılmış:

| Dönem | Yıllık başarım artışı | İkiye katlanma süresi |
|-------|----------------------|----------------------|
| 1978 – 1986 | %25 | 3.1 yıl |
| 1986 – 2003 | **%52** | **1.7 yıl** |
| 2003 – 2011 | %23 | 3.3 yıl |
| 2011 – 2015 | %12 | 6.1 yıl |
| 2015 – 2018 | **%3.5** | **20.1 yıl** |

İkiye katlanma süreleri bu kitapta hesaplandı; slayt yalnızca yüzdeleri
veriyor.

Tablo tek başına dersin ana hikâyesini anlatıyor. 1986-2003 arası
altın çağda başarım her 1.7 yılda ikiye katlanıyordu. 2015 sonrasında
aynı iş için **20 yıl** gerekiyor. Grafikteki kırılma noktası 2003 —
yani Bölüm 45'teki güç duvarı grafiğinin zirve yaptığı 2004'ün hemen
öncesi. İki grafik aynı olayın iki yüzü.

Grafiğin sağ ucundaki isimler de bunu doğruluyor: 2015'ten 2017'ye
Intel Core i7'ler 4.0 GHz'den 4.2 GHz'e çıkıyor ve SPECint puanı
49 870'ten 49 935'e geliyor. Üç yılda binde bir buçuk.

Hoca videoda dersin girişinde bu durağanlaşmayı gösterip Ders 3'teki
güç duvarına geri atıf yapıyor.

## 46.3 Üç benchmark

Slayt üç ölçütü tanıtıyor. Üçü de farklı bir soruya cevap veriyor.

### Dhrystone

1984'te **Reinhold Weicker** tarafından geliştirildi. Kayan noktalı
işlem içermez, yalnızca tamsayı (integer) işlemleri ölçer. Referans
noktası 1977 model **DEC VAX 11/780** minicomputer'dır; sonuçlar bu
makineye göre **DMIPS** (Dhrystone Millions of Instructions per Second),
MIPS veya DMIPS/MHz olarak verilir.

Slayttaki örnek: **PicoRV32 → 0.516 DMIPS/MHz**.

### CoreMark

Dört tür iş yükünden oluşur:

- **List processing** — arama ve sıralama
- **Matrix manipulation** — yaygın matris işlemleri
- **State machine** — bir giriş akışının geçerli sayı içerip
  içermediğinin belirlenmesi
- **CRC** — çevrimsel artıklık denetimi

8-bit mikrodenetleyiciden 64-bit mikroişlemciye kadar her cihazda
koşacak biçimde tasarlanmıştır. Sonuç **CoreMark/MHz** olarak verilir.

Slayttaki örnek: **Ibex RV32IMC → 2.47 CoreMark/MHz**.

> İki örneğin de RISC-V çekirdeği olması tesadüf değil. PicoRV32 ve
> Ibex, açık kaynak RISC-V dünyasının en bilinen iki küçük çekirdeği.
> Aradaki yaklaşık beş katlık fark da anlamlı: PicoRV32 alan
> optimizasyonlu, çok küçük bir çekirdek; Ibex ise `M` (çarpma) ve `C`
> (sıkıştırılmış buyruk) uzantılarına sahip, başarım için tasarlanmış
> bir çekirdek. Yöntem ve Kaynaklar bölümünde `rv32i` ile `rv32imc` arasındaki farkı
> disassembly üzerinden görmüştük; burada aynı farkın benchmark
> puanındaki karşılığı var.

### SPEC

1988'de ABD'de kurulan bir organizasyon. Güncel sürüm **SPEC CPU2017**.
Slaydın notu: akademik çalışmalarda en çok kullanılan benchmark budur.

### Kaynaklar

Slaytlarda üç bağlantı veriliyor:

| Benchmark | Kaynak |
|-----------|--------|
| Dhrystone | `github.com/sifive/benchmark-dhrystone` |
| CoreMark | `github.com/eembc/coremark` |
| SPEC | `spec.org` |

Videoda hoca bu depoların içindeki C kodlarını slayt üzerinden
gösteriyor ve zamanlayıcı başlatma/durdurma (start timer / stop timer)
mantığını sözlü olarak yorumluyor. Kod yazmıyor, koşturmuyor.

---

**Bölüm 46 kaynak notu**

- **46.1** — `lecture02.pdf` s.13 üst kısım. Benchmark'ların ticari ve
  akademik rolü **hocanın sözlü anlatımından**; slaytta üç satırlık
  soru-cevap-çözüm var, gerekçe yok.
- **46.2** — s.12. Grafik Patterson-Hennessy'nin klasik SPECint
  şeklidir; dönem yüzdeleri ve 2015-2017 SPECint puanları
  (49 870 → 49 935) grafikten okundu. İkiye katlanma süreleri bu
  kitapta hesaplandı.
- **46.3** — s.13-16. Dhrystone, CoreMark ve SPEC'e dair bütün
  ayrıntılar (tarihler, geliştirici adı, referans makine, iş yükü
  listesi, örnek puanlar) slayttadır. PicoRV32-Ibex karşılaştırması ve
  Yöntem ve Kaynaklar bölümü bağlantısı bu kitabın yorumudur.
- Bu bölümde de kod yok; slayttaki C parçacıkları gösteriliyor ama
  yazılmıyor veya çalıştırılmıyor.

---
