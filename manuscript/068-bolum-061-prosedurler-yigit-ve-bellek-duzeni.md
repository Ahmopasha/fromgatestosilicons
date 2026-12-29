# Bölüm 61 — Prosedürler, Yığıt ve Bellek Düzeni

Bölüm 59 ve 60 tek parça programlar üzerineydi. Gerçek yazılım
fonksiyonlardan oluşur ve bu, iki yeni gereklilik getirir:
**nereden çağrıldığını hatırlamak** ve **yazmaçları paylaşmak.**
İlki için ISA'da buyruk desteği vardır; ikincisini çağrı sözleşmesi
düzenler.

## 61.1 Prosedür nedir, ISA'da karşılığı ne

Slaydın tanımı: bir prosedür, kendisine girdi olarak aktarılan
verileri alır, üzerlerinde işlem yapar ve sonucu, çağıran üst
modülün erişebileceği belirli bir alana kaydeder.

RISC-V'te bunun karşılığı üç parça. Yazmaçların bu rolleri donanımın
değil, çağrı sözleşmesinin (ABI) belirlediği kurallardır:

- **`x10`–`x17` (`a0`–`a7`)** — sekiz yazmaç prosedür parametreleri
  için ayrılmıştır (`a0` ve `a1` dönüş değerini de taşır).
- **`x1` (`ra`)** — dönüş adresini, yani çağrıyı yapan buyruktan hemen
  sonraki buyruğun adresini (PC+4) tutar.
- **`jal` ve `jalr`** — RV32I'da prosedür çağrısı ve dönüşünde
  kullanılan iki atlama buyruğu.

Çalışma biçimi:

- **`jal`** (jump and link) — PC'ye prosedürün adresini atar **ve**
  dönüş adresini (PC+4) hedef yazmaca kaydeder; prosedür çağrısında
  hedef yazmaç olarak sözleşme gereği `ra` seçilir.
- **`jalr`** (jump and link register) — PC'ye yazmaç + offsetle
  hesaplanan adresi atar ve PC+4'ü hedef yazmaca yazar; prosedürden
  dönüşte hedef yazmaç olarak `x0` seçilir, böylece yeni bir dönüş
  adresi kaydedilmez.

Bölüm 60.3'teki sözde-buyruk tablosuyla birleştirince resim tamamlanıyor:
`ret` sözde-buyruğu aslında `jalr x0, 0(x1)`'dir — yani "`ra`'daki
adrese git, ama yeni bir dönüş adresi kaydetme". Kaydetmemesinin
sebebi, hedef yazmacın `x0` olmasıdır: `x0`'a yazılan değer yok sayılır
(Bölüm 60.2).

## 61.2 Sekiz yazmaç yetmezse: yığıt

Slaydın sorduğu soru pratik: sekiz parametre yazmacı yetmezse ne
olacak? Sekiz yazmaca sığmayan parametreler yığıt üzerinden aktarılır.
Yığıtın ikinci kullanımı, prosedürün değiştireceği yazmaçların eski
değerlerini saklamaktır; aşağıdaki örnek bunu gösterir.

Kritik kısıt şu: prosedür işini bitirip dönüş adresine geri
döndüğünde, **sözleşmenin korunmasını istediği yazmaçlar (`sp`,
`s0`–`s11`) çağıranın (caller) bıraktığı değerleri taşımalıdır.**
Prosedür kendi hesabı için `s` yazmaçlarını kullandıysa, onların eski
değerlerini bir yere saklayıp geri koyması gerekir.

O yer **yığıttır (stack)**. Slaydın verdiği kurallar:

- `x2` (`sp` — stack pointer) yığıt adresini tutar.
- Yazmacı saklamak **push**, geri okumak **pop** işlemidir. RV32I'da
  ayrı push ve pop buyruğu yoktur; işlem `addi` ile `sw`/`lw`
  kullanılarak yapılır ve toplam yer genellikle tek bir `addi` ile
  ayrılır.
- Yığıt adresi yüksek bir değerden başlar (slayttaki örnekte
  `0x7FFFFFF0`; gerçek değer sistemin bellek haritasına bağlıdır) ve
  saklanan her 32 bitlik yazmaç için **4 bayt azaltılır.**

