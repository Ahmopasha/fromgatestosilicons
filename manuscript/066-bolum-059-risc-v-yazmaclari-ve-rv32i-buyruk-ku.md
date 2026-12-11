# Bölüm 59 — RISC-V Yazmaçları ve RV32I Buyruk Kümesi

Bölüm 58 bir buyruğun 32 bite nasıl paketlendiğini gösterdi. Bu bölüm
sözleşmenin geri kalanını tamamlıyor: **hangi yazmaçlar var, ne işe
yararlar ve toplamda kaç buyruk var.**

## 59.1 Yazmaç adları: ABI sözleşmesi

RISC-V'te 32 genel amaçlı yazmaç var ve donanım açısından hepsi
birbirinin aynı — `x0` dışında. Ama derleyiciler ve işletim sistemleri
bunlara **rol** atamış; bu roller ISA'nın değil, ABI'nın (Application
Binary Interface) parçası.

Slayttaki tablo:

| Yazmaç | Kullanım |
|--------|----------|
| `x0` / `zero` | Her zaman 0 tutar |
| `ra` | Dönüş adresini (return address) tutar |
| `sp` | Yığıtın (stack) sınır adresini tutar |
| `t0`–`t6` | Geçici değerler; fonksiyon çağrılarından **sonra korunmaz** |
| `s0`–`s11` | Fonksiyon çağrılarından **sonra korunur** |
| `a0`–`a1` | Fonksiyonun ilk iki argümanı **veya** dönüş değerleri |
| `a2`–`a7` | Kalan argümanlar |

Üç ayrıntı vurgulanmaya değer.

**`x0` her zaman sıfırdır.** Yazılamaz; yazma denemesi sessizce yok
sayılır. İlk bakışta bir yazmaç israfı gibi görünür ama tersine, çok
sayıda sözde-buyruğun temelidir. Bölüm 60'ta göreceğiz: `li a7, 10`
aslında `addi a7, zero, 10`, `j label` aslında `jal zero, label`.
Sabit sıfır kaynağı olmasaydı bunların her biri ayrı buyruk isterdi.

**`t` ve `s` ayrımı bir sözleşmedir, donanım kuralı değil.** Donanım
`t0` ile `s0` arasında hiçbir fark görmez. Fark, kimin korumakla
yükümlü olduğunda: `t` yazmaçlarını çağıran taraf (caller) saklamalı,
`s` yazmaçlarını çağrılan taraf (callee). Bölüm 61'de
`procedure.asm`'i incelerken bu sözleşmenin neden var olduğu
görülecek.

**`a0`–`a1` çift görevli.** Hem argüman taşırlar hem dönüş değeri.
Bir fonksiyon `a0` ile argüman alır, işini bitirince sonucu yine
`a0`'a yazar.

Slayttaki fonksiyon çağrısı örneği bunu somutlaştırıyor: `bar`
fonksiyonu içinde `y = 7;` satırındayken, bu satır bittikten sonra
`foo` fonksiyonundaki `z = 2;` satırından devam edilmesi gerekir.
**`ra`** o dönüş adresini tutar. **`sp`** ise yığıt adresini tutar ve
her fonksiyon çağrısında değeri azalır — yani yığıt bellekte aşağı
doğru büyür. Fonksiyondan çıkıldığında `sp` çağrı öncesindeki
durumuna geri döner.

## 59.2 RV32I neden "modüler"

Slayt, RISC-V kitabından bir bölüm aktararak RV32I'nın ne olduğunu
anlatıyor. Özeti:

RISC-V, önceki neredeyse bütün ISA'ların aksine **modülerdir**.
Merkezde **RV32I** adlı bir temel ISA vardır ve bu tek başına tam bir
yazılım yığınını çalıştırabilir. RV32I **dondurulmuştur ve asla
değişmeyecektir** — bu, derleyici yazarlarına, işletim sistemi
geliştiricilerine ve assembly programcılarına sabit bir hedef verir.

