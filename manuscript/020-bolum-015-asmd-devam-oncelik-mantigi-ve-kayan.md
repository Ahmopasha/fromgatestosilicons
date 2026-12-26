# Bölüm 15 — ASMD Devam: Öncelik Mantığı ve Kayan Ortalama Filtre

Bu bölümdeki ADAS (Advanced Driver Assistance Systems, ileri sürücü destek sistemleri) örneği, depodaki `verilog/week8/fsm_adas.v` dosyasına
dayanır. Bölümde dört konu işlenir: öncelik mantığı, kayan ortalama
filtre, örnekleme zamanlaması ve Gray kodlama.
OTONOM durumundaki gaz/fren kararları bu kitap için yazılan bir testbench ile altı senaryoda sınandı.

## 15.1 Otomotiv Sektörü Bağlamı

Bölüm 14'teki ASMD yaklaşımı ve "senaryodan mimariye" yöntemi bu bölümde de sürer: bir otonom sürüş senaryosundan yola çıkılarak ADAS durum makinesi bir ASMD olarak kurulur; öncelik mantığını içeren durum makinesi kontrol yolunu, sensör füzyonu ile kayan ortalama filtre (tampon ve ortalama) veri yolunu oluşturur.
Derste, otonom sürüş
projelerinin Almanya gibi otomotiv sanayisi güçlü ülkelerde önemli bir
çalışma alanı olduğu belirtilir.

## 15.2 Öncelik Sırası: Aynı Sinyale Birden Fazla Atama

Kritik Verilog kuralı: bir prosedürel blokta **aynı sinyale, else-if zinciriyle bağlı olmayan, art arda duran birden fazla `if` bloğu** içinden atama yapılırsa, sinyalin alacağı değeri bloğun o yürütülüşünde gerçekten yürütülen son atama belirler ve bu atama öncekileri ezer. Yürütülen son atama, koşulu sağlanan bir `if` kolunda olabileceği gibi koşulu sağlanmayan bir `if`'in `else` kolunda da olabilir.
`fsm_adas.v`'nin OTONOM durumunda bu üç ayrı,
art arda duran `if` bloğu tam olarak bunu kullanıyor (kesit
kısaltılmıştır):

```verilog
if (olcum_ortalama < takip_mesafe_kaydedilen) begin fren<=ON; gaz<=OFF; end
else begin /* hız bazlı gaz/fren mantığı (kısaltıldı) */ end

if (yaya_gecidi_var == 1'b1) begin
    if (hiz_olcum_i > 20) begin fren<=ON; gaz<=OFF; end
    else begin fren<=OFF; gaz<=OFF; end
end

if (kirmizi_isik_var == 1'b1) begin
    fren <= ON; gaz <= OFF;
end
```

Kırmızı ışık kontrolü **en altta** — yani en yüksek önceliğe sahip.
Ezme yalnızca freni devreye almaz, kapatabilir de: yaya geçidinde hız 20 veya altındayken ikinci blok, takip mesafesi nedeniyle birinci blokta verilen fren kararını kapatır; öncelik sırası kurulurken her bloğun neyi ezdiği denetlenmelidir.

Testbench ile bu davranış gösterildi. Bütün senaryolarda hız hedefi 90, takip mesafesi 30'dur; ilk üçünde ve dördüncüde iki sensör de 100 ölçer:

```
[1] hız 60, yol açık                             -> gaz=1 fren=0
[2] aynı girişler + KIRMIZI IŞIK                 -> gaz=0 fren=1  <- EZDİ
[3] hız 60, kırmızı yok, YAYA GEÇİDİ             -> gaz=0 fren=1
[4] hız 20, YAYA GEÇİDİ                          -> gaz=0 fren=0
[5] hız 20, YAYA GEÇİDİ, sensörler 10 (çok yakın) -> gaz=0 fren=0  <- FRENİ KAPATTI
[6] hız 20, yaya geçidi yok, sensörler 10        -> gaz=0 fren=1
```

İlk senaryoda `olcum_ortalama` takip mesafesinden küçük değildir, yaya geçidi ve kırmızı ışık yoktur; gaz=1 kararı ilk `if`'in kısaltılan hız bazlı `else` dalından gelir.
`kirmizi_isik_var` 1 olduğunda son `if` bloğu, önceki iki bloğun sonucundan bağımsız olarak fren=1, gaz=0 atar.
Yaya geçidi algılandığında ise
karar hıza bağlıdır: `hiz_olcum_i > 20` ise fren=1, gaz=0; değilse
fren=0, gaz=0. Beşinci ve altıncı senaryolar yukarıdaki uyarının somut hâlidir: öndeki araca çok yaklaşılmışken yaya geçidi algılanırsa ikinci blok, birinci bloğun fren kararını kapatır.

