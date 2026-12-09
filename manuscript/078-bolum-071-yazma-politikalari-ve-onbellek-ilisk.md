# Bölüm 71 — Yazma Politikaları ve Önbellek İlişkilendirmesi

Bölüm 69.4'te altı soru sıralanmıştı. Bölüm 70 son ikisini
cevapladı — adres önbellekte mi, nerede? Bu bölüm kalan dördünü
cevaplıyor.

## 71.1 Iskalamanın bedeli

Slaydın sorusu: CPU'nun erişmek istediği adres önbellekte yoksa
(**cache miss**) ne olacak?

Cevap doğrudan Bölüm 63–67'ye bağlanıyor: boru hattında **bekleme durumu
(pipeline stall)** oluşur. Bu sırada ana belleğe okuma isteği
gönderilir ve veri önbelleğe getirilene kadar beklenir.

Bölüm 67'daki tehlike tartışmasıyla aynı mekanizma: boru hattı,
elinde olmayan bir veriyi bekliyor. Fark, bekleme süresinde. Bölüm 67.3'teki load-use hazard **bir çevrim** sürüyordu; cache miss,
Bölüm 68.1'deki hesaba göre **yüz çevrim** sürebilir.

Slaydın iki çözümü:

- Cache miss oranını en aza indirecek bir **önbellek topolojisi**
  seçmek — 71.3'ün konusu.
- Ana bellek gecikmesi yerine **seviyeli önbellek** (L1, L2, L3)
  kullanmak — Bölüm 69.3'te tanıtılmıştı.

## 71.2 Yazma politikaları

Slaydın sorusu: İşlemci `store` buyruğu yürüttüğünde veri nasıl
yazılacak?

Sorun şu: veri yalnızca önbelleğe yazılıp ana belleğe yazılmazsa,
ikisi arasında **tutarsızlık (inconsistency)** oluşur.

### Write-through

En basit çözüm: önbelleğe yazılırken **ana belleğe de** yazmak.

Dezavantajı ağır. Slaydın kendi ifadesiyle ana belleğe yazmak
**en az 100 saat vuruşu** gecikmeye yol açıyor ve bu sırada işlemci
beklemek zorunda kalıyor. Her `store` buyruğunda.

Bölüm 61.6'ya göre veri transferi buyrukları tamsayı programlarının
%35'i. Bunların bir kısmı `store` ise, her birinde yüz çevrim
beklemek kabul edilemez.

### Write Buffer

Slaydın önerdiği ara çözüm: **yazma tamponu (write buffer)**.

`store` yürütüldüğünde veri write tampona yazılır ve **işlemci
beklemeden devam eder.** Ana belleğe yazma işlemi arka planda
tamamlandıktan sonra tampondaki veri silinir.

Sınırı da slaytta yazıyor: program sürekli `store` içeriyorsa tampon
bir süre sonra dolar ve yer açılana kadar işlemci yine bekler.

Bu, kitapta birkaç kez görülen kalıbın bir örneği daha: yavaş bir
işlemi gizlemek için araya tampon koymak. Bölüm 65.2'deki ara
yazmaçlar ve Bölüm 66.5'teki boru hattı yazmaçları da aynı fikrin
başka biçimleri.

### Write-back

Alternatif yöntem: yazılacak veri **yalnızca önbellekteki ilgili
bloğa** yazılır. Blok önbellekte durduğu sürece ana belleğe yazma
yapılmaz. Ancak o blok başka bir blokla değiştirileceği zaman ana
belleğe yazılır.

Slaydın değerlendirmesi: write-back, write-through'a göre başarım
iyileşmesi sağlar ama **gerçeklenmesi donanımsal olarak daha
karmaşıktır.**

Karmaşıklığın sebeği slaytta açıkça yazmıyor ama mantıktan çıkıyor:
donanımın, bir bloğun önbelleğe geldiğinden beri değiştirilip
değiştirilmediğini bilmesi gerekir. Değişmemişse çıkarılırken yazmaya
gerek yok. Bunun için her satıra bir **dirty biti** daha eklenir —
yani Bölüm 70.4'teki ek yük hesabına bir bit daha katılır.

### Üçünün karşılaştırması

Slaytlar üç yöntemi aynı şemayla, farklı ok yollarıyla gösteriyor:

| Yöntem | `store` nereye gider | İşlemci bekler mi | Karmaşıklık |
|--------|---------------------|-------------------|-------------|
| **Write-through** | L1 → L2 → L3 → MEM (hepsi) | **Evet**, her `store`'da | En basit |
| **Write Buffer** | L1 + tampon; tampon arka planda MEM'e | Tampon dolana kadar hayır | Orta |
| **Write-back** | Yalnızca L1 | Yalnızca blok çıkarılırken | En karmaşık |

## 71.3 İlişkilendirme (associativity)

Bölüm 70'daki direct-mapped önbellekte bir adresteki veri, önbellekte
**yalnızca kendisine ayrılmış tek bloğa** yazılabiliyordu. Bölüm 70.3'teki sekizinci erişim bunun bedelini göstermişti: önbellek dolu
olmamasına rağmen çakışma yaşandı.

Slayt karşı ucu tanıtıyor.

### Fully-associative

Ana bellekteki bir veri, önbellekteki **herhangi bir bloğa**
yazılabilir. Bu, direct-mapped'e göre müthiş bir esneklik sağlıyor —
çakışma kavramı ortadan kalkıyor.

