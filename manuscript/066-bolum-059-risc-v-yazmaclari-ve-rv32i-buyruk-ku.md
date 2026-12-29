# Bölüm 59 — RISC-V Yazmaçları ve RV32I Buyruk Kümesi

Bölüm 58 bir buyruğun 32 bite nasıl paketlendiğini gösterdi. Bu bölüm
sözleşmenin geri kalanını tamamlıyor: **hangi yazmaçlar var, ne işe
yararlar ve toplamda kaç buyruk var.**

## 59.1 Yazmaç adları: ABI sözleşmesi

RV32I'da 32 tamsayı yazmacı var (`x0`–`x31`). `x0` sıfıra sabitlenmiştir;
kalan 31'i genel amaçlıdır ve buyrukların sonucu açısından birbirinin
aynıdır. Ama derleyiciler ve işletim sistemleri bunlara **rol** atamış; bu roller ISA'nın değil, ABI'nın (Application
Binary Interface) parçası.

Slayttaki tablo (numaralar ile `gp` ve `tp` satırları buraya eklenmiştir):

| Yazmaç | Numara | Kullanım |
|--------|--------|----------|
| `zero` | `x0` | Her zaman 0 tutar |
| `ra` | `x1` | Dönüş adresini (return address) tutar |
| `sp` | `x2` | Yığıtın (stack) sınır adresini tutar |
| `gp` | `x3` | Global işaretçi |
| `tp` | `x4` | İş parçacığı işaretçisi |
| `t0`–`t6` | `x5`–`x7`, `x28`–`x31` | Geçici değerler; fonksiyon çağrılarından **sonra korunmaz** |
| `s0`–`s11` | `x8`–`x9`, `x18`–`x27` | Fonksiyon çağrılarından **sonra korunur** |
| `a0`–`a1` | `x10`–`x11` | Fonksiyonun ilk iki argümanı **veya** dönüş değerleri |
| `a2`–`a7` | `x12`–`x17` | Üçüncü–sekizinci argümanlar (fazlası yığıtla geçirilir) |

Üç ayrıntı vurgulanmaya değer.

**`x0` her zaman sıfırdır.** Yazılamaz; yazma denemesi sessizce yok
sayılır. İlk bakışta bir yazmaç israfı gibi görünür ama tersine, çok
sayıda sözde-buyruğun temelidir. Bölüm 60'ta görüleceği gibi `li a7, 10`
aslında `addi a7, zero, 10`, `j label` aslında `jal zero, label`.
İlkinde `x0` sabit sıfır kaynağıdır; ikincisinde dönüş adresinin yazılıp
atıldığı hedeftir. `x0` olmasaydı bu işler ya ayrı buyruklar ya da
fazladan buyruk ve yazmaç gerektirirdi.

**`t` ve `s` ayrımı bir sözleşmedir, donanım kuralı değil.**
Buyrukların sonucu açısından donanım `t0` ile `s0` arasında fark görmez.
Fark, kimin korumakla yükümlü olduğunda: çağrıdan sonra bir `t`
yazmacındaki değere ihtiyaç varsa onu çağıran taraf (caller) saklar; bir
`s` yazmacını değiştirecek olan çağrılan taraf (callee) ise önce saklayıp
dönmeden geri yükler. `a0`–`a7` ve `ra` da `t` yazmaçları gibi çağrıdan
sonra korunmaz; `sp` ise `s` yazmaçları gibi korunur. Bölüm 61'de
`procedure.asm`'i incelerken bu sözleşmenin neden var olduğu
görülecek.

**`a0`–`a1` çift görevli.** Hem argüman taşırlar hem dönüş değeri.
Bir fonksiyon `a0` ile argüman alır, işini bitirince sonucu yine
`a0`'a yazar.

Slayttaki fonksiyon çağrısı örneği `ra` ve `sp`'nin rolünü
somutlaştırıyor (Python sözdizimiyle):

