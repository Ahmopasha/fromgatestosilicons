# Bölüm 36 — Zamanlama

Kitabın teorik açıdan en yoğun bölümlerinden biridir; teknik mülakatlarda da sık sorulur. Bölüm 37'de ele alınacak soru bankasının ilk kategorisi de doğrudan bu konudur.

Bu bölüm kod içermez; ancak her senkron devrenin neden bir hız sınırı olduğunu açıklar. Sentez ve gerçekleştirme araçlarının zamanlama raporlarındaki değerler bu teoriye dayanır.

## 36.1 Setup ve hold süresi

**Video:** https://www.youtube.com/watch?v=dEtN1D4SLJY

### İki pencere

Bir flip-flop'un girişindeki verinin, saatin yükselen kenarında güvenle içeri alınabilmesi için sinyalin kararlı kalması gereken iki pencere vardır:

- **Setup süresi (setup time, t_setup)** — saat vurmadan *önce*
- **Hold süresi (hold time, t_hold)** — saat vurduktan *sonra*

Veri bu pencerelerden birinin içinde değişirse flip-flop yanlış değeri yakalayabilir ya da **metastability**'ye düşebilir: çıkış bir süre ne 0 ne 1 olan ara bir gerilimde kalır; hangi değere ne zaman oturacağı önceden bilinemez. Bu sürede çıkışı okuyan mantık öngörülemeyen biçimde davranabilir ve sistem rastgele görünen hatalar üretebilir. Metastability'nin ayrıntısı Bölüm 38'de ele alınacaktır.

### Maksimum frekans

Bir flip-flop'tan çıkan verinin, kombinasyonel mantıktan geçip bir sonraki saat kenarından en az t_setup kadar önce bir sonraki flip-flop'a ulaşması gerekir. Bunun için:

```
T ≥ t_clk_to_q + t_next_max + t_setup
```

- `T` — saat periyodu
- `t_clk_to_q` — saat vurduktan sonra verinin çıkışa ulaşma süresi
- `t_next_max` — iki flip-flop arasındaki kombinasyonel yolun en büyük gecikmesi; FPGA'da mantık gecikmelerine bağlantı gecikmeleri de eklenir.
- `t_setup` — hedef flip-flop'un istediği kararlılık payı

Bu eşitsizlik devrenin **maksimum frekansını belirler**. Eşitsizliği sağlayan en küçük periyot `T_min = t_clk_to_q + t_next_max + t_setup` olur; buradan `F_max = 1 / T_min`. Bu hesap tek bir yol içindir; devrenin F_max değerini bu toplamın en büyük olduğu yol (kritik yol) belirler. Vivado gibi araçların zamanlama analizi bu hesabı saat kısıtlarının kapsadığı bütün yollar için yapar; bağlantı gecikmelerini, saat kaymasını (clock skew, 36.2) ve saat belirsizliğini de hesaba katar. Vivado doğrudan bir frekans değeri yerine, verilen saat kısıtına göre en kötü payı (Worst Negative Slack, WNS; raporlarda pay 'slack' adıyla geçer) bildirir; kesin değerler yerleştirme ve yönlendirme sonrasında elde edilir.

Pratik sonuç: İki flip-flop arasındaki yolda art arda ne kadar çok mantık katmanı bulunursa `t_next_max` o kadar büyür ve devrenin çalışabileceği en yüksek frekans düşer. Bölüm 27'deki ripple carry toplayıcının N büyüdükçe yavaşlamasının nedeni de budur — en uzun yol elde zinciri boyunca uzanır ve N büyüdükçe `t_next_max` de büyür. Bölüm 37'de ele alınacak boru hattı da bu terimi yazmaçlarla parçalara bölme fikrine dayanır.

### Hold süresi

```
t_clk_to_q + t_next_min ≥ t_hold
```

- `t_next_min` — iki flip-flop arasındaki kombinasyonel yolun en küçük gecikmesi

