# Bölüm 6 — Verilog HDL ve Gate-Level Modelleme

## 6.1 Verilog Nedir?

**Kısa tarihçe:**

| Yıl | Olay |
|---|---|
| 1984 | Phil Moorby & Prabhu Goel, Gateway Design Automation'da Verilog'u yaratıyor |
| 1990 | Cadence Design Systems, Gateway'i satın alıyor |
| 1991 | Cadence, OVI (Open Verilog International, bugünkü Accellera) aracılığıyla dokümantasyonu kamuya açıyor |
| 1995 | IEEE standardı oluyor: 1364-1995 |
| 2001 | Güncelleme: 1364-2001 |
| 2005 | Son (bu kitapta kullanılan) sürüm: 1364-2005 |

**HDL, programlama dili değildir.** C veya Python'da yazdığınız kod bir
işlemci üzerinde *sırayla çalışan buyruklar* haline gelir. Verilog'da
yazdığınız kod ise (senkronizasyon bloklarının dışında) eş zamanlı
(concurrent) çalışan, **fiziksel donanımı** tarif eder — her satır bir
kablo, bir kapı veya bir bellek elemanı demektir. Bu farkı unutup
"yazılımcı gibi" düşünmek, sentezlenemeyen ya da hiç istenmeyen donanım
üreten tasarımlara yol açar.

**Bu kitapta neden Verilog-2005 (SystemVerilog değil)?** Kursun ileride
hedeflediği açık kaynak tape-out akışı (OpenLane + Yosys, bkz. Yöntem ve Kaynaklar bölümü,
3.1, 5.3) henüz SystemVerilog'u tam desteklemiyor. Verilog-2005,
Icarus Verilog dahil tüm açık kaynak araçlarla sorunsuz çalışıyor —
bu kitaptaki tüm kod da bu sürüme sadık kalacak.

## 6.2 Gate-Level Modelleme

En düşük seviyeli modelleme biçimi: devreyi doğrudan **primitif Verilog
kapılarını** (`not`, `and`, `or`, `nand`, `nor`, `xor`, `xnor` — dilin
kendi içine gömülü, tanımlamaya gerek olmayan hazır modülleri) art arda
bağlayarak yazmak.

**Söz dizimi:** `kapı_türü örnek_adı (çıkış, giriş1, giriş2, ...);` —
**çıkış her zaman ilk parametre.** Örnek adı (`G1`, `G2`, ...) yalnızca
okunabilirlik/hata ayıklama içindir, işlevi etkilemez.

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
Okuması: `y_not = ~y`; `y_not_and_z = y_not & z` (yani `y'z`);
`F1 = x | y_not_and_z` (yani `x + y'z`). Doğruladım — testbench ile tüm
8 girdi kombinasyonunu tarayıp Bölüm 3.1'in F1 doğruluk tablosuyla
birebir eşleştiğini gördüm.

**Örnek 2 ve 3 — Bölüm 3.4'teki sadeleştirmenin gate-level kanıtı**

`ornek2.v` Bölüm 3.1'in `F2 = x'y'z+x'yz+xy'`'sini **sadeleştirmeden**
(3 AND + 1 OR, 4 kapı), `ornek3.v` ise Bölüm 3.4'te bulduğumuz sade hâli
`x'z+xy'`'yi (2 AND + 1 OR, 3 kapı) doğrudan koduyor:

```verilog
// ornek2.v — sadeleştirilmemiş (4 kapı)
and G3 (and1_out, x_not, y_not, z);   // x'y'z
and G4 (and2_out, x_not, y, z);       // x'yz
and G5 (and3_out, x, y_not);          // xy'
or  G6 (F2, and1_out, and2_out, and3_out);

// ornek3.v — sadeleştirilmiş (3 kapı)
and G3 (and1_out, x, y_not);          // xy'
and G4 (and2_out, x_not, z);          // x'z
or  G5 (F2, and1_out, and2_out);
```

**Doğrulama** — ikisini de aynı testbench'ten geçirip 8 girdiyi taradım:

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

Sekiz satırın hepsinde `F2_uzun = F2_kisa` — Bölüm 3.4'teki cebirsel
sadeleştirme burada davranışsal olarak doğrulanmış oldu. Bölüm 5.4'ün
gösterdiği gibi, FPGA hedefinde bu iki modül zaten aynı tek LUT'u
kaplayacaktı; buradaki kazanım fonksiyonel doğruluğu göstermek ve
(ASIC hedefinde geçerli olacak) kapı sayısı farkını somutlaştırmak.

*(Repo'da `ornek1–3.v` için hazır bir testbench yoktu; yukarıdaki
`tb_ornekler.v` bu kitap için yazıldı.)*

---

*Bölüm 5–6 kaynağı: Ders 7, `hafta03.pdf` (PLA/PAL/LUT tanımları ve
sentezleyici notu slayttan birebir doğrulandı — F2'nin LUT'a indirgenmesi
sözlü değil, doğrudan slaytta yazıyordu) ve `github.com/mbaykenar/
digital-logic-design` deposundaki `week3/ornek1-3.v`. Verilog tarihçesi
tarihleri slayttan alındı. Huawei/ihracat kontrolü bağlamı ve "yazılım
vs donanım" felsefesi tamamen videoya özgü, slaytta yok. `ornek1-3.v`
Icarus Verilog ile derlenip bu kitap için yazılan bir testbench üzerinden
simüle edildi, sıfır hata.*

---
