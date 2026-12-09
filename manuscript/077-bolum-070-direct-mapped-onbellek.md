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
Önbellek adresi = Ana bellek adresi mod N
                  (N = önbellekteki blok sayısı)
```

N ikinin kuvveti olduğu için bu, pratikte **adresin alt bitlerini
almak** demektir. Bölüm 43.3'teki kaydırma kuralının bir başka
görünümü: 2ⁿ'e bölmenin kalanı, alt n bittir.

Slayttaki örnek — 8 bloklu bir önbellek (yani index 3 bit):

| Ana bellek adresleri | Önbellekteki tek yeri |
|---------------------|----------------------|
| `00001`, `01001`, `10001`, `11001` | index `001` |
| `00101`, `01101`, `10101`, `11101` | index `101` |

Dört farklı adres aynı yere düşüyor. Bu, direct-mapped'in hem
basitliği hem zayıflığı.

Slaydın kendi değerlendirmesi: başarımı daha karmaşık gerçeklemelere
göre düşüktür. Önbellekte boş ya da uzun süredir erişilmeyen bir
blok olsa bile, verinin bulunabileceği yer sabit olduğundan hep aynı
yere yazılmak zorunda.

## 70.2 Tag ve valid alanları

Eğer dört farklı adres aynı index'e düşüyorsa, o index'te duran
verinin **hangisi** olduğu nasıl anlaşılacak?

Slaydın cevabı: adresin kalan üst bitleri, önbellekte **tag (etiket)**
adı verilen alanda tutulur. Erişim sırasında adresin üst bitleri
tag ile karşılaştırılır; eşleşiyorsa veri odur.

Bir de **valid (geçerli)** biti var: o bloktaki verinin geçerli ve
kullanılabilir olup olmadığını belirtiyor. Güç açıldığında bütün
valid bitleri sıfırdır, dolayısıyla önbellek boştur.

Adresin üç parçaya ayrılması:

```
 ┌──────────────┬─────────────┬──────────────┐
 │     Tag      │    Index    │  Byte offset │
 └──────────────┴─────────────┴──────────────┘
   üst bitler     hangi blok    blok içinde
   (kim?)         (nerede?)     hangi bayt
```

Ve bir önbellek satırının içeriği:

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
erişimlik bir iz veriyor. Adresler 5 bit: üst 2 bit tag, alt 3 bit
index.

İz bu kitapta adım adım simüle edildi:

| # | Adres | Index | Tag | Sonuç | Not |
|---|-------|-------|-----|-------|-----|
| 1 | `10110` | 110 | 10 | miss | boş |
| 2 | `11010` | 010 | 11 | miss | boş |
| 3 | `10110` | 110 | 10 | **hit** | |
| 4 | `11010` | 010 | 11 | **hit** | |
| 5 | `10000` | 000 | 10 | miss | boş |
| 6 | `00011` | 011 | 00 | miss | boş |
| 7 | `10000` | 000 | 10 | **hit** | |
| 8 | `10010` | 010 | 10 | **miss** | **çakışma** — index 010'da tag 11 vardı |
| 9 | `10000` | 000 | 10 | **hit** | |

Dokuz erişimde 4 hit, 5 miss → **hit oranı %44.**

Sekizinci erişim öğretici: `10010` boş bir yere gitmiyor, index
010'da duran `11010`'un yerini alıyor. Önbellek dolu değil — index
001, 100, 101, 111 hâlâ boş — ama direct-mapped kuralı gereği
`10010` yalnızca index 010'a yerleşebilir. Bu, 70.1'de slaydın
bahsettiği zayıflığın somut örneği ve **conflict miss** adıyla
bilinir.

> **Slaytta bir tutarsızlık.** Slaydın sol sütunundaki liste son iki
> erişimi `10010 hit` ve `10000 miss` olarak gösteriyor. Bu yanlış;
> doğrusu `10010 miss` ve `10000 hit`. İki gerekçe:
>
> 1. Slaydın **kendi tablosu** bunu doğruluyor. Sağdaki tabloda index
>    010 satırının tag'i mavi renkle `10` olarak gösterilmiş, yani
>    `11010` çıkarılıp `10010` yerleştirilmiş — bu bir miss demek.
>    Tablonun altındaki açıklama da `10010 miss` yazıyor.
> 2. Dokuzuncu erişim `10000`, index 000'a gidiyor ve orada tag 10
>    duruyor (5. erişimde yerleşmişti, 8. erişim index 010'u
>    etkilediği için değişmedi). Dolayısıyla hit.
>
> Yani slaydın sol sütunu ile sağ tablosu birbiriyle çelişiyor;
> tablo doğru, liste yanlış.

## 70.4 Önbellek gerçekte kaç bit?

Slaytlar iki boyutlandırma hesabı yapıyor. İkisi de bu kitapta
yeniden hesaplandı ve tutuyor.

### Örnek 1: 1024 blok, blok = 1 word, 32-bit adres

```
Satır sayısı = 1024              → index  = 10 bit
Blok = 1 word = 4 bayt           → offset =  2 bit
Tag = 32 − 10 − 2                          = 20 bit

