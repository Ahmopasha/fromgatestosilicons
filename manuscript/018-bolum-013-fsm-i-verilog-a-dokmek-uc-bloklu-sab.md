# Bölüm 13 — FSM'yi Verilog'a Dökmek: Üç Bloklu Şablon

## 13.1 Altın Kural: Tasarım Kâğıtta Biter, Kod Sadece Tercümedir

Hocanın en sert vurgusu bu: yeni başlayanların en büyük hatası doğrudan
koda atlamak. *"Benim için tasarım, kod yazdığım an bitmiştir. Asıl
tasarım, müşteri isteklerinden durum diyagramını ve baloncukları kağıt
üzerinde çıkardığınız andır. Diyagram doğruysa kodlama sadece bir
amelelik/tercümedir."* Bölüm 12'nin yaptığı iş (devre → durum tablosu)
tam olarak bu kağıt aşaması — şimdi onu tercüme edeceğiz.

## 13.2 Üç Bloklu Şablon: Neden Ayrı `always`?

Standart bir Moore FSM, birbirinden **kesinlikle ayrı** üç parçadan
kurulur — hoca bu ayrımı karıştırmanın donanımda felakete yol açtığını
özellikle vurguluyor:

1. **Ardışıl blok** (`always @(posedge clk)`) — sadece durumu tutar:
   `state <= next_state;`
2. **Combinational blok — sonraki durum** (`always @(*)`) — `case(state)`
   ile, o anki durum ve girişe göre `next_state`'i hesaplar.
3. **Combinational blok — çıkış** (`always @(*)` ya da `assign`) — Moore
   olduğu için **sadece** `state`'e bakarak çıkışı üretir.

