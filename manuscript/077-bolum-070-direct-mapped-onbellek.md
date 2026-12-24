# Bölüm 70 — Direct-Mapped Önbellek

Bölüm 69.4'ün son iki sorusu şunlardı: istenen adres önbellekte mi, ve
varsa nerede? Bu bölüm en basit cevabı işliyor.

## 70.1 Eşleme kuralı

Slaydın tanımı:

> Herhangi bir veri, önbellekte sadece **tek bir yerde**
> bulunabiliyorsa, buna **direct-mapped cache** denir.

Bu, en basit gerçeklenen önbellek çeşidi. Adres hesaplandıktan sonra
verinin önbellekte olup olmadığını anlamak için **yalnızca bir yer**
kontrol edilir.

Eşleme kuralı bir mod işlemi:

```
Index = Blok adresi mod N
        (N = önbellekteki blok sayısı)
```

Blok adresi, bayt adresinin blok boyutuna bölümünün tam kısmıdır; yani
byte offset bitleri atılmış adrestir.

N pratikte ikinin kuvveti seçilir (N = 2ⁿ); bu durumda mod işlemi
**blok adresinin alt n bitini almak** demektir. Bölüm 43.3'teki
kaydırma kuralının bir başka görünümü: 2ⁿ'ye bölmenin kalanı, alt n
bittir.

Slayttaki örnek — 8 bloklu bir önbellek (yani index 3 bit):

| Ana bellek blok adresleri | Önbellekteki tek yeri |
|--------------------------|----------------------|
| `00001`, `01001`, `10001`, `11001` | index `001` |
| `00101`, `01101`, `10101`, `11101` | index `101` |

Dört farklı adres aynı yere düşüyor. Bu, direct-mapped'in hem
basitliği hem zayıflığı.

Slaydın kendi değerlendirmesi: hit oranı, aynı boyuttaki daha karmaşık
gerçeklemelere göre genellikle daha düşüktür. Önbellekte boş ya da uzun süredir erişilmeyen bir
blok olsa bile, verinin bulunabileceği yer sabit olduğundan hep aynı
yere yazılmak zorunda.

## 70.2 Tag ve valid alanları

Eğer dört farklı adres aynı index'e düşüyorsa, o index'te duran
verinin **hangisi** olduğu nasıl anlaşılacak?

Slaydın cevabı: adresin kalan üst bitleri, önbellekte **tag (etiket)**
adı verilen alanda tutulur. Erişim sırasında adresin üst bitleri
tag ile karşılaştırılır; eşleşiyorsa ve aşağıda anlatılan valid biti
de 1 ise aranan veri odur.

Bir de **valid (geçerli)** biti var: o bloktaki verinin geçerli ve
kullanılabilir olup olmadığını belirtiyor. Güç açıldığında bellek
hücrelerinin içeriği belirsizdir; bu yüzden valid bitleri reset
sırasında (ya da başlatma yazılımıyla) sıfırlanır ve önbellek boş kabul
edilerek başlar.

Adresin üç parçaya ayrılması:

```
 ┌──────────────┬─────────────┬──────────────┐
 │     Tag      │    Index    │  Byte offset │
 └──────────────┴─────────────┴──────────────┘
   üst bitler     hangi blok    blok içinde
   (kim?)         (nerede?)     hangi bayt
```

Önbellekte bir bloğu, tag'i ve valid bitiyle birlikte tutan yere
**satır** denir; direct-mapped önbellekte satır sayısı 70.1'deki N'ye
eşittir. Bir satırın içeriği:

```
 ┌───────┬──────────┬────────────────────┐
 │ Valid │   Tag    │        Data        │
 └───────┴──────────┴────────────────────┘
```

**Hit koşulu** iki şartın birden sağlanmasıdır:

```
hit = valid AND (adres_tag == saklanan_tag)
```

## 70.3 Erişim izi örneği

Slaytlar 8 bloklu bir önbellek ve 32 bloklu bir bellek üzerinde dokuz
erişimlik bir iz veriyor. 5 bitlik adresler blok adresidir; byte offset
gösterilmemiştir. Üst 2 bit tag, alt 3 bit index.

Önbellek başlangıçta boştur (bütün valid bitleri 0). Her miss'te
istenen blok alt katmandan getirilip index'in gösterdiği satıra
yazılır, tag güncellenir ve valid biti 1 yapılır; satırda başka bir
blok varsa onun yerini alır. Eşleme kuralı ize adım adım
uygulandığında şu tablo ortaya çıkar:

| # | Adres | Index | Tag | Sonuç | Not |
|---|-------|-------|-----|-------|-----|
| 1 | `10110` | 110 | 10 | miss | boş |
| 2 | `11010` | 010 | 11 | miss | boş |
| 3 | `10110` | 110 | 10 | **hit** | |
| 4 | `11010` | 010 | 11 | **hit** | |
| 5 | `10000` | 000 | 10 | miss | boş |
| 6 | `00011` | 011 | 00 | miss | boş |
| 7 | `10000` | 000 | 10 | **hit** | |
| 8 | `10010` | 010 | 10 | **miss** | **çakışma** — index 010'daki tag 11 çıkarıldı |
| 9 | `10000` | 000 | 10 | **hit** | |

Dokuz erişimde 4 hit, 5 miss → **hit oranı %44.**

