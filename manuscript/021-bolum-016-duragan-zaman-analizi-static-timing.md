# Bölüm 16 — Statik Zamanlama Analizi (Static Timing Analysis)

Bu bölüm teoriktir; Verilog modülü içermez, yalnızca birkaç satırlık XDC saat kısıtı örneği verilir.
Statik zamanlama analizi (STA), simülasyon uyaranı gerektirmeden, modellenen
yol gecikmelerini saat ve zamanlama kısıtlarıyla karşılaştıran yöntemdir.
Bölüm 10.4'ün "flip-flop kenarda örnekler" ilkesini niceliksel/fiziksel
bir temele oturtur.

## 16.1 Neden Önemli?

**Kariyer açısından:** ders serisinde aktarılan bir gözleme göre
üniversite müfredatlarında STA yüzeysel geçilebilmektedir; Verilog
bilgisine zamanlama analizi ("timing analysis") yeteneğini eklemek,
çip/FPGA sektöründeki mülakatlarda avantaj sağlayabilir. Ders serisinde
bu beceri "altın bilezik" benzetmesiyle vurgulanır.

**Fiziksel gerçeklik:** sinyaller hatlar üzerinde sonlu hızla yayılır.
Çip içinde gecikmeyi esas olarak kapı gecikmeleri ve hatların
direnç-kapasitans (RC) gecikmesi belirler. 1 GHz'de çevrim bütçesi
1 ns'dir ve bu gecikmeler bütçenin önemli bir kısmını tüketir. Nano/pikosaniye mertebesindeki kapı ve bağlantı gecikmeleri, modern çipte devrenin hedeflenen saat frekansında güvenilir çalışıp çalışamayacağını belirleyen gerçek bir fiziksel kısıttır — soyut bir mühendislik kuralı değil.

## 16.2 Zamanlama Yolu: Launch Edge, Latch Edge

İki flip-flop arasındaki senkron veri yolu: **launch edge** (veriyi
gönderen FF'un saat kenarı) ile **latch edge** (Vivado belgelerinde *capture edge*; alıcı FF'un veriyi
yakaladığı saat kenarı) arasında veri, yönlendirme (routing) ve varsa
kombinasyonel mantık üzerinden akar. Bu yolun ne kadar sürebileceği iki
kısıtla sınırlanır: **setup süresi (setup time)** (veri, alıcı kenardan
ÖNCE ne kadar süre kararlı kalmalı) ve **hold süresi (hold time)** (veri,
alıcı kenardan SONRA ne kadar süre kararlı kalmalı); setup kısıtı yol gecikmesine bir üst sınır, hold kısıtı ise bir alt sınır koyar.

## 16.3 Setup Süresi ve Maksimum Frekans

Bu alt bölümdeki ve 16.4'teki eşitsizlikler en yalın durum için yazılmıştır: iki FF aynı saatin aynı etkin kenarıyla çalışır, veri bir kenarda gönderilip bir sonraki kenarda yakalanır (tek çevrimlik yol) ve saat çarpıklığı (skew) sıfır kabul edilir.

```
Tperiod ≥ Tcq,max + Tcomb,max + Tsetup
   (Tcq,max: gönderen FF'un en büyük clock-to-Q gecikmesi; saat kenarından Q çıkışının güncellenmesine kadar geçen süre)
   (Tcomb,max: incelenen yoldaki mantık + yönlendirme gecikmesinin en büyük değeri)
   (Tsetup: alıcı FF'un setup süresi gereksinimi)
   (setup denetiminde en büyük, yani en uzun yol gecikmeleri alınır)

Tperiod,min      = Tcq,max + Tcomb,max + Tsetup
fmax             = 1 / (Tcq,max + Tcomb,max + Tsetup)
Setup slack      = Tperiod − (Tcq,max + Tcomb,max + Tsetup)
```
**Slack**, incelenen yolun zamanlama payıdır; yukarıdaki ifade setup payını verir. Hold denetimi için de ayrı bir pay hesaplanır (16.4); onda saat periyodu yer almaz. Slack ≥ 0 ise yol zamanlama gereksinimini karşılar ve başarılı sayılır. **Negatifse** yol, analiz edilen koşullarda bu frekansta zamanlama gereksinimini karşılamaz; güvenilir çalışma garanti edilemez ve devre çalışıyor görünüp ara sıra hata verebilir. Slack, Bölüm 17'de Vivado zamanlama raporlarında görülecektir; araç hesaba, burada sıfır kabul edilen saat çarpıklığı gibi ek terimleri de katar. Aynı saatle çalışan birden çok yol varsa bu saat için kullanılabilecek en küçük periyodu, Tcq,max + Tcomb,max + Tsetup toplamı en büyük olan yol (kritik yol) belirler; setup denetiminin izin verdiği en yüksek frekans bu toplamın tersidir.