Yani yığıt bellekte **aşağı doğru büyür**. Bölüm 59.1'de `sp` için
söylenen "her fonksiyon çağrısında değeri azalır" ifadesi, prosedür
yığıtta yer ayırdığında geçerlidir.

## 61.3 `leaf_example`: yığıtın adım adım kullanımı

Slayttaki örnek, Bölüm 59.4'teki `add.asm`'in prosedür hâli. Aslı Patterson ve
Hennessy'nin *Computer Organization and Design RISC-V Edition* kitabındadır
(2.8); slayt onu 64 bitlik yazmaçlardan 32 bitliklere uyarlamış, ama kaynağını
yazmamıştır:

```c
int leaf_example (int g, int h, int i, int j)
{
  int f;
  f = (g + h) - (i + j);
  return f;
}
// g,h,i,j → x10-x13     f → x20
```

```asm
leaf_example:
    addi sp, sp, -12    # yığıtta 3 öge için yer aç
    sw   x5, 8(sp)      # x5'i sakla
    sw   x6, 4(sp)      # x6'yı sakla
    sw   x20, 0(sp)     # x20'yi sakla

    add  x5, x10, x11   # x5 = g + h
    add  x6, x12, x13   # x6 = i + j
    sub  x20, x5, x6    # f = x5 - x6

    addi x10, x20, 0    # f'i döndür (a0 = x20 + 0)

    lw   x20, 0(sp)     # x20'yi geri yükle
    lw   x6, 4(sp)      # x6'yı geri yükle
    lw   x5, 8(sp)      # x5'i geri yükle
    addi sp, sp, 12     # yığıttan 3 ögeyi sil

    jalr x0, 0(x1)      # çağırana geri dön
```

Yapı simetriktir ve yığıt kullanan prosedürlerde kalıp genellikle
şöyledir:

1. **Prolog** — `sp`'yi azaltarak yer aç, korunması gereken yazmaçları
   (kullanılacak `s` yazmaçları, gerekiyorsa `ra`) sakla
2. **Gövde** — asıl hesap
3. **Dönüş değeri** — sonucu `a0`'a koy
4. **Epilog** — yazmaçları geri yükle, `sp`'yi eski hâline getir
5. **Dönüş** — `jalr x0, 0(x1)`

Bu örnek başka prosedür çağırmayan bir yaprak (leaf) prosedürdür;
saklanacak yazmaç ve yığıtta tutulacak yerel veri yoksa prolog ve
epiloga gerek kalmaz, başka prosedür çağıran bir prosedür ise `ra`'yı da
yığıta saklamalıdır.

Dört ayrıntı vurgulanmaya değer.

**Neden −12?** Üç yazmaç saklanıyor, her biri 4 bayt. `sp` önce 12
azaltılıyor, sonra `0(sp)`, `4(sp)`, `8(sp)` konumlarına yazılıyor.
Sonda tam olarak aynı miktar geri ekleniyor — yığıt dengesi bozulmuyor.
Bu örnek sadelik için yalnızca gereken 12 baytı ayırıyor. Standart
RISC-V çağrı sözleşmesi `sp`'nin 16 bayta hizalı kalmasını ister;
sözleşmeye tam uyan bir kod, 12 baytlık bu gereksinim için 16 bayt
ayırırdı.

**Geri yükleme ters sırada.** Saklama `x5, x6, x20` sırasında,
yükleme `x20, x6, x5` sırasında. İşlevsel bir zorunluluk değil
(her yazmacın `sp`'ye göre sabit bir offseti var ve `sp` bu arada
değişmiyor), ama yığıt mantığının (son giren ilk çıkar) okunabilir
ifadesi.

**`addi x10, x20, 0` bir `mv`'dir.** Bölüm 60.3'teki tabloda
`mv rd, rs` = `addi rd, rs, 0` diye geçiyordu. Slayt burada
sözde-buyruğu değil açık hâlini yazmış.

**`jalr x0, 0(x1)` bir `ret`'tir.** Aynı biçimde.

Bu iki satır, Bölüm 60.4'teki uyarının somut örneği: aynı kod, yazılış
tercihine göre `mv a0, s4` / `ret` ya da `addi x10, x20, 0` /
`jalr x0, 0(x1)` biçiminde görünebilir. İkisi de aynı makine kodu.