```python
def foo():
    x = 1
    bar()
    z = 2

def bar():
    y = 7
```

`bar` fonksiyonu içinde `y = 7` satırındayken, bu satır bittikten sonra
`foo` fonksiyonundaki `z = 2` satırından devam edilmesi gerekir.
**`ra`** o dönüş adresini tutar. **`sp`** yığıtın sınır adresini tutar.
Slayt, `sp`'nin her fonksiyon çağrısında azaldığını söyler; bu, yalnızca
yığıtta yer açan fonksiyonlar için geçerlidir. Yığıtta yere gereksinim
duyan fonksiyon girişte `sp`'yi azaltarak yer ayırır (yığıt bellekte
aşağı doğru büyür) ve dönmeden önce eski değerine getirir. Çağrı
buyruğunun kendisi `sp`'ye dokunmaz; yığıt kullanmayan fonksiyonlarda
`sp` değişmez.

## 59.2 RISC-V neden "modüler"

Slayt, David Patterson ve Andrew Waterman'ın *The RISC-V Reader: An Open
Architecture Atlas* kitabından bir bölüm aktararak RV32I'nın ne olduğunu
anlatıyor. Özeti:

RISC-V, önceki neredeyse bütün ISA'ların aksine **modülerdir**.
Merkezde **RV32I** adlı bir temel ISA vardır (64 bit için ayrı bir temel
küme, RV64I, tanımlıdır). RISC-V kitabına göre RV32I tek başına tam bir
yazılım yığınını çalıştırabilir ve temel küme
**dondurulmuştur**; amaç derleyici yazarlarına, işletim sistemi
geliştiricilerine ve assembly programcılarına sabit bir hedef vermektir
(belirtim sürümleri arasındaki sayım farkı için bkz. 59.3'teki not;
güncel belirtimde CSR buyrukları temel kümenin dışındadır).

Modülerlik, donanımın uygulamanın ihtiyacına göre dahil edip
etmeyeceği **isteğe bağlı standart uzantılardan** gelir. Bu sayede
çok küçük ve düşük enerjili gerçeklemeler mümkün olur — gömülü
uygulamalar için kritik bir özellik. Derleyiciye hangi uzantıların
bulunduğu bildirildiğinde, o donanımın desteklediği buyruklardan
yararlanan kod üretebilir. Tek harfli standart uzantılar isme harf olarak
eklenir (59.3'te anılan `Zicsr` ve `Zifencei` gibi çok harfli adlar da
vardır): örneğin **RV32IMFD**, zorunlu
temel kümeye (`I`) tamsayı çarpma ve bölme (`M`), tek hassasiyetli kayan nokta (`F`) ve
çift hassasiyetli kayan nokta (`D`) ekler.

Bu paragraf kitabın iki ayrı yerine bağlanıyor. **Yöntem ve Kaynaklar bölümündeki
deney** — aynı C kodunun `rv32i` ve `rv32imc` (`C`: 16 bitlik
sıkıştırılmış buyruklar) ile derlenmesi — tam
olarak "derleyiciye hangi uzantıların bulunduğunu bildirmek"tir.
**Bölüm 57.6'daki x86 karşılaştırması** ise "dondurulmuş temel küme"
fikrinin karşı kutbudur: x86'da yeni buyruklar geriye uyumluluk
korunarak hep aynı kümeye eklendi ve buyruk sayısı 40 yılda 17,5 kat
arttı; RISC-V'te ise zorunlu olan küçük temel kümedir, eklemeler isteğe
bağlı uzantılarda toplanır.

## 59.3 Slayttaki liste: 47 buyruk

Slaytlar, dersin dayandığı belirtim sürümündeki RV32I buyruklarını
kodlamalarıyla birlikte iki tabloda veriyor. Hoca videoda bunları kategorilere ayırıp sayıyor ve
toplamın 47 olduğunu gösteriyor. Sayım bu kitapta tablodan yeniden
yapıldı:

| Grup | Adet | Buyruklar |
|------|------|-----------|
| U — üst immediate | 2 | `lui`, `auipc` |
| J — atlama | 1 | `jal` |
| I — yazmaca atlama | 1 | `jalr` |
| B — dallanma | 6 | `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu` |
| I — yükleme | 5 | `lb`, `lh`, `lw`, `lbu`, `lhu` |
| S — saklama | 3 | `sb`, `sh`, `sw` |
| I — sabitli ALU | 6 | `addi`, `slti`, `sltiu`, `xori`, `ori`, `andi` |
| I — sabitli kaydırma | 3 | `slli`, `srli`, `srai` |
| R — yazmaçlı ALU | 10 | `add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and` |
| I — fence | 2 | `fence`, `fence.i`† |
| I — sistem | 2 | `ecall`, `ebreak` |
| I — CSR† | 6 | `csrrw`, `csrrs`, `csrrc`, `csrrwi`, `csrrsi`, `csrrci` |
| **Toplam** | **47** | |

† Slaytlardaki 47 sayısı belirtimin eski (2.0) sürümündeki sayımdır.
Güncel onaylı belirtimde (RV32I 2.1) `fence.i` Zifencei, altı CSR
(Control and Status Register, denetim ve durum yazmacı) buyruğu Zicsr uzantısına ayrılmıştır; RV32I'nın kendisi 40 buyruktur.

Buyruk tipine göre dağılım: slayttaki sayımda **I = 25 / 47**, güncel
sayımda **I = 18 / 40**; ikisinde de **R = 10, B = 6, S = 3, U = 2,
J = 1.**

I-type listedeki en kalabalık formattır; yüklemeler, sabitli aritmetik
ve `jalr` aynı alan düzenini paylaşır. Bölüm 58.3'te bu formatta
immediate alanı açmak için ikinci kaynak yazmaçtan feragat edildiği,
Bölüm 58.4'te de immediate alanının yazmaç adreslerini yerinden
oynatmadığı belirtilmişti.

Bir başka gözlem: slayt sayımındaki 47'nin 10'u fence, sistem ve CSR
buyrukları. Yani **hesaplama, veri hareketi ve denetim akışı işini yapan
buyruk sayısı 37** (güncel sayımda 40 eksi `fence`, `ecall`, `ebreak`).
Bölüm 63'te tasarlanacak yedi buyrukluk işlemci, bu 37'nin beşte
birinden azını kapsayacak; Bölüm 63'teki slaytın da belirttiği gibi
kalan buyruklar aşama aşama eklenir.

### Yükleme ve saklama buyrukları neden sekiz tane?

Bellekte her baytın kendi adresi vardır; yazmaç ise 32 bit, yani dört
bayttır. Sekiz yükleme ve saklama buyruğu, ikisi arasında kaç bayt
taşınacağını ve yazmaçta boş kalan bitlerin nasıl doldurulacağını belirler:

| Buyruk | Taşınan | Yazmacın üst bitleri |
|--------|---------|----------------------|
| `lw` | 4 bayt | boş bit kalmaz |
| `lh` | 2 bayt | işaret bitiyle doldurulur |
| `lhu` | 2 bayt | sıfırla doldurulur |
| `lb` | 1 bayt | işaret bitiyle doldurulur |
| `lbu` | 1 bayt | sıfırla doldurulur |
| `sw`, `sh`, `sb` | 4, 2, 1 bayt | yazmacın alt bitleri belleğe yazılır |

**Bayt sırası.** Dört baytlık bir değerin hangi baytı en küçük adrese yazılır?
En düşük anlamlı bayt en küçük adresteyse düzen **little-endian**, en yüksek
anlamlı bayt oradaysa **big-endian** diye anılır. RISC-V'te yaygın olan
little-endian'dır; belirtim veri için big-endian sistemlere de izin verir,
buyruklar ise bellekte her zaman little-endian parçalar hâlinde durur. Şu
örnek iki konuyu birlikte gösterir (`x22 = 0x100`):

