# Bölüm 60 — Sözde-Buyruklar: Assembler'ın Sakladıkları

Bölüm 59.3'te RV32I'ın **47 buyruğu** sayıldı ve listede `not`, `j`,
`li`, `mv`, `ret` gibi tanıdık isimler yoktu. Ama Bölüm 59.4'teki
döngü örneklerinde `j while` yazıyordu ve assembler hiç itiraz
etmeden derledi.

Bu bölüm o çelişkiyi çözüyor: assembler, donanımda karşılığı olmayan
buyrukları kabul eder ve arka planda gerçek buyruklara çevirir.
Bunlara **sözde-buyruk (pseudo-instruction)** denir.

Hoca bunu Venus simülatöründe canlı olarak gösteriyor — yazdığı
kodun assembler tarafından nasıl açıldığını ekranda izletiyor.

## 60.1 Neden var?

Sebep, Bölüm 57'daki ISA felsefesinin doğrudan sonucu. RISC felsefesi
buyruk sayısını asgaride tutmayı emreder (Bölüm 57.6). Ama insanın
yazdığı kodda "bu yazmacı sıfırla", "şuraya atla", "bu sayının
tersini al" gibi işlemler sürekli geçer.

İki seçenek var: ya donanıma bu işler için ayrı buyruklar eklemek, ya
da var olan buyruklarla ifade edip **isimlendirmeyi assembler'a
bırakmak.** RISC-V ikincisini seçmiş.

Kazanç net: donanımda tek bir kapı bile artmıyor, ama programcı
okunabilir kod yazabiliyor.

## 60.2 `x0`'ın merkezî rolü

Sözde-buyrukların büyük kısmı tek bir hileye dayanıyor: **`x0` her
zaman sıfırdır** (Bölüm 59.1). Sabit bir sıfır kaynağı, üç işlemi
birden bedavaya getiriyor:

| İstenen | Nasıl kuruluyor |
|---------|-----------------|
| Bir sabiti yazmaca koymak | `x0 + sabit` |
| Bir yazmacı kopyalamak | `rs + 0` |
| Sonucu atmak (yalnız yan etki) | hedef olarak `x0` yaz |
| Koşulsuz atlamak | `x0 == x0` her zaman doğru |

Üçüncü satır özellikle önemli: `jal x0, offset` yazıldığında dönüş
adresi `x0`'a yazılır, yani **hiçbir yere yazılmaz** — geriye sadece
atlama kalır. Koşulsuz atlamanın ayrı bir buyruğa ihtiyaç duymamasının
sebebi bu.

## 60.3 Tam liste ve doğrulaması

Slaytlar sözde-buyrukları iki tabloda veriyor. Aşağıdaki liste, bu
ortamda **gerçek assembler'a verilip disassembler ile geri okunarak**
üretildi; sağ sütun assembler'ın fiilen ürettiği makine buyruğudur.

**Temel işlemler:**

| Sözde-buyruk | Gerçek buyruk | Anlamı |
|--------------|---------------|--------|
| `nop` | `addi zero, zero, 0` | İşlem yok |
| `li rd, 42` | `addi rd, zero, 42` | Küçük sabit yükle |
| `li rd, 100000` | `lui rd, 0x18` + `addi rd, rd, 1696` | **Büyük sabit yükle** |
| `mv rd, rs` | `addi rd, rs, 0` | Yazmaç kopyala |
| `not rd, rs` | `xori rd, rs, -1` | 1'e tümleyen |
| `neg rd, rs` | `sub rd, zero, rs` | 2'ye tümleyen |

`li`'nin iki satırı dikkat çekiyor. Slayt bunu *"myriad sequences"*
(sayısız dizi) diye geçiyor ve haklı: yüklenecek sabit 12 bitlik
immediate alanına sığıyorsa tek `addi` yeter, sığmıyorsa `lui` ile üst
20 bit, `addi` ile alt 12 bit ayrı ayrı yüklenir. Doğrulandı:
`li x5, 42` tek buyruk, `li x6, 100000` iki buyruk oluyor.

Bu, Bölüm 58.3'teki 12 bitlik immediate sınırının pratikteki
karşılığı. 100000 sayısı `0x186A0`; `lui` üst kısmı (`0x18`)
yerleştiriyor, `addi` kalan `1696`'yı ekliyor. `0x18 << 12 = 98304`,
`98304 + 1696 = 100000` ✔

**Sıfırla karşılaştırma:**

| Sözde-buyruk | Gerçek buyruk |
|--------------|---------------|
| `seqz rd, rs` | `sltiu rd, rs, 1` |
| `snez rd, rs` | `sltu rd, zero, rs` |
| `sltz rd, rs` | `slt rd, rs, zero` |
| `sgtz rd, rs` | `slt rd, zero, rs` |

`seqz` (sıfıra eşitse 1) numarası zarif: işaretsiz karşılaştırmada
"1'den küçük" demek "sıfıra eşit" demektir, çünkü işaretsiz sayılarda
1'in altındaki tek değer 0'dır.

**Sıfırla dallanma:**

