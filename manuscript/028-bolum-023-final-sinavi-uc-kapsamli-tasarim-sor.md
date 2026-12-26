# Bölüm 23 — Final Sınavı: Üç Kapsamlı Tasarım Sorusu

Bu bölüm, dersin final sınavındaki üç tasarım sorusunu ve çözümlerini
inceler. Sorular, önceki bölümlerde ele alınan konuları bir araya
getirir.

## 23.1 Sınav Çerçevesi

BİL 265/264/264L Final Sınavı, 16 Aralık 2022 — 135 dakika, 3 soru,
100 puan (30+40+30). İlginç bir kısıt: sınav sırasında tek yardımcı
kaynak Vivado'nun kendi "Language Templates" menüsü (Bölüm 19.3) —
başka hiçbir not/kağıt yok. Bu kısıt, söz dizimini ezbere bilmekten
çok şablonu alıp içine doğru mimariyi/matematiği kurabilmeyi öne
çıkarır. Bölüm 18.1'deki değerlendirme yaklaşımı (yalnızca kodun çalışmasının değil, donanımın doğru hayal edilmesinin de önemli olduğu) bu sınavın yapısıyla da uyumludur: üç soru da tanımlı modül arayüzleriyle verilir, öğrencinin işi arayüzü değiştirmeden içini doldurmaktır.

**İki kodlama disiplini sınavda somutlaşıyor:** Bölüm 9.2/12.7'nin
blocking/non-blocking kuralında ardışıl bloklarda `<=`, Soru 1'in
birleşimsel bloklarında `=` kullanılmıştır; kural üç çözümde de tutarlı
uygulanır. Reset türü ise Soru 2'de de Soru 3'te de sınav metninin
şartıdır. `soru2.v` aktif-yüksek asenkron reset kullanır (`posedge clk,
posedge rst`); rst etkinleştiğinde yazmaçlar saat kenarını beklemeden
reset değerlerine döner ve bu, saat sinyali yokken de geçerlidir. Saat
çalışırken senkron reset de, rst'nin etkin olduğu ilk yükselen saat kenarında aynı sonucu verir.
Bölüm 10.5'in asenkron resete ilişkin uyarısı, yani rst etkin saat kenarına çok yakın bir anda bırakılırsa recovery/removal sürelerinin ihlal edilip flip-flopun metastable duruma düşebileceği, bu çözüm için de geçerlidir.

## 23.2 Soru 1: İşaretli-Büyüklük Çarpıcı (Çarpma Operatörü Yasak)

**İstenen:** 5-bit işaretli-büyüklük (Bölüm 2.2) sayıların çarpımı —
ama Verilog'un `*` ya da `/` operatörünü **kullanmadan**. `*` yazmak
çarpıcının nasıl kurulacağını sentez aracına bırakır: araç onu
genişliğe ve ayarlara göre DSP dilimlerine ya da LUT'lara eşler.
Her girişin en üst biti (bit 4) işaret, alt dört biti büyüklüktür; iki 4 bitlik büyüklüğün çarpımı en çok 15×15=225 olduğundan 8 bite sığar, işaret bitiyle birlikte çıkış 9 bittir (`mult_o[8]` işaret, `mult_o[7:0]` büyüklük).
Yasak, çarpmanın bu operatörler olmadan kurulmasını gerektirir; aşağıdaki çözüm bunu kısmi çarpımları toplayarak yapar.