```asm
li   x5, 0x1234ABCD
sw   x5, 0(x22)      # 0x100: CD   0x101: AB   0x102: 34   0x103: 12
lb   x6, 0(x22)      # x6  = 0xFFFFFFCD = -51
lbu  x7, 0(x22)      # x7  = 0x000000CD = 205
lh   x28, 0(x22)     # x28 = 0xFFFFABCD = -21555
lhu  x29, 0(x22)     # x29 = 0x0000ABCD = 43981
lbu  x30, 3(x22)     # x30 = 0x00000012 = 18
```

Yorumlardaki değerler Ek G.2'deki yorumlayıcıda ve QEMU'da yürütülerek alındı.
Aynı bayt (`0xCD`) `lb` ile −51, `lbu` ile 205 olarak okunuyor. Derleyici
hangisini seçeceğini değişkenin türünden bilir: `signed char` için `lb`,
`unsigned char` için `lbu`. Bayt sırası tek bir işlemcinin içinde fark
edilmez; iki sistem çok baytlı veriyi bayt bayt paylaştığında önem kazanır.

**Hizalama.** Adres, taşınan bayt sayısına tam bölünüyorsa erişim hizalıdır:
`lw` için 4'ün, `lh` için 2'nin katı. RISC-V belirtimi hizalı erişimin
hizalama hatası vermeyeceğini güvence altına alır. Hizasız erişimde ne
olacağını ise yürütme ortamına bırakır: erişim tamamlanabilir ya da bir kural
dışı durum doğurabilir. Derleyiciler bu yüzden değişkenleri olağan durumda
hizalı adreslere yerleştirir.

### Neden `not` ve `nand` yok?

Hocanın sözlü olarak açtığı bu soru, RISC felsefesinin somut bir
örneği. Listede `not` diye bir buyruk yok. Peki bir C programı `~d`
yazarsa ne olacak?

Cevap, derleyicinin işi var olan buyruklarla halletmesi:

```
~d  =  d XOR 0xFFFFFFFF
```

Yani `−1` sabitiyle XOR almak. Ve bu, deponun `logical.asm`
dosyasında birebir uygulanmış:

```asm
addi x5,x0,-1       # x5 = 0xFFFFFFFF
xor  x20,x22,x5     # b = ~d
```

59.4'teki `logical.asm` örneğinde `d = 0xFB0000FB` çıkar;
`0xFB0000FB ^ 0xFFFFFFFF = 0x04FFFF04`, ki bu `~d`'nin
ta kendisi. Aynı iş tek buyrukla da yapılır: `xori x20,x22,-1`;
assembler'ın `not` sözde-buyruğu buna açılır. `logical.asm` aynı işi iki
buyrukla yapıyor.

Ayrı bir `not` buyruğu tanımlamamanın kazancı, buyruk kümesinin küçük
kalması ve bu iş için ayrı bir kodlama ile çözücü mantığı harcanmaması;
işlem var olan XOR ile yapılır. Aynı mantık
`nand` için de geçerli: önce `and`, sonra `xori ..., -1`. İki buyruk,
sıfır ek donanım.

## 59.4 Assembly örnekleri: slayttan depoya

Slaytlar önce altı C kodu parçasını ve slaydın "Compiled RISC-V Code"
başlığıyla verdiği RISC-V karşılıklarını
veriyor; ardından gelen iki döngü örneği bu alt bölümün sonunda ayrıca
ele alınıyor. Altı örneğin hepsinin deponun `assembly/week8` klasöründe
karşılığı var; dosyalarda aynı örnekler başlangıç değerleriyle birlikte
yer alıyor.