Modülerlik, donanımın uygulamanın ihtiyacına göre dahil edip
etmeyeceği **isteğe bağlı standart uzantılardan** gelir. Bu sayede
çok küçük ve düşük enerjili gerçeklemeler mümkün olur — gömülü
uygulamalar için kritik bir özellik. Derleyiciye hangi uzantıların
bulunduğu bildirildiğinde o donanım için en iyi kodu üretebilir.
Uzantılar isme harf olarak eklenir: örneğin **RV32IMFD**, zorunlu
temel kümeye (`I`) çarpma (`M`), tek hassasiyetli kayan nokta (`F`) ve
çift hassasiyetli kayan nokta (`D`) ekler.

Bu paragraf kitabın iki ayrı yerine bağlanıyor. **Yöntem ve Kaynaklar bölümü'daki
deney** — aynı C kodunun `rv32i` ve `rv32imc` ile derlenmesi — tam
olarak "derleyiciye hangi uzantıların bulunduğunu bildirmek"tir.
**Bölüm 57.7'deki x86 karşılaştırması** ise "dondurulmuş temel küme"
fikrinin karşı kutbudur: x86'nın buyruk sayısı 40 yılda 17.5 kat
arttı, çünkü dondurulmuş bir çekirdeği yoktu.

## 59.3 Tam liste: 47 buyruk

Slaytlar RV32I'nın bütün buyruklarını kodlamalarıyla birlikte iki
tabloda veriyor. Hoca videoda bunları kategorilere ayırıp sayıyor ve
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
| I — fence | 2 | `fence`, `fence.i` |
| I — sistem | 2 | `ecall`, `ebreak` |
| I — CSR | 6 | `csrrw`, `csrrs`, `csrrc`, `csrrwi`, `csrrsi`, `csrrci` |
| **Toplam** | **47** | |

Doğrulandı. Buyruk tipine göre dağılım: **I = 25, R = 10, B = 6,
S = 3, U = 2, J = 1.**

Bu dağılım Bölüm 58.4'teki tespiti güçlendiriyor. I-type açık ara en
kalabalık format — yükleme, sabitli aritmetik, kaydırma, sistem ve
CSR buyruklarının hepsi onu kullanıyor. Bölüm 58.3'te "immediate
alanı açmak için ikinci kaynak yazmaçtan feragat edildi" demiştik;
buyrukların yarısından fazlasının o formatı kullanması, feragatin ne
kadar yerinde olduğunu gösteriyor.

Bir başka gözlem: 47'nin 10'u fence, sistem ve CSR buyrukları. Yani
**gerçek hesaplama ve veri hareketi işini yapan buyruk sayısı 37.**
Bölüm 63'te tasarlanacak yedi buyrukluk işlemci, bu 37'nin beşte
birinden azını kapsayacak — ama Hennessy-Patterson'ın işaret ettiği
gibi, geri kalanı aynı iskelet üzerine eklenir.

### Neden `not` ve `nand` yok?

Hocanın sözlü olarak açtığı bu soru, RISC felsefesinin en somut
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

Doğrulandı: `0xFB0000FB ^ 0xFFFFFFFF = 0x04FFFF04`, ki bu `~d`'nin ta
kendisi.

Kazanç, işlemciye fazladan bir donanım bloğu eklenmemesi. Aynı mantık
`nand` için de geçerli: önce `and`, sonra `−1` ile `xor`. İki buyruk,
sıfır ek donanım.

## 59.4 Assembly örnekleri: slayttan depoya

Slaytlar beş C kodu parçasını ve derlenmiş RISC-V karşılıklarını
veriyor. Bunların hepsinin deponun `assembly/week8` klasöründe
çalıştırılabilir karşılığı var — hoca slayt örneklerini başlangıç
değerleriyle tamamlayıp dosyaya dönüştürmüş.

