# Bölüm 10 — Ardışıl Devrelere Giriş: Latch ve Flip-Flop

## 10.1 Neden Ardışıl?

Bölüm 1–9'daki her devre **kombinasyonel** idi: çıkış, o andaki girişlerin
saf bir fonksiyonuydu, geçmiş hiç önemli değildi. Ardışıl devre bir
**durum (state)** taşır — aynı girişe, geçmişe bağlı olarak farklı çıkış
verebilir.

**Hocanın benzetmesi:** birine "Nasılsın?" diye sorduğunuzda (giriş)
alacağınız cevap (çıkış) o kişinin o anki ruh haline (state) bağlıdır —
aynı soru, farklı zamanlarda farklı cevap. Ardışıl devre tam olarak
böyle çalışır: hafızasındaki duruma bakarak aynı girişe farklı tepki
verir.

## 10.2 SR Latch ve Belirsizlik Problemi

En temel hafıza elemanı, iki çapraz-beslemeli (cross-coupled) NOR kapısından
kurulan **SR (Set/Reset) Latch**:

| R | S | Q | Q̄ | Durum |
|---|---|---|---|---|
| 1 | 0 | 0 | 1 | Reset |
| 0 | 1 | 1 | 0 | Set |
| 0 | 0 | Q_önceki | Q̄_önceki | Hold (hafıza) |
| 1 | 1 | 0 | 0 | **Geçersiz** — Q ve Q̄ aynı anda 0 |

Son satır asıl problem: Q ve Q̄ normalde birbirinin tümleyeni olmalı;
R=S=1 bu invaryantı bozuyor. R=S=1 sürdükçe iki çıkış da 0'a zorlanır;
daha ciddi sorun, iki giriş aynı anda 0'a bırakıldığında ortaya çıkar,
çünkü latch'in hangi duruma oturacağı kapı gecikmelerine bağlıdır ve
öngörülemez. Çözüm devreyi "S ve R hiçbir zaman aynı anda
1 olmasın" diye tasarlamaktan geçiyor — ama bunu genel bir devrede
garanti etmek zor. Gerçek çözüm bir sonraki adımda: **S ve R'yi, yasak durumu dışarıda bırakacak biçimde tek bir veri girişinden türetmek.**

## 10.3 D-Latch: Seviye-Duyarlı Çözüm

D-Latch, S ve R'yi bir D girişinden ve bir etkinleştirme (burada CLK)
girişinden türetir: S = CLK·D, R = CLK·D̄. CLK=0 iken ikisi de 0'dır
(hold), CLK=1 iken D'ye göre yalnızca biri 1 olur; böylece mantık düzeyinde S ve R aynı anda 1 olamaz:

```verilog
// d_latch.v
always@(clk,d_i) begin
    if (clk == 1'b1) begin
        q <= d_i;
    end
end
```

Davranışın simülasyon çıktısı:

```
t   clk d | q   açıklama
5   0   0 | x   clk=0, d değişse de q etkilenmez
7   0   1 | x   d=1 oldu ama clk hâlâ 0 -> q HÂLÂ ESKİ (hafıza!)
9   1   1 | 1   clk=1 oldu -> q d'yi izliyor (şeffaf; ideal modelde gecikmesiz)
11  1   0 | 0   clk=1 İKEN d değişti -> q yine aynı simülasyon anında takip etti
13  0   1 | 0   clk=0'a düştü, d=1 oldu -> q kapanış anındaki değeri KORUYOR
```

Tabloda `t` simülasyon zamanıdır; `x`, Verilog simülasyonunda bilinmeyen
mantık değerini gösterir. Bu örnekte q'ya henüz atama yapılmadığı için q
başlangıçta `x`'tir; ilk atama latch açıldığında (clk=1) yapılır. Son
satırda clk'nin düşüşü ile d'nin değişimi aynı simülasyon anına düşer;
böyle eşzamanlı olaylarda sonuç simülasyondaki olay sırasına bağlıdır ve
gösterilen çıktıda q önceki değerini (0) korumuştur. Gerçek devrede D,
latch kapanırken kenarın hemen öncesinde ve sonrasında kısa bir süre sabit
kalmalıdır (kurulum/setup ve tutma/hold süreleri); D'nin tam bu anda
değişmesinden kaçınılır.

CLK=1 iken Q, D'yi ideal modelde gecikmesiz takip eder (**şeffaf/transparent**); CLK=0'a
düştüğü an Q, o andaki değerde **dondurulur** ve D ne yaparsa yapsın
değişmez. Bu **level-sensitive** (seviye-duyarlı) davranış.

## 10.4 D Flip-Flop: Kenar-Tetiklemeli Hafıza

Latch'in "CLK=1 olduğu sürece şeffaf" davranışı zamanlama analizini
zorlaştırır. Flip-Flop bunun yerine sadece seçilen saat **kenarında**
(bu örnekte yükselen kenar, 0→1) tepki verir — düşen kenarla tetiklenen
flip-flop'lar da vardır. Latch ile flip-flop'u karıştırmak yeni
başlayanların sık yaptığı bir hatadır: latch seviyeye, flip-flop kenara
duyarlıdır.

