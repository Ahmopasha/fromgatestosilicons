# Bölüm 13 — FSM'yi Verilog'a Dökmek: Üç Bloklu Şablon

## 13.1 Altın Kural: Tasarım Kâğıtta Biter, Kod Sadece Tercümedir

Derste en çok öne çıkarılan beceri budur: sözle ya da yazıyla verilen bir
isteği durum diyagramına dönüştürebilmek. Hoca bunu iki katlı bir binanın
asansörüyle örnekliyor ve gerçek işte de tasarımcının önüne böyle sözlü
şartname maddelerinin geldiğini söylüyor. Ona göre durum diyagramı
çıkarıldığında tasarım bitmiştir; kalan kodlamayı yeni mezun bir mühendis
de rahatlıkla yapabilir. Bir dilin sözdizimini öğrenmek, sözlü bir istekten
mimari çıkarabilmekten daha kolaydır. Bölüm 12'de elde edilen durum
tablosu, bu kâğıt aşamasının ürettiği türden bir belgedir; şimdi böyle bir
belgenin koda nasıl tercüme edildiği gösterilecek.

## 13.2 Üç Bloklu Şablon: Neden Ayrı `always`?

Standart bir Moore FSM üç işlevden oluşur: durum yazmacı, sonraki durum
mantığı ve Moore çıkış mantığı. Yaygın bir şablon, bu üç işlevi üç
ayrı `always` bloğuyla yazmaktır; bu kitabın örnekleri de böyledir. (Dersin
kendi örnekleri iki bloklu yazılmıştır; bkz. 13.6.)

1. **Ardışıl blok** (`always @(posedge clk)`) — sadece durumu tutar:
   `state <= next_state;` Pratikte bu bloğa bir reset de eklenir: 13.3 ve
   13.6'daki kodlarda `rst_n`, 0 olduğunda saat kenarını beklemeden FSM'yi
   başlangıç durumuna götüren asenkron, etkin düşük (active-low) bir
   reset'tir; hassasiyet listesindeki `negedge rst_n` bundan gelir.
2. **Kombinasyonel blok — sonraki durum** (`always @(*)`) — `case(state)`
   ile, o anki durum ve girişe göre `next_state`'i hesaplar.
3. **Kombinasyonel blok — çıkış** (`always @(*)` ya da `assign`) — Moore
   olduğu için **sadece** `state`'e bakarak çıkışı üretir.

Üç parçayı ayırmak kodu okunur kılar ve her bloğun hangi donanıma
(flip-flop mu, kombinasyonel mantık mı) dönüşeceğini açıkça gösterir. Bu
bir sentez zorunluluğu değil, hata riskini azaltan bir disiplindir;
13.6'da yaygın bir iki bloklu varyant görülecek. Kombinasyonel bloklarda
dikkat edilecek nokta Bölüm 10.7'deki kazara latch tehlikesidir: bloğun
sürdüğü her sinyal, her yürütme yolunda (her `case` dalı, `default` ve dal
içindeki her `if`/`else` kolu) bir değer almalıdır; bloğun başında
varsayılan değer atamak da bunu sağlar.

## 13.3 Bölüm 12'nin FSM'sini Kodlamak

Şablonu tanıdık bir devre üzerinde göstermek için Bölüm 12'de analiz
edilen A/B durum makinesi (`A_next=Ax+Bx`, `B_next=A'x`, `y=A+B`)
**üç bloklu şablonla** yeniden yazılıp çalıştırıldı; dersin
trafik lambası örneği 13.6'da ele alınıyor. Kod aşağıdadır:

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

