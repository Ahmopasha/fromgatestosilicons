# Bölüm 60 — Sözde-Buyruklar: Assembler'ın Sakladıkları

Bölüm 59.3'te RV32I buyrukları listelendi: slayttaki sayımla **47**
(güncel belirtimde 40; bkz. 59.3). Listede `not`, `j`, `li`, `mv`,
`ret` gibi tanıdık isimler yoktu. Ama Bölüm 59.4'teki döngü
örneklerinde `j while` yazıyordu; assembler bu yazımı hata vermeden
kabul eder.

Bu bölüm o çelişkiyi çözüyor: assembler, donanımda ayrı bir buyruk olarak
bulunmayan yazımları kabul eder ve arka planda gerçek buyruklara çevirir.
Bunlara **sözde-buyruk (pseudo-instruction)** denir.

Hoca bunu Venus simülatöründe canlı olarak gösteriyor — yazdığı
kodun assembler tarafından nasıl açıldığını ekranda izletiyor.

## 60.1 Neden var?

Sözde-buyruklar, Bölüm 57'deki ISA felsefesinin doğal bir sonucudur.
RISC yaklaşımı az sayıda, basit ve düzenli buyruğu tercih eder
(Bölüm 57.5). Ama insanın yazdığı kodda "bu yazmacı sıfırla", "şuraya atla", "bu sayının
işaretini değiştir" gibi işlemler sürekli geçer.

İki seçenek var: ya donanıma bu işler için ayrı buyruklar eklemek, ya
da var olan buyruklarla ifade edip **isimlendirmeyi assembler'a
bırakmak.** RISC-V ikincisini seçmiş.

Kazanç açık: bu işler için ayrı buyruk kodlaması ya da çözücü mantığı
gerekmiyor, ama programcı okunabilir kod yazabiliyor.

## 60.2 `x0`'ın merkezî rolü

Sözde-buyrukların büyük kısmı tek bir hileye dayanıyor: **`x0` her
zaman sıfırdır** (Bölüm 59.1). Bu yazmacın iki özelliği (okununca sıfır
vermesi ve yazılan değerin atılması) üç işlemi birden bedavaya getiriyor:

| İstenen | Nasıl kuruluyor |
|---------|-----------------|
| Küçük (işaretli 12 bitlik) bir sabiti yazmaca koymak | `x0 + sabit` |
| Sonucu atmak (yalnız yan etki) | hedef olarak `x0` yaz |
| Koşulsuz atlamak | `jal x0, offset`: dönüş adresi `x0`'a yazılır, yani atılır |

Üçüncü satır özellikle önemli: `jal x0, offset` yazıldığında dönüş
adresi `x0`'a yazılır, yani **hiçbir yere yazılmaz** — geriye sadece
atlama kalır. Koşulsuz atlamanın ayrı bir buyruğa ihtiyaç duymamasının
sebebi bu.

`x0` ayrıca karşılaştırma ve dallanma buyruklarında hazır sıfır operandı
olarak kullanılır; 60.3'teki `snez`, `beqz` gibi sözde-buyruklar buna
dayanır.

## 60.3 Slayttaki liste

Slaytlar sözde-buyrukları iki tabloda veriyor. Aşağıdaki tablolarda
"Gerçek buyruk" sütunu, sözde-buyruğun RISC-V belirtimindeki açılımını
gösterir. Kitap için her satırın iki sütunu GNU assembler'a ayrı ayrı
verildi; ikisi de aynı makine kodunu üretti. Liste eksiksiz değildir: `la` (adres yükleme), sembol
adresli `lw`/`sw` ve CSR sözde-buyrukları slaytta yer almaz. Slaytta
bulunan `negw` ve `sext.w` ise RV64'e özgü olduğu için buraya
alınmamıştır.

**Temel işlemler:**