Aşağıdaki yazmaç ve bellek değerleri, programlar GNU assembler ile
çevrilip Ek G.2'deki yorumlayıcıda yürütülerek alınmıştır; slayttaki
ekran görüntüleri de aynı değerleri gösterir. Yorumlayıcının kendisi de
sınandı: yaklaşık 4.700 rastgele RV32I buyruğu hem onda hem de QEMU
benzeticisinde (`qemu-riscv32`) yürütüldü ve 32 yazmacın hepsi aynı
çıktı.

### Aritmetik — `add.asm`

```c
f = (g + h) - (i + j);
// f,g,h,i,j değişkenleri x18-x22'de
```

```asm
add x5,x19,x20
add x6,x21,x22
sub x18,x5,x6
```

Depodaki dosya bu üç satırın başına başlangıç değerleri ekliyor:
`g=36, h=64, i=−23, j=24`.

```
  t0(x5)=100   t1(x6)=1   s2(x18)=99
```

`(36+64) − (−23+24) = 100 − 1 = 99` ✔

Dikkat: kod ara sonuçlar için `t0` ve `t1` kullanıyor — 59.1'deki
sözleşmeye uygun olarak, geçici değerler `t` yazmaçlarında.

### Bellek erişimi — `lw_sw.asm`

```c
int my_array[20];
int h;
my_array[12] = h + my_array[8];
// my_array taban adresi x22'de, h x21'de
```

```asm
lw x9,32(x22)
add x9,x21,x9
sw x9,48(x22)
```

Bu örnek ara değer için `x9`'u (`s1`) kullanıyor. Tek başına çalışan bu
parçada sorun olmaz; ama bir fonksiyon içinde ya `s1`'in eski değeri
saklanmalı ya da bir `t` yazmacı seçilmelidir.

Offset hesabı Bölüm 58.3'ün doğrudan uygulaması: `int` 4 bayt
olduğuna göre `my_array[8]` taban adresten `8 × 4 = 32` bayt,
`my_array[12]` ise `12 × 4 = 48` bayt ötede.

