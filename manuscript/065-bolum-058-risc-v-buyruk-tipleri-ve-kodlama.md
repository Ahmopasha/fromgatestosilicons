# Bölüm 58 — RISC-V Buyruk Tipleri ve Kodlama

Bölüm 57, bir assembly buyruğunun donanımda bir kontrol sinyali demetine
karşılık geldiğini gösterdi. Bu bölüm, kontrol biriminin o sinyal demetini
üretmek için çözdüğü bilginin **32 bite nasıl kodlandığını** anlatıyor —
yani ISA sözleşmesinin kodlamaya ilişkin bir kesitini.

## 58.1 Alanlar

RISC-V'in temel buyruk kümesinde (RV32I) buyruklar 32 bit
genişliğindedir ve alanlara bölünür; C uzantısındaki 16 bitlik
sıkıştırılmış buyruklar bu bölümün dışındadır. Alanların buyruk
içindeki yerleşim düzenine format ya da tip denir; R-type bu
formatlardan biridir. Slaydın verdiği
isimlendirme, R-type buyruklardaki yerleşimle şöyledir:

```
 31        25 24     20 19     15 14  12 11      7 6           0
┌────────────┬─────────┬─────────┬──────┬─────────┬─────────────┐
│   funct7   │   rs2   │   rs1   │funct3│    rd   │   opcode    │
└────────────┴─────────┴─────────┴──────┴─────────┴─────────────┘
    7 bit       5 bit     5 bit   3 bit   5 bit       7 bit
```

| Alan | İşi |
|------|-----|
| `opcode` | Buyruğun temel işlemini ya da grubunu belirten alan (operation code, işlem kodu). |
| `rd` | Hedef yazmaç (register destination). Sonucu alır. |
| `funct3` | Ek opcode alanı. |
| `rs1` | Birinci kaynak yazmaç. |
| `rs2` | İkinci kaynak yazmaç. |
| `funct7` | Ek opcode alanı. |

Yazmaç alanlarının **5 bit** olması,
Bölüm 57.1'deki hesabın doğrudan sonucudur: 32 yazmacı adreslemek için
`log₂32 = 5` bit gerekir.

### Neden `funct3` ve `funct7` var?

Hocanın sözlü olarak açtığı gerekçe, slaytta "ek opcode alanı" diye
geçilen şeyin *nedenini* veriyor.

`opcode` 7 bit. Bu, yalnız bit genişliğine göre kuramsal olarak en
fazla **2⁷ = 128** farklı kod demek. RISC-V'te 32 bitlik buyrukların en
düşük iki biti `11` olarak sabit olduğundan ayırt edici olarak 5 bit
kalır; kullanılabilir ana opcode sayısı en çok 32'dir ve bunların bir
bölümü daha uzun buyruklara ayrılmıştır. Buyruk sayısı ise
büyüyebilir — Bölüm 57.6'da belirtildiği gibi x86'da yaklaşık 1.400
buyruk bulunuyor. RISC-V'te temel küme küçüktür; ek alanlar, benzer
işlemlerin tek `opcode` altında toplanmasını ve uzantılara kodlama
alanı kalmasını sağlar.

Çözüm, opcode'u tek bir alana sıkıştırmak yerine parçalara
dağıtmak:

| Alanlar | Kuramsal kombinasyon (yalnız bit sayısına göre) |
|---------|-------------------------------------------------|
| yalnız `opcode` (7 bit) | 128 |
| `opcode` + `funct3` | 1.024 |
| `opcode` + `funct3` + `funct7` | 131.072 |

Yani `funct3` ve `funct7`, opcode alanının uzantısıdır. Her formatta
bulunmazlar; bulunduklarında ise `opcode` gibi hep **aynı bit
konumlarında** dururlar. Bölüm 57.5'teki RISC felsefesinin üçüncü
maddesi buydu — "alanlar aynı bit konumlarında dursun". Aynı ilke yazmaç
alanları için de geçerlidir ve faydası Bölüm 63–64'te görülecek: donanım, buyruğun hangi tip olduğunu daha çözmeden `rs1` ve `rs2`
alanlarını yazmaç dosyasına verebilir, çünkü bu alanlar buyrukta
bulunduğunda hep aynı konumdadır; buyruk o alanı kullanmıyorsa okunan
değer yok sayılır.

## 58.2 R-type: yazmaçtan yazmaca

Bölüm 57.2'deki örneğin tam kodlaması:

```
add x9, x20, x21

 funct7    rs2     rs1   funct3    rd     opcode
0000000   10101   10100    000    01001  0110011
            ↑       ↑               ↑
            |       |               rd = 9 (x9)
            |       rs1 = 20 (x20)
            rs2 = 21 (x21)

→ 0000 0001 0101 1010 0000 0100 1011 0011 = 0x015A04B3
```

Alanlar birleştirilerek elde edilen kod `0x015A04B3`'tür; slayttaki
değer de budur.