```verilog
// d_ff.v
always@(posedge clk) begin
    q <= d_i;
end
```

```
t   clk d | q   açıklama
2   0   0 | x   başlangıç
3   0   1 | x   d değişti (1) ama henüz yükselen kenar yok -> q hâlâ eski
7   1   1 | 1   posedge clk geçti -> q artık d'yi yakaladı
10  0   0 | 1   d tekrar değişti, yükselen kenar yok -> q DEĞİŞMEDİ
```

Latch ile yan yana: **Latch = level-sensitive** (CLK yüksekken sürekli
izler), **Flip-Flop = edge-sensitive** (yalnızca etkin saat kenarında
D'yi örnekler, sonraki kenara kadar değeri korur). Kod yazarken saatli
`always` bloklarında atama için `<=` (non-blocking) kullanılması ardışıl
tasarımda yerleşik bir kodlama kuralıdır — Bölüm 11'de bunun neden önemli
olduğu ele alınacak.

**Flip-flop'un içi: iki latch.** Saatli bir devredeki saklama elemanından iki
şey beklenir: değerini çevrim boyunca korumak ve yeni değeri yalnızca kenarda
almak. Tek bir latch bunu sağlayamaz. CLK=1 olduğu sürece girişini çıkışına
geçirdiği için, art arda bağlı iki latch'te veri aynı yüksek seviye içinde
ikisinden birden geçer. Flip-flop, ters seviyelerde açılan iki latch'in art
arda bağlanmasıyla kurulabilir:

```verilog
// d_ff_2latch.v
module d_ff_2latch (input clk, input d_i, output q_o);
wire ara;
d_latch birinci (.clk(~clk), .d_i(d_i), .q_o(ara));   // CLK=0 iken açık
d_latch ikinci  (.clk(clk),  .d_i(ara), .q_o(q_o));   // CLK=1 iken açık
endmodule
```

CLK=0 iken birinci latch D'yi izler, ikincisi eski değeri tutar. Yükselen
kenarda birinci latch kapanıp D'nin o andaki değerini dondurur, ikincisi
açılıp bu değeri çıkışa verir. CLK=1 kaldığı sürece birinci latch kapalı
olduğundan D'deki değişim çıkışa ulaşamaz. İki yapıdan ikişer tane art arda
bağlanıp girişe 1 verildiğinde fark şöyle görünür:

```
                       iki latch    iki flip-flop
                         q1 q2          q1 q2
saat darbesinden önce     0  0           0  0
1. darbe yüksekken        1  1           1  0
2. darbe yüksekken        1  1           1  1
```

Latch zincirinde veri tek darbede iki elemandan birden geçti; flip-flop'larda
her darbede bir adım ilerledi. SKY130'un `dfxtp_1` flip-flop hücresi de böyle
kurulmuştur: netlist'inde art arda iki latch ve saatin tersini üreten
eviriciler bulunur, toplam 24 transistör.

## 10.5 Reset: Asenkron mu Senkron mu?

Reset active-high ya da active-low tasarlanabilir; aşağıdaki `d_ff_rst.v` örneği active-low (`rst_n`; sinyal 0 iken reset etkindir) asenkron reset kullanır.

```verilog
// d_ff_rst.v — ASENKRON, active-low
always@(posedge clk, negedge rst_n) begin   // saat VEYA reset kenarında tetiklen
    if (rst_n == 1'b0) q <= 1'b0;
    else                q <= d_i;
end
```

Senkron sürümde tek fark hassasiyet listesidir (örnek dosyada yorum satırı olarak yer alır):
```verilog
// always@(posedge clk) begin   // SENKRON — sadece saat kenarında tetiklenir
```

İki varyant, reset saat düşükken ve kenar dışında düşürülerek yan yana simüle edildi:

```
1) ilk kenardan sonra                       q_async=1  q_sync=1   (ikisi de d=1'i yakaladı)
2) rst düştü (kenarda DEĞİL)                q_async=0  q_sync=1   <- ASYNC saati beklemeden 0, SYNC hâlâ eski
3) rst düşükken gelen ilk posedge sonrası   q_async=0  q_sync=0   <- şimdi SYNC de 0'a indi
```

Fark çıplak gözle görülüyor: **asenkron reset, saat kenarını beklemeden**
tepki veriyor (ideal modelde gecikmesiz); **senkron reset ise ancak reset
etkinken gelen bir sonraki etkin saat kenarında** devreye giriyor.
Burada dikkat edilmesi gereken nokta: asenkron resetin saati beklemeden
etkinleşmesi kendi başına sorun değildir. Risk reset bırakılırken ortaya
çıkar: `rst_n` etkin saat kenarına çok yakın bir anda yükselirse
recovery/removal süreleri (resetin bırakılması ile etkin saat kenarı
arasında bulunması gereken en kısa süreler: recovery kenardan önce,
removal kenardan sonra) ihlal edilir ve flip-flop metastable (çıkışın bir
süre ne 0 ne 1 olan kararsız bir düzeyde kaldığı) duruma düşebilir. Bu nedenle resetin bırakılması saate eşzamanlanır; saatle
eşzamanlı olmayan bir kaynaktan gelen reset, senkron reset kullanılsa da
önce eşzamanlanmalıdır. Asenkron reset hattı kısa darbelere de duyarlıdır:
reset bir kapı çıkışından üretiliyorsa, oradaki bir glitch (Bölüm 3.4) saat
kenarı beklemeden flip-flop'u sıfırlayabilir; senkron reset aynı darbeyi ancak
bir saat kenarına denk gelirse görür. AMD/Xilinx FPGA'larında **senkron reset**
genellikle önerilir.

## 10.6 Ne Zaman Reset Gerekli, Ne Zaman Gereksiz?

Xilinx'in UG949 (UltraFast Design Methodology Guide) dokümanına göre
Xilinx aygıtlarında konfigürasyon tamamlandığında FF'lar (GSR — Global
Set/Reset — ile) tasarımda tanımlanan başlangıç değerine çekilir; doküman
bu yüzden reseti yalnızca gerektiği yere koymayı önerir. ASIC
tasarımlarındaki flip-flop'lar ise açık bir reset olmadan tanımlı bir
başlangıç değeriyle açılmaz. Başlangıç değeri desteği FPGA ailesine göre
değişir; bazı aileler bu başlatmayı sağlamayabilir, bu yüzden hedef
aygıtın belgesine bakılmalıdır ve taşınabilir bir tasarım açık bir reset
kullanır. Sonuç: tasarım yalnızca başlangıç değerini sağlayan bir aygıtı
(ör. Xilinx FPGA'ları) hedefliyorsa her flip-flop için reset
gerekmeyebilir; çalışma sırasında yeniden başlatılması gereken mantıkta
ise reset yine gerekir. Kod bir ASIC'e ya da bu başlatmayı sağlamayan bir
aygıta taşınacaksa, başlangıç değerine dayanan flip-flop'lar için reset
ayrıca **taşınabilirlik için gereklidir.** Reset'siz bir tasarımın çipte
nasıl bozulduğu Bölüm 109.7'de gösteriliyor.
Gereksiz reset ek yönlendirme (routing) kaynağı tüketir ve zamanlamayı
zorlaştırabilir.

## 10.7 Kazara Latch: Aynı Kalıp, İki Farklı Niyet

Bölüm 9.3'ün "hassasiyet listesi hatası" uyarısının ikiz kardeşi burada:
kombinasyonel bir `always` bloğunda bir çıkışa bütün yollarda değer
atanmazsa (örneğin blok başında `q = 1'b0;` gibi bir varsayılan atama
yokken `if`'in `else`'i ya da tüm değerleri kapsamayan bir `case`'in
`default`'u eksikse), sentezleyici bunu "atama yapılmayan durumda eski
değeri koru" diye yorumlar ve **istemeden bir latch çıkarır**
— hocanın deyimiyle, Vivado latch uyarısı verirse tasarımı durdurup
düzeltme vakti gelmiş demektir.

Enteresan olan: bu "eksik dal" kalıbı `d_latch.v`'de **zaten önümüzde
duruyor** —
```verilog
always@(clk,d_i) begin
    if (clk == 1'b1) begin
        q <= d_i;
    end
    // else YOK — clk==0 iken q'ya hiç dokunulmuyor
end
```
Burada `else`'in olmaması bir **hata değil, amacın ta kendisi** — latch
kasten kuruluyor. Aynı kalıp bir toplayıcının ya da mux'ın içinde
belirirse (yani niyet kombinasyonel iken), tam olarak yukarıda
anlatıldığı gibi istenmeyen bir hafıza öğesi doğar. Kod şekli aynı,
tasarımcının niyeti farklı — Vivado ikisini ayırt edemez, sadece "burada
bir latch var" der; hangisinin doğru olduğuna siz karar verirsiniz.

*Bu bölüm, Mantıksal Devre Tasarımı serisinin Ders 11'ine dayanır; kodlar github.com/mbaykenar/digital-logic-design deposunun `verilog/week5/` klasöründeki `d_latch.v`, `d_ff.v` ve `d_ff_rst.v` dosyalarıdır; reset gerekçesi AMD/Xilinx UG949'dandır. Örneklerdeki latch, flip-flop ve reset davranışları Icarus Verilog ile işlevsel olarak simüle edildi. 10.4'teki iki latch'li flip-flop ve 10.5'teki glitch uyarısı bu kitabın eklemesidir; ikisi de Onur Mutlu'nun Digital Design and Computer Architecture dersinin (Bahar 2026) slaytlarında da vardır (Ders 4, s. 27–33; Ders 5, s. 97). `dfxtp_1`'in yapısı github.com/google/skywater-pdk-libs-sky130_fd_sc_hd deposundaki SPICE netlist'indendir.*