Durumu tutan hafıza ile sonraki durumu hesaplayan mantığın aynı bloğa
karışması (Bölüm 10.7'nin "kazara latch" tehlikesiyle aynı aile) —
ayrı tutmak hem okunabilirlik hem sentez güvenliği için şart.

## 13.3 Bölüm 12'nin FSM'sini Kodlamak

Trafik lambası örneğinin tam kodu slaytlara özgü ve elimde repo
karşılığı yok (bu örnek için `week6`'da ayrı bir dosya yok). Bunun
yerine, Bölüm 12'de zaten analiz ettiğimiz A/B durum makinesini
(A_next=Ax+Bx, B_next=A'x, y=A+B) **bu dersin öğrettiği şablonla**
yeniden yazıp çalıştırdım — analiz ettiğimiz devrenin doğrudan
sentezini görmüş olduk:

```verilog
module fsm_moore_3block (input clk, input rst_n, input x, output reg y);
localparam S00=2'b00, S01=2'b01, S10=2'b10, S11=2'b11;
reg [1:0] state, next_state;

// 1) SEQUENTIAL — sadece durumu tutar
always @(posedge clk, negedge rst_n) begin
    if (!rst_n) state <= S00;
    else         state <= next_state;
end

// 2) COMBINATIONAL — sonraki durum (Bölüm 12.2'nin geçiş tablosu)
always @(*) begin
    case (state)
        S00: next_state = x ? S01 : S00;
        S01: next_state = x ? S11 : S00;
        S10: next_state = x ? S10 : S00;
        S11: next_state = x ? S10 : S00;
        default: next_state = S00;
    endcase
end

// 3) COMBINATIONAL — çıkış (Moore, sadece state)
always @(*) begin
    case (state)
        S00: y = 1'b0;
        default: y = 1'b1;
    endcase
end
endmodule
```

Bölüm 12.2'nin tüm geçiş zincirini (S00→S01→S11→S00→S01→S11→S10→S10
kendine→S00) uçtan uca sürdüm — sekiz geçişin hepsinde beklenen çıkış
birebir çıktı. Analiz (Bölüm 12) ile sentez (burada) aynı devrede
buluştu.

## 13.4 Durum Kodlama: Binary vs One-Hot

4 durum için iki yaygın kodlama:
- **Binary:** 2 bit yeter (`00,01,10,11`) — az flip-flop, ama geçişte
  birden fazla bit aynı anda değişebilir.
- **One-Hot:** durum başına 1 bit (`0001,0010,0100,1000`) — 4 flip-flop
  gerekir (daha "israflı" görünür), ama her geçişte **sadece tek bir
  bit** değişir. Bu, hız ve glitch-önleme açısından FPGA'da tercih
  sebebi — hocanın notuna göre Vivado, siz binary yazsanız bile çoğu
  zaman sessizce one-hot'a **kendisi** dönüştürüyor.

Aynı FSM'yi one-hot ile de yazıp, ikisine **aynı rastgele girdi
dizisini** verdim:
```
x=0 -> y_binary=0  y_onehot=0    OK
x=1 -> y_binary=1  y_onehot=1    OK
... (10 rastgele değerin hepsi)                OK
```
Kodlama, gözlemlenebilir davranışı (çıkışı) hiç değiştirmiyor — sadece
iç temsili. Tam da bu yüzden sentezleyici bunu sizin yerinize özgürce
değiştirebiliyor.

## 13.5 K-Map Ödev Hataları ve Bir Canlı Hata Yakalama

Ders, öğrencilerin K-Map ödevlerindeki iki sık hatayı düzelterek
açılıyor — Bölüm 4.3'ün kuralının pratikte nasıl çiğnendiğine iyi bir
örnek: (1) 3'lü/5'li gibi 2'nin kuvveti olmayan gruplamalar, (2) bir
X (don't-care) büyük bir gruplamaya yaramıyorsa yine de 1 kabul edip
gereksiz kapı israfına yol açmak — kural net: **X size daha büyük bir
grup vermiyorsa, 0 kabul edin.**

Ayrıca hoca, trafik lambası kodunu canlı anlatırken kendi yazdığı
`if(TA==0)` satırının aslında `if(TA==1)` olması gerektiğini fark edip
düzeltiyor — ve bunu bir ders malzemesine çeviriyor: en tecrübeli
mühendis bile dalgınlıkla mantık hatası yapabilir, bu yüzden simülasyon
ve code review (kod gözden geçirme) atlanamaz bir güvenlik ağı.

## 13.6 Ek: Gerçek Trafik Lambası Kodu Bulundu

Bir sonraki dersi hazırlarken `week7` klasörüne bakarken fark ettim:
`fsm_ornek4.v`, tam olarak bu dersin trafik lambası örneği —
`ta_i`/`tb_i` girişleri, iki yön için `la_o`/`lb_o` çıkışları, 4 durum.
13.3'teki yerine geçmiyor (o, Bölüm 12'nin FSM'sini şablonla göstermek
için bilinçli bir tercihti) ama gerçek örneği artık elimizde:

```verilog
localparam S0=2'b00, S1=2'b01, S2=2'b10, S3=2'b11;
localparam green=2'b00, yellow=2'b01, red=2'b10;

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) state <= S0;
    else case (state)
        S0: state <= ta_i ? S0 : S1;   // A yönü doluyken bekle
        S1: state <= S2;                // sarı - tek saat vuruşu
        S2: state <= tb_i ? S2 : S3;    // B yönü doluyken bekle
        S3: state <= S0;                // sarı - tek saat vuruşu
        default: state <= S0;
    endcase
end
// ayrı bir always @(*) blogu state'e gore la/lb'yi (green/yellow/red) atar
```

Çalıştırdım — `ta_i=1` iken A yeşil (`la=00`), B kırmızı (`la=10`)
sabit kalıyor; `ta_i=0` olunca sırayla A sarı → A kırmızı/B yeşil'e
geçiyor, `tb_i=1` verdiğim sürece B yeşilde bekliyor. Beklenen davranış
birebir.

**Bir gözlem:** bu dosya, 13.2'nin öğrettiği "3 ayrı `always`" kuralını
harfiyen uygulamıyor — sonraki-durum hesaplaması ardışıl bloğun
*içinde* (`case` doğrudan `always @(posedge clk)` içinde), çıkış ayrı
bir kombinasyonel blokta. Bu, yaygın kullanılan geçerli bir 2-bloklu
varyant (durum yazmacı + sonraki-durum birlikte, çıkış ayrı) — yanlış
değil, sadece dersin vurguladığı "üçe ayır" idealinden biraz farklı bir
pratik. İkisi de doğru donanım üretir; ayrım stil tercihi.

---

*Bölüm 13 kaynağı: Ders 14 ve `week7/fsm_ornek4.v` (13.6, gerçek trafik
lambası — çalıştırıldı, doğrulandı). `fsm_moore_3block.v` ve
`fsm_onehot.v` (13.3–13.4) hâlâ repoda yok — Bölüm 12'nin FSM'sini
dersin öğrettiği katı 3-bloklu şablonla göstermek için bilinçli bir
tercih olarak bu kitap için yazıldı, artık gerçek örnekle birlikte iki
farklı stili karşılaştırma imkânı da doğdu. One-hot'un Vivado
tarafından "sessizce tercih edilmesi" ve canlı kod hatası videoya özgü,
doğrulanamadı.*