Sekizinci erişim öğretici: `10010` boş bir yere gitmiyor, index
010'da duran `11010`'un yerini alıyor. Önbellek dolu değil — index
001, 100, 101, 111 hâlâ boş — ama direct-mapped kuralı gereği
`10010` yalnızca index 010'a yerleşebilir. Bu, 70.1'deki zayıflığın
somut örneği: boş satırlar varken `11010` çıkarılıyor. Erişimin kendisi
`10010` bloğuna ilk erişim olduğu için zaten miss olurdu
(zorunlu/compulsory miss); ama `11010` yeniden istenseydi yalnızca bu
çakışma yüzünden miss olurdu. Böyle miss'lere **conflict miss** denir.
Tablodaki beş miss'in beşi de zorunludur; her biri bir bloğa ilk
erişimdir.

> **Slaytta bir tutarsızlık.** Ders slaydındaki listede son iki erişim
> `10010 hit`, `10000 miss` diye yazılmıştır; doğrusu yukarıdaki
> tablodaki gibi `10010 miss`, `10000 hit` olmalıdır. Slaydın kendi
> önbellek tablosu da bu sonucu gösterir: sekizinci erişim yalnızca
> index 010'u değiştirdiği için index 000'daki tag 10 yerinde kalır ve
> dokuzuncu erişim hit olur.

## 70.4 Önbellek gerçekte kaç bit?

Slaytlar iki boyutlandırma hesabı yapıyor. Adımları aşağıdadır. Bu
bölümde kB ve kb, bellek boyutlarında yaygın olan 1.024 tabanıyla
kullanılır; IEC gösterimiyle KiB ve Kibit'tir.

### Örnek 1: 1.024 blok, blok = 1 word, 32-bit adres

```
Satır sayısı = 1.024             → index  = 10 bit
Blok = 1 word = 4 bayt           → offset =  2 bit
Tag = 32 − 10 − 2                          = 20 bit

Data   : 1.024 × 32 = 32.768 bit (= 4 kB)
Tag    : 1.024 × 20 = 20.480 bit
Valid  : 1.024 ×  1 =  1.024 bit
─────────────────────────────────
Toplam :               54.272 bit = 53 kb = 6,625 kB
```

**"4 kB önbellek" diye anılan yapı, bu örnekte silikonda 6,625 kB yer kaplıyor.**
Veri dışı bitler toplamın **%39,6'sı**; veri boyutuna göre ek yük
**%65,6**.

### Örnek 2: 16 kB veri, blok = 4 word, 64-bit adres

```
Blok = 4 word = 16 bayt
Satır sayısı = 16 kB / 16 bayt = (16 × 1.024) / 16 = 1.024  → index  = 10 bit
                                                            → offset =  4 bit
Tag = 64 − 10 − 4                                                    = 50 bit

Data   : 1.024 × 128 = 131.072 bit (= 16 kB)
Tag    : 1.024 ×  50 =  51.200 bit
Valid  : 1.024 ×   1 =   1.024 bit
──────────────────────────────────
Toplam :                183.296 bit = 179 kb = 22,375 kB
```

**"16 kB önbellek" silikonda 22,375 kB.** Veri dışı bitler toplamın
%28,5'i; veri boyutuna göre ek yük %39,8.

Hocanın sözlü vurgusu tam bu noktada: bir işlemcinin "16 kB
önbelleği var" denildiğinde bu yalnızca **data** kısmıdır. Bu örnekteki
düzenlemede (64 bit adres, 4 word'lük blok) 16 kB veri sunabilmek için
yaklaşık 22,4 kB SRAM gerekir; kesin değer adres genişliğine, blok
boyutuna ve ek durum bitlerine bağlıdır.

Ve bu SRAM, Bölüm 68.3'te karşılaştırılan teknolojiler içinde bit
başına en pahalı olanıdır: tipik hücre **6 transistör**, slayttaki
yaklaşık değerle GB başına **100 dolar**.

### İki örneği karşılaştırmak

| | Örnek 1 | Örnek 2 |
|---|---------|---------|
| Blok boyutu | 1 word | **4 word** |
| Adres genişliği | 32 bit | 64 bit |
| Tag genişliği | 20 bit | 50 bit |
| Veri dışı bitlerin toplam içindeki payı | %39,6 | **%28,5** |
| Veriye göre ek yük | %65,6 | %39,8 |

İkinci örnekte tag daha uzun (64-bit adres yüzünden) ama veri dışı
bitlerin payı da veriye göre ek yük de **daha düşük**. Sebebi blok boyutu: bir tag artık 32 bit değil
128 bit veriyi etiketliyor, yani tag'in maliyeti dört kat fazla veriye
yayılıyor.

Bu, blok boyutunu büyütmenin ilk faydası. İkincisi Bölüm 69.1'deki
spatial locality: büyük blok, komşu verileri de getiriyor.

Ama sınırsız büyütülemez. Birincisi, blok büyüdükçe aynı toplam boyutta
daha az satır kalır; satır sayısı azalınca çakışma olasılığı,
dolayısıyla conflict miss olasılığı genellikle artar. 70.3'teki
sekizinci erişimde `11010`'un çıkarılması böyle bir çakışmadır.
İkincisi, blok büyüdükçe her miss'te alt katmandan taşınacak veri de
artar; yani her miss'in bedeli yükselir. Bu ödünleşimin ölçülmesi,
Bölüm 69.3'te sözü edilen benchmark analizlerinin işidir.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 25. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture13.pdf ders notundandır. Depoda bu bölümün kodu yoktur.*