**Çözüm — kısmi çarpımları toplayan birleşimsel çarpıcı (kaydırma-toplama ilkesinin saat gerektirmeyen, paralel uygulaması):**
```verilog
always @(*) begin
    // isaret: iki girisin isaret bitinin XOR'u (Bolum 3'un XOR'u, carpma kuralı)
    mult_o[8] = number1_i[4] ^ number2_i[4];
end

always @(*) begin
    // buyukluk: number2'nin her '1' bitinde number1'i o kadar sola kaydirip topla
    num1 = 0; num2 = 0; num3 = 0; num4 = 0;               // varsayilan (reg [7:0])
    if (number2_i[0]) num1[3:0] = number1_i[3:0];         // kaydirma yok
    if (number2_i[1]) num2[4:1] = number1_i[3:0];         // 1 kaydir
    if (number2_i[2]) num3[5:2] = number1_i[3:0];         // 2 kaydir
    if (number2_i[3]) num4[6:3] = number1_i[3:0];         // 3 kaydir
    mult_o[7:0] = num1 + num2 + num3 + num4;
end
```
Baştaki varsayılan sıfır atamaları iki iş görür: `number2_i`'nin ilgili biti 0 iken kısmi çarpımı 0 yapar, bit 1 iken de dilimin dışında kalan bitleri (kaydırmanın getirdiği sıfırları) doldurur; böylece hiçbir bit atanmamış kalmaz ve latch oluşmaz.

Bu, `number1_i` büyüklüğünün 0, 1, 2 ve 3 bit sola kaydırılmış (1, 2, 4 ve 8 ile çarpılmış) dört kopyasından, `number2_i`'nin ilgili biti 1 olanları toplayan, elle yazılmış bir çarpıcıdır (Bölüm 1.4: üst bitler taşmadığı sürece k bit sola kaydırma = 2^k ile çarpma; buradaki 8 bitlik kısmi çarpımlar bu koşulu sağlar); okulda öğretilen alt alta çarpmanın (long multiplication) donanım karşılığıdır.

**Doğrulama:** İki 4-bit büyüklüğün 16×16 kombinasyonunun tamamı, dört işaret kombinasyonuyla birlikte (toplam 1.024 durum) `soru1.v` üzerinde simüle edildi; her durumda 9 bitin tamamı (işaret biti dahil) beklenenle karşılaştırıldı, hata bulunmadı.
Sınavın kendi iki örneği de (10110×00110→100100100, yani −6×6=−36;
00110×00110→000100100, yani 6×6=36) birebir tutuyor.

**Beklenmedik ama güzel bir bağlantı:** işaret biti (`number1_i[4]^
number2_i[4]`) büyüklükten tamamen bağımsız hesaplanıyor — yani
büyüklük 0 çıksa bile (örneğin (+0) × (−5)), işaret biti yine de 1
olabiliyor: donanım "negatif sıfır" üretiyor. İşaretli-büyüklük gösterimi +0 ve −0'ı ayrı ayrı temsil edebilir (Bölüm 2.3'ün uyardığı durum); bu çözüm de işareti büyüklükten bağımsız hesapladığı için −0 üretir. 2'ye tümleyenin (Bölüm 2.3) tercih
edilme sebeplerinden biri tam bu — burada canlı bir örneği görülüyor.

## 23.3 Soru 2: Pozisyon/Hız Simülatörü

**İstenen:** bir aracın başlangıç konumu/hızı ve hedef konumu
verildiğinde, her "saniye" (parametrik saat frekansından türetilen)
konumu güncelleyen, hedefe ulaşıldığı anı (ve o ana kadar geçen saniye
sayısını) bir kere kilitleyip reset gelene kadar değiştirmeyen bir devre.
Konum hedefe eşit olduğunda ya da hedefi aştığında hedefe ulaşılmış
sayılır; sınav metni konum ve hızın negatif olamayacağını ve hedef
konumun başlangıç konumundan büyük girileceğini varsayar, çıkış
konumundaki taşmanın ele alınmasını da istemez.

