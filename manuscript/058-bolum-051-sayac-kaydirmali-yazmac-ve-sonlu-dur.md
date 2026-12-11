# Bölüm 51 — Sayaç, Kaydırmalı Yazmaç ve Sonlu Durum Makineleri

Bölüm 50'de tek bir flip-flop ve N bitlik yazmaç vardı. Bu bölümde
aynı yapı taşlarından **iş yapan** devreler kuruluyor: sayan, kaydıran
ve durum değiştiren devreler.

## 51.1 Sayaç (counter)

`week4/counter.v`:

```verilog
module counter
#(parameter N = 4)
(
input clk,
input rstn,
input en_i,
output reg [N-1:0] count_o
);

always @(posedge clk) begin
    if (!rstn) begin
        count_o <= 0;
    end else begin
        if (en_i) begin
            count_o <= count_o + 1;
        end
    end
end

endmodule
```

Yapı Bölüm 50.3'teki senkron aktif-düşük reset kalıbının aynısı; tek
fark, `d_i`'yi almak yerine kendi değerine bir eklemesi. Yazmacın
çıkışının kendi girişine geri beslenmesi, ardışıl devrenin tanımındaki
"geçmiş değere bağlılık"ın en yalın örneği.

`en_i` sinyali bir **etkinleştirme (enable)** girişidir: sıfır olduğu
sürece `count_o <= count_o + 1` satırı hiç çalışmaz ve sayaç değerini
korur. Buradaki ince nokta, `else` dalının olmamasıdır — `en_i` sıfırken
`count_o`'ya hiçbir atama yapılmaz, ki ardışıl bir blokta bunun anlamı
"değeri koru"dur. Bölüm 49'da aynı şey birleşik bir blokta olsaydı
istenmeyen bir latch üretirdi; burada zaten flip-flop istiyoruz,
sorun yok.

**Doğrulama.** N=4 için sayaç çalıştırıldı:

```
  çevrim | count
    0    |   1  (0001)
    ...
   14    |  15  (1111)
   15    |   0  (0000)  <-- sardı
   16    |   1  (0001)
   17    |   2  (0010)
   en=0  |   2  (değer korunuyor)
   en=0  |   2
```

Dört bitlik sayaç 15'ten sonra sıfıra sarıyor (taşma sessizce
yutuluyor — Bölüm 44.3'ün bir başka görünümü) ve `en_i` düşürülünce
değerini koruyor.

> **Slayt ile depo arasında küçük bir fark.** Slayttaki `counter`
> kodunda `reg [N-1:0] count;` diye bir satır var ama bu sinyal hiç
> kullanılmıyor; atamalar doğrudan `count_o`'ya yapılıyor. Depodaki
> dosyada bu ölü tanım temizlenmiş. İşlevsel bir fark yaratmıyor.

## 51.2 Kaydırmalı yazmaç (shift register)

`week4/shreg.v` üç işlevi bir arada barındırıyor: paralel yükleme,
kaydırma ve değeri koruma.

```verilog
reg [N-1:0] r_reg;

always @(posedge clk) begin
    if (!rstn) begin
        r_reg <= 0;
    end else begin
        if (load_i) begin
            r_reg        <= loadval_i;          // paralel yükle
        end else if (en_i) begin
            r_reg[0]     <= datain_i;           // seri giriş
            r_reg[N-1:1] <= r_reg[N-2:0];       // bir bit sola kaydır
        end else begin
            r_reg        <= r_reg;              // koru
        end
    end
end

assign dataout_o = r_reg[N-1];
```

Kaydırma işi iki satırda yapılıyor ve mekanizması **dilimleme
(slicing)**: `r_reg[N-1:1] <= r_reg[N-2:0]` her biti bir üst konuma
taşıyor, `r_reg[0] <= datain_i` ise boşalan en alt biti dışarıdan
gelen veriyle dolduruyor. En üstteki bit `dataout_o`'dan dışarı
çıkıyor.

Burada `<=` (nonblocking) atamanın neden zorunlu olduğu somut olarak
görülüyor. Nonblocking atamalarda sağ taraflar **hep birlikte, eski
değerlerle** okunur, sonra hepsi aynı anda yazılır. Blocking (`=`)
kullanılsaydı satırlar sırayla işlenir ve `r_reg[N-2:0]` okunurken
zaten güncellenmiş değerler görünürdü — devre kaydırmaz, bozulurdu.
Hocanın "saate bağlı her değişkende mutlaka `<=` kullanın" vurgusunun
sebebi budur.

**Doğrulama.** `8'b0000_0001` yüklenip kaydırıldı:

```
  çevrim | r_reg     | dataout_o (=r_reg[7])
    0    | 00000001  |   0
    1    | 00000010  |   0
    2    | 00000100  |   0
    3    | 00001000  |   0
    4    | 00010000  |   0
    5    | 00100000  |   0
    6    | 01000000  |   0
    7    | 10000000  |   1   <-- 1 MSB'ye ulaştı
    8    | 00000000  |   0

  seri giriş: en_i=1 iken datain_i=1 verilince
    r_reg = 00000001
    r_reg = 00000010  (sola kaydı)
```

Tek bir `1`, yedi çevrimde en alttan en üste yürüyüp sekizincide
dışarı çıkıyor. Sola kaydırmanın ikiyle çarpma olduğunu Bölüm 43.3'te
görmüştük; tablodaki değerler (1, 2, 4, 8, 16, 32, 64, 128) bunun
doğrudan kanıtı.

## 51.3 Sonlu durum makineleri

Slayt FSM'nin iki temel yapısını blok şemayla veriyor. İkisinde de
üç parça var — sonraki durum mantığı (next state logic), durum
yazmacı ve çıkış mantığı (output logic) — ama bağlantıları farklı:

**(a) Moore:** çıkış mantığının girdisi yalnızca **durumdur**.
Çıkış, o an hangi durumda olunduğuna bağlıdır; giriş sinyali çıkışa
doğrudan gitmez.

**(b) Mealy:** çıkış mantığının girdisi hem **durum hem giriştir**.
Aynı durumda olsanız bile, girişe göre farklı çıkış üretebilir.

Ders bu iki yapıyı aynı üç durumlu örnek üzerinde karşılaştırıyor:
durumlar S0, S1, S2; giriş X; çıkış Y.

### Moore makinesi

Durum diyagramı ve `week4/fsm_moore.v` birebir örtüşüyor:

| Durum | Çıkış | X=0 → | X=1 → |
|-------|-------|-------|-------|
| S0 | Y=0 | S2 | S1 |
| S1 | Y=0 | S0 | S2 |
| S2 | **Y=1** | S0 | S2 (kendine) |

Kod, Verilog'da FSM yazmanın standart kalıbını kullanıyor:

```verilog
reg [1:0] state;

localparam S0 = 2'b00;
localparam S1 = 2'b01;
localparam S2 = 2'b10;

always @(posedge clk) begin
    if (!rstn) begin
        state <= S0;
        y_o   <= 0;
    end else begin
        case (state)
            S0 : begin
                y_o <= 0;
                if (!x_i) state <= S2; else state <= S1;
            end
            ...
            default: begin
            end
        endcase
    end
end
```

`localparam` kullanımı dikkate değer: durum adları sihirli sayılar
yerine isimlendirilmiş sabitlerle tanımlanmış. `default` dalı boş ama
var — iki bitlik `state` dört değer alabilirken yalnızca üçü
kullanıldığı için, tanımsız durumda ne olacağının belirtilmesi
gerekiyor.

### Mealy makinesi

Aynı durum geçişleri, ama çıkış artık geçişin üzerinde:

| Geçiş | Diyagramda Y | Koddaki `y_o` |
|-------|--------------|---------------|
| S0 --X=0--> S2 | 1 | 1 ✔ |
| S0 --X=1--> S1 | **0** | **1** ✖ |
| S1 --X=0--> S0 | 0 | 0 ✔ |
| S1 --X=1--> S2 | 1 | 1 ✔ |
| S2 --X=0--> S0 | 0 | 0 ✔ |
| S2 --X=1--> S2 | 1 | 1 ✔ |

**Bir tutarsızlık var.** Slayttaki durum diyagramı S0'dan S1'e geçişi
`X == 1 / Y <= 0` diye etiketliyor, ama hem slayttaki kod hem
depodaki `fsm_mealy.v` o dalda `y_o <= 1` yazıyor:

```verilog
S0 : begin
    if (!x_i) begin
        y_o   <= 1;
        state <= S2;
    end else begin
        y_o   <= 1;      // <-- diyagram burada Y <= 0 diyor
        state <= S1;
    end
end
```

İki dalın da `y_o <= 1` demesi, S0'ın çıkışının girişten bağımsız
hâle gelmesi anlamına geliyor — yani o durum için Mealy davranışı
kayboluyor. Diyagram mı koda göre, kod mu diyagrama göre
düzeltilmeli, ders bunu söylemiyor. Bu kitap ikisini de olduğu gibi
kaydediyor ve tutarsızlığı işaretliyor.

### İkisini yan yana çalıştırmak

Aynı X dizisi iki makineye birden verildi:

```
  #  | x | Moore durum -> sonraki | y_moore || Mealy durum -> sonraki | y_mealy
  0  | 0 |   S2   ->   S0        |    1    ||   S2   ->   S0        |    0
  1  | 1 |   S0   ->   S1        |    0    ||   S0   ->   S1        |    1
  2  | 1 |   S1   ->   S2        |    0    ||   S1   ->   S2        |    1
  3  | 0 |   S2   ->   S0        |    1    ||   S2   ->   S0        |    0
  4  | 1 |   S0   ->   S1        |    0    ||   S0   ->   S1        |    1
  5  | 1 |   S1   ->   S2        |    0    ||   S1   ->   S2        |    1
  6  | 0 |   S2   ->   S0        |    1    ||   S2   ->   S0        |    0
  7  | 0 |   S0   ->   S2        |    0    ||   S0   ->   S2        |    1
```

**Durum dizileri birebir aynı**, çünkü iki makinenin geçiş tablosu
özdeş. Farklılık yalnızca çıkışta: `y_moore` yalnızca S2'den çıkarken
1 oluyor (satır 0, 3, 6), `y_mealy` ise farklı satırlarda 1 oluyor.

Satır 1 ve 4, yukarıda işaret edilen tutarsızlığın simülasyondaki
görüntüsü: S0'dan X=1 ile S1'e geçilirken `y_mealy = 1`, oysa diyagram
0 diyor.

> **Kayıtlı (registered) Moore çıkışı.** Tablonun bir başka ayrıntısı
> daha var. Ders kitaplarındaki klasik Moore makinesinde çıkış,
> **o anki durumun** birleşik bir fonksiyonudur. Buradaki kodda ise
> `y_o` saat bloğunun içinde `<=` ile atanıyor, yani kaydediliyor.
> Sonuç: saat kenarında `case (state)` **kenar öncesindeki** durumu
> okur ve `y_o` bir çevrim gecikmeli olarak ortaya çıkar. Tabloda
> `y_moore = 1` satırları, S2'de *olunan* çevrimde değil, S2'den
> *çıkılan* çevrimde görünüyor. Bu yanlış değil — yaygın ve çoğu zaman
> tercih edilen bir tasarım kalıbı, çünkü çıkış temiz bir flip-flop
> çıkışıdır ve glitch içermez. Ama "Moore çıkışı anlıktır" diye
> ezberlemiş biri için sürpriz olur.

### FSM Verilog'u bu derste anlatılmıyor

Bir kapsam notu: `lecture04.pdf`'in FSM Verilog slaydı (s.13), aslında
kod içermeyen bir **yönlendirme slaydı**. Hocanın kendi "Mantıksal
Devre Tasarımı" serisinin Ders 11, 12, 13 ve 14 videolarının ekran
görüntülerini yan yana koyup "bu konular orada işlendi" diyor. Aynı
şey ripple-carry adder slaydında da yapılmıştı (`lecture04.pdf` s.4,
Ders 8-9-10'a yönlendirme).

Bu, Yöntem ve Kaynaklar bölümünde kurulan çerçevenin slayt düzeyindeki kanıtı: iki
ders bilinçli olarak üst üste biniyor ve hoca tekrar anlatmak yerine
diğer seriye gönderiyor.

---

**Bölüm 51 kaynak notu**

- **10.1-10.2** — `lecture04.pdf` s.8 (görsel olarak okundu). Her iki
  kod da depodaki dosyalarla aynıdır; tek fark slayttaki kullanılmayan
  `reg [N-1:0] count;` satırıdır. Sayaç ve kaydırmalı yazmaç
  simülasyonları bu ortamda çalıştırıldı; slaytta ve videoda dalga formu
  yok. Nonblocking atama zorunluluğu vurgusu **hocanın sözlü
  anlatımından**; kaydırma örneğiyle gerekçelendirmesi bu kitaba aittir.
- **51.3** — s.9-12. Moore/Mealy blok şemaları s.9'da, durum
  diyagramları ve kodlar s.10-12'de (görsel olarak okundu). Kodlar
  depodaki `fsm_moore.v` ve `fsm_mealy.v` ile birebir aynıdır.
  Diyagram-kod tutarsızlığı (S0 → S1 geçişinde Y) slaydın yüksek
  çözünürlüklü okunmasıyla saptandı ve simülasyonla doğrulandı.
  İki makinenin karşılaştırmalı çalıştırılması ve kayıtlı Moore çıkışına
  dair not bu kitaba aittir.
- **Kod durumu:** `week4/counter.v`, `shreg.v`, `fsm_moore.v`,
  `fsm_mealy.v` — dördü de `-Wall` ile uyarısız derlendi ve
  çalıştırıldı ✔.
