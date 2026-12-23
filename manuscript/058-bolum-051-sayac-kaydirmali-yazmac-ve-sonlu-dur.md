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

Yapı Bölüm 50.3'teki senkron aktif-düşük reset kalıbını izliyor;
yazmaç `d_i`'yi almak yerine kendi değerinin bir fazlasını alıyor ve
aşağıda anlatılan `en_i` girişiyle denetleniyor. Yazmacın çıkışının kendi girişine geri beslenmesi, ardışıl devrenin tanımındaki
"geçmiş değere bağlılık"ın en yalın örneği.

`en_i` sinyali bir **etkinleştirme (enable)** girişidir: sıfır olduğu
sürece `count_o <= count_o + 1` satırı hiç çalışmaz ve sayaç değerini
korur.
Buradaki ince nokta, `if (en_i)` koşulunun bir `else` dalının olmamasıdır — `en_i` sıfırken `count_o`'ya hiçbir atama yapılmaz, ki ardışıl bir blokta bunun anlamı "değeri koru"dur.
Aynı eksik atama kombinasyonel bir blokta olsaydı, Bölüm 49'da anlatıldığı gibi istenmeyen bir latch üretirdi; burada zaten flip-flop amaçlandığı için sorun yok.

**Beklenen davranış.** N=4 için koda göre beklenen değerler:

```
  çevrim | count_o
  reset  |   0  (0000)
    0    |   1  (0001)
    ...
   14    |  15  (1111)
   15    |   0  (0000)  <-- sardı
   16    |   1  (0001)
   17    |   2  (0010)
  en_i=0 |   2  (değer korunuyor)
  en_i=0 |   2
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
Aşağıda modülün gövdesi veriliyor; modül başlığı ile parametre ve port tanımları dışarıda bırakılmıştır (`loadval_i` N bitlik, diğer giriş ve çıkışlar tek bitliktir).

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
`load_i` ve `en_i` birlikte 1 ise `if` sırası gereği yükleme önceliklidir.

Burada `<=` (nonblocking) atamanın neden kullanıldığı somut olarak
görülüyor. Nonblocking atamalarda sağ taraflar **hep birlikte, saat
kenarından önceki (eski) değerlerle** okunur, sonra hepsi aynı anda
yazılır. Bu satır sırasıyla blocking (`=`) kullanılsaydı önce
`r_reg[0]` güncellenir, ikinci satır bu yeni değeri okurdu; `datain_i`
aynı çevrimde hem 0. hem 1. bite yazılır, 0. bitin eski değeri
kaybolurdu. Satırların yeri değiştirilseydi sonuç doğru çıkardı; yani
blocking atamada davranış yazım sırasına bağlıdır. `<=` bu bağımlılığı
ve aynı saat kenarında çalışan bloklar arasındaki yarış durumunu
ortadan kaldırır. Hocanın "saate bağlı her değişkende mutlaka `<=` kullanın" vurgusunun
sebebi budur.

**Beklenen davranış.** `8'b0000_0001` yüklenip kaydırıldığında koda
göre beklenen değerler (N=8; yüklemeden sonra `load_i=0`, `en_i=1`,
`datain_i=0`):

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

  seri giriş (r_reg başlangıçta 00000000, en_i=1):
    datain_i=1 -> r_reg = 00000001
    datain_i=0 -> r_reg = 00000010  (sola kaydı)
```

Tek bir `1`, yedi kaydırmada en üst bite ulaşıyor ve aynı anda
`dataout_o`'da görünüyor; sekizinci kaydırmada yazmaçtan düşüyor. Sola
kaydırmanın ikiyle çarpma olduğu Bölüm 43.3'te gösterilmişti;
tablodaki 1, 2, 4, …, 128 dizisi bunu örnekliyor.
Sayı işaretsiz yorumlandığında eşitlik, alttan 0 girdiği ve üstten 1 düşmediği sürece geçerlidir; son satırda 128'in ardından 0 gelmesi taşmanın sonucudur.

## 51.3 Sonlu durum makineleri

Sonlu durum makinesi (finite state machine, FSM), sonlu sayıda durumdan birinde bulunan ve her saat kenarında mevcut duruma ve girişe göre sonraki duruma geçen ardışıl devredir.
Slayt FSM'nin iki temel yapısını blok şemayla veriyor. İkisinde de
üç parça var — sonraki durum mantığı (next state logic), durum
yazmacı ve çıkış mantığı (output logic) — ama bağlantıları farklı:

**(a) Moore:** çıkış mantığının girdisi yalnızca **durumdur**.
Çıkış, o an hangi durumda olunduğuna bağlıdır; giriş sinyali çıkışa
doğrudan gitmez.

**(b) Mealy:** çıkış mantığının girdisi hem **durum hem giriştir**.
Makine aynı durumda kalsa bile girişe göre farklı çıkış üretebilir.

Ders bu iki yapıyı aynı üç durumlu örnek üzerinde karşılaştırıyor:
durumlar S0, S1, S2; giriş X; çıkış Y.

### Moore makinesi

Durum diyagramı ile `week4/fsm_moore.v`, durum geçişleri ve her duruma atanan çıkış değeri bakımından örtüşüyor (çıkışın zamanlamasındaki fark aşağıda, "Kayıtlı (registered) çıkışlar" notunda açıklanıyor):

| Durum | Çıkış | X=0 → | X=1 → |
|-------|-------|-------|-------|
| S0 | Y=0 | S2 | S1 |
| S1 | Y=0 | S0 | S2 |
| S2 | **Y=1** | S0 | S2 (kendine) |

Kod, FSM yazımında yaygın kalıplardan biri olan tek `always` bloklu
yazımı kullanıyor; sonraki durum mantığı, durum yazmacı ve çıkış aynı
blokta yer alıyor:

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
yerine isimlendirilmiş sabitlerle tanımlanmış. `default` dalı var
ama boş. İki bitlik `state` dört değer alabilirken yalnızca üçü
kullanılıyor; dal boş olduğu için `state` `2'b11` değerini alırsa
hiçbir atama yapılmaz ve makine reset gelene kadar bu durumda kalır.
Kurtarma istenen tasarımlarda bu dala `state <= S0;` gibi bir atama
yazılır.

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
kaydediyor ve tutarsızlığı işaretliyor. Diyagram esas alınırsa S0'ın
X=1 dalında `y_o <= 0` yazılması yeterlidir; böylece S0'da çıkış
girişe bağlı olur.