Beşi de bu ortamda assemble edilip çalıştırıldı.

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

Dikkat: derleyici ara sonuçlar için `t0` ve `t1` seçmiş — 59.1'deki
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

Offset hesabı Bölüm 58.3'ün doğrudan uygulaması: `int` 4 bayt
olduğuna göre `my_array[8]` taban adresten `8 × 4 = 32` bayt,
`my_array[12]` ise `12 × 4 = 48` bayt ötede.

Çalıştırma sonucu (taban adres `0x100`, `h = 50`, `my_array[8] = 40`):

```
  s1(x9)=90   s5(x21)=50   s6(x22)=256
  mem[0x120] = 40     (my_array[8])
  mem[0x130] = 90     (my_array[12] = 50 + 40)
```

`0x100 + 32 = 0x120` ve `0x100 + 48 = 0x130` ✔

### Kaydırma — `shift.asm`

```c
a = a << 4;   b = b >> 3;   c = a << b;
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
bir `funct7` bitidir.

### Mantıksal — `logical.asm`

Beş satırlık C kodunun karşılığı beş buyruk, ve son ikisi 59.3'teki
`not` numarası. `a=−5` başlangıcıyla:

```
  s3(x19)=251          a = (−5) & 0xFF = 0xFB
  s5(x21)=−83885829    c = a ^ b  = 0xFB0000FB
  s6(x22)=−83885829    d = c | b  = 0xFB0000FB
  s4(x20)=83885828     b = ~d     = 0x04FFFF04
```

Dört değer de elle doğrulandı.

### Koşullu dallanma — `branch.asm`

```c
if (a == b) c = d + e;
else        c = d - e;
```

```asm
bne x19,x20,Else
add x21,x22,x23
beq x0,x0,Exit
Else:
sub x21,x22,x23
Exit:
```

İki nokta öğretici. Birincisi, derleyici koşulu **ters çevirmiş**:
C'de `a == b` yazıyor, assembly'de `bne` (eşit değilse atla) var.
Sebebi, "koşul sağlanırsa devam et, sağlanmazsa atla" kalıbının daha
az buyruk gerektirmesi.

İkincisi, `beq x0,x0,Exit` satırı koşulsuz bir atlamadır — `x0` her
zaman `x0`'a eşit olduğuna göre dallanma her zaman alınır. Bu,
59.1'deki "`x0` sabit sıfır kaynağı" gözleminin bir başka kullanımı.
Bölüm 60'ta göreceğiz ki bunun standart sözde-buyruk hâli `j Exit`
ve o da `jal x0, Exit`'e açılıyor.

`a=2, b=2` ile çalıştırıldığında:

```
  s5(x21)=70     c = 40 + 30
```

Eşitlik sağlandığı için toplama dalı çalışmış ✔

### Karşılaştırma — `compare.asm`

```c
int a, b, less;
if (a < b) less = 1;
```

Tek buyruk yetiyor:

```asm
slt x21,x19,x20
```

`slt` (set less than) karşılaştırma sonucunu doğrudan bir yazmaca 0
veya 1 olarak yazar; dallanmaya gerek yok. `a=3, b=4` ile:

```
  s3(x19)=3   s4(x20)=4   s5(x21)=1
