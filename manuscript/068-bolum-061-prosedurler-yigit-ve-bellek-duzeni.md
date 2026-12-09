# Bölüm 61 — Prosedürler, Yığıt ve Bellek Düzeni

Bölüm 59 ve 19 tek parça programlar üzerineydi. Gerçek yazılım
fonksiyonlardan oluşur ve bu, ISA'ya iki yeni gereklilik getirir:
**nereden çağrıldığını hatırlamak** ve **yazmaçları paylaşmak.**

## 61.1 Prosedür nedir, ISA'da karşılığı ne

Slaydın tanımı: bir prosedür, kendisine girdi olarak aktarılan
verileri alır, üzerlerinde işlem yapar ve sonucu, çağıran üst
modülün erişebileceği belirli bir alana kaydeder.

RISC-V'de bunun karşılığı üç parça:

- **`x10`–`x17` (`a0`–`a7`)** — sekiz yazmaç prosedür parametreleri
  için ayrılmıştır.
- **`x1` (`ra`)** — prosedürün çağrıldığı andaki buyruk adresini
  tutar.
- **`jal` ve `jalr`** — RV32I'daki iki prosedür buyruğu.

Çalışma biçimi:

- **`jal`** (jump and link) — PC'ye prosedürün adresini atar **ve**
  çağrının yapıldığı adresi `ra`'ya kaydeder.
- **`jalr`** (jump and link register) — çağrılan prosedür (callee)
  bittiğinde PC'ye dönüş adresini atar.

Bölüm 60.3'teki tabloyla birleştirince tablo tamamlanıyor:
`ret` sözde-buyruğu aslında `jalr x0, 0(x1)`'dir — yani "`ra`'daki
adrese git, ama yeni bir dönüş adresi kaydetme". Kaydetmemesinin
sebebi `x0`'a yazmasıdır ve `x0` yazılamaz (Bölüm 60.2).

## 61.2 Sekiz yazmaç yetmezse: yığıt

Slaydın sorduğu soru pratik: sekiz parametre yazmacı yetmezse ne
olacak?

Kritik kısıt şu: prosedür işini bitirip dönüş adresine geri
döndüğünde, **çağıranın (caller) durumu (state) eski hâline gelmiş
olmalıdır.** Prosedür kendi hesabı için başka yazmaçları kullandıysa,
onların eski değerlerini bir yere saklayıp geri koyması gerekir.

O yer **yığıttır (stack)**. Slaydın verdiği kurallar:

- `x2` (`sp` — stack pointer) yığıt adresini tutar.
- Yazmacı saklamak **push**, geri okumak **pop** işlemidir.
- Yığıt adresi yüksek bir değerden başlar (`0x7FFFFFF0`) ve her push
  işleminde **4 azaltılır.**

Yani yığıt bellekte **aşağı doğru büyür**. Bölüm 59.1'de `sp` için
"her fonksiyon çağrısında değeri azalır" denmişti; sebebi bu.

## 61.3 `leaf_example`: yığıtın adım adım kullanımı

Slayttaki örnek, Bölüm 59.4'teki `add.asm`'in prosedür hâli:

```c
int leaf_example (int g, int h, int i, int j)
{
  int f;
  f = (g + h) − (i + j);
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
    sub  x20, x5, x6    # f = x5 − x6

    addi x10, x20, 0    # f'i döndür (a0 = x20 + 0)

    lw   x20, 0(sp)     # x20'yi geri yükle
    lw   x6, 4(sp)      # x6'yı geri yükle
    lw   x5, 8(sp)      # x5'i geri yükle
    addi sp, sp, 12     # yığıttan 3 ögeyi sil

    jalr x0, 0(x1)      # çağırana geri dön
```

Yapı simetrik ve kalıp her prosedürde aynı:

1. **Prolog** — `sp`'yi azaltarak yer aç, kullanılacak yazmaçları sakla
2. **Gövde** — asıl hesap
3. **Dönüş değeri** — sonucu `a0`'a koy
4. **Epilog** — yazmaçları geri yükle, `sp`'yi eski hâline getir
5. **Dönüş** — `jalr x0, 0(x1)`

Üç ayrıntı vurgulanmaya değer.

**Neden −12?** Üç yazmaç saklanıyor, her biri 4 bayt. `sp` önce 12
azaltılıyor, sonra `0(sp)`, `4(sp)`, `8(sp)` konumlarına yazılıyor.
Sonda tam olarak aynı miktar geri ekleniyor — yığıt dengesi bozulmuyor.

**Geri yükleme ters sırada.** Saklama `x5, x6, x20` sırasında,
yükleme `x20, x6, x5` sırasında. İşlevsel bir zorunluluk değil
(offsetler mutlak), ama yığıt mantığının (son giren ilk çıkar)
okunabilir ifadesi.

**`addi x10, x20, 0` bir `mv`'dir.** Bölüm 60.3'teki tabloda
`mv rd, rs` = `addi rd, rs, 0` diye geçiyordu. Slayt burada
sözde-buyruğu değil açık hâlini yazmış.