### `t` ve `s` ayrımı burada anlam kazanıyor

Bölüm 59.1'de `t` yazmaçlarının fonksiyon çağrılarından sonra
korunmadığı, `s` yazmaçlarının korunduğu söylenmişti. Bu örnek üç
yazmacı da saklayarak sözleşmenin gerektirdiğinden fazlasını yapıyor.
Sözleşmeye göre yalnızca `x20` (`s4`) saklanmak zorundadır; `x5` ve
`x6` (`t0`, `t1`) geçicidir, saklanmaları gerekmez ve çağıran bunların
korunduğunu varsayamaz. Örnek, yığıt kullanımını göstermek için üçünü
de saklıyor. Örneğin alındığı kitap da aynı düzeltmeyi yapar: `x5` ve `x6` için
yazılan iki saklama ve iki yükleme buyruğu koddan çıkarılabilir.

Sözleşme olmasaydı çağıran, çağrıdan sonra gereksindiği **bütün**
yazmaçları kendisi saklamak zorunda kalırdı. `t`/`s` ayrımı, bu yükü
iki taraf arasında paylaştırıyor.

## 61.4 `procedure.asm`: kodla yorumun uyuşmadığı bir örnek

Deponun `assembly/week8/procedure.asm` dosyası, slayttaki ikinci prosedür
örneğinin (`add_numbers`) çalıştırılabilir hâli. Program `a0 = 5` ve
`a1 = 10` ile bir prosedür çağırıyor.

```asm
_start:
    addi a0, x0, 5
    addi a1, x0, 10
    jal  ra, add_numbers
    li   a7, 10
    ecall

add_numbers:
    # Initialize a counter variable
    addi s1, s0, 0      # sayacı ilkle
    # Initialize a sum variable
    addi s2, s0, 0      # toplamı ilkle
loop:
    # Add the input number to the sum
    add  s2, s2, a0     # girdi sayısını toplama ekle
    # Increment the counter
    addi s1, s1, 1      # sayacı artır
    # If the counter is less than the second input number, jump to the loop label
    blt  s1, a1, loop   # sayaç < a1 ise döngüye dön
    # Set the output number to the sum
    add  a0, s2, x0     # sonucu a0'a koy
    # Return from the procedure
    jr   ra
```

Program Ek G.2'deki yorumlayıcıda yürütüldüğünde (`_start` 0 adresindeyken
ve bütün yazmaçlar sıfırdan başlarken) `ecall` dahil 39 buyruk işlenir ve
program `ecall` ile durur. Yazmaç değerleri:

```
ra(x1)=12   s1(x9)=10   a0(x10)=50   a1(x11)=10   s2(x18)=50
```

Sonuç **50**.

> **Kodla yorum uyuşmuyor.** Dosyanın, yukarıdaki blokta gösterilmeyen
> üç satırlık başlık yorumu şunu iddia ediyor: *"iki girdi argümanı alır ve **birinci argümandan ikinci
> argümana kadar bütün sayıların toplamını** a0'da döndürür."*
>
> 5'ten 10'a kadar sayıların toplamı `5+6+7+8+9+10 = 45`'tir.
> Program **50** döndürüyor.
>
> Sebep, döngü gövdesindeki satır: `add s2, s2, a0`. Bu, her turda
> **sabit `a0` değerini** (5) topluyor, artan sayacı değil. Döngü 10
> kez döndüğü için sonuç `5 × 10 = 50`.
>
> Başlıktaki işi yapması için gövdenin `add s2, s2, s1` olması, sayacın
> `a0`'dan başlatılması ve döngü koşulunun üst sınırı da kapsaması
> (`blt s1, a1, loop` yerine `bge a1, s1, loop`) gerekirdi. Bu üç
> değişiklikle sonuç `5+6+7+8+9+10 = 45` olur; `blt` kalsaydı 10
> eklenmez, sonuç 35 çıkardı. (İki sonuç da programın değiştirilmiş
> kopyaları yürütülerek denetlendi.)