```

Bu buyruk Bölüm 63'te `beq` dışındaki karşılaştırmaların nasıl
kurulduğunu anlamak için önemli olacak: RISC-V'te "küçüktür"
sonucunu bir yazmaca koymak ile dallanma iki ayrı iştir.

### Döngüler — slaytta var, depoda yok

Slaytlar iki döngü örneği daha veriyor; bunların depoda karşılığı
yok, ama kalıpları Bölüm 63–67 için önemli.

**`while` döngüsü** — `2ˣ = 128` olacak `x`'i bulan program:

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
Hocanın sözlü vurgusu tam bu noktada: RV32I'da çarpma donanımı yok
(Bölüm 53.5), ama ikinin kuvvetleriyle çarpma kaydırmayla bedavaya
geliyor. Dört bit sola kaydırmak 2⁴ = 16 ile çarpmaktır. Bölüm 43.3'te
kural olarak öğrendiğimiz şeyin derleyici tarafındaki karşılığı bu.

İkincisi, `j while` satırı bir **sözde-buyruktur**; RV32I'nın 47
buyruğu arasında `j` yoktur. Bölüm 60'ın konusu.

**`for` döngüsü** — 0'dan 9'a toplama:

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

İki döngünün de kalıbı aynı: koşulu **ters çevirip** başta test et,
sağlanmıyorsa gövdeyi çalıştır, sonunda başa dön. `branch.asm`'deki
`bne` tercihiyle aynı mantık.

Slaydın kapanış alıntısı (Hennessy-Patterson) bunu genelliyor:
derleyiciler, programlama dilinde görünmeyen dallanmaları ve
etiketleri sıkça üretir. Bu yükü taşımak zorunda olmamak, yüksek
seviyeli dillerde yazmanın faydalarından biridir ve o seviyede
kodlamanın neden daha hızlı olduğunun sebebidir.

Hocanın sözlü eklediği kısım aynı yönde: basit bir `for` döngüsünü
assembly'de yazmak — dallanma hedeflerini hesaplamak, yığıtı yönetmek
— bir mühendis için saatler süren, hataya açık bir iştir. Derleyici bu
yükü üstlendiği için C, Go veya Java'da geliştirme yapmak bu kadar
hızlıdır.

## 59.5 Slaytlarda iki assembly hatası

Slayt örneklerini depodaki dosyalarla karakter karakter
karşılaştırınca iki hata çıktı — ve ikisinin **kaderi farklı olmuş.**

**Birincisi: `sw x9,48,(x22)`.** Bellek erişimi slaydında fazladan bir
virgül var. Assembler reddediyor:

```
Error: illegal operands `sw x9,48,(x22)'
```

Bu hata **depoya da geçmiş**: `week8/lw_sw.asm` satır 12'de aynı
fazladan virgül duruyor. Yani dosya slayttan kopyalanırken hata da
birlikte taşınmış ve fark edilmemiş. Doğrusu `sw x9,48(x22)`;
düzeltilince program yorumundaki işi tam yapıyor (yukarıdaki çalıştırma
o düzeltilmiş hâlle yapıldı).

**İkincisi: `slri x20,x20,3`.** Kaydırma slaydında böyle bir buyruk
yazıyor. RV32I'da `slri` diye bir buyruk **yok**; doğrusu `srli`
(shift right logical immediate). Harfler yer değiştirmiş. Assembler:

```
Error: unrecognized opcode `slri x20,x20,3'
```

Ama bu hata **depoya geçmemiş**: `week8/shift.asm` doğru biçimde
`srli` yazıyor ve üstelik yanına açıklayıcı bir yorum da eklenmiş
(`# shift right logical immediate`). Yani hoca bu hatayı dosyayı
yazarken fark edip düzeltmiş.

İki hatanın karşılaştırması, kitabın Bölüm 50.4'teki `register.v`
bulgusuyla aynı deseni gösteriyor: kaynak materyaldeki hatalar bazen
düzeltiliyor, bazen taşınıyor. Bu yüzden bu kitapta her kod parçası
bağımsız olarak derleniyor.

| Slayttaki hata | Slayt | Depo | Durum |
|----------------|-------|------|-------|
| `sw x9,48,(x22)` | ✖ | ✖ | Hata taşınmış |
| `slri x20,x20,3` | ✖ | ✔ (`srli`) | Hata düzeltilmiş |

## 59.6 Videoya özgü notlar