Slayt on adet R-type buyruğun kodlama tablosunu veriyor. Aşağıdaki
kodlar, aynı işlenenlerle (`x9, x20, x21`) alanlar birleştirilerek elde
edilmiştir:

| Buyruk | `funct7` | `funct3` | `opcode` | Alanlardan elde edilen kod |
|--------|----------|----------|----------|----------------------------|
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

Alan değerleri slayttaki tabloyla aynıdır.

Tablo, `funct7`'nin ne işe yaradığını da gösteriyor. On buyruğun
hepsi aynı `opcode`'u (`0110011`) paylaşıyor ve `funct3` onları
ayırıyor. Ama iki çift var ki `funct3`'leri de aynı:

- `add` ve `sub` → ikisi de `funct3 = 000`
- `srl` ve `sra` → ikisi de `funct3 = 101`

Bu iki çifti ayıran şey `funct7[5]`, yani buyruğun 30. biti: `0000000`
yerine `0100000`. Yani **tek bir bit**, toplamayı çıkarmaya, mantıksal
kaydırmayı aritmetik kaydırmaya çeviriyor.

Bu kodlama donanımın yapısıyla da örtüşür. Bölüm 53.1'de görüldüğü gibi
toplama ile çıkarma aynı donanımı paylaşır ve aralarındaki fark tek
bir kontrol sinyalidir. RISC-V, R-type'ta bu seçimi kodlamada tek bir
bitle (`funct7[5]`) ayırt edilebilir kılmış. Bölüm 64.4'te ALU denetimi
tasarlanırken bu bit, `opcode` ve `funct3` ile birlikte çözülerek
Bölüm 53.1 ve 53.4'teki toplayıcı/çıkarıcı modülü `add_sub`'ın işlem
seçme girişi `op_i`'yi belirlemekte kullanılacak. Bitin anlamı `opcode`
ve `funct3`'e bağlıdır: 58.4'te anlatılan I-type formatında buyruğun üst
12 biti immediate'tir (buyruğun içine gömülü sabit) ve `addi`'de 30. bit
bu sabitin bir parçasıdır. Sabitle kaydırma buyrukları `srli` ile
`srai`'de ise kaydırma miktarı için immediate'in alt 5 biti yeter; üst
7 bit `funct7` gibi ayırt edici olarak kullanılır ve bu iki buyruğu yine
30. bit ayırır.

## 58.3 R-type'ın yetmediği yer

Slayt burada bir problem kuruyor.

Yazılımda dizi (array) yapıları sıkça kullanılır. Dizi elemanları
bellekte durur ve üzerlerinde işlem yapabilmek için önce yazmaç
dosyasına getirilmeleri (load) gerekir. Load için bellek adresi
verilmelidir ve RISC-V'te bellek adresi **bir yazmaç artı bir offset**
biçiminde verilir:

```asm
lw a3, 4(s2)
```

Okunuşu: `s2` (`x18`) yazmacındaki değere 4 ekle, bellekte o adresteki
değeri `a3` (`x13`) yazmacına yaz (ABI adları: Bölüm 59.1).

**Offset neden var?** Slaydın gerekçesi derleyici tarafında: dizi
elemanlarına erişirken derleyici, konumu derleme anında bilinen bir
sonraki elemanı getirmek için taban yazmacını değiştirmeden yalnızca
offset değeri daha büyük yeni bir buyruk üretebilir:

```asm
lw a3, 4(s2)      # dizinin bir elemanı
lw a4, 8(s2)      # bir sonraki eleman
```

Adresler bayt cinsindendir; 32 bitlik her eleman 4 bayt kapladığı için
offset 4'er artar. Taban adresi tutan yazmaç değişmiyor, yalnızca sabit
değişiyor.

**Peki bu offset nereye yazılacak?** R-type formatında üç yazmaç
adresi (`rs1`, `rs2`, `rd`) zaten yer kaplıyor; offset'e ayrılacak
alan yok. Eğer offset olarak `rs2` alanı kullanılsaydı, elde
yalnızca **5 bit** olurdu:

| Yaklaşım | Offset genişliği | Kaç farklı değer |
|----------|-----------------|------------------|
| R-type'ta `rs2` alanını kullanmak | 5 bit | 32 |
| I-type'ta ayrı `immediate` alanı | 12 bit | 4.096 |

Slaydın ifadesiyle, 5 bitle yalnızca 32 değer üretilebilirdi ve bu
derleyicinin verimsiz kod üretmesine yol açardı: aralığın dışında kalan
her erişim için adresin önce ek buyruklarla hesaplanması gerekirdi.
12 bitlik alan **128 kat** daha geniş bir offset aralığı sağlıyor:
işaretli olarak −2.048 … +2.047 bayt.