*(Not: Bazı kaynaklar bu formüle yönlendirme gecikmesini `Tcomb`'dan
ayrı bir `T_routing` olarak ve saat çarpıklığını `T_skew` olarak ayrıca
ekler. Saat çarpıklığı setup ve hold paylarını ters yönde etkiler: diğer gecikmeler aynıyken saat kenarı alıcı FF'a gönderen FF'a göre daha geç ulaşırsa setup payı artar, hold payı azalır. Aralarında mantık olmayan FF çiftlerinde yönlendirme gecikmesi de küçükse bu etki hold ihlaline yol açabilir. Temel prensip aynıdır: gönderilen veri,
bir sonraki kenardan `Tsetup` kadar önce oturmuş olmalı.)*

**Çözümü:** periyot artışı setup açığını karşılayacak kadar büyükse saat frekansını düşürmek ihlali giderir (100 MHz'den 50 MHz'e inmek periyodu 10 ns uzatır); hedef frekans düşürülemiyorsa eşitsizliğin sağ tarafı küçültülmelidir; bunun tipik yolu kritik yoldaki kombinasyonel gecikmeyi azaltmaktır.

## 16.4 Hold Süresi: Neden Frekans Düşürerek Çözülemez

```
Tcq,min + Tcomb,min ≥ Thold
   (hold denetiminde en küçük, yani en kısa yol gecikmeleri alınır)
   (16.3'teki varsayımlar geçerlidir: aynı saatin aynı etkin kenarı, tek çevrimlik yol, sıfır saat çarpıklığı)

Hold slack = (Tcq,min + Tcomb,min) − Thold

Özel durum — "back-to-back 2 FF" (aralarında mantık yok):
Tcomb,min en küçük yönlendirme gecikmesine iner; yönlendirme gecikmesinin
ihmal edildiği ideal durumda (Tcomb,min = 0):
Tcq,min ≥ Thold
```
Bu formülde **saat periyodu hiç yer almıyor**. İki FF aynı saatin aynı etkin kenarıyla çalıştığında hold denetiminde gönderen ve alıcı FF aynı saat kenarını görür: gönderen FF'un bu kenarda yola çıkardığı yeni veri, alıcı FF'un aynı kenarda yakaladığı önceki veriyi hold süresi (Thold) dolmadan değiştirmemelidir. İki olay da aynı kenara bağlı olduğundan saat periyodu eşitsizliğe girmez ve frekansı değiştirmek bu yarışı etkilemez; saat çarpıklığı hesaba katıldığında eşitsizliğe bir çarpıklık terimi eklenir (saat kenarı alıcı FF'a daha geç ulaşırsa hold payı azalır; bkz. 16.3'teki not), ama periyot yine yer almaz. Tipik düzeltme veri yolunun en küçük gecikmesini artırmaktır (tampon ya da daha uzun yönlendirme); FPGA akışında bunu çoğu zaman yerleşim-yönlendirme aracı yapar. Üretilmiş bir çipte setup ihlali saat frekansı düşürülerek (başarım pahasına) giderilebilir; hold ihlali için bu yol yoktur ve sorun tasarım aşamasında (ör. yola gecikme eklenerek) çözülmelidir. Setup ihlalinin "ucuz", hold ihlalinin "pahalı" sayılması bu farktan gelir: üretilmiş bir çipte hold ihlalini gidermek tasarımın değiştirilmesini, dolayısıyla yeniden üretimi gerektirebilir. Niteleme yalnızca üretilmiş çip bağlamında geçerlidir.

**Sayısal örnek.** İki FF arasında biri dört, öteki tek kapılı iki yol olsun. Kapı gecikmesi en az 0,10 ns, en çok 0,20 ns; `Tcq` en az 0,20 ns, en çok 0,30 ns; `Tsetup` 0,20 ns, `Thold` 0,35 ns alınır:

```
Setup (uzun yol)  : 0,30 + 4 × 0,20 + 0,20 = 1,30 ns  → fmax ≈ 769 MHz
Hold  (kısa yol)  : 0,20 + 1 × 0,10 − 0,35 = −0,05 ns → ihlal

Kısa yola bir tampon eklenince (gecikmesi kapınınkiyle aynı):
Hold  (kısa yol)  : 0,20 + 2 × 0,10 − 0,35 = +0,05 ns → sağlandı
Setup (kısa yol)  : 0,30 + 2 × 0,20 + 0,20 = 0,90 ns  → kritik yol hâlâ uzun yol
```

Tampon yalnızca kısa yola girdiği için fmax değişmez. Aynı tampon iki yolun ortak parçasına konsaydı uzun yol 1,50 ns'ye çıkar, fmax yaklaşık 667 MHz'e inerdi. İngilizce kaynaklarda bir yolun en küçük gecikmesine **contamination delay**, en büyüğüne **propagation delay** denir; hold denetimi ilkini, setup denetimi ikincisini kullanır.

## 16.5 Metastabilite ve Hata Yayılımı

Veri setup/hold penceresi içinde değişirse flip-flop'un iç durumu ve çıkışı beklenen sürede kararlı bir lojik değere oturamayabilir; bu **metastabil** (metastable) durumdur. Setup/hold ihlali bu olasılığı doğurur, ancak her ihlalde gerçekleşmez; FF geçerli ama yanlış bir değer de yakalayabilir. Metastabil durumda çıkışın bir süre geçerli lojik 0 ve lojik 1 düzeyleri arasında, tanımsız bir ara gerilimde kaldığı gözlenebilir. Durum kalıcı değildir; önceden bilinemeyen bir sürede 0 ya da 1'e çözülür. Çözülmeden sonraki FF tarafından örneklenirse yanlış değer ya da tutarsız durum olarak yayılabilir. Ders serisinde bir tasarım deneyimi olarak aktarılan bir örnekte, bu tür bir hata bir FF'tan diğerine yayılarak tüm çipi kilitlemiştir.

## 16.6 XDC/SDC: Saat Kısıtı Tanımlamak

STA araçlarına (ör. Vivado, Synopsys PrimeTime) hedef frekansı XDC (Xilinx Design Constraints) ve SDC (Synopsys Design Constraints) dosyalarında bildirmenin sözdizimi:
```tcl
create_clock -name devclk -period 10 [get_ports clk]
```
`-name` saate bir ad verir (burada `devclk`) ve isteğe bağlıdır; verilmezse saat, tanımlandığı kaynak nesnenin (burada `clk` portunun) adını alır. 10 ns periyot = 100 MHz; Vivado XDC'de `-period` değerinin birimi ns'dir, diğer SDC ortamlarında değer aracın zaman birimine göre yorumlanır. Kenar zamanlamasını belirtmek için `-waveform` kullanılır: içindeki iki sayı, periyot içindeki yükselen ve düşen kenarın zamanlarıdır; `-period` ile aynı zaman biriminde verilir (Vivado XDC'de ns) ve görev çevrimini (duty cycle) belirler. `-waveform` verilmezse yükselen kenar 0'da, düşen kenar periyodun yarısında kabul edilir; ilk örnekteki saat bu nedenle %50 görev çevrimlidir. Yukarıdaki satır ile aşağıdaki iki satır aynı `clk` portu için alternatif tanımlardır; bir XDC dosyasında aynı porta yalnızca biri yazılır.
```tcl
# 100 MHz
create_clock -period 10.000 -waveform {0.000 5.000} [get_ports clk]
# 200 MHz
create_clock -period 5.000  -waveform {0.000 2.500} [get_ports clk]
```
İlki %50 görev çevrimli 100 MHz, ikincisi aynı oranda 200 MHz.

*Kaynak: Mantıksal Devre Tasarımı serisinin Ders 17'si ve hafta 9 slaytları. 16.4'teki sayısal örnek bu kitabın eklemesidir; benzer bir örnek Onur Mutlu'nun Digital Design and Computer Architecture dersindedir (Bahar 2026, Ders 6, s. 74–85).*