**Çözümün iskeleti** — iki parça, tanıdık bir mimari:
```verilog
// 1) Zamanlayıcı: Bolum 12.5-12.6'nin sayaç teknigi, parametrik
// asenkron reset aninda: timertick <= 0, timer_second <= 0, timer_clk <= 0
if (timer_clk == c_clkfreq-1) begin
    timertick <= 1; timer_clk <= 0; timer_second <= timer_second+1;
end else begin
    timertick <= 1'b0; timer_clk <= timer_clk + 1;
end

// 2) Pozisyon guncelleme + kilitli "ulasti" bayragi
// asenkron reset aninda: start_pos <= start_pos_i, dest_pos <= dest_pos_i,
// start_vel <= start_vel_i, pos_o <= start_pos_i, vel <= 0,
// reached_o <= 0, dest_reach_second_o <= 0
if (timertick) begin                                     // her saniye
    vel <= vel_i;                                        // bu saniyenin hizini ornekle
    if (timer_second == 1) pos_o <= start_pos + start_vel; // ilk saniye (asagidaki ornekte 20+5=25)
    else                   pos_o <= pos_o + vel;         // vel: onceki saniyede orneklenen vel_i
end
if ((pos_o >= dest_pos) && (reached_o == 1'b0)) begin    // SADECE ilk seferde
    reached_o <= 1'b1;
    dest_reach_second_o <= timer_second;
end
```
Non-blocking atama nedeniyle karşılaştırma `pos_o`'nun kenardan önceki
değerini görür; bu yüzden bayrak, konumun hedefe ulaştığı ya da hedefi aştığı kenarı izleyen saat kenarında yüklenir; bir saniye en az iki saat çevrimi sürdüğünde (`c_clkfreq` ≥ 2) saniye sayacı bu arada artmadığından kaydedilen saniye değeri bundan etkilenmez.

Bu çözümde reset dalı zamanlayıcı yazmaçlarını, `vel`'i, `reached_o`'yu ve `dest_reach_second_o`'yu sıfırlar; `start_pos`, `dest_pos`, `start_vel` ve `pos_o` yazmaçlarına ise sabit değerler değil, o andaki giriş değerlerini (`start_pos_i`, `dest_pos_i`, `start_vel_i`) yükler; bu, RTL benzetiminde kodun tarif ettiği gibi davranır. (Sınav metni reset geldiğinde bütün çıkışların sıfırlanacağını söyler; çözüm ise konum çıkışını sıfırlamak yerine başlangıç konumuna çeker.) FPGA flip-floplarının asenkron set/clear girişleri ise yalnızca sabit 0 ya da 1 yükleyebildiğinden, gerçek bir tasarımda asenkron reset sabit değerler yükler, girişler de saat kenarında örneklenir.

`reached_o==1'b0` şartı, Bölüm 10'un flip-flop hafızasını tam anlamıyla
kullanıyor: bayrak bir kere 1 olunca şart yanlış kalır; bayrak ve
kaydedilen saniye, reset uygulanana kadar flip-floplarda tutulur —
kilitlenen bayrak (sticky flag) deseni.

**Doğrulama:** sınavın kendi verdiği örnek (start_pos=20, dest_pos=90,
start_vel=5, vel dizisi 20,30,22,7,13...) `soru2.v` üzerinde, saniye 10 saat çevrimine kısaltılarak (`c_clkfreq = 10`) simüle edildi. `pos_o` dizisi (t=1..6 için 25, 45, 75, 97, 104, 117) sınavdaki tabloyla aynı çıktı: ilk saniyede konum 20+5=25 olur, 4. saniyede 97'ye çıkarak hedefi aşar, `reached_o` bayrağı bir saat çevrimi sonra yüklenir ve kaydedilen `dest_reach_second_o` değeri 4'tür.

## 23.4 Soru 3: Buton Titreşim Giderici (Debouncer)

**İstenen:** mekanik bir butonun/anahtarın açılıp kapanırken ürettiği
"sıçramaları" (bounce — birden fazla hızlı 0/1 geçişi) filtreleyip,
girdi 1 ms boyunca gerçekten kararlı kaldıktan sonra çıkışı
değiştiren bir devre.