**`jalr x0, 0(x1)` bir `ret`'tir.** Aynı biçimde.

Bu iki satır, Bölüm 60.4'teki uyarının somut örneği: aynı kod, yazılış
tercihine göre `mv a0, s4` / `ret` ya da `addi x10, x20, 0` /
`jalr x0, 0(x1)` biçiminde görünebilir. İkisi de aynı makine kodu.

### `t` ve `s` ayrımı burada anlam kazanıyor

Bölüm 59.1'de `t` yazmaçlarının fonksiyon çağrılarından sonra
korunmadığı, `s` yazmaçlarının korunduğu söylenmişti. Bu örnek
sözleşmenin nasıl uygulandığını gösteriyor: prosedür `x5`, `x6` ve
`x20`'yi kullanacak, o yüzden üçünü de yığıta saklıyor ve çıkarken
geri koyuyor. Çağıran, bu yazmaçların değişmediğini varsayabilir.

Sözleşme olmasaydı her çağrı, çağıranın **bütün** yazmaçlarını
saklamasını gerektirirdi. `t`/`s` ayrımı, bu yükü iki taraf arasında
paylaştırıyor.

## 61.4 `procedure.asm`: kodla yorumun uyuşmadığı bir örnek

Deponun `week8/procedure.asm` dosyası, slayttaki ikinci prosedür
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
    addi s1, s0, 0      # sayacı ilkle
    addi s2, s0, 0      # toplamı ilkle
loop:
    add  s2, s2, a0     # girdi sayısını toplama ekle
    addi s1, s1, 1      # sayacı artır
    blt  s1, a1, loop   # sayaç < a1 ise döngüye dön
    add  a0, s2, x0     # sonucu a0'a koy
    jr   ra
```

Koşturuldu:

```
[39 buyruk yürütüldü, ecall ile durdu]
ra(x1)=12   s1(x9)=10   a0(x10)=50   a1(x11)=10   s2(x18)=50
```

Sonuç **50**.

> **Kodla yorum uyuşmuyor.** Dosyanın başlık yorumu şunu iddia
> ediyor: *"iki girdi argümanı alır ve **birinci argümandan ikinci
> argümana kadar bütün sayıların toplamını** a0'da döndürür."*
>
> 5'ten 10'a kadar sayıların toplamı `5+6+7+8+9+10 = 45`'tir.
> Program **50** döndürüyor.
>
> Sebep, döngü gövdesindeki satır: `add s2, s2, a0`. Bu, her turda
> **sabit `a0` değerini** (5) topluyor, artan sayacı değil. Döngü 10
> kez döndüğü için sonuç `5 × 10 = 50`.
>
> Başlıktaki işi yapması için gövdenin `add s2, s2, s1` olması ve
> sayacın `a0`'dan başlatılması gerekirdi.

Dikkat çekici olan, **satır içi yorumların doğru olması**:
`# Add the input number to the sum` — gerçekten girdi sayısını
ekliyor. Yanlış olan yalnızca üç satırlık başlık. Slayttaki sürümde
o başlık zaten yok; başlık depoya eklenirken yazılmış ve kodun
yaptığıyla örtüşmemiş.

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

Bu kitabın RV32I yorumlayıcısında bütün yazmaçlar sıfırdan başladığı
için program doğru çalışıyor. Gerçek bir sistemde `s0` çağıranın
bıraktığı herhangi bir değeri taşıyabilir ve sonuç tahmin edilemez
olurdu. Ayrıca `s0` bir **korunmalı (saved)** yazmaçtır; prosedür onu
yığıta saklamadan okuyor — 61.3'teki sözleşmeye de aykırı.

Bu bulgu, kitabın Bölüm 50.4 ve 59.5'teki bulgularıyla aynı aileden:
kaynak materyaldeki kod her zaman yorumunun söylediğini yapmıyor.

## 61.5 Bellek düzeni

Prosedürler yığıtı kullanıyorsa, yığıtın bellekte nerede durduğunu
bilmek gerekiyor. Slayt belleği dört bölgeye ayırıyor:

| Bölge | İçerik |
|-------|--------|
| **Text** | Çalıştırılabilir, salt-okunur ikili veri ve buyruklar. Yalnızca okunacağı için gömülü sistemlerde genelde ROM'a yüklenir. |
| **Static Data** | Sabitler ve boyutu değişmeyen parametreler (initialized static variables). Sabit uzunluktaki dizi değişkenleri de burada. |
| **Dynamic Data (Heap)** | Dinamik bellek ayırma, bağlı liste gibi yapılar — `malloc`, `calloc`, `realloc`, `free`. |
| **Stack** | Prosedür çağrılarının kullandığı alan. |

Slaydın uyarısı: program çalıştıkça **stack ve heap birbirine doğru
yaklaşır.** "Stack overflow" gibi hataları önlemek için program
kodlanırken ya da mimari kurulurken stack ve heap kapasiteleri
dikkate alınmalıdır.

