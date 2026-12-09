# Bölüm 58 — RISC-V Buyruk Tipleri ve Kodlama

Bölüm 57, bir assembly buyruğunun kontrol sinyali demetinin adı
olduğunu gösterdi. Bu bölüm o demetin **32 bite nasıl paketlendiğini**
kuruyor — yani ISA sözleşmesinin harfi harfine yazılı hâlini.

## 58.1 Alanlar

RISC-V buyrukları 32 bit genişliğindedir ve alanlara bölünür. Slaydın
verdiği isimlendirme:

```
 31        25 24     20 19     15 14  12 11      7 6           0
┌────────────┬─────────┬─────────┬──────┬─────────┬─────────────┐
│   funct7   │   rs2   │   rs1   │funct3│    rd   │   opcode    │
└────────────┴─────────┴─────────┴──────┴─────────┴─────────────┘
    7 bit       5 bit     5 bit   3 bit   5 bit       7 bit
```

| Alan | İşi |
|------|-----|
| `opcode` | Buyruğun temel işlemi. Geleneksel adı budur. |
| `rd` | Hedef yazmaç (register destination). Sonucu alır. |
| `funct3` | Ek opcode alanı. |
| `rs1` | Birinci kaynak yazmaç. |
| `rs2` | İkinci kaynak yazmaç. |
| `funct7` | Ek opcode alanı. |

Alan genişlikleri tesadüf değil. Yazmaç alanlarının **5 bit** olması,
Bölüm 57.1'deki hesabın doğrudan sonucu: 32 yazmacı adreslemek için
`log₂32 = 5` bit gerekir.

### Neden `funct3` ve `funct7` var?

Hocanın sözlü olarak açtığı gerekçe, slaytta "ek opcode alanı" diye
geçilen şeyin *nedenini* veriyor.

`opcode` 7 bit. Bu, en fazla **2⁷ = 128** farklı buyruk demek. Ama
modern işlemcilerde çok daha fazlası var — Bölüm 57.7'de gördüğümüz
gibi x86'da 1400'ün üzerinde buyruk bulunuyor. 128 yetmez.

Çözüm, opcode'u tek bir alana sıkıştırmak yerine parçalara
dağıtmak:

| Alanlar | Ayırt edilebilir kombinasyon |
|---------|------------------------------|
| yalnız `opcode` (7 bit) | 128 |
| `opcode` + `funct3` | 1 024 |
| `opcode` + `funct3` + `funct7` | 131 072 |

Yani `funct3` ve `funct7`, opcode alanının uzantısıdır. Ama önemli
bir farkla: bu uzantılar buyruğun **sabit konumlarında** durur.
Bölüm 57.6'daki RISC felsefesinin üçüncü maddesi buydu — "alanlar
aynı bit konumlarında dursun". Faydası Bölüm 63'te görülecek:
donanım, buyruğun hangi tip olduğunu daha çözmeden `rs1` ve `rs2`
alanlarını yazmaç dosyasına verebilir, çünkü o bitler her zaman aynı
yerdedir.

## 58.2 R-type: yazmaçtan yazmaca

Bölüm 57.3'teki örneğin tam kodlaması:

```
add x9, x20, x21

 funct7    rs2     rs1   funct3    rd     opcode
0000000   10101   10100    000    01001  0110011
   ↑        ↑       ↑              ↑
   |      x21=21  x20=20         x9=9

→ 0000 0001 0101 1010 0000 0100 1011 0011 = 0x015A04B3
```

Slayttaki değer `0x015A04B3`; gerçek assembler'la üretilen değer de
aynı. Doğrulandı.

Slayt on adet R-type buyruğun kodlama tablosunu veriyor. Tamamı bu
ortamda assemble edilip karşılaştırıldı:

| Buyruk | `funct7` | `funct3` | `opcode` | Üretilen kod |
|--------|----------|----------|----------|--------------|
| `add` | `0000000` | `000` | `0110011` | `0x015A04B3` |
| `sub` | **`0100000`** | `000` | `0110011` | `0x415A04B3` |
| `sll` | `0000000` | `001` | `0110011` | `0x015A14B3` |
| `slt` | `0000000` | `010` | `0110011` | `0x015A24B3` |
| `sltu` | `0000000` | `011` | `0110011` | `0x015A34B3` |
| `xor` | `0000000` | `100` | `0110011` | `0x015A44B3` |
| `srl` | `0000000` | `101` | `0110011` | `0x015A54B3` |
| `sra` | **`0100000`** | `101` | `0110011` | `0x415A54B3` |
| `or` | `0000000` | `110` | `0110011` | `0x015A64B3` |
| `and` | `0000000` | `111` | `0110011` | `0x015A74B3` |

**On buyruğun onu da slayttaki tabloyla birebir uyuşuyor.**

Tablo, `funct7`'nin ne işe yaradığını da gösteriyor. On buyruğun
hepsi aynı `opcode`'u (`0110011`) paylaşıyor ve `funct3` onları
ayırıyor. Ama iki çift var ki `funct3`'leri de aynı:

- `add` ve `sub` → ikisi de `funct3 = 000`
- `srl` ve `sra` → ikisi de `funct3 = 101`

Bu iki çifti ayıran şey `funct7`'nin altıncı biti: `0000000` yerine
`0100000`. Yani **tek bir bit**, toplamayı çıkarmaya, mantıksal
kaydırmayı aritmetik kaydırmaya çeviriyor.

Bu tesadüf değil, bilinçli bir tasarım. Bölüm 53.1'de gördüğümüz gibi
toplama ile çıkarma aynı donanımı paylaşır ve aralarındaki fark tek
bir kontrol sinyalidir. RISC-V, o kontrol sinyalini doğrudan buyruk
kodlamasına yerleştirmiş. Bölüm 63'te ALU denetimini tasarlarken bu
bit doğrudan `add_sub`'ın `op_i` girişine gidecek.

## 58.3 R-type'ın yetmediği yer

Slayt burada bir problem kuruyor.

Yazılımda dizi (array) yapıları sıkça kullanılır. Dizi elemanları
bellekte durur ve üzerlerinde işlem yapabilmek için önce yazmaç
dosyasına getirilmeleri (load) gerekir. Load için bellek adresi
verilmelidir ve RISC-V'de bellek adresi **bir yazmaç artı bir offset**
biçiminde verilir:

```asm
lw a3, 4(s2)
```

Okunuşu: `s2` yazmacındaki değere 4 ekle, bellekte o adresteki değeri
`a3` yazmacına yaz.

**Offset neden var?** Slaydın gerekçesi derleyici tarafında: dizi
elemanlarına erişirken derleyici, bir sonraki elemanı getirmek için
yalnızca offset değerini artırarak yeni bir buyruk üretebilir:

```asm
lw a3, 4(s2)      # dizinin bir elemanı
lw a4, 8(s2)      # bir sonraki eleman
```

Taban adresi tutan yazmaç değişmiyor, yalnızca sabit değişiyor.

**Peki bu offset nereye yazılacak?** R-type formatında üç yazmaç
adresi (`rs1`, `rs2`, `rd`) zaten yer kaplıyor; offset'e ayrılacak
alan yok. Eğer offset olarak `rs2` alanı kullanılsaydı, elde
yalnızca **5 bit** olurdu:

| Yaklaşım | Offset genişliği | Kaç farklı değer |
|----------|-----------------|------------------|
| R-type'ta `rs2` alanını kullanmak | 5 bit | 32 |
| I-type'ta ayrı `immediate` alanı | 12 bit | 4 096 |

Slaydın ifadesiyle, 5 bitle yalnızca 32 değer üretilebilirdi ve bu
derleyicinin verimsiz kod üretmesine yol açardı. 12 bitlik alan
**128 kat** daha geniş adresleme sağlıyor: işaretli olarak
−2048 … +2047.

Çözüm, hocanın sözlü olarak vurguladığı biçimiyle şu: mühendisler
**ikinci kaynak yazmaçtan feragat edip** o alanı immediate'e
dönüştürmüş. İki yeni format bu şekilde doğmuş.

## 58.4 I-type ve S-type

**I-type.** `rs2` ve `funct7` alanları birleşip 12 bitlik bir
`imm[11:0]` alanı oluşturuyor:

```
 31                    20 19     15 14  12 11      7 6           0
┌────────────────────────┬─────────┬──────┬─────────┬─────────────┐
│       imm[11:0]        │   rs1   │funct3│    rd   │   opcode    │  I-type
└────────────────────────┴─────────┴──────┴─────────┴─────────────┘
```

Bir kaynak yazmaç (`rs1`), bir hedef yazmaç (`rd`) ve bir sabit.
`addi` ve `lw` bu formatı kullanır.

**S-type.** Store işleminde durum farklı: yazılacak adres `rs1`'den,
yazılacak değer `rs2`'den alınır — yani **iki kaynak yazmaç** gerekir
ama **hedef yazmaç gerekmez.** Store hiçbir yazmaca yazmaz.

Boşalan `rd` alanı immediate'in bir kısmına ayrılıyor. Sonuç, 12
bitlik immediate'in **iki parçaya bölünmesi**:

```
 31        25 24     20 19     15 14  12 11      7 6           0
┌────────────┬─────────┬─────────┬──────┬─────────┬─────────────┐
│  imm[11:5] │   rs2   │   rs1   │funct3│ imm[4:0]│   opcode    │  S-type
└────────────┴─────────┴─────────┴──────┴─────────┴─────────────┘
```

İlk bakışta tuhaf görünen bu bölünme, aslında Bölüm 57.6'daki RISC
felsefesinin üçüncü maddesinin sonucudur: **`rs1`, `rs2` ve `funct3`
alanları R-type'takiyle tam olarak aynı bit konumlarında kalıyor.**
Immediate parçalanmış ama yazmaç adresleri yerinden oynamamış.
Donanım açısından bu, bir yazmaç adresini okumak için buyruk tipini
bilmeye gerek olmaması demek — buyruk çözücünün işi ciddi biçimde
basitleşiyor.

### Özet tablo ve doğrulaması