Kesitteki atamalar non-blocking (`<=`) olduğu hâlde kural geçerlidir: sağ taraf komut yürütülürken değerlendirilir; aynı always bloğunda aynı sinyale planlanan gecikmesiz atamalar, o zaman adımının non-blocking güncelleme (NBA) aşamasında yürütülme sırasıyla uygulanır; bu yüzden en son yürütülen atama geçerli olur. Kural bu biçimiyle, aynı sinyale yapılan atamaların kesitteki gibi hepsinin aynı türden ve gecikmesiz olduğu bloklar içindir; aynı sinyale `=` ve `<=` atamalarının karıştırıldığı bloklar bu kuralın dışında kalır.

## 15.3 Kayan Ortalama Filtre: Gürültülü Sensörden Güvenilir Veriye

Depodaki filtre, son üç `olcum_ortalama` değerini tutan tampondaki üç değer ile güncel sensör füzyonu sonucu olan yeni ölçümü (`yeni_mesafe_olcum`) toplar ve sonucu `>> 2` ile 4'e böler (kesit kısaltılmıştır):

```verilog
reg [7:0] olcum_buffer [0:2];
reg [8:0] yeni_mesafe_olcum;  // saga kaydirma nedeniyle 1 bit fazla
reg [9:0] olcum_ortalama;     // saga kaydirma nedeniyle 2 bit fazla

// kombinasyonel always @(*) bloğunun içinden (kısaltıldı):
olcum_ortalama = (olcum_buffer[2]+olcum_buffer[1]+olcum_buffer[0]+yeni_mesafe_olcum) >> 2;
```

Tampona ham ölçümler değil önceki ortalamalar yazıldığından yapı, son dört ölçümün düz ortalaması değil geri beslemeli bir ortalamadır; eski ölçümlerin etkisi sonraki çıkışlara da taşınır. Her adımda kesir kısmı atıldığı için de sabit girişte bile ortalama girişin biraz altında kalır: simülasyonda iki sensör sürekli 255 ölçerken `olcum_ortalama` 252'de durdu.

`yeni_mesafe_olcum` iki sensörün (lidar/kamera) füzyonuyla elde edilir: iki ölçümün mutlak farkı (`mesafe_fark`; lidar ≥ kamera ise lidar − kamera, değilse kamera − lidar) 20'den küçükse ölçümler ortalanır, yani toplamları 1 bit sağa kaydırılır ((lidar + kamera) >> 1); 20 ya da daha büyükse lidara güvenilir ve lidar ölçümü kullanılır — Bölüm 14.7'deki otopilot örneğinde görülen "uyuşmazlıkta tek sensöre güven" stratejisinin bir başka örneği.

Bölüm 8.5'teki sentezlenebilirlik uyarısı burada da geçerlidir: buradaki gibi işaretsiz sayılarda 2'nin kuvvetiyle sabit bölme bit seçimiyle yapılır, `/3` ise ek mantık gerektirir.
Burada 3 tampon + 1 yeni ölçüm = 4 terim, tek bir 2 bit sağa kaydırma
(`>> 2`) ile 4'e bölünür; sabit kaydırma donanımda yalnızca bit
seçimidir ve sonucun kesir kısmı atılır. Lidar ve kamera girişleri ile üç tampon elemanı
(`olcum_buffer`) 8 bittir. `yeni_mesafe_olcum`'un `[8:0]` bildirimi, iki 8 bitlik sensör ölçümünün toplamının kaydırmadan önce 9 bitte, taşmadan hesaplanmasını sağlar; `yeni_mesafe_olcum`'un aldığı değer kaydırma sonrasıdır (ya da doğrudan lidar ölçümüdür) ve 255'i aşmaz. Böylece toplamdaki dört terimin her biri en çok 255, toplam en çok 1.020'dir; N bitlik dört işaretsiz değerin toplamı N+2 bit gerektirir (8 bit için 10 bit). `olcum_ortalama` `[9:0]` olarak 10 bit
bildirildiği için toplam da bu genişlikte hesaplanır ve toplamada taşma
olmaz.
`olcum_ortalama` tampona yazılırken 8 bite kırpılır; ortalama 255'i
aşmadığı için bu kırpmada kayıp olmaz. Bu, Bölüm 2.4'ün taşma konusunun
pratik bir uygulamasıdır.

## 15.4 Bir Canlı Hata: Zamanlama Unutulursa Filtre Beklenen Yumuşatmayı Yapmaz

Kayan ortalama filtrede tamponun (`olcum_buffer`; üç elemanlı bir kaydırma yazmacı) filtreye alınacak her örnek için bir kez kayması gerekir. Filtrenin, durum kararlarının verildiği ardışık `timer_tick_i` anlarında okunan ölçümleri yumuşatması isteniyorsa tamponun her saat kenarında değil, `timer_tick_i` etkinleştirmesiyle kayması gerekir.
Derste gösterilen hata budur: kaydırma bu zamanlamaya bağlanmazsa ve aynı ölçüm bir sonraki örneğe kadar çok sayıda saat çevrimi boyunca yeniden işlenirse filtre beklenen yumuşatmayı yapmaz.
`timer_tick_i`, modüle dışarıdan gelen bir etkinleştirme
girişidir; dosyadaki yoruma göre her 1 ms'de 1 kez 1 olur (darbenin kaç
saat çevrimi sürdüğü depoda belirtilmez). Saatli blok `always @(posedge clk, negedge rst_n)` biçimindedir ve `if (rst_n == 1'b0)` ile başlar; `rst_n` asenkron bir sıfırlama girişidir ve 0 iken etkindir (active-low). `fsm_adas.v`'de kaydırma `timer_tick_i` koşulunun dışında, bu `if`'e bağlı `else` kolunun başında, `case` bloğundan önce yer alır (kesit kısaltılmıştır):