| Sözde-buyruk | Gerçek buyruk | Anlamı |
|--------------|---------------|--------|
| `nop` | `addi x0, x0, 0` | İşlem yok |
| `li rd, 42` | `addi rd, x0, 42` | Küçük sabit yükle |
| `li rd, 100000` | `lui rd, 0x18` + `addi rd, rd, 1696` | **Büyük sabit yükle** |
| `mv rd, rs` | `addi rd, rs, 0` | Yazmaç kopyala |
| `not rd, rs` | `xori rd, rs, -1` | 1'e tümleyen |
| `neg rd, rs` | `sub rd, x0, rs` | 2'ye tümleyen |

`li`'nin iki satırı dikkat çekiyor. Slayt bunu *"myriad sequences"*
(sayısız dizi) diye geçiyor; açılım sabitin değerine göre değişir, ancak
RV32I'da en çok iki buyruk gerekir. Sabit işaretli 12 bitlik alana
(-2.048…2.047) sığıyorsa tek `addi` yeter. Sığmıyorsa `lui` üst 20 biti
kurar, gerekiyorsa `addi` alt kısmı ekler; alt 12 bit sıfırsa `lui` tek
başına yeter (ör. 4.096 için `lui rd, 1`). `addi` immediate'i işaret
genişlettiği için alt 12 bitin en üst biti 1 ise `lui` değeri bir
artırılır ve `addi` negatif bir değer ekler (ör. 4.095 için `lui rd, 1` +
`addi rd, rd, -1`). GNU assembler `li x5, 42` için tek buyruk,
`li x6, 100000` için iki buyruk üretir.

Bu, Bölüm 58.3'teki 12 bitlik immediate sınırının pratikteki
karşılığı. 100.000 sayısı `0x186A0`; `lui` üst kısmı (`0x18`)
yerleştiriyor, `addi` kalan alt 12 biti (`0x6A0` = 1.696) ekliyor.
`0x18 << 12 = 98304`, `98304 + 1696 = 100000` ✔

**Sıfırla karşılaştırma:**

| Sözde-buyruk | Gerçek buyruk |
|--------------|---------------|
| `seqz rd, rs` | `sltiu rd, rs, 1` |
| `snez rd, rs` | `sltu rd, x0, rs` |
| `sltz rd, rs` | `slt rd, rs, x0` |
| `sgtz rd, rs` | `slt rd, x0, rs` |

`seqz` (sıfıra eşitse 1) numarası zarif: işaretsiz karşılaştırmada
"1'den küçük" demek "sıfıra eşit" demektir, çünkü işaretsiz sayılarda
1'in altındaki tek değer 0'dır.

**Sıfırla dallanma:**

| Sözde-buyruk | Gerçek buyruk |
|--------------|---------------|
| `beqz rs, L` | `beq rs, x0, L` |
| `bnez rs, L` | `bne rs, x0, L` |
| `blez rs, L` | `bge x0, rs, L` |
| `bgez rs, L` | `bge rs, x0, L` |
| `bltz rs, L` | `blt rs, x0, L` |
| `bgtz rs, L` | `blt x0, rs, L` |

**Operand takasıyla dallanma:**

| Sözde-buyruk | Gerçek buyruk |
|--------------|---------------|
| `bgt rs, rt, L` | `blt rt, rs, L` |
| `ble rs, rt, L` | `bge rt, rs, L` |
| `bgtu rs, rt, L` | `bltu rt, rs, L` |
| `bleu rs, rt, L` | `bgeu rt, rs, L` |

Bu grup, RV32I'nın neden yalnızca altı dallanma buyruğuna ihtiyaç
duyduğunu açıklıyor. `blt` varsa `bgt`'ye gerek yok — **operandları
ters çevirmek yeterli.** `bgt x5, x6, L` yazıldığında üretilen buyruk
`blt t1, t0, L`'dir (`t0` = `x5`, `t1` = `x6`); yani iki operand yer
değiştirmiştir.

Bu tasarım kararı, Bölüm 59.3'teki sayımı dört buyruk küçük tutar: aksi
hâlde altı yerine on dallanma buyruğu gerekirdi (`beq` ve `bne` simetrik
olduğundan takas onlara yeni bir buyruk eklemez).

**Atlama ve prosedür:**