Ama bedeli arama maliyeti. Direct-mapped'te bir verinin önbellekte
olup olmadığı **tek bir bloktaki** tag kontrol edilerek anlaşılıyordu.
Fully-associative'de **bütün blokların** kontrol edilmesi gerekiyor.

Slaydın notu: başarım açısından bu karşılaştırma bütün bloklarda
**aynı anda paralel** yapılmalı. Bu da donanımsal karmaşıklığı
artırıyor; dolayısıyla fully-associative bir önbelleğin çok büyük
olması beklenemez.

### Set-associative

İkisinin arası. Bir veri, **set sayısı kadar blokta** yer alabilir.
Örneğin **2-way set-associative** bir önbellekte bir veri iki bloktan
birinde olabilir.

```
Direct-mapped  ────────────────────────────────  Fully-associative
   1 yer                2-way, 4-way, 8-way…          her yer
 en basit arama                                   en esnek yerleşim
 en çok çakışma                                   en pahalı arama
```

### Esnekliğin bit maliyeti

Slaytlar aynı önbelleği (16 kB veri, 4 word blok, 64-bit adres) üç
farklı ilişkilendirmeyle boyutlandırıyor. Üçü de bu kitapta yeniden
hesaplandı:

| | Set sayısı | Index | Tag | Toplam bit | Boyut |
|---|-----------|-------|-----|-----------|-------|
| **Direct-mapped** | 1024 | 10 bit | 50 bit | 183 296 | 22.375 kB |
| **8-way set-assoc.** | 128 | 7 bit | **53 bit** | 186 368 | 22.750 kB |
| **Fully-associative** | 1 | **0 bit** | **60 bit** | 193 536 | 23.625 kB |

Üç toplam da slayttaki değerlerle birebir tutuyor.

Tablodaki mekanizma net: **set sayısı azaldıkça index kısalıyor, tag
uzuyor.** Toplam adres genişliği sabit (64 bit) olduğu için index'ten
düşen her bit tag'e ekleniyor.

- Direct-mapped: 1024 set → 10 bit index → 50 bit tag
- 8-way: 128 set → 7 bit index → 53 bit tag
- Fully-associative: 1 set → 0 bit index → 60 bit tag

Fully-associative'de index alanı **tamamen kayboluyor**, çünkü
seçilecek bir set yok — veri her yerde olabilir.

Maliyet karşılaştırması:

| | Direct-mapped'e göre ek |
|---|------------------------|
| 8-way | +%1.68 |
| Fully-associative | +%5.59 |

Yani bit maliyeti açısından fark küçük — %5'in altında. **Asıl maliyet
bitlerde değil, karşılaştırma donanımında.** Fully-associative'de
1024 tag'in aynı anda karşılaştırılması gerekiyor; bu, 1024 adet
60-bit karşılaştırıcı demek. Bölüm 52'deki gecikme mantığıyla
düşünülünce, o karşılaştırma ağacı kritik yola doğrudan giriyor.

Bu yüzden pratikte L1 önbellekler genelde küçük ilişkilendirmeli
(2-way, 4-way), L2 ve L3 ise daha yüksek ilişkilendirmeli olur:
işlemciye yakın olan hız ister, uzak olan isabet oranı ister.

## 71.4 Adres eşleme örneği

Slayttaki son önbellek örneği, Bölüm 70.1'deki mod kuralını somut bir
adresle sınıyor:

> Direct-mapped ve 64 bloktan oluşan bir önbellekte blok büyüklüğü 16
> bayt ise, **1200 adresindeki** veri kaçıncı blokta yer alır?

İki yoldan çözülüyor.

**Aritmetik yol:**

```
1200 / 16 = 75          (hangi blok)
75 mod 64 = 11          (önbellekte hangi index)
```

**Bit yolu:**

```
1200 = 0100 1011 0000₂

  01      001011      0000
  ↑         ↑           ↑
 tag      index    byte offset
          6 bit       4 bit
        = 001011₂ = 11
```

İki yol da **11** veriyor. Doğrulandı.

Byte offset'in 4 bit olması blok boyutundan (16 bayt = 2⁴), index'in
6 bit olması blok sayısından (64 = 2⁶) geliyor. Bölüm 70.1'deki
"mod işlemi aslında alt bitleri almaktır" tespitinin sayısal kanıtı
bu: `75 mod 64` ile `adresin 5-10. bitleri` aynı sonucu veriyor.

---

**Bölüm 71 kaynak notu**

- **71.1** — `lecture14.pdf` s.5. Miss cezası ve iki çözüm önerisi
  slayttadır. Bölüm 67.3'teki load-use hazard ile süre karşılaştırması
  bu kitabın eklemesidir.
- **71.2** — s.6-10. Write-through, write buffer ve write-back
  tanımları ile 100 saat vuruşu değeri slayttadır. Şemalar s.8-10'da.
  Dirty biti açıklaması ve üç yöntemin karşılaştırma tablosu bu
  kitabın eklemesidir; slayt dirty bitinden söz etmiyor.
- **71.3** — s.11-16. Fully-associative ve set-associative tanımları
  slayttadır. Üç boyutlandırma hesabı (s.15-16) **bu kitapta bağımsız
  olarak yeniden yapılmış** ve slayttaki toplamlarla birebir
  uyuşmuştur. Index/tag ödünleşimi, yüzde ek maliyet hesabı ve
  "asıl maliyet karşılaştırma donanımında" yorumu bu kitabın
  eklemesidir.
- **71.4** — s.4. Soru ve her iki çözüm yolu slayttadır; ikisi de
  doğrulandı.
- **Kod durumu:** Depoda kod **yok** (—).

---