### İkisini yan yana çalıştırmak

Tablo, reset sonrası S0'dan X=0 ile S2'ye geçildikten sonraki andan
başlar; `y` sütunları saat kenarından sonraki değeri gösterir. Aynı X
dizisi iki makineye birden verildiğinde koda göre beklenen davranış:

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
özdeş. Farklılık yalnızca çıkışta: `y_moore`, saat kenarından önceki
durum S2 olduğunda 1 oluyor; bu dizide bu, S2'den çıkılan 0, 3 ve 6.
satırlara denk geliyor (X=1 ile S2'de kalınan geçişte de çıkış 1
olur).
`y_mealy` ise 1, 2, 4, 5 ve 7. satırlarda 1 oluyor. İki çıkışın bu tabloda hep birbirinin tersi olması bu X dizisine özgüdür; S2'de X=1 ile kalınan geçişte ikisi de 1 olur.

Satır 1 ve 4, yukarıda işaret edilen tutarsızlığın tablodaki
karşılığı: S0'dan X=1 ile S1'e geçilirken `y_mealy = 1`, oysa diyagram
0 diyor.

> **Kayıtlı (registered) çıkışlar.** Tablonun bir başka ayrıntısı
> daha var. Ders kitaplarındaki klasik Moore makinesinde çıkış,
> **o anki durumun** kombinasyonel bir fonksiyonudur. Buradaki kodda ise
> `y_o` saat bloğunun içinde `<=` ile atanıyor, yani kaydediliyor.
> Sonuç: saat kenarında `case (state)` **kenar öncesindeki** durumu
> okur ve `y_o` bir çevrim gecikmeli olarak ortaya çıkar. Tabloda
> `y_moore = 1` değeri, S2'ye girilen kenardan sonra değil, durumun S2
> olarak okunduğu bir sonraki kenardan sonra görünüyor.
> Bu yanlış değil — yaygın bir tasarım kalıbı: çıkış doğrudan bir flip-flop'tan geldiği için glitch içermez, karşılığında bir çevrim gecikir.
> Ama "Moore çıkışı anlıktır" diye
> ezberlemiş biri için sürpriz olur. Aynı durum Mealy kodu için de
> geçerlidir: `y_o` saat bloğunda atandığı için giriş değişikliği
> çıkışa hemen değil, bir sonraki saat kenarında, o andaki (durum,
> giriş) çiftine göre yansır. Klasik Mealy çıkışı ise durumun ve
> girişin kombinasyonel fonksiyonudur.

### FSM Verilog'u bu derste ayrıntılı anlatılmıyor

Bu derste FSM'nin Verilog'da yazımı kısa tutuluyor; ders, ayrıntı için
hocanın Mantıksal Devre Tasarımı serisinin 11-14. derslerine
yönlendiriyor.
Bu kitapta da ayrıntı, o seriye dayanan Kısım I'e (Bölüm 10–13) bırakılıyor.
Aynı yönlendirme ripple-carry toplayıcı konusunda da (aynı
serinin 8-10. dersleri) yapılmıştı. Bu, Yöntem ve Kaynaklar bölümünde
anlatılan iki seri arasındaki örtüşmenin bir örneği.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture)
serisinin 8. dersine dayanır; slaytlar
github.com/mbaykenar/computer-architecture deposunun lecture_notes/
klasöründeki lecture04.pdf ders notundan, kodlar aynı deponun
verilog/week4 klasöründendir.*