Dikkat çekici olan, **satır içi yorumların doğru olması**:
`# girdi sayısını toplama ekle` (özgünü:
`# Add the input number to the sum`) — gerçekten girdi sayısını
ekliyor. Yorumlar arasında kodla uyuşmayan yalnızca üç satırlık
başlık. Slayttaki sürümde
bu başlık yok; yalnızca depodaki dosyada bulunuyor.

### İkinci bir sorun: `s0` ilklenmemiş

```asm
addi s1, s0, 0      # s1 = s0 + 0
addi s2, s0, 0      # s2 = s0 + 0
```

Niyet, sayacı ve toplamı sıfırlamak. Ama `s0` programın hiçbir
yerinde ilklenmiyor. Doğrusu `x0` kullanmak olurdu:

```asm
addi s1, x0, 0
addi s2, x0, 0
```

Bu değişiklik yalnızca mevcut davranışı belirli hâle getirir (sonuç yine
50); başlıktaki toplam için sayaç, yukarıda belirtildiği gibi `a0`'dan
ilklenmelidir (`addi s1, a0, 0`).

Yazmaçların sıfırdan başladığı bir benzetim ortamında bu eksiklik
sonucu etkilemez. Gerçek bir sistemde `s0` çağıranın
bıraktığı herhangi bir değeri taşıyabilir ve sonuç tahmin edilemez
olurdu: yorumlayıcıda `s0` 1.000 ile başlatıldığında aynı program 50
yerine 1.005 döndürdü. `s0`'ı okumak tek başına sözleşmeyi bozmaz; buradaki sorun
yalnızca değerinin belirsiz olmasıdır. Sözleşmeye aykırı olan nokta
başkadır: prosedür, **korunmalı (saved)** `s1` ve `s2` yazmaçlarını
yığıta saklamadan değiştiriyor. Bunların ya prolog ve epilogda saklanıp
geri yüklenmesi ya da yerlerine `t0` ve `t1` kullanılması gerekirdi.

Başlık yorumuyla kodun uyuşmaması, kitabın Bölüm 50.4 ve 59.5'teki
bulgularıyla aynı aileden: kaynak materyaldeki kod her zaman yorumunun söylediğini yapmıyor.

## 61.5 Bellek düzeni

Prosedürler yığıtı kullanıyorsa, yığıtın bellekte nerede durduğunu
bilmek gerekiyor. Slayt belleği dört bölgeye ayırıyor:

| Bölge | İçerik |
|-------|--------|
| **Text** | Çalıştırılabilir, salt-okunur ikili veri ve buyruklar. Yalnızca okunacağı için gömülü sistemlerde genelde ROM'a yüklenir. |
| **Static Data** | Sabitler ile program boyunca var olan global ve `static` değişkenler (ilk değer verilmiş ya da verilmemiş); global ya da `static` diziler de buradadır. Yerel diziler yığıtta durur. |
| **Dynamic Data (Heap)** | Dinamik bellek ayırma, bağlı liste gibi yapılar — `malloc`, `calloc`, `realloc`, `free`. |
| **Stack** | Prosedür çağrılarının kullandığı alan. |

Tipik yerleşimde düşük adresten yükseğe doğru Text, Static Data ve Heap
sıralanır; Stack ise yüksek adreslerden başlayıp Heap'e doğru büyür.

Slaydın uyarısı: **stack ve heap büyüdükçe birbirine doğru
yaklaşır.** "Stack overflow" gibi hataları önlemek için program
kodlanırken ya da mimari kurulurken stack ve heap kapasiteleri
dikkate alınmalıdır.

Bu düzen, 61.2'deki yığıtın aşağı büyümesi sözleşmesinin yararını
gösterir: heap yukarı, stack aşağı büyür ve aradaki boşluk ikisi tarafından
paylaşılır. Sabit bir sınır koymak yerine ikisini karşılıklı
büyütmek, belleği daha esnek kullanmayı sağlar.

## 61.6 Hangi buyruklar ne sıklıkta kullanılıyor?

Slaytlardan biri, SPEC CPU2006 ölçütlerinde yürütülen RISC-V
buyruklarının sınıflara göre dağılımını veriyor
(Patterson ve Hennessy, *Computer Organization and Design RISC-V
Edition*, 2. baskı, Şekil 2.48):

