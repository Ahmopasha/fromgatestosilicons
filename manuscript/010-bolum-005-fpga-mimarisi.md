# Bölüm 5 — FPGA Mimarisi

## 5.1 Programlanabilir Mantık Aileleri: PLA → PAL → CPLD → FPGA

FPGA'den (1985) önce de programlanabilir mantık vardı:

- **PLA (Programmable Logic Array):** hem AND hem OR düzlemi programlanabilir.
  SoP formda herhangi bir fonksiyon bağlanabilir. Örnek: `F1=m0+m1+m6`,
  `F2=m3+m7` gibi iki fonksiyon, 5 INV + 3 AND3 + 2 OR3 kapılık bir PLA'ya
  "sigorta" (fuse) bağlantılarıyla programlanır.
- **PAL (Programmable Array Logic):** sadece AND düzlemi programlanabilir,
  OR düzlemi sabit (fixed). PLA'ya göre daha ucuz/basit ama daha az esnek.
- **CPLD (Complex Programmable Logic Device):** birden çok PAL benzeri
  bloğun bir araya gelmesi, ara bağlantı (interconnect) matrisiyle.
- **FPGA (Field Programmable Gate Array, 1985):** bu ailenin en esnek ve en
  yoğun üyesi — sabit kapı düzlemleri yerine binlerce küçük, tekrar
  yapılandırılabilir mantık bloğu (LUT tabanlı) ve zengin bir ara bağlantı
  ağı.

## 5.2 FPGA'in Yapı Taşı: Look-Up Table (LUT)

**Kilit fikir:** bir LUT, mantıksal olarak küçük bir RAM'dir. Giriş
sinyalleri RAM'in *adres* bitleri olarak davranır; RAM'in içeriği ise
gerçekleştirilecek fonksiyonun *doğruluk tablosu*dur. FPGA konfigüre
edilirken bu RAM içeriği, fonksiyonun doğruluk tablosuna göre yüklenir.

```
3 girişli bir fonksiyon → 2^3 = 8 satırlık doğruluk tablosu
                        → 8-bit'lik bir LUT'a (RAM'e) doğrudan sığar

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

**Sonuç:** N girişli herhangi bir Bool fonksiyonu (fonksiyon ne kadar
karmaşık olursa olsun) N-girişli tek bir LUT'a sığar — LUT'un kaynak
maliyeti fonksiyonun *içeriğine* değil sadece *giriş sayısına* bağlıdır.

## 5.3 Stratejik Teknoloji Olarak FPGA

FPGA, savunma ve istihbarat uygulamalarındaki rolü nedeniyle ihracat
kontrollerine tabi stratejik bir teknoloji sayılıyor. Hocanın verdiği
örnek: ABD, 2020'de Huawei'nin (5G altyapı çalışmaları bağlamında)
Xilinx FPGA'lerine erişimini kısıtladı. Pazarın büyük kısmı hâlâ iki
Amerikan firmasının elinde: Xilinx (şimdi AMD) ve Altera (şimdi Intel).

## 5.4 Önemli Not: Sadeleştirme FPGA'de Neden Önemsiz (ASIC'te Hâlâ Önemli)

**Bölüm 3–4'e bir ek/düzeltme değil, kritik bir netleştirme:** oradaki
"sadeleştirme = daha az alan/güç" motivasyonu SKY130/OpenLane
(bkz. 3.1) üzerinden, yani **ASIC** bağlamında verilmişti. FPGA'de durum
farklı — slaytın kendi ifadesiyle:

> "Vivado sentezleyici, F2 fonksiyonunu 3 girişli bir LUT ile
> gerçekleştirmektedir. FPGA'larda, kapılar değil, LUT kullanımı
> önemlidir. ASIC'te ise standard kütüphanede kapılar önemlidir."

Yani Bölüm 3.4'teki `F2 = x'y'z+x'yz+xy'` (3 AND + 1 OR, 4 kapı) ile
sadeleştirilmiş hâli `x'z+xy'` (2 AND + 1 OR, 3 kapı) — **FPGA hedefinde
ikisi de aynı tek LUT'u kaplar**, sentezleyici ikisini de aynı 8-bit LUT
içeriğine indirger. K-Map/cebirsel sadeleştirme çabası FPGA'de kaybolmuyor
değil, ama kazanımı LUT'un giriş sayısını aşan büyük fonksiyonlarda ortaya
çıkıyor (o zaman birden fazla LUT ve aralarında yönlendirme gerekir).
**ASIC'te ise bu ayrım yok** — orada her kapı gerçekten fiziksel alan
kaplar, dolayısıyla Bölüm 3–4'ün tüm motivasyonu ASIC hedefinde birebir
geçerliliğini koruyor.

---