Aynı saat kenarında kaynak flip-flop'tan çıkan yeni veri hedef flip-flop'a **çok hızlı** ulaşırsa, hedefin o kenarda yakalaması gereken eski veri hold süresi dolmadan değişir ve hold penceresi bozulur. Bu yüzden yeni veri hedefe o kenardan en az t_hold kadar sonra ulaşmalıdır. Önemli bir nokta: flip-flop'lar genellikle `t_clk_to_q > t_hold` olacak biçimde tasarlanır. Yani saat kayması ihmal edilebilir düzeydeyken, sırt sırta bağlı iki flip-flop arasında hold ihlali beklenmez. Saat kaymasının bu tabloyu nasıl değiştirdiği 36.2'de ele alınır.

**Saat kaymasının ihmal edilebildiği durumda pratikte asıl uğraşılan sorun setup ihlalidir.**

### Kitap tavsiyesi

Bu konular için derste Pong P. Chu'nun *RTL Hardware Design Using VHDL* (özellikle 8. ve 16. bölümler) ve *FPGA Prototyping by VHDL Examples* kitapları önerilir.

## 36.2 Clock skew

**Video:** https://www.youtube.com/watch?v=JzRGn5fQZkk

### Varsayımın çöküşü

36.1'de saatin bütün flip-flop'lara *aynı anda* ulaştığı varsayıldı. Gerçekte ulaşmaz. Yonga içindeki bağlantı uzunlukları, saat tamponlarının gecikmeleri ve yük farkları nedeniyle saat bazı flip-flop'lara daha önce, bazılarına daha sonra ulaşır. Bu farka **clock skew** (saat kayması) denir. Burada t_skew = t_saat(hedef) − t_saat(kaynak) olarak alınır; t_saat, saat kenarının ilgili flip-flop'a ulaşma anıdır, kaynak veriyi gönderen, hedef ise veriyi yakalayan flip-flop'tur. Saat hedef flip-flop'a daha geç ulaşıyorsa skew pozitiftir.

Skew hesaba katıldığında 36.1'deki iki eşitsizlik şu hale gelir:

```
T + t_skew ≥ t_clk_to_q + t_next_max + t_setup
t_clk_to_q + t_next_min ≥ t_hold + t_skew
```

Pozitif skew birinci eşitsizlikte setup için pay yaratırken ikinci eşitsizlikte hold koşulunu sıkıştırır; negatif skew bunun tersini yapar.

### Temel ayrım

**Setup ihlali saat yavaşlatılarak giderilebilir; hold ihlali frekans düşürülerek giderilemez.**

Sebebi eşitsizliklere bakınca ortada: setup eşitsizliğinde `T` var, yani periyodu büyütmek işe yarar. Hold eşitsizliğinde `T` yok — koşul tamamen veri yolu gecikmeleri, saat kayması ve flip-flop özellikleriyle belirlenir. Frekansı düşürmek hiçbir şey değiştirmez. Hold ihlalini gidermek için veri yoluna gecikme eklenmesi ya da saat kaymasının azaltılması gerekir. FPGA'da yönlendirme aracı bu gecikmeyi çoğu durumda kendiliğinden ekler; buna rağmen kalan bir hold ihlali, tasarım ya da kısıtlar düzeltilip yerleştirme ve yönlendirme yeniden yapılarak giderilir. Üretilmiş bir yongada ise ihlalli devre o haliyle güvenilir biçimde çalışmaz.

Derste hold ihlalinin özellikle kötü bir durum olarak anlatılmasının nedeni budur.

### Clock distribution network

Saat sinyali veri sinyalleri gibi genel bağlantı kaynaklarından yönlendirilmemelidir. FPGA'larda saat için ayrılmış özel dağıtım ağları ve tamponlar vardır; amaçları saatin bütün flip-flop'lara olabildiğince aynı anda ulaşmasını sağlamak, böylece skew değerini olabildiğince küçük tutmaktır. Bu yüzden bir saat sinyalini normal mantıktan geçirmek (örneğin `and` ile kapatmak) kötü pratiktir: saat özel dağıtım ağından çıkar, skew büyür ve saat hattında glitch (kısa, istenmeyen darbe) oluşabilir. Saatin bu biçimde bir mantık kapısıyla kapatılması (clock gating) Bölüm 37'de ele alınacak soru bankasında da yer alır.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 30 ve 31'ine dayanır. Bu iki ders slayt anlatımıdır; github.com/mbaykenar/apis_anatolia deposunda bunlara ait kod klasörü yoktur.*
