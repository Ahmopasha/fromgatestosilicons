# Bölüm 8 — Dataflow Modelleme: Mux, Kod Çözücü ve `assign`

## 8.1 Dataflow Nedir?

Dataflow, bu kitapta kapı seviyesinden sonra ele alınan modelleme
seviyesidir: devre kapı kapı bağlanmak yerine **sürekli atama**
(`assign hedef = ifade;`) ile, cebirsel/mantıksal bir ifade olarak tarif
edilir. Bölüm 6.1'in vurgusu burada daha da kritik:
alt alta yazılan her `assign` satırı **aynı anda, paralel** çalışır —
"önce şu satır, sonra bu satır" diye C/Python mantığıyla okumak yanlış
sonuca götürür. Sürekli atamalar kaynak dosyadaki sıradan bağımsızdır:
sağ taraftaki bir sinyal her değiştiğinde ilgili ifade yeniden
değerlendirilir.

Örneğin yarı toplayıcının `_assign` dosyası (`half_adder_assign.v`),
kapı seviyesindeki hâlini yorum satırı olarak üstte bırakıp altına
`assign` hâlini ekliyor — yani kod, kendi "önce/sonra"sını belgeliyor:
```verilog
// xor G1 (s_o,a_i,b_i);
// and G2 (cout_o,a_i,b_i);
assign s_o    = a_i ^ b_i;
assign cout_o = a_i & b_i;
```

## 8.2 2:1 ve 4:1 Çoklayıcı (Multiplexer)

Çoklayıcı, seçici girişe göre veri girişlerinden birini çıkışa aktarır.
`koşul ? a : b` koşul (ternary) operatörü, koşul doğruysa `a`, yanlışsa
`b` değerini verir; çoklayıcıyı dataflow seviyesinde tek satırda ifade
eder.

**2:1 mux** için iki yazım — `mux_2_1.v` (kapı seviyesi:
`not`+`and`+`and`+`or`) ile `mux_2_1_assign.v` (`assign out_o =
(sel_i==1'b0) ? i0_i : i1_i;`) — üç girişin 0 ve 1 değerlerinden oluşan
8 birleşiminin tamamında aynı çıkışı verir.

**4:1 mux**, iç içe (nested) ternary ile 2 bitlik bir seçiciden
kuruluyor:
```verilog
assign out_o = (sel0_i == 1'b0) ?
               (sel1_i == 1'b0) ? i0_i : i2_i :
               (sel1_i == 1'b0) ? i1_i : i3_i;
```
İlk bakışta hangi `sel` kombinasyonunun hangi girişi seçtiği net değil:
parantezsiz yazılan zincir `(sel0_i == 1'b0) ? ( … ) : ( … )` biçiminde
gruplanır; dıştaki koşul `sel0`, içteki iki koşul `sel1`'dir (MSB/LSB
sırası ters gibi duruyor).
Dört durum tek tek sürülerek kontrol edildi:

| sel1 | sel0 | Seçilen |
|---|---|---|
| 0 | 0 | i0 |
| 0 | 1 | i1 |
| 1 | 0 | i2 |
| 1 | 1 | i3 |

Seçilen indeks `2×sel1 + sel0`'dır; yani `sel1` en anlamlı bit olmak
üzere standart `{sel1,sel0}` ikili sayısı (birleştirme gösterimi için
bkz. Bölüm 8.3). İç içe yazımın sırası ilk bakışta ters görünse de
nedeni basittir: dış koşul `sel0`, çift indeksli (i0, i2) ve tek
indeksli (i1, i3) giriş çiftleri arasında seçim yapar; iç koşul `sel1`
ise çiftin içinden seçer.

**8-bit genişlikte alternatif kodlama:** `mux_4_1_8bit_assign.v`
aynı iç içe ternary'yi 8-bit veri yollarına uyguluyor; burada iki seçici
bit tek bir `[1:0]` vektöründe toplanmıştır: `sel_i[1]` önceki örnekteki
`sel1_i`'nin (en anlamlı bit), `sel_i[0]` ise `sel0_i`'nin (en anlamsız
bit) yerini alır. Dosyada yorum
satırı hâlinde ikinci bir yazım daha var — tek tek bit kontrolü yerine
tüm vektörü karşılaştıran, okunması daha kolay bir alternatif:
```verilog
assign out_o = (sel_i == 2'b00) ? i0_i : (sel_i == 2'b01) ? i1_i : (sel_i == 2'b10) ? i2_i : i3_i;
```
Dört durum tek tek karşılaştırıldığında iki yazım, seçici bitlerinin 0
ya da 1 olduğu bütün durumlarda aynı eşlemeyi verir (00→i0, 01→i1,
10→i2, 11→i3).

## 8.3 Concatenation Operatörü: Toplayıcıları Tek Satıra İndirmek

`{a,b}` **concatenation (birleştirme)** operatörü, birden fazla sinyali
tek bir bit dizisi gibi yan yana dizer; soldaki sinyal en anlamlı
bitlere, sağdaki en anlamsız bitlere karşılık gelir, yani
`{cout_o, s_o}` içinde `cout_o` en üst bittir. İşaretsiz iki N bitlik
sayının tam toplamını göstermek için N+1 bit gerekebilir. Bu atamada
toplamanın genişliği, işlenenlerle sol taraftaki hedef birlikte dikkate
alınarak belirlenir: `{cout_o, s_o}` N+1 bit olduğu için toplama N+1
bitte yapılır ve elde korunur; sonuç N bitlik bir hedefe atansaydı en
üstteki elde biti (carry-out) kaybolurdu. Bu yüzden sonucu elde (carry)
ve toplam (sum) bitlerine ayırmanın en temiz yolu, atamanın sol
tarafında concatenation kullanmaktır:

