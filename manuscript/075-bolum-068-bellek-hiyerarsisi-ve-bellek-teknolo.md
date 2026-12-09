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
kapasiteli (8–128 GB). Ama bu kadar büyük bir bellekten veri
getirmek, işlemci saat hızına göre **10-100 kat daha yavaş**
kalabiliyor. Bazı programlar için ana bellek bile yetmiyor ve ondan
çok daha yavaş olan sabit diskten veri getirmek gerekiyor.

Hocanın sözlü olarak verdiği sayı bunu somutlaştırıyor: 2 GHz'lik bir
işlemcinin periyodu 0.5 ns; DRAM'den bir veri getirmek 50 ns sürüyor.

```
50 ns / 0.5 ns = 100 saat çevrimi
```

Yani önbellek olmasaydı işlemci **her bellek okumasında yüz çevrim
boş bekleyecekti.** Bölüm 47.7'deki denklemin diliyle: CPI 1'den
101'e fırlardı.

Bu, Bölüm 61.6'daki tabloyla birleşince ne kadar kötü olduğu
görülüyor: tamsayı programlarının **%35'i** bellek erişimi. Her üç
buyruktan biri yüz çevrim beklerse boru hattının bütün kazancı
(Bölüm 66.2'deki 4.00×) anlamsızlaşır.

**Çözüm → bellek hiyerarşisi.**

## 68.2 Hiyerarşi

Fikir basit: tek bir bellek yerine, hızdan kapasiteye doğru
sıralanmış katmanlar kullanmak. İşlemciye yakın olan hızlı ve küçük,
uzak olan yavaş ve büyük.

```
        ┌──────────────────────────────┐
        │      Processor Chip          │
        │   ┌─────┐      ┌───────┐     │      ┌──────────┐      ┌──────────┐
        │   │ CPU │ ◄──► │ Cache │     │ ◄──► │   Main   │ ◄──► │   Hard   │
        │   └─────┘      └───────┘     │      │  Memory  │      │  Drive   │
        └──────────────────────────────┘      └──────────┘      └──────────┘
             hızlı, küçük, pahalı  ──────────────────────►  yavaş, büyük, ucuz
```

Slayttaki karşılaştırma tablosu bu ödünleşimi sayıya döküyor:

| Teknoloji | Fiyat / GB | Erişim süresi | Bant genişliği |
|-----------|-----------|---------------|----------------|
| SRAM | $100 | 0.2–3 ns | 100+ GB/s |
| DRAM | $3 | 10–50 ns | 30 GB/s |
| SSD | $0.10 | 20 000 ns | 0.05–3 GB/s |
| HDD | $0.03 | 5 000 000 ns | 0.001–0.1 GB/s |

Bu tablodan çıkan oranlar, hiyerarşinin neden var olduğunu tek
başına açıklıyor:

| Karşılaştırma | Fiyat oranı | Gecikme oranı |
|---------------|-------------|---------------|
| SRAM / DRAM | 33× | ~19× |
| DRAM / SSD | 30× | ~660× |
| SSD / HDD | 3.3× | 250× |
| **SRAM / HDD** | **3 333×** | **~3 000 000×** |

En üst ile en alt katman arasında fiyatta üç bin kat, gecikmede üç
milyon kat fark var. Hiçbir tek teknoloji hem ucuz hem hızlı
olamıyor; hiyerarşi bu imkânsızlığın mühendislik cevabı.

2 GHz'lik bir işlemci için bekleme süreleri:

| Teknoloji | Erişim | Boş geçen çevrim |
|-----------|--------|------------------|
| SRAM | ~2 ns | ~3 |
| DRAM | ~30 ns | ~60 |
| SSD | 20 000 ns | 40 000 |
| HDD | 5 000 000 ns | 10 000 000 |

Bir sabit disk erişiminde işlemci **on milyon çevrim** boş
duruyor.

Şemadaki üçgen de aynı fikri gösteriyor: yukarı doğru hız artıyor,
aşağı doğru kapasite. En altta **sanal bellek (virtual memory)** var
— ana bellek yetmediğinde diskin bellek gibi kullanılması. Bu ders
sanal belleği kapsamıyor (Bölüm 61.6'daki ileri okuma listesinde
Hennessy-Patterson'a yönlendiriliyordu).

## 68.3 Dört bellek teknolojisi

Slayt dördünü de ayrı ayrı tanıtıyor.

### SRAM — Static Random Access Memory

En pahalı ve en hızlı bellek teknolojisi. DRAM'e göre bit başına daha
fazla alan kaplar. **İşlemci içindeki yazmaç dosyası ve çip içindeki
önbellek SRAM'den yapılır.**

Bu cümle kitabın önceki bölümlerine bağlanıyor: Bölüm 63.3'te
"Register File, 2 okuma 1 yazma portlu küçük bir bellek olacak"
denmişti — o bellek SRAM'dir.

Slayttaki hücre şeması **6 transistörlü (6T)** yapıyı gösteriyor,
`WL` (word line) ve `BL` (bit line) hatlarıyla. Yanında Apple iPad
Air 2'nin A8X yongasının yerleşim fotoğrafı var; çip üzerindeki
düzenli, açık renkli bloklar SRAM dizileridir.

### DRAM — Dynamic Random Access Memory

SRAM'e göre daha ucuz ama daha yavaş. Bit başına daha az alan kaplar.
**Ana bellek DRAM ile yapılır.**

"Dinamik" denmesinin sebebi slaytta yazıyor: belirli bir periyotta
sürekli güç verilerek **refresh** edilmesi gerekiyor. SRAM'de böyle
bir mekanizmaya gerek yok.

Hocanın sözlü olarak açtığı gerekçe, iki teknoloji arasındaki bütün
farkları tek bir hücre yapısına indiriyor:

| | Hücre yapısı | Sonuç |
|---|-------------|-------|
| SRAM | **6 transistör** (6T) | Çok yer kaplar → pahalı, düşük kapasite, hızlı, refresh gerekmez |
| DRAM | **1 transistör + 1 kapasitör** (1T1C) | Az yer kaplar → ucuz, yüksek kapasite, yavaş, refresh gerekir |

Kapasitörün yükü zamanla sızdığı için periyodik olarak yenilenmesi
gerekiyor — DRAM'in hem "dinamik" adının hem yavaşlığının sebebi bu.

Altı transistöre karşı bir transistör: silikon alanı farkı, tablodaki
33 katlık fiyat farkının fiziksel karşılığı.

### Flash Memory

USB bellek ve SSD dediğimiz tip flash teknolojisiyle üretiliyor.
Eski manyetik sabit disklerin yerini almış durumda. Slayttaki görsel
bir M.2 NVMe SSD.

### Magnetic Disk

Flash'ın ucuzlamasıyla kullanım alanı azalmış. Slaydın önemli notu:
**RAM değildir** — yani bütün bitlerine eşit zamanda ulaşılamaz.
Veriye, metal bir çubuğun manyetik alan okumasıyla erişilir.

Bu ayrım tabloda görünüyor: SSD 20 µs, HDD 5 ms. Aradaki 250 katlık
fark mekanik hareketten geliyor; kafanın doğru iz üzerine gitmesi ve
diskin dönmesi gerekiyor.

"RAM değildir" ifadesi terminolojik olarak da öğretici: **Random
Access Memory**, herhangi bir adrese aynı sürede erişilebilmesi
demek. SRAM ve DRAM bunu sağlıyor, manyetik disk sağlamıyor.

## 68.4 Videoya özgü: bellek pazarının büyüklüğü

Hocanın bu derste verdiği sektörel arka plan, Bölüm 63.5'teki notun
genişletilmiş hâli.

İşlemci donanımın kalbi olsa da, dünyadaki yarı iletken pazarının
(~500 milyar $) yaklaşık dörtte biri (~100 milyar $) yalnızca bellek
sektörüne ait. Japonya (Kioxia), Güney Kore (Samsung), ABD (Micron)
ve Tayvan bu pastaya hâkim. ABD'nin Çin menşeli bellek üreticilerinin
Apple gibi şirketlere ürün satmasını kısıtlaması da bu tekelin
korunmasıyla ilgili.

Bölüm 42.5'teki dikey entegrasyon ve Bölüm 57.7'deki giriş engeli
tartışmalarıyla aynı çizgide: teknolojik hâkimiyet yalnızca
mühendislik değil, aynı zamanda pazar ve politika meselesi.

---

**Bölüm 68 kaynak notu**

- **68.1** — `lecture13.pdf` s.2. "1 saat vuruşu varsayımı" sorgusu ve
  10-100 kat yavaşlık tespiti slayttadır. 2 GHz / 50 ns / 100 çevrim
  hesabı **hocanın sözlü anlatımından**; Bölüm 61.6 ile birleştirme
  bu kitabın eklemesidir.
- **68.2** — s.3 (görsel olarak okundu). Hiyerarşi şeması ve
  teknoloji tablosu (fiyat, erişim süresi, bant genişliği)
  slayttadır. **Fiyat ve gecikme oranları ile 2 GHz'e göre bekleme
  çevrimleri bu kitapta hesaplanmıştır.**
- **68.3** — s.4-8. Dört teknolojinin tanımları slayttadır. 6T ve
  1T1C hücre yapıları slayttaki şemalardadır; ikisini karşılaştıran
  tablo ve "alan farkı fiyat farkının fiziksel karşılığı" yorumu
  **hocanın sözlü anlatımı ile bu kitabın birleştirmesidir**.
  SSD/HDD arasındaki 250 kat farkın mekanik kökeni bu kitabın
  eklemesidir.
- **68.4** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Devamı Ders 25'te.** `lecture13.pdf` s.9-18 yerellik (locality),
  önbellek, direct-mapped eşleme, tag/valid alanları ve iki
  boyutlandırma hesabıyla devam ediyor. Bölüm 69-70 o video özeti
  geldiğinde yazılacaktır.
- **Kod durumu:** Depoda kod **yok** (—).

---
