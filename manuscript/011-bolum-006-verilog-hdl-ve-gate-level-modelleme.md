# Bölüm 6 — Verilog HDL ve Gate-Level Modelleme

## 6.1 Verilog Nedir?

Verilog, sayısal devreleri tanımlamak, simüle etmek ve sentezlemek için kullanılan bir donanım tanımlama dilidir.

**Kısa tarihçe:**

| Yıl | Olay |
|---|---|
| 1984 | Phil Moorby & Prabhu Goel, Gateway Design Automation'da Verilog'u yaratıyor |
| 1989–1990 | Cadence Design Systems, Gateway'i satın alıyor |
| 1991 | Cadence, OVI (Open Verilog International; Accellera'nın öncüllerinden biri) aracılığıyla dokümantasyonu kamuya açıyor |
| 1995 | IEEE standardı oluyor: 1364-1995 |
| 2001 | Güncelleme: 1364-2001 |
| 2005 | IEEE 1364'ün son ayrı sürümü: 1364-2005 (bu kitapta kullanılan; standart 2009'da IEEE 1800 SystemVerilog ile birleştirildi) |

**HDL (Hardware Description Language, donanım tanımlama dili), programlama dili değildir.** C veya Python'da yazdığınız kod bir
işlemci üzerinde *sırayla çalışan buyruklar* haline gelir. Verilog'da
yazdığınız sentezlenebilir kod ise eş zamanlı (concurrent) çalışan
**fiziksel donanımı** — kabloları, kapıları, bellek elemanlarını — tarif
eder.
`always` ve (esas olarak simülasyonda kullanılan) `initial` gibi yordamsal blokların içindeki deyimler sırayla değerlendirilir, ama bu bloklar birbirlerine göre yine eş zamanlı çalışır.
Testbench, yani devreye girdi uygulayıp çıktılarını denetleyen ve yalnızca simülasyonda çalışan kod ise donanıma dönüşmez.
Bu farkı unutup
"yazılımcı gibi" düşünmek, sentezlenemeyen ya da hiç istenmeyen donanım
üreten tasarımlara yol açar.