Bu, 61.2'deki "yığıt aşağı doğru büyür" kuralının nedeni: heap
yukarı, stack aşağı büyür ve aradaki boşluk ikisi tarafından
paylaşılır. Sabit bir sınır koymak yerine ikisini karşılıklı
büyütmek, belleği daha esnek kullanmayı sağlar.

Bölüm 59.4'teki `test1.asm` bu düzenin bir izini taşıyor:
`lui s2, 0x1000` ile `0x1000000` adresi kuruluyor ve veri oraya
yazılıyor — yani text bölgesinden uzakta, veri için ayrılmış bir
alana.

## 61.6 Hangi buyruklar ne sıklıkta kullanılıyor?

Slaytlardan biri, SPEC CPU2006 ölçütlerinde yürütülen RISC-V
buyruklarının sınıflara göre dağılımını veriyor
(Hennessy-Patterson, Şekil 2.48):

| Buyruk sınıfı | Örnekler | Tamsayı | Kayan nokta |
|---------------|----------|---------|-------------|
| Arithmetic | `add`, `sub`, `addi` | %16 | %48 |
| Data transfer | `lw`, `sw`, `lh`, `sh`, `lb`, `sb`, `lui` | **%35** | %36 |
| Logical | `and`, `or`, `xor`, `sll`, `srl`, `sra` | %12 | %4 |
| Branch | `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` | **%34** | %8 |
| Jump | `jal`, `jalr` | %2 | %0 |

Bu tablo kitabın geri kalanı için yön veriyor.

**Veri transferi ve dallanma, tamsayı programlarının %69'unu
oluşturuyor.** Yani bir işlemcinin başarımını belirleyen şey ağırlıkla
aritmetik değil, **bellek erişimi ve dallanma.** Bölüm 63'te
tasarlanacak yedi buyruğun (`lw`, `sw`, `add`, `sub`, `and`, `or`,
`beq`) neden tam olarak bu ikisini kapsadığı buradan anlaşılıyor:
en sık yürütülen iki sınıfın temsilcileri seçilmiş.

Aynı tablo Bölüm 68–71'in da gerekçesi. Buyrukların üçte biri belleğe
gidiyorsa, bellek gecikmesi toplam sürede büyük bir pay tutar — ve
Bölüm 47.10'daki Amdahl mantığıyla, iyileştirilmeye değer yer orasıdır.
Önbellek (Bölüm 68-70) bu yüzden var.

Kayan nokta sütunu da farklı bir hikâye anlatıyor: orada aritmetik
%48'e çıkıyor, dallanma %8'e düşüyor. Farklı iş yükü, farklı darboğaz.

### İleri okumalar

Slayt, bu bölümün kapsamadığı konular için Hennessy-Patterson
RISC-V Edition 2. baskıya yönlendiriyor: iç içe prosedürler (s. 108),
global pointer (s. 110), frame pointer (s. 110), geniş immediate ve
adresler için adresleme (s. 120), adresleme modu özeti (s. 125),
RISC-V sisteminin geri kalanı ve özel buyruklar (s. 486). Ayrıca
Harris & Harris'in 6. bölümü.

---

**Bölüm 61 kaynak notu**

- **61.1** — `lecture08.pdf` s.18. Prosedür tanımı, ayrılmış
  yazmaçlar ve `jal`/`jalr` açıklaması slayttadır. `ret` ile
  bağlantı Bölüm 60.3'ten gelir.
- **61.2** — s.20. Yığıt kuralları, `0x7FFFFFF0` başlangıç adresi ve
  push başına −4 slayttadır.
- **61.3** — s.21. Kod ve yorumları slayttan birebir alınmıştır.
  Prolog/gövde/epilog ayrımı, "−12 neden", ters sıra ve
  `addi`/`jalr`'ın sözde-buyruk karşılıkları bu kitabın eklemesidir.
- **61.4** — s.19 (görsel olarak okundu) ve `week8/procedure.asm`.
  Program bu ortamda koşturuldu; 50 sonucu ve 39 buyrukluk yürütme
  doğrulandı. **Başlık yorumu ile kodun uyuşmaması ve `s0`'ın
  ilklenmemiş olması bu kitapta saptanmıştır**; slaytta bu başlık
  yorumu yoktur, yalnızca depodaki dosyada vardır.
- **61.5** — s.23. Dört bölge ve stack/heap uyarısı slayttadır.
- **61.6** — s.24 (görsel olarak okundu). Tablo
  Hennessy-Patterson Şekil 43.48'dir. %69 hesabı ve Bölüm 63 / Bölüm 68–71
  ile bağlantılar bu kitabın eklemesidir. İleri okuma listesi s.25'te.
- **Kapsam notu.** Ders 16'nın video özeti bu slaytları
  ayrıntılandırmamıştır; bölüm büyük ölçüde **slaytlardan ve depodaki
  koddan** kurulmuştur.
- **Kod durumu:** `week8/procedure.asm` ✔ (assemble oluyor ve
  koşuyor), ancak başlık yorumu kodun yaptığı işi yanlış tarif ediyor
  — bkz. 20.4.

---