| Sözde-buyruk | Gerçek buyruk | Anlamı |
|--------------|---------------|--------|
| `j offset` | `jal x0, offset` | Atla |
| `jal offset` | `jal x1, offset` | Atla ve bağla |
| `jr rs` | `jalr x0, 0(rs)` | Yazmaca atla |
| `jalr rs` | `jalr x1, 0(rs)` | Yazmaca atla ve bağla |
| `ret` | `jalr x0, 0(x1)` | Alt programdan dön |
| `call offset` | `auipc x1, …` + `jalr x1, …` | Uzak alt program çağır |
| `tail offset` | `auipc x6, …` + `jalr x0, …` | Uzak kuyruk çağrısı |

`jal` ve `jalr` gerçek buyruklardır; tablodaki sözde-buyruk, hedef
yazmacın yazılmadığı kısa biçimdir ve assembler hedefi `x1` kabul eder.

`ret` satırı, Bölüm 61'de prosedürleri işlerken merkeze oturacak:
`x1` dönüş adresini tutar (`ra`), `jalr x0, 0(x1)` de "oraya atla ama
yeni bir dönüş adresi kaydetme" demektir.

`call` ve `tail`'in iki buyruğa açılmasının sebebi de mesafe:
`jal`'ın erimi, 2 baytın katlarını kodlayan 20 bitlik immediate ile
sınırlıdır (yaklaşık ±1 MiB); daha uzak bir adrese gitmek için önce
`auipc` ile üst bitler kurulur.

Kayan noktalı sözde-buyruklar (`fmv.s`, `fabs.s`, `fneg.s` ve `.d`
karşılıkları) da ders slaytındaki tabloda var; hepsi `fsgnj` ailesine
dayanıyor ama `F`/`D` uzantıları bu dersin kapsamı dışında (kayan nokta için bkz. Bölüm 56).

## 60.4 Disassembly'yi doğru okumak

Bu bölümün pratik sonucu bir araç ayrıntısında. `objdump`
varsayılan olarak, takma adı bulunan tek buyrukları **sözde-buyruk
biçiminde** gösterir; `li rd, 100000` gibi iki buyruğa açılan
sözde-buyruklar ise yeniden birleştirilmez. Gerçek buyruğu görmek için
`-M no-aliases` gerekir.

Yöntem ve Kaynaklar bölümünde bu bayrağın önemine değinilmişti; sebebi
şimdi görülebiliyor. Aynı nesne dosyasının iki okunuşu:

| `objdump -d` | `objdump -d -M no-aliases` |
|--------------|---------------------------|
| `ret` | `jalr zero, 0(ra)` |
| `j 60` | `jal zero, 60` |
| `not s0, t0` | `xori s0, t0, -1` |
| `li t0, 42` | `addi t0, zero, 42` |

Tablodaki çıktı, RV32I hedefiyle (`-march=rv32i -mabi=ilp32`) çevrilen
koda aittir; sıkıştırılmış buyruk uzantısı açıksa `c.jr`
gibi farklı karşılıklar görülebilir.

`j 60` satırındaki 60 bir ofset değildir: `objdump` atlama hedefini `0x`
öneki olmadan onaltılık adres olarak yazar (burada 0x60); buyruğun içinde
ise bu adresin PC'ye göre farkı kodlanır.

Soldaki sütun okumayı kolaylaştırır; sağdaki sütun **işlemcinin
gerçekte ne gördüğünü** gösterir. Bölüm 63–67'de veri yolu tasarlarken
ikinci sütun geçerlidir — donanım `ret` diye bir şey bilmez, yalnızca
`jalr` bilir.

Bu ayrım aynı zamanda Bölüm 59.3'teki sayımın neden 47'de kaldığını
da açıklıyor: sözde-buyruklar sayıya dahil değil, çünkü donanımda
ayrı birer buyruk olarak bulunmazlar.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin
16. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture
deposunun lecture_notes/ klasöründeki lecture08.pdf ders notundandır. Bu
bölüme ait kod dosyası yoktur.*