| Buyruk sınıfı | Örnekler | Tamsayı | Kayan nokta |
|---------------|----------|---------|-------------|
| Arithmetic | `add`, `sub`, `addi` | %16 | %48 |
| Data transfer | `lw`, `sw`, `lh`, `sh`, `lb`, `sb`, `lui` | **%35** | %36 |
| Logical | `and`, `or`, `xor`, `sll`, `srl`, `sra` | %12 | %4 |
| Branch | `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` | **%34** | %8 |
| Jump | `jal`, `jalr` | %2 | %0 |

Değerler kaynaktaki gibidir; sütun toplamları (tamsayı %99, kayan nokta
%96), olasılıkla yuvarlama ve listelenmeyen sınıflar nedeniyle, %100
etmez.

> **Dallanma payı başka kaynaklarda yarısı kadardır.** Oğuz Ergin'in
> *Bilgisayar Mimarisi* dersi, SPECint2006'da yürütülen buyrukların
> %17'sinin dallanma olduğunu yazıyor ("Boru Hattı Sorunları" sunumu,
> s. 24). Onur Mutlu'nun *Digital Design and Computer Architecture* dersi
> (Bahar 2026, Ders 15b, s. 12) program akışını değiştiren buyrukların
> hepsi için %15–25 veriyor. x86 işlemcide yapılan bir ölçümde de on iki
> SPEC CPU2006 tamsayı programının ortalaması yaklaşık %18'dir
> (Phansalkar, Joshi ve John, ISCA 2007, Tablo 1). Tablodaki %34'ün neden
> bunların iki katı olduğu belirlenemedi. Tablo kaynağındaki gibi
> bırakıldı, ama bu satır ihtiyatla okunmalıdır. Sonucu en çok değişen
> hesaplar (Bölüm 67.4 ve 67.6) %17 ile de verilmiştir; tabloya dayanan
> öteki hesaplar tablodaki değeri kullanır.

Bu tablo kitabın geri kalanı için yön veriyor.

**Tabloya göre SPEC CPU2006 tamsayı programlarında yürütülen buyrukların
%69'u veri transferi ve dallanma sınıfındandır.** Dallanma payı %17 alınır
ve veri transferininki değişmezse bu toplam %52 olur. Bu iki sınıf sık yürütüldüğü için, buyruk
başına maliyetleri yüksek olduğunda toplam süreyi güçlü biçimde etkiler;
sıklık tek başına süreyi vermez, her sınıfın CPI değeri de gerekir.
Bölüm 63'te tasarlanacak yedi buyruk, veri transferi (`lw`, `sw`),
aritmetik-mantık (`add`, `sub`, `and`, `or`) ve dallanma (`beq`)
sınıflarından temsilciler içerir; en sık yürütülen iki sınıf da bunların
arasındadır.

Aynı tablo Bölüm 68–71'in de gerekçesi. Yürütülen buyrukların yaklaşık
üçte biri veri transferidir (bu sınıftaki `lui` belleğe erişmez). Bellek
işlemciden yavaş olduğu ve sık erişildiği için bellek gecikmesi toplam
sürede büyük pay tutabilir; Bölüm 47.10'daki Amdahl mantığıyla, önbellek
(Bölüm 68–71) bu yüzden önemlidir.

Kayan nokta sütunu da farklı bir hikâye anlatıyor: orada aritmetik
%48'e çıkıyor, dallanma %8'e düşüyor. Farklı iş yükü, farklı buyruk
dağılımı.

### İleri okumalar

Slayt, bu bölümün kapsamadığı konular için Patterson ve
Hennessy'nin aynı kitabına yönlendiriyor: iç içe prosedürler (s. 108),
global pointer (s. 110), frame pointer (s. 110), geniş immediate ve
adresler için adresleme (s. 120), adresleme modu özeti (s. 125),
RISC-V sisteminin geri kalanı ve özel buyruklar (s. 486). Ayrıca
Harris & Harris'in *Digital Design and Computer Architecture: RISC-V
Edition* kitabının 6. bölümü.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 16. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture08.pdf ders notundan, kod aynı deponun assembly/week8 klasöründendir. 61.6'daki dallanma payı notu ve 61.3'teki kaynak bilgisi bu kitabın eklemesidir.*