Bölüm 12.2'deki sekiz adımlık geçiş zinciri (S00→S01→S11→S00→S01→S11→S10→S10
kendine→S00) simülasyonda uçtan uca sürüldü; her adımda çıkış beklenen
değeri verdi. Zincir, 4 durum × 2 giriş değerinden doğan sekiz olası
geçişten altısını kapsar (S00→S01 ve S01→S11 ikişer kez geçilir; S00 ve
S01'de x=0 geçişleri zincirde yoktur).

## 13.4 Durum Kodlama: Binary vs One-Hot

4 durum için iki yaygın kodlama:

- **Binary:** 2 bit yeter (`00,01,10,11`) — az flip-flop gerekir; buna
  karşılık her durumu tanımak için iki bitin birlikte çözülmesi gerekir,
  bu da sonraki durum ve çıkış mantığını derinleştirebilir.
- **One-Hot:** durum başına 1 bit (`0001,0010,0100,1000`) — 4 flip-flop
  gerekir (daha "israflı" görünür). Geçerli her durum kodunda yalnızca bir
  bit 1'dir; iki farklı durum arasındaki geçişte iki bit değişir (biri
  1→0, öbürü 0→1), durum kendine döndüğünde ise hiçbir bit değişmez. Her
  durum tek bir flip-flop ile temsil edildiği için bir durumu tanımak tek
  bir bite bakmakla olur; bu, durum çözme ve sonraki durum mantığını
  sadeleştirebilir, mantık LUT'a daha kolay sığabilir ve kritik yol
  kısalabilir. Kazanç geçiş yapısına, hedef FPGA'ya ve sentez sonucuna
  bağlıdır. FPGA'da flip-flop bol olduğundan fazladan flip-flop'ların
  maliyeti düşüktür; one-hot'un FPGA'da sık tercih edilmesi bu takasa
  dayanır. Çıkış tek bir durum bitinden alınabildiğinde, durum çözme
  mantığından kaynaklanan glitch (bkz. Bölüm 11.6) de azalır. Vivado, kod
  binary yazılsa bile sentez ayarlarına bağlı olarak durum kodlamasını
  kendisi seçebilir (one-hot dahil); seçilen kodlama sentez raporunda
  görülür.

Derste üçüncü bir seçenek olarak Gray kodlama da anılıyor; o yöntem
Bölüm 15.5'te bir örnek üzerinde ele alınıyor.

Aynı FSM one-hot kodlamayla da yazıldı. Kodlama yalnızca durumlara
verilen ikili adları değiştirir; başlangıç durumu, geçişler ve çıkış
ataması aynı kaldığı sürece çıkış dizisi de aynı kalır. Değişenler iç
temsil ve flip-flop sayısıdır; kombinasyonel gecikme ve kritik yol da
değişebilir. Kodlama davranışı değil yalnızca iç temsili değiştirdiği için
sentezleyici durum kodlamasını sizin yerinize değiştirebilir. İki kodlama
aynı durum diyagramını gerçeklediği için çıkışların aynı olması beklenir;
simülasyon bunu denenen girdiler için gösterdi: 2.000 çevrimlik
rastgele girdi dizisinde iki tasarım her saat vuruşunda aynı çıkışı verdi.

Bir başka seçenek **çıkış kodlamasıdır** (output encoding): durum kodu,
çıkışların kendisi olacak biçimde seçilir. Çıkış mantığına gerek kalmaz;
çıkışlar doğrudan flip-flop'lardan geldiği için glitch de içermez. 13.6'daki
trafik lambasında dört durumun `{la, lb}` çıkışları birbirinden farklıdır
(`0010`, `0110`, `1000`, `1001`), bu yüzden dört bitlik çıkış aynı zamanda
durum kodu olabilir. Bedeli, 2 yerine 4 flip-flop'tur. Aynı çıkışı veren
durumlar varsa (13.3'teki makinede üç durumun çıkışı da 1'dir) onları ayırmak
için ek bit gerekir. Yöntem çıkışı yalnızca duruma bağlı olan Moore
makinelerinde kullanılabilir. Trafik lambası böyle kodlandığında 2.000
çevrimlik rastgele girdide depodaki sürümle aynı çıkışları verdi.

## 13.5 K-Map Ödev Hataları ve Bir Canlı Hata Yakalama