**Çözüm — 4 durumlu FSM (Bölüm 13'ün şablonuna çok yakın):**

| Durum | Anlamı | Çıkış |
|---|---|---|
| `S_ZERO` | kararlı 0 | 0 |
| `S_ZERO2ONE` | 0→1 geçişi, 1 ms'lik doğrulama sayacı işliyor | 0 |
| `S_ONE` | kararlı 1 | 1 |
| `S_ONE2ZERO` | 1→0 geçişi, doğrulama sayacı işliyor | 1 |

Geçiş mantığı: `S_ZERO`'dayken giriş 1 olarak örneklenirse `S_ZERO2ONE`'a, `S_ONE`'dayken 0 olarak örneklenirse `S_ONE2ZERO`'ya geçilir; zamanlayıcı sayacı geçiş durumuna her girişte sıfırdan başlar. `S_ZERO2ONE`'dayken giriş, 1 ms dolmadan bir saat kenarında 0 olarak örneklenirse (sıçrama) zamanlayıcı iptal edilip `S_ZERO`'ya dönülür; 1 ms boyunca her saat kenarında 1 olarak örneklenirse `S_ONE`'a geçilir. Simetriği `S_ONE2ZERO` için de aynı.
1 ms'lik süre, `soru3.v`'de `timer1ms` sayacıyla `c_clkfreq/1000` saat
çevrimi olarak sayılır: sayaç `(c_clkfreq/1000)-1` değerine ulaşınca
sıfırlanır ve `timertick1ms` 1 olur; varsayılan `c_clkfreq = 100000000`
(100 MHz) için eşik 99.999, yani 100.000 saat çevrimidir.

**Reset notu:** `soru3.v` reseti **senkron** kuruyor (`always@(posedge
clk) begin if(rst)...`, rst hassasiyet listesinde yok); `soru2.v` ise
asenkron reset kullanır. Senkron reset burada sınav metninin şartıdır
("Reset sinyali aktif-yüksek senkrondur") ve yeterlidir: debouncer
sürekli çalışan bir saat altında işleyen bir FSM'dir, resetin saat
yokken etkili olması gerekmez; reset, rst'nin etkin olduğu ilk yükselen saat kenarında uygulanır. Bölüm 10.5'teki ayrıma göre asenkron resetin asıl gerekçesi
(anında, saati beklemeden tepki) bu soruda gerekmiyor. Buton girişi ise
saate göre asenkron bir dış sinyaldir; `soru3.v`'de `signal_i` hiçbir
senkronlayıcıdan geçmeden doğrudan FSM'de kullanılır, oysa gerçek bir
butonda girişi önce iki flip-flopluk bir senkronlayıcıdan geçirmek iyi
uygulamadır (metastabilite, Bölüm 16.5).

**Doğrulama:** `soru3.v`, 1 ms 20 saat çevrimine kısaltılarak (`c_clkfreq = 20000`) simüle edildi. FSM `S_ZERO`'dayken girişe, 1 seviyeleri 1 ms'den kısa süren basit bir sıçrama deseni (1-0-1-0-1 hızlı geçişler) geldiğinde, saat kenarında 0 olarak örneklenen her değer zamanlayıcıyı iptal edip FSM'yi `S_ZERO`'ya döndürdüğünden çıkış bu sırada 0'da kalır. Giriş 1'de sabitlenip 1 ms boyunca her saat kenarında 1 olarak örneklendiğinde çıkış 1'e döner; 0 yönünde de davranış simetriktir. Simülasyonda çıkış, girişin sabitlenmesinden 23 saat kenarı sonra değişti: 20 çevrimlik süreye, geçiş durumuna girmek, sayacın dolduğunu görmek ve çıkış yazmacını güncellemek için üç kenar eklenir.

*Bu bölüm, Mantıksal Devre Tasarımı serisinin Ders 24'üne ve dersin
final sınavına dayanır. Sınav metni ve çözüm kodları
github.com/mbaykenar/digital-logic-design deposunda, `exams/final/` ve
`verilog/final/` klasörlerinde bulunur.*