Slaydın kapanış tablosu üç formatı ve beş buyruğu bir arada veriyor.
Hepsi bu ortamda assemble edilip alanlarına ayrıldı:

| Buyruk | Format | `opcode` | `funct3` | Doğrulama |
|--------|--------|----------|----------|-----------|
| `add` | R | `0110011` | `000` | ✔ |
| `sub` | R | `0110011` | `000` (+`funct7`) | ✔ |
| `addi` | I | `0010011` | `000` | ✔ |
| `lw` | I | `0000011` | `010` | ✔ |
| `sw` | S | `0100011` | `010` | ✔ |

Somut örnekler:

```
addi x9, x20, 100  →  0x064A0493
   imm[11:0] = 000001100100 = 100   rs1=20  funct3=000  rd=9  opcode=0010011

lw x9, 4(x20)      →  0x004A2483
   imm[11:0] = 000000000100 = 4     rs1=20  funct3=010  rd=9  opcode=0000011

sw x9, 8(x20)      →  0x009A2423
   imm[11:5]=0000000  rs2=9  rs1=20  funct3=010  imm[4:0]=01000  opcode=0100011
   birleştirilmiş immediate = 000000001000 = 8   ✔
```

Son satır S-type'ın bölünmüş immediate'ini fiilen gösteriyor: offset
değeri 8, buyruğun iki ayrı yerinden toplanıp yeniden birleştiriliyor.

`addi` ve `lw`'nin aynı formatı (I) kullanıp farklı `opcode`
taşıdığına dikkat: format buyruğun *şeklini*, opcode *ne yaptığını*
belirliyor. İkisi ayrı kavram.

## 58.5 Videoya özgü: ISA bir şartnamedir

Hocanın bu derste tekrarladığı çerçeve, Bölüm 57.4'teki tanımı
mesleki bir dile çeviriyor: ISA, donanımcı ile yazılımcı arasında
imzalanmış bir **şartname**dir. Donanımcı bu şartnameye bakarak
`control unit` ve `datapath` tasarlar; derleyiciyi yazan kişi de aynı
şartnameye güvenerek sıfır ve birleri üretir. İki taraf birbirinden
bağımsız çalışabilir, çünkü aralarında yazılı bir sözleşme vardır.

Bu bölümün tabloları o sözleşmenin metnidir. `opcode = 0110011` ve
`funct3 = 000` gördüğünde donanımın toplama yapacağını, derleyicinin
de bunu bilerek o bitleri üreteceğini garanti eden şey başka bir şey
değil.

---

**Bölüm 58 kaynak notu**

- **58.1** — `lecture07.pdf` s.23 (görsel olarak okundu). Alan
  isimleri, genişlikleri ve tanımları slayttadır. Opcode kombinasyon
  hesapları (128 / 1024 / 131072) bu kitapta yapılmıştır; hocanın
  sözlü anlatımı 7 bitin 128 buyruk demek olduğunu ve bunun
  yetmediğini belirtiyor, ara sayıları vermiyor.
- **58.2** — s.21-22 (s.22 görsel olarak okundu). `add x9, x20, x21`
  kodlaması ve on R-type buyruğun tablosu slayttadır. **On buyruğun
  tamamı bu ortamda `riscv64-unknown-elf-as` ile assemble edilip
  slayttaki alanlarla karşılaştırıldı; hepsi uyuşuyor.**
  `add`/`sub` ve `srl`/`sra` çiftlerinin yalnızca `funct7`'nin bir
  bitiyle ayrıldığı gözlemi ve bunun Bölüm 53.1 ile bağlantısı bu
  kitabın eklemesidir.
- **58.3** — s.24-25. Dizi erişimi gerekçesi, `lw a3,4(s2)` örneği ve
  "5 bit ile sadece 32 değer" argümanı slayttadır. Karşılaştırma
  tablosu ve 128 kat hesabı bu kitapta yapılmıştır. "İkinci kaynak
  yazmaçtan feragat" ifadesi **hocanın sözlü anlatımından**.
- **58.4** — s.26-27 (görsel olarak okundu). Üç formatın bit
  şemaları ve özet tablo slayttadır. `addi`, `lw`, `sw` örneklerinin
  kodlanması ve S-type immediate'inin iki parçadan yeniden
  birleştirilmesi bu ortamda doğrulandı. Alanların sabit konumda
  kalmasının buyruk çözücüye getirdiği kolaylık yorumu bu kitaba
  aittir.
- **58.5** — **Videoya özgü**; slayttaki tanımın (s.17) sözlü
  genişletilmiş hâlidir.
- **Kapsam notu.** Ders 14'ün video özetine göre RISC/CISC
  karşılaştırması da bu derste işlenmiştir; bu kitapta o konu, slayt
  sırasını izleyerek Bölüm 57.6'ya yerleştirilmiştir.
- **Kod durumu:** Bu bölümdeki bütün kodlamalar RISC-V GNU
  assembler'ı ile üretilip doğrulandı ✔. Depoda bu bölüme ait ayrı
  bir dosya yok; assembly örnekleri Bölüm 59'da başlıyor.

---