| Sözde-buyruk | Gerçek buyruk |
|--------------|---------------|
| `beqz rs, L` | `beq rs, zero, L` |
| `bnez rs, L` | `bne rs, zero, L` |
| `blez rs, L` | `bge zero, rs, L` |
| `bgez rs, L` | `bge rs, zero, L` |
| `bltz rs, L` | `blt rs, zero, L` |
| `bgtz rs, L` | `blt zero, rs, L` |

**Operand takasıyla dallanma:**

| Sözde-buyruk | Gerçek buyruk |
|--------------|---------------|
| `bgt rs, rt, L` | `blt rt, rs, L` |
| `ble rs, rt, L` | `bge rt, rs, L` |
| `bgtu rs, rt, L` | `bltu rt, rs, L` |
| `bleu rs, rt, L` | `bgeu rt, rs, L` |

Bu grup, RV32I'ın neden yalnızca altı dallanma buyruğuna ihtiyaç
duyduğunu açıklıyor. `blt` varsa `bgt`'ye gerek yok — **operandları
ters çevirmek yeterli.** Doğrulandı: `bgt x5, x6, L` yazdığımızda
assembler `blt t1, t0, L` üretiyor, yani `x6` ve `x5` yer değiştirmiş.

Bölüm 59.3'teki 47 sayısı bu tasarım kararı sayesinde bu kadar
küçük kalabiliyor. Aksi hâlde altı yerine on iki dallanma buyruğu
gerekirdi.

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

`ret` satırı, Bölüm 61'de prosedürleri işlerken merkeze oturacak:
`x1` dönüş adresini tutar (`ra`), `jalr x0, 0(x1)` de "oraya atla ama
yeni bir dönüş adresi kaydetme" demektir.

`call` ve `tail`'in iki buyruğa açılmasının sebebi de mesafe:
`jal`'ın erimi 20 bitlik immediate ile sınırlıdır; daha uzak bir
adrese gitmek için önce `auipc` ile üst bitler kurulur.

Kayan noktalı sözde-buyruklar (`fmv.s`, `fabs.s`, `fneg.s` ve `.d`
karşılıkları) da tabloda var; hepsi `fsgnj` ailesine dayanıyor ama
`F`/`D` uzantıları bu dersin kapsamı dışında (Bölüm 56.4).

## 60.4 Disassembly'yi doğru okumak

Bu bölümün pratik sonucu bir araç ayrıntısında. `objdump`
varsayılan olarak makine kodunu **tekrar sözde-buyruklara çevirip**
gösterir; gerçek buyruğu görmek için `-M no-aliases` gerekir.

Yöntem ve Kaynaklar bölümünde bu bayrağın "öğretici" olduğu söylenmişti; sebebi
şimdi görülebiliyor. Aynı nesne dosyasının iki okunuşu:

| `objdump -d` | `objdump -d -M no-aliases` |
|--------------|---------------------------|
| `ret` | `jalr zero, 0(ra)` |
| `j 60` | `jal zero, 60` |
| `not s0, t0` | `xori s0, t0, -1` |
| `li t0, 42` | `addi t0, zero, 42` |

Soldaki sütun okumayı kolaylaştırır; sağdaki sütun **işlemcinin
gerçekte ne gördüğünü** gösterir. Bölüm 63–67'de veri yolu tasarlarken
ikinci sütun geçerlidir — donanım `ret` diye bir şey bilmez, yalnızca
`jalr` bilir.

Bu ayrım aynı zamanda Bölüm 59.3'teki sayımın neden 47'de kaldığını
da açıklıyor: sözde-buyruklar sayıya dahil değil, çünkü donanımda
karşılıkları yok.

---

**Bölüm 60 kaynak notu**

- **19.1-19.2** — Sözde-buyrukların gerekçesi ve `x0` merkezli
  kuruluşu bu kitabın düzenlemesidir; slaytlar tabloları veriyor,
  mantığı açıklamıyor. `j` ve `not` örneklerinin sözlü olarak
  "derleyici numarası" diye ifşa edilmesi **hocanın anlatımından**.
- **60.3** — `lecture08.pdf` s.26-27 (görsel olarak okundu).
  Tablolar slayttadır. **Bütün açılımlar bu ortamda
  `riscv64-unknown-elf-as` ile assemble edilip
  `objdump -M no-aliases` ile geri okunarak doğrulanmıştır**;
  gösterilen gerçek buyruklar assembler'ın fiilî çıktısıdır.
  `li`'nin sabit büyüklüğüne göre bir veya iki buyruğa açılması,
  `seqz`'in `sltiu` numarası ve dallanma çiftlerinin operand
  takasıyla kurulması bu kitabın eklemesidir.
- **60.4** — `-M no-aliases` karşılaştırması bu ortamda üretilmiştir.
- **Kapsam notu.** Ders 16'da hoca bu konuyu Venus simülatöründe
  canlı gösteriyor; bu kitapta aynı sonuçlar GNU araç zinciriyle
  üretilmiştir (Venus bu ortamda yok).
- **Kod durumu:** Bu bölümdeki bütün açılımlar assembler ile
  doğrulandı ✔.

---