Data   : 1024 × 32 = 32 768 bit
Tag    : 1024 × 20 = 20 480 bit
Valid  : 1024 ×  1 =  1 024 bit
─────────────────────────────────
Toplam :             54 272 bit = 53 kb = 6.625 kB
```

**"4 kB önbellek" dediğimiz şey silikonda 6.625 kB yer kaplıyor.**
Veri dışı bitler toplamın **%80.6'sı**; veri boyutuna göre ek yük
**%65.6**.

### Örnek 2: 16 kB veri, blok = 4 word, 64-bit adres

```
Blok = 4 word = 16 bayt
Satır sayısı = 16 × 1024 / 16 = 1024        → index  = 10 bit
                                            → offset =  4 bit
Tag = 64 − 10 − 4                                    = 50 bit

Data   : 1024 × 128 = 131 072 bit
Tag    : 1024 ×  50 =  51 200 bit
Valid  : 1024 ×   1 =   1 024 bit
──────────────────────────────────
Toplam :              183 296 bit = 179 kb = 22.375 kB
```

**"16 kB önbellek" silikonda 22.375 kB.** Ek yük %39.8.

Hocanın sözlü vurgusu tam bu noktada: bir işlemcinin "16 kB
önbelleği var" denildiğinde bu yalnızca **data** kısmıdır. Donanım
mimarı 16 kB veri sunabilmek için silikona 22 kB SRAM döşemek
zorunda.

Ve bu SRAM, Bölüm 68.3'e göre bit başına **6 transistör** ve GB
başına **100 dolar** olan en pahalı bellek teknolojisi.

### İki örneği karşılaştırmak

| | Örnek 1 | Örnek 2 |
|---|---------|---------|
| Blok boyutu | 1 word | **4 word** |
| Adres genişliği | 32 bit | 64 bit |
| Tag genişliği | 20 bit | 50 bit |
| Veri dışı bit oranı | %39.6 | **%28.5** |

İkinci örnekte tag daha uzun (64-bit adres yüzünden) ama ek yük
oranı **daha düşük**. Sebebi blok boyutu: bir tag artık 32 bit değil
128 bit veriyi etiketliyor, yani tag'in maliyeti dört kat fazla veriye
yayılıyor.

Bu, blok boyutunu büyütmenin ilk faydası. İkincisi Bölüm 69.1'deki
spatial locality: büyük blok, komşu verileri de getiriyor.

Ama sınırsız büyütülemez. Blok büyüdükçe aynı toplam boyutta daha az
satır kalır, satır sayısı azalınca çakışma (conflict miss) olasılığı
artar — 70.3'teki sekizinci erişim gibi. Bu ödünleşimin ölçülmesi,
Bölüm 69.3'te sözü edilen benchmark analizlerinin işidir.

---

**Bölüm 70 kaynak notu**

- **70.1** — `lecture13.pdf` s.12. Tanım, mod formülü ve iki adres
  grubu örneği slayttadır. Mod işleminin alt bitleri almak demek
  olduğu yorumu bu kitabın eklemesidir.
- **70.2** — s.13. Tag ve valid tanımları slayttadır. Adres
  bölümlenmesi şeması ve `hit = valid AND tag eşleşmesi` formülü bu
  kitabın düzenlemesidir.
- **70.3** — s.14-16 (görsel olarak okundu). Dokuz erişimlik iz ve
  önbellek durum tabloları slayttadır. **İz bu kitapta adım adım
  simüle edilmiştir.** Slaydın sol sütunundaki son iki etiketin
  (`10010 hit`, `10000 miss`) yanlış olduğu, slaydın kendi tablosu ve
  tablo altı açıklamasıyla çeliştiği bu kitapta saptanmıştır. Hit
  oranı ve conflict miss adlandırması bu kitabın eklemesidir.
- **70.4** — s.17-18. Her iki hesap da slayttadır ve **bu kitapta
  bağımsız olarak yeniden yapılmıştır**; bütün ara değerler ve
  toplamlar tutuyor. Ek yük yüzdeleri, iki örneğin karşılaştırması ve
  blok boyutu ödünleşimi bu kitabın eklemesidir. "16 kB için 22 kB
  SRAM" vurgusu **hocanın sözlü anlatımından**.
- **Kod durumu:** Depoda kod **yok** (—).

---