```verilog
else begin
    olcum_buffer[2] <= olcum_buffer[1];
    olcum_buffer[1] <= olcum_buffer[0];
    olcum_buffer[0] <= olcum_ortalama;
    // case (state) bloğu burada başlar; durum kararları
    // timer_tick_i == 1 koşuluyla verilir (kısaltıldı)
end
```

Yani tampon, sıfırlama etkin değilken (`rst_n` = 1) her yükselen saat kenarında (`posedge clk`), `timer_tick_i` değerinden bağımsız olarak kayar ve tampona yeni ölçüm değil, hesaplanan ortalama yazılır. Durum kararları ise yalnızca `timer_tick_i` = 1 okunan saat kenarlarında verilir; `timer_tick_i` her 1 ms'de tek bir saat kenarında 1 okunuyorsa bu, 1 ms'de bir karar demektir.

`olcum_ortalama` kombinasyonel `always @(*)` bloğunda hesaplanır; girişler ve tampon değiştikçe güncellenir, `timer_tick_i`'ye bağlı değildir. İki `timer_tick_i` darbesi arasında birden çok saat çevrimi varsa (bu sayı depoda belirtilmez) tampon her saat kenarında yeniden güncellenir. Sensör girişi bu sürede değişmiyorsa tampon, bir sonraki karar kenarından önce aynı girişten türetilen ortalamalarla art arda güncellenir; bu kenardan önce aynı girişle en az üç kaydırma yapılmışsa üç elemanın üçü de bu ortalamalarla yenilenmiş olur. Ortalama böylece ardışık karar anlarındaki ölçümler yerine saat çevrimleri üzerinden alınır. Simülasyonda `timer_tick_i` hep 0 iken sensörler 100'den 200'e çıkarıldığında `olcum_ortalama` her saat kenarında değişti (131, 139, 148, 154, …) ve on kenar içinde 180'e yaklaştı. Yumuşatmanın ne ölçüde kaybolacağı çevrim sayısına ve sensör girişinin bu sürede ne kadar değiştiğine bağlıdır.

Filtrenin ardışık karar anlarında okunan ölçümleri yumuşatabilmesi için kaydırmanın da `if (timer_tick_i)` koşuluna alınması gerekir; böylece tampon yalnızca `timer_tick_i` = 1 okunan saat kenarlarında kayar ve iki darbe arasındaki ara giriş değerleri tampona girmez. Bu çözüm, `timer_tick_i` filtreye alınacak her örnek için tek bir saat kenarında 1 okunuyorsa geçerlidir: darbe tek saat çevrimi sürüyorsa bu, 1 ms'de bir kaydırmadır; darbe birden fazla saat çevrimi sürerse kararlar ve kaydırma darbe boyunca her saat kenarında yinelenir.

## 15.5 Durum Kodlaması: Gray Code (Üçüncü Yöntem)

Bölüm 13.4 Binary ve One-Hot'u karşılaştırmıştı; `fsm_adas.v` üçüncü
yöntemi gösteriyor — kodun kendi yorumu: `// Gray encoding for FSM
regs`:

```verilog
localparam ASSISTANCE = 2'b00, TRANSITION = 2'b01, OTONOM = 2'b11;
```

ASSISTANCE→TRANSITION (00→01) ve TRANSITION→OTONOM (01→11) geçişlerinin her birinde yalnızca bir bit değişir (aynı Bölüm 4.2'nin
Gray kod mantığı, K-Map'ten FSM durum kodlamasına taşınmış). Kodda
OTONOM'dan ASSISTANCE'a (`mod_i == 0` iken) doğrudan bir dönüş de vardır ve bu geçişte (11→00) iki bit birden değişir. Tek bitlik geçişler, bu geçişlerde durum çözümlemesinde glitch (kısa, istenmeyen darbe) riskini azaltabilir; glitch'siz çıkış garantisi değildir. Gray kodlama Binary ile aynı sayıda flip-flop (2) kullanır; One-Hot ise 3 flip-flop harcar, bir durumdan farklı bir duruma her geçişte iki biti değişir ve avantajı çözümleme mantığının sadeliğidir.

*Kaynak: Mantıksal Devre Tasarımı, Ders 16; örnek kod: github.com/mbaykenar/digital-logic-design, verilog/week8/fsm_adas.v.*