**RISC-V "bedava" ne demek?** Hocanın en ısrarlı sözlü uyarısı bu.
Intel (x86) ve ARM mimarileri kapalı ve lisanslıdır; bu mimarileri
kullanarak işlemci tasarlayıp satmak telif ödemeyi gerektirir.
RISC-V bu telif yükünü ortadan kaldırır — **ama ücretsiz olan şey
ISA şartnamesidir, işlemcinin kendisi değil.** Şartnameye göre bir
işlemci tasarlamak, RTL'ye dökmek, doğrulamak ve ürettirmek yine
ticari şirketlerin işidir ve asıl maliyet oradadır.

Bu ayrım Bölüm 56.4'teki IP çekirdeği tartışmasıyla aynı çizgide:
şartname açık olabilir, gerçeklenme yine de bir ürün ve bir
maliyettir.

**Tasarım kolay, doğrulama zor.** Hocanın sektörden aktardığı ikinci
nokta: bir işlemci tasarlamak artık üniversite birinci sınıf
öğrencilerinin bile yapabildiği bir iş hâline geldi. Asıl zorluk,
o işlemcinin hatasız çalıştığını kanıtlamak — **doğrulama
(verification)**. İşin yaklaşık %70'i burada. Fabrikaya giden bir
çipin geri dönüşü olmadığı için bu aşama tasarımdan bile kritik.

Bu, Bölüm 49.7'deki SystemVerilog notunu tamamlıyor: orada
SystemVerilog'un doğrulama tarafında endüstri standardı olduğu
söylenmişti; burada doğrulamanın neden bu kadar önemli olduğu
anlatılıyor.

---

**Bölüm 59 kaynak notu**

- **59.1** — `lecture08.pdf` s.2-4 (s.3 görsel olarak okundu). Yazmaç
  tablosu ve fonksiyon çağrısı örneği slayttadır. `x0`'ın
  sözde-buyruklardaki rolü ve caller/callee ayrımının yorumu bu
  kitabın eklemesidir.
- **59.2** — s.5. RV32I'nın modülerliğine dair paragraf slaytta
  RISC-V kitabından alıntı olarak veriliyor; burada özetlenmiştir.
  Yöntem ve Kaynaklar bölümündeki 0.6 ve Bölüm 57.7 ile bağlantılar bu kitaba aittir.
- **59.3** — s.6-8 (s.7-8 görsel olarak okundu). Buyruk tabloları
  slayttadır. **Kategori sayımı ve 47 toplamı bu kitapta tablodan
  yeniden yapılmıştır** ve hocanın videoda vardığı sayıyla uyuşuyor.
  Tip dağılımı (I=25, R=10, …) ve "37 çekirdek buyruk" gözlemi bu
  kitabın eklemesidir. `not`/`nand` sorusu **hocanın sözlü
  anlatımından**; `logical.asm`'deki karşılığı bu kitapta
  saptanmıştır.
- **59.4** — s.9-14. Beş C kodu ve derlenmiş karşılıkları slayttadır.
  Depodaki `week8/*.asm` dosyaları bu örneklerin başlangıç değerleri
  eklenmiş hâlidir. **Beş programın tamamı bu ortamda assemble edilip
  RV32I yorumlayıcısıyla çalıştırıldı** (bkz. Ek G.2); bütün sonuçlar
  ayrıca elle doğrulandı. Derleyicinin koşulu ters çevirmesi ve
  `beq x0,x0` gözlemleri bu kitaba aittir. `srl`/`sra` ayrımı
  **hocanın sözlü anlatımından**.
- **59.5** — Her iki hata da bu kitapta saptanmış ve assembler ile
  doğrulanmıştır. Slayt-depo karşılaştırması bu kitaba özgüdür.
- **59.6** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** `week8/add.asm`, `branch.asm`, `shift.asm`,
  `logical.asm` ✔ — assemble oluyor ve doğru sonuç veriyor.
  `week8/lw_sw.asm` ✖ — düzeltmesi 59.5'te.