```verilog
// full_adder_assign.v — Bölüm 7.2'nin 5 kapılık halinin yerine:
assign {cout_o, s_o} = a_i + b_i + cin_i;
```

Bu yazım ile Bölüm 7.2'deki `full_adder.v` (5 kapı, gate-level), üç
girişin 8 birleşiminin hepsinde aynı `s_o` ve `cout_o` çıkışlarını verir. Aynı fikir
`binary_adder_2bit_assign.v`'de vektörlere genişliyor: Bölüm 7.4'te iki
`full_adder_hier` örneklemesi ve ripple-carry bağlantısı gerektiren
2-bit toplayıcı, burada tek satıra iniyor:
```verilog
assign {cout_o, s_o} = a_i + b_i + cin_i;   // a_i, b_i ve s_o artık [1:0]
```
Aynı işlev, devrenin yapısı yerine işlevi tarif edilerek çok daha az
kodla yazılır; dataflow'un yapısal (structural) tasarıma göre önemli
kazançlarından biri budur.

## 8.4 Kod Çözücü (Decoder)

n girişli bir kod çözücü, `2^n` çıkış üretir (genelleşmiş hâli: n giriş,
`m ≤ 2^n` çıkış) — her çıkış bir minterm'e karşılık gelir. Tam `2^n`
çıkışlı kod çözücüde her giriş birleşimi için tam olarak bir çıkış
etkindir (one-hot); `m < 2^n` çıkışlı genelleşmiş hâlde ise eşlenmeyen
giriş birleşimlerinde hiçbir çıkış etkin olmaz.

| a1 | a0 | d3 | d2 | d1 | d0 |
|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 1 |
| 0 | 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 0 | 1 | 0 | 0 |
| 1 | 1 | 1 | 0 | 0 | 0 |

```verilog
assign d_o = (a_i == 2'b00) ? 4'b0001 :
             (a_i == 2'b01) ? 4'b0010 :
             (a_i == 2'b10) ? 4'b0100 :
                               4'b1000;
```
Kodda `a_i[1]` ve `a_i[0]` tablodaki a1 ve a0'a, `d_o[3]`…`d_o[0]` ise
d3…d0'a karşılık gelir; yani `4'b0001` yalnızca d0'ı etkin yapar.

Repodaki `tb_decoder_2_4.v` ile tasarım derlenip çalıştırıldı. Bu
testbench çıkışları kendisi denetlemez; yalnızca `a_i` girişine sırayla
00, 01, 10 ve 11 değerlerini 10'ar ns arayla uygular. Çıkışlar dalga
biçiminde doğruluk tablosuyla gözle karşılaştırıldı. Koddaki dört atama
(00→0001, 01→0010, 10→0100, 11→1000) doğruluk tablosunun satırlarıyla
birebir aynıdır.

## 8.5 Sentezlenebilirlik: Hangi Operatör Donanıma Dökülür?

**Önemli bir uyarı:** Verilog'daki her aritmetik operatörü
yazmak mümkün ama her biri gerçek donanıma dökülmüyor. Toplama/çıkarma
(`+`/`-`) için FPGA'da doğrudan donanımsal destek var; FPGA'larda özel
elde (carry) mantığı bulunur. Mod alma (`%`), üs alma (`**`) ve bölme
(`/`) için ise sentez desteği ve devre maliyeti sentez aracına, hedefe
ve işlenenlere bağlıdır. Bölen ya da mod değişkense ifade bazı araçlarda
desteklenmeyebilir; desteklendiğinde ise işlenen genişliği arttıkça büyük
ve yavaş bir kombinasyonel devreye dönüşebilir; işaretsiz bir sayının
ikinin sabit bir kuvvetine bölümü ya da modu ise kaydırmaya ve alt
bitlerin seçimine indirgenir (örneğin `x / 8` ve `x % 8`). `**` desteği
de işlenenlerin sabit olup olmamasına ve araca bağlıdır. Pratik sonuç:
bu operatörlerle karşılaşıldığında sentez aracının ifadeyi destekleyip
desteklemediği ve FPGA kaynaklarına hangi maliyetle eşlediği
sorgulanmalıdır.

**RTL şeması yanıltabilir:** ternary zinciri Vivado'nun RTL
şemasında incelendiğinde art arda dizilmiş ayrı mux'lar gibi
görünür — sanki gecikme adım adım birikiyormuş izlenimi verir. Ama bu
sadece kodun *mantıksal* dökümü. Bu bölümdeki örnekte, dört veri ve iki
seçim girişi olan 1 bitlik 4:1 mux'ın çıkışı, altı girişli LUT içeren
bir hedefte **sentez** aşamasında tek bir LUT6'ya eşlenebilir (Yosys 0.33,
7 serisi hedefiyle `mux_4_1_assign.v` için tam da bunu verdi); çok bitli
bir veri yolunda bu eşleme her çıkış biti için ayrıdır. Dolayısıyla
mantık derinliği RTL şemasındaki mux sayısı kadar olmayabilir; gerçek
yol gecikmesi ise LUT ve ara bağlantı (yönlendirme) gecikmesinden
oluşur (bkz. Bölüm 5.4). Hücre eşlemesi sentez sonrası ağ listesinden,
gecikme ise yerleştirme-yönlendirme sonrası zamanlama raporundan okunur.
RTL şeması kodun ne anlattığını, sentez sonrası ağ listesi ise tasarımın
hedefte hangi hücrelere eşlendiğini gösterir; ikisi birbirine
karıştırılmamalıdır.

*Bu bölüm, Mantıksal Devre Tasarımı serisinin Ders 9'una, hafta 4 slaytlarına ve github.com/mbaykenar/digital-logic-design deposunun verilog/week4/ klasöründeki örnek dosyalara dayanır.*