**Bu kitapta neden Verilog-2005 (SystemVerilog değil)?** Kitabın ileride
hedeflediği açık kaynak tape-out akışında (OpenLane + Yosys; Kısım V'te ele alınır)
sentezi yapan Yosys, SystemVerilog'u yalnızca kısmen destekliyor.
Verilog-2005 ise Icarus Verilog ve Yosys gibi yaygın açık kaynak simülasyon
ve sentez araçlarınca geniş ölçüde destekleniyor — bu kitaptaki tüm kod da
bu sürüme sadık kalacak.

## 6.2 Gate-Level Modelleme

Bu kitapta ele alınan en düşük seviyeli modelleme biçimi: devreyi doğrudan
**ilkel Verilog kapılarını** (`not`, `and`, `or`, `nand`, `nor`, `xor`,
`xnor` gibi — dilin kendi içine gömülü, tanımlamaya gerek olmayan yerleşik
kapı ilkelleri (primitive)) art arda bağlayarak yazmak.

**Söz dizimi:** Çok girişli kapılar (`and`, `or`, `nand`, `nor`, `xor`,
`xnor`) için `kapı_türü örnek_adı (çıkış, giriş1, giriş2, ...);` —
**çıkış ilk uçtur (terminal).** `not` kapısının ise tek girişi vardır ve
bu giriş son uçta yer alır: `not G1 (çıkış, giriş);` (birden çok çıkış da
yazılabilir, giriş yine en sonda kalır). Örnek adı (`G1`, `G2`, ...) isteğe bağlıdır; okunabilirliğe ve hata ayıklamaya yarar, kapının işlevini etkilemez.

**Örnek 1 — Bölüm 3.1'deki `F1 = x + y'z`'nin gate-level hâli**
(`ornek1.v`):
```verilog
module ornek1
(
    input x,
    input y,
    input z,
    output F1
);

wire y_not;
wire y_not_and_z;

not G1 (y_not, y);
and G2 (y_not_and_z, y_not, z);
or  G3 (F1, x, y_not_and_z);

endmodule
```
`module ... endmodule` devre bloğunun sınırlarını, `input` ve `output`
giriş ve çıkış uçlarını, `wire` ise kapılar arasındaki iç bağlantıları
tanımlar. Okuması: `y_not = ~y`; `y_not_and_z = y_not & z` (yani `y'z`);
`F1 = x | y_not_and_z` (yani `x + y'z`).
Testbench ile 8 girdi kombinasyonunun hepsi tarandığında sonuç Bölüm
3.1'deki F1 doğruluk tablosuyla birebir eşleşiyor.

**Örnek 2 ve 3 — Bölüm 3.4'teki sadeleştirmenin gate-level kanıtı**

`ornek2.v` Bölüm 3.1'in `F2 = x'y'z+x'yz+xy'`'sini **sadeleştirmeden**
(2 NOT + 3 AND + 1 OR, 6 kapı), `ornek3.v` ise Bölüm 3.4'te bulduğumuz sade hâli
`x'z+xy'`'yi (2 NOT + 2 AND + 1 OR, 5 kapı) doğrudan kodluyor:

```verilog
// Modül başlığı ve wire bildirimleri ornek1.v'dekiyle aynı biçimdedir; burada kısaltıldı.
// ornek2.v — sadeleştirilmemiş (6 kapı)
not G1 (x_not, x);
not G2 (y_not, y);
and G3 (and1_out, x_not, y_not, z);   // x'y'z
and G4 (and2_out, x_not, y, z);       // x'yz
and G5 (and3_out, x, y_not);          // xy'
or  G6 (F2, and1_out, and2_out, and3_out);

// ornek3.v — sadeleştirilmiş (5 kapı)
not G1 (x_not, x);
not G2 (y_not, y);
and G3 (and1_out, x, y_not);          // xy'
and G4 (and2_out, x_not, z);          // x'z
or  G5 (F2, and1_out, and2_out);
```

**Doğrulama** — üç örnek (`ornek1`, `ornek2`, `ornek3`) aynı testbench'te sınanıp 8 girdi kombinasyonunun hepsi tarandı. Tabloda `F1(bekl)` Bölüm 3.1'deki beklenen değeri, yanındaki `F1` `ornek1`'in, `F2_uzun` `ornek2`'nin, `F2_kisa` ise `ornek3`'ün çıkışını gösterir; başlıkta `(esit mi?)` olarak geçen son sütundaki `OK`, `F1`'in beklenen değerle eşleştiğini ve `F2_uzun` ile `F2_kisa`'nın eşit olduğunu aynı anda denetler:

```
 x y z | F1(bekl) F1 | F2_uzun F2_kisa (esit mi?)
 0 0 0 |    0      0  |    0       0          OK
 0 0 1 |    1      1  |    1       1          OK
 0 1 0 |    0      0  |    0       0          OK
 0 1 1 |    0      0  |    1       1          OK
 1 0 0 |    1      1  |    1       1          OK
 1 0 1 |    1      1  |    1       1          OK
 1 1 0 |    1      1  |    0       0          OK
 1 1 1 |    1      1  |    0       0          OK
```

0 ve 1'den oluşan sekiz girdi kombinasyonunun hepsinde `F2_uzun = F2_kisa` — Bölüm 3.4'teki cebirsel
sadeleştirme burada işlevsel olarak doğrulanmış oldu. İki ifade de üç
girdili olduğundan FPGA hedefinde ikisi de tek bir LUT'a sığar (Bölüm
5.4). Buradaki kapı sayısı farkı (6'ya karşı 5) elle yazılan gate-level ağlara aittir. ASIC akışında sentezleyici mantığı en iyileyip standart hücrelere eşler; bu yüzden hücre sayısı yazılan kapı sayısıyla aynı olmak zorunda değildir. İki tanım aynı hücre ağına da inebilir.
Sonucu kullanılan sentez aracı, hücre kütüphanesi ve kısıtlar belirler.

*Bölüm 5–6 kaynağı: Mantıksal Devre Tasarımı serisinin Ders 7'si ve bu derse ait `hafta03.pdf` slayt dosyası;
[github.com/mbaykenar/digital-logic-design](https://github.com/mbaykenar/digital-logic-design)
deposunun `verilog/week3/` klasöründeki `ornek1.v`, `ornek2.v` ve `ornek3.v`
dosyaları.
Doğrulama çıktısı, bu kitap için yazılan bir testbench ile Icarus Verilog'da elde edildi.*