Çözüm, hocanın sözlü olarak vurguladığı biçimiyle şu: I-type'ta
**ikinci kaynak yazmaçtan feragat edilmiş**, `rs2` ve `funct7` alanları
birlikte 12 bitlik immediate'e dönüştürülmüş. Store ise iki kaynak
yazmaca ihtiyaç duyduğundan S-type'ta `rs2` korunmuş, gerekmeyen `rd`
alanı ile `funct7` alanı immediate'e ayrılmış.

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

**S-type.** Store işleminde durum farklı: taban adres `rs1`'den
alınır (buna immediate eklenir), yazılacak değer `rs2`'den alınır — yani **iki kaynak yazmaç** gerekir
ama **hedef yazmaç gerekmez.** Store hiçbir yazmaca yazmaz.

Boşalan `rd` alanı immediate'in bir kısmına ayrılıyor. Sonuç, 12
bitlik immediate'in **iki parçaya bölünmesi**:

```
 31        25 24     20 19     15 14  12 11      7 6           0
┌────────────┬─────────┬─────────┬──────┬─────────┬─────────────┐
│  imm[11:5] │   rs2   │   rs1   │funct3│ imm[4:0]│   opcode    │  S-type
└────────────┴─────────┴─────────┴──────┴─────────┴─────────────┘
```

İlk bakışta tuhaf görünen bu bölünme, aslında Bölüm 57.5'teki RISC
felsefesinin üçüncü maddesinin sonucudur: **`rs1`, `rs2` ve `funct3`
alanları R-type'takiyle tam olarak aynı bit konumlarında kalıyor.**
Immediate parçalanmış ama yazmaç adresleri yerinden oynamamış.
Donanım açısından bu, bir yazmaç adresini okumak için buyruk tipini
bilmeye gerek olmaması demek: kaynak yazmaç adresleri için formata göre
seçim yapan ek bir devre gerekmiyor.

### Özet tablo

Slaydın kapanış tablosu üç formatı ve beş buyruğu bir arada veriyor.
Temel kümede B, U ve J formatları da vardır; bu bölüm derste işlenen R,
I ve S formatlarıyla sınırlıdır.

| Buyruk | Format | `opcode` | `funct3` | `funct7` |
|--------|--------|----------|----------|----------|
| `add` | R | `0110011` | `000` | `0000000` |
| `sub` | R | `0110011` | `000` | `0100000` |
| `addi` | I | `0010011` | `000` | — |
| `lw` | I | `0000011` | `010` | — |
| `sw` | S | `0100011` | `010` | — |

Somut örnekler, alanlar birleştirilerek elde edilen kodlarla:

```
addi x9, x20, 100  →  0x064A0493
   imm[11:0] = 000001100100 = 100   rs1=20  funct3=000  rd=9  opcode=0010011

lw x9, 4(x20)      →  0x004A2483
   imm[11:0] = 000000000100 = 4     rs1=20  funct3=010  rd=9  opcode=0000011

sw x9, 40(x20)     →  0x029A2423
   imm[11:5]=0000001  rs2=9  rs1=20  funct3=010  imm[4:0]=01000  opcode=0100011
   birleştirilmiş immediate = 000000101000 = 40
```

Son satır S-type'ın bölünmüş immediate'ini fiilen gösteriyor: offset
değeri 40, buyruğun iki ayrı yerinden (31–25 numaralı bitlerdeki
`imm[11:5]` ve 11–7 numaralı bitlerdeki `imm[4:0]`) alınıp yeniden
birleştiriliyor.

`addi` ve `lw`'nin aynı formatı (I) kullanıp farklı `opcode`
taşıdığına dikkat. Format, alanların yerleşimini tanımlar. `opcode`
buyruk grubunu ve dolayısıyla formatı belirler; bu bölümdeki
formatlarda kesin işlem `funct3` ve gerektiğinde `funct7` ile seçilir. Aynı formatı birden çok `opcode`
kullanabilir.

## 58.5 Derste sözlü: ISA bir şartnamedir

Hocanın bu derste tekrarladığı çerçeve, Bölüm 57.3'teki tanımı
mesleki bir dile çeviriyor: ISA, donanımcı ile yazılımcı arasında
imzalanmış bir **şartname**dir. Donanımcı bu şartnameye bakarak
`control unit` ve `datapath` tasarlar; derleyiciyi yazan kişi de aynı
şartnameye güvenerek doğru sıfır ve birleri üreten bir araç geliştirir. İki taraf birbirinden
bağımsız çalışabilir, çünkü aralarında yazılı bir sözleşme vardır.

Bu bölümün tabloları o sözleşmenin kodlamaya ilişkin küçük bir kesitidir. `opcode = 0110011`,
`funct3 = 000` ve `funct7 = 0000000` görüldüğünde donanımın toplama
yapacağını, derleyicinin de bunu bilerek o bitleri üreteceğini güvence
altına alan şey bu sözleşmedir.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 14. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture07.pdf ders notundandır. Bu derse ait kod dosyası yoktur.*