Depodaki `lw_sw.asm` bir yazım hatası içerir (düzeltmesi 59.5'te);
aşağıdaki değerler düzeltilmiş hâle göredir.

Sonuç (taban adres `0x100`, `h = 50`, `my_array[8] = 40`):

```
  s1(x9)=90   s5(x21)=50   s6(x22)=256
  mem[0x120] = 40     (my_array[8])
  mem[0x130] = 90     (my_array[12] = 50 + 40)
```

`0x100 + 32 = 0x120` ve `0x100 + 48 = 0x130` ✔

### Kaydırma — `shift.asm`

```c
a = a << 4;   b = b >> 3;   c = a << b;
// a x19'da, b x20'de, c x21'de
```

```asm
slli x19,x19,4      # shift left logical immediate
srli x20,x20,3      # shift right logical immediate
sll  x21,x19,x20    # shift left logical
```

`a=5, b=16` başlangıcıyla:

```
  s3(x19)=80   s4(x20)=2   s5(x21)=320
```

`5 << 4 = 80`, `16 >> 3 = 2`, `80 << 2 = 320` ✔

Hocanın burada sözlü olarak hatırlattığı ayrım Bölüm 58.2'deki
`funct7` bulgusuyla birleşiyor: **`srl` mantıksal, `sra` aritmetik**
sağa kaydırmadır. Aritmetik olan işaret bitini korur — sayı negatifse
soldan boşalan yerlere 1 doldurur; mantıksal olan işareti umursamaz,
her zaman 0 doldurur. İkisi arasındaki fark, buyruk kodlamasında tek
bir `funct7` bitidir. İşaretli `int` için derleyici `>>` işlemini
genellikle `srai` ile çevirir; buradaki `srli`, `b`'nin işaretsiz ya da
negatif olmayan bir değer olduğu kabulüyle aynı sonucu verir.

### Mantıksal — `logical.asm`

```c
int a, b, c, d;
a = a & 0xFF;
c = a ^ b;
d = c | b;
b = ~d;
// a x19'da, b x20'de, c x21'de, d x22'de
```

```asm
andi x19,x19,0xFF
xor  x21,x19,x20
or   x22,x21,x20
addi x5,x0,-1
xor  x20,x22,x5
```

Dört atamanın karşılığı beş buyruk; son ikisi tek `~d` işlemine ait,
yani 59.3'te anlatılan `not` yöntemi. `a=−5` (`0xFFFFFFFB`) ve `b=0xFB000000`
başlangıcıyla:

```
  s3(x19)=251          a = 0xFFFFFFFB & 0xFF       = 0x000000FB
  s5(x21)=−83885829    c = 0x000000FB ^ 0xFB000000 = 0xFB0000FB
  s6(x22)=−83885829    d = 0xFB0000FB | 0xFB000000 = 0xFB0000FB
  s4(x20)=83885828     b = ~0xFB0000FB             = 0x04FFFF04
```

### Koşullu dallanma — `branch.asm`

```c
if (a == b) c = d + e;
else        c = d - e;
// a,b,c,d,e değişkenleri x19-x23'te
```

```asm
bne x19,x20,Else
add x21,x22,x23
beq x0,x0,Exit
Else:
sub x21,x22,x23
Exit:
```

İki nokta öğretici. Birincisi, koşul **ters çevrilmiş**:
C'de `a == b` yazıyor, assembly'de `bne` (eşit değilse atla) var.
Ters koşul sayesinde `if` gövdesi dallanmanın hemen ardına, kaynak
koddaki sırayla yerleşir. `else` dalı olmayan bir `if`'te bu kalıp
ayrıca bir atlama buyruğundan tasarruf sağlar; bu if-else örneğinde buyruk sayısı
değişmez.

İkincisi, `beq x0,x0,Exit` satırı koşulsuz bir atlamadır — `x0` her
zaman `x0`'a eşit olduğuna göre dallanma her zaman alınır. Her
yazmaç kendisine eşit olduğundan aynı sonuç başka bir yazmaçla da elde
edilirdi (ör. `beq x5,x5,Exit`).
Koşulsuz atlama için standart yazım ise `j Exit`'tir; Bölüm 60'ta
görüleceği gibi bu, `beq`'e değil `jal x0, Exit`'e açılır.

`a=2, b=2, d=40, e=30` için sonuç:

```
  s5(x21)=70     c = 40 + 30
```

Eşitlik sağlandığı için toplama dalı çalışır ✔

### Karşılaştırma — `compare.asm`

```c
int a, b, less;
if (a < b) less = 1;
// a x19'da, b x20'de, less x21'de
```

`less` başlangıçta 0 ise tek buyruk yetiyor:

```asm
slt x21,x19,x20
```

`slt` (set less than) karşılaştırma sonucunu doğrudan bir yazmaca 0
veya 1 olarak yazar; dallanmaya gerek yok. `slt`, koşul sağlanmadığında
`less`'e 0 yazar; bu yüzden tam karşılığı `less = (a < b);` deyimidir.
`less`'in önceki değeri korunacaksa `bge x19,x20,Skip` /
`addi x21,x0,1` / `Skip:` kalıbı gerekir.

`a=3, b=4` ile:

```
  s3(x19)=3   s4(x20)=4   s5(x21)=1
```

`slt` karşılaştırma sonucunu bir yazmaca yazar; karşılaştırıp doğrudan
dallanmak için ise RV32I'da `blt`/`bge` ailesi vardır ve ayrıca `slt`
gerekmez.

### Döngüler — slaytta var, depoda yok

Slaytlar iki döngü örneği daha veriyor; bunların depoda karşılığı
yok. İkisinin de aslı Harris ve Harris'in *Digital Design and Computer
Architecture* kitabındadır (6. bölüm); slaytta kaynak yazmıyor. `while` döngüsü
kitaptakiyle aynıdır, `for` döngüsünde ise `i != 10` koşulu `i < 10` yapılmış,
buna uygun olarak `beq` yerine `bge` kullanılmıştır.

**`while` döngüsü** — `2ˣ = 128` olacak `x`'i bulan program:

```c
int pow = 1;
int x = 0;
while (pow != 128) {
    pow = pow * 2;
    x = x + 1;
}
// pow s0'da, x s1'de
```

```asm
      addi s0, zero, 1      # pow = 1
      add  s1, zero, zero   # x = 0
      addi t0, zero, 128    # t0 = 128
while: beq  s0, t0, done    # pow == 128?
      slli s0, s0, 1        # pow = pow * 2
      addi s1, s1, 1        # x = x + 1
      j    while
done:
```

Burada iki şey dikkat çekiyor. Birincisi, `pow = pow * 2` satırı
çarpma değil **`slli s0, s0, 1`** — yani sola bir bit kaydırma.
Hocanın sözlü vurgusu tam bu noktada: RV32I'da çarpma buyruğu yok
(M uzantısıyla gelir; Bölüm 53.5), ama ikinin kuvvetleriyle çarpma tek
bir kaydırma buyruğuyla yapılabiliyor. Dört bit sola kaydırmak 2⁴ = 16
ile çarpmaktır. Bölüm 43.3'te kural olarak verilen şeyin derleyici
tarafındaki karşılığı bu.

İkincisi, `j while` satırı bir **sözde-buyruktur**; RV32I buyrukları
arasında `j` yoktur. Bölüm 60'ın konusu.

**`for` döngüsü** — 0'dan 9'a toplama:

```c
int sum = 0;
int i;
for (i = 0; i < 10; i = i + 1) {
    sum = sum + i;
}
// i s0'da, sum s1'de
```

```asm
      addi s1, zero, 0      # sum = 0
      addi s0, zero, 0      # i = 0
      addi t0, zero, 10     # t0 = 10
for:  bge  s0, t0, done     # i >= 10?
      add  s1, s1, s0       # sum = sum + i
      addi s0, s0, 1        # i = i + 1
      j    for
done:
```

İki döngünün de kalıbı aynı: döngünün bitiş koşulu (özgün koşulun tersi)
başta sınanır; sağlanıyorsa `done`'a atlanır, sağlanmıyorsa gövde
çalışır ve başa dönülür. `branch.asm`'deki
`bne` tercihiyle aynı mantık.

Slaydın kapanış alıntısı (Patterson ve Hennessy) bunu genelliyor:
derleyiciler, programlama dilinde görünmeyen dallanmaları ve
etiketleri sıkça üretir. Bu yükü taşımak zorunda olmamak, yüksek
seviyeli dillerde yazmanın faydalarından biridir ve o seviyede
kodlamanın daha hızlı olmasının sebeplerinden biridir.

Hocanın sözlü eklediği kısım aynı yönde: büyük bir programı assembly'de
yazmak — yazmaç kullanımını, dallanmaları, etiketleri ve yığıtı elle
yönetmek — yavaş ve hataya açık bir iştir. Derleyici bu yükü üstlenir.

## 59.5 Slaytlarda iki assembly hatası

Slayt örneklerini depodaki dosyalarla karakter karakter
karşılaştırınca iki hata çıktı: **biri depoda da var, öbürü depoda yok.**

**Birincisi: `sw x9,48,(x22)`.** Bellek erişimi slaydında fazladan bir
virgül var. GNU assembler (binutils 2.42) bu satırı reddeder:

```
Error: illegal operands `sw x9,48,(x22)'
```

Bu hata **depoda da var**: `week8/lw_sw.asm` satır 12'de aynı
fazladan virgül duruyor. Slayttaki ekran görüntüsünde hocanın VS Code
içindeki simülatörü bu satırı kabul ediyor ve `0x130` adresine 90
yazıyor. Doğrusu `sw x9,48(x22)`; düzeltilince program
`my_array[12] = h + my_array[8]` işlemini yapar (yukarıdaki değerler düzeltilmiş hâle göredir).

**İkincisi: `slri x20,x20,3`.** Kaydırma slaydında böyle bir buyruk
yazıyor. RV32I'da `slri` diye bir buyruk **yok**; doğrusu `srli`
(shift right logical immediate). Harfler yer değiştirmiş. Beklenen
hata iletisi:

```
Error: unrecognized opcode `slri x20,x20,3'
```

Ama bu hata **depoda yok**: depodaki `week8/shift.asm` dosyasında buyruk
doğru biçimde (`srli`) yazılmış ve yanına açıklayıcı bir yorum da
eklenmiş (`# shift right logical immediate`). Aynı slayttaki ekran
görüntüsünde de dosya `srli` ile çalışıyor (`x20=2`).

İki hatanın karşılaştırması, kitabın Bölüm 50.4'teki `register.v`
bulgusuyla aynı deseni gösteriyor: kaynak materyal, slaytta ve depoda
her zaman aynı değil.

| Slayttaki hata | Slayt | Depo | Durum |
|----------------|-------|------|-------|
| `sw x9,48,(x22)` | hatalı | hatalı | İkisinde de var |
| `slri x20,x20,3` | hatalı | doğru (`srli`) | Yalnızca slaytta |

## 59.6 Derste sözlü olarak eklenenler

**RISC-V "bedava" ne demek?** Hocanın en ısrarlı sözlü uyarısı bu.
ARM mimarisi lisans ve telif karşılığında kullanılabilir; x86 ise
pratikte yalnızca birkaç şirketin kullanabildiği kapalı bir mimaridir.
RISC-V belirtimi için böyle bir lisans ya da telif gerekmez — **ama
ücretsiz olan ISA şartnamesidir; ona uyan her işlemci ücretsiz olmak
zorunda değildir.** Açık kaynak çekirdekler de vardır, ticari lisansla
satılanlar da; bir işlemciyi tasarlamanın, doğrulamanın ve ürettirmenin
maliyeti her durumda sürer.

Bu ayrım Bölüm 56.4'teki IP çekirdeği tartışmasıyla aynı çizgide:
şartname açık olabilir, gerçekleme yine de emek ve maliyet ister.

**Basit bir işlemciyi tasarlamak erişilebilir, doğrulamak zor.** Hocanın sektörden aktardığı ikinci
nokta: basit bir eğitim işlemcisi tasarlamak artık lisans
öğrencilerinin bile yapabildiği bir iş. Asıl zorluk, o işlemcinin
belirtime uygun çalıştığına yeterli güven sağlamak — **doğrulama
(verification)**. Hocanın derste aktardığı kaba tahmine göre proje
emeğinin yaklaşık %70'i doğrulamaya gider; oran projeye göre değişir.
Üretimden sonra hata düzeltmek çok pahalı ve yavaş olduğu için
hataların bu aşamada yakalanması kritiktir.

Bu, Bölüm 49.8'deki SystemVerilog notunu tamamlıyor: orada
SystemVerilog'un doğrulama tarafında endüstri standardı olduğu
söylenmişti; burada doğrulamanın neden bu kadar önemli olduğu
anlatılıyor.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 15. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture08.pdf ders notundan, kodlar aynı deponun assembly/week8 klasöründendir. 59.3'teki yükleme ve saklama açıklaması bu kitabın eklemesidir; bayt sırası ve hizalama kuralları RISC-V belirtiminden (github.com/riscv/riscv-isa-manual) alınmıştır. Döngü örneklerinin aslı, Harris ve Harris'in kitabı için yayımladığı 6. bölüm slaytlarıyla karşılaştırılmıştır (s. 60 ve 62).*