Ders, öğrencilerin K-Map ödevlerindeki iki sık hatayı düzelterek
açılıyor — Bölüm 4.3'ün kuralının pratikte nasıl çiğnendiğine iyi bir
örnek: (1) bütün 1'leri zaten örtülmüş bir bölge için fazladan bir grup
daha almak; sonuç doğru kalır, ama en sade biçim olmaz, (2) X'lerin
(don't-care) yardımıyla kurulabilecek daha büyük bir grubu görmeyip küçük
grupla yetinmek; hocanın örneği, dört köşenin tek bir 4'lü grup
oluşturmasıdır. Derste yinelenen kural kısadır: **bütün 1'ler örtülür ve
gruplar olabildiğince büyük alınır; bir X, grubu büyütüyorsa 1,
büyütmüyorsa 0 sayılır.**

Hoca ayrıca trafik lambası kodunu anlatırken, kendi yazdığı S0
satırındaki `ta` sınamasının (`ta`: A yolundaki sensör, 1 = yolda öğrenci
var) 0 değil 1 ile yapılması gerektiğini fark edip slaytta düzeltiyor. 13.6'daki S0 geçişinde `ta_i=1` iken beklenir, `ta_i=0` olunca
ilerlenir; koşulun tersine yazılması bu iki davranışı yer değiştirir. Hoca
bu olayı code review'un (kod gözden geçirme) önemine örnek gösteriyor.
Aynı hatayı simülasyon da yakalardı: `ta_i=1` tutulduğunda makine S0'da
kalmak yerine S1'e geçerdi. Ders deposundaki dosyada satır doğrudur.

## 13.6 Ek: Ders Deposundaki Trafik Lambası Kodu

Dersin trafik lambası örneği, ders deposundaki `verilog/week7/fsm_ornek4.v`
dosyasındadır: 4 durumlu bir FSM. Örnek, dersin kaynak kitaplarından
Harris & Harris'ten alınmıştır: bir kampüste kesişen iki yaya yolunda
çarpışan öğrenciler için kurulan bir trafik lambası. `ta_i`/`tb_i`
girişleri A ve B yollarındaki sensörlerdir (1 = yolda öğrenci var),
`la_o`/`lb_o` çıkışları ise iki yolun lambalarını sürer. Saatin periyodu
5 saniyedir; bir saat vuruşu süren sarı ışık da böylece 5 saniye yanar. Bu örnek 13.3'teki şablon uygulamasını
tamamlar:

```verilog
// kesit: modül başlığı ve bildirimler gösterilmemiştir (state, la, lb: 2 bitlik reg)
localparam S0=2'b00, S1=2'b01, S2=2'b10, S3=2'b11;
localparam green=2'b00, yellow=2'b01, red=2'b10;

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) state <= S0;
    else case (state)
        S0: state <= ta_i ? S0 : S1;   // A yolu doluyken bekle
        S1: state <= S2;                // sarı - tek saat vuruşu
        S2: state <= tb_i ? S2 : S3;    // B yolu doluyken bekle
        S3: state <= S0;                // sarı - tek saat vuruşu
        default: state <= S0;
    endcase
end

// çıkış — sadece state'e bakar
always @(*) begin
    case (state)
        S0: begin la = green;  lb = red;    end
        S1: begin la = yellow; lb = red;    end
        S2: begin la = red;    lb = green;  end
        S3: begin la = red;    lb = yellow; end
        default: begin la = green; lb = red; end
    endcase
end

assign la_o = la;
assign lb_o = lb;
```

Çalıştırıldığında S0 durumunda `ta_i=1` olduğu sürece A yeşil
(`la_o=2'b00`), B kırmızı (`lb_o=2'b10`) sabit kalıyor; `ta_i=0` olunca
sırayla A sarı → A kırmızı/B yeşil'e geçiyor, `tb_i=1` tutulduğu sürece
B yeşilde bekliyor. Gözlenen dizi beklenen davranışla örtüşüyor.

**Bir gözlem:** bu dosya, 13.2'deki "üç ayrı `always`" şablonunu
uygulamıyor — sonraki durum hesaplaması ardışıl bloğun
*içinde* (`case`, `always @(posedge clk, negedge rst_n)` bloğunun `else`
dalında), çıkış ayrı bir kombinasyonel blokta. Bu, yaygın kullanılan
geçerli bir iki bloklu varyant (durum yazmacı ve sonraki durum mantığı
birlikte, çıkış ayrı); dersin `week7` klasöründeki dört FSM örneğinin
dördü de böyle yazılmıştır. Doğru yazıldıklarında ikisi de işlevce
eşdeğer donanıma sentezlenir; fark okunurluk ve hata riski açısındandır
(bkz. 13.2).

*Bu bölüm Mantıksal Devre Tasarımı, Ders 14'e dayanır; trafik lambası örneği github.com/mbaykenar/digital-logic-design deposunda, verilog/week7/fsm_ornek4.v dosyasındadır. 13.3'teki örnek kod bu kitap için yazılmıştır. 13.4'teki çıkış kodlaması bu kitabın eklemesidir; Onur Mutlu'nun Digital Design and Computer Architecture dersinde (Bahar 2026, Ders 4, s. 81–84) üçüncü kodlama olarak yer alır.*
