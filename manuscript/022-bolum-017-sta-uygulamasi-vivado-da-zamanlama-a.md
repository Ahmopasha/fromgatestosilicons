# Bölüm 17 — STA Uygulaması: Vivado'da Zamanlama Analizi

Bu bölüm, Bölüm 16'da anlatılan statik zamanlama analizinin Vivado'da nasıl uygulandığını gösterir. Yeni bir Verilog modülü yazılmaz; Bölüm 15'teki `fsm_adas.v` tasarımı sentezlenip zamanlama açısından analiz edilir. 17.1–17.4'teki frekans ve slack değerleri temsili örneklerdir (17.5'tekiler ölçülmüştür); gerçek değerler hedef FPGA'ya, araç sürümüne ve tasarıma göre değişir.

## 17.1 Kısıt Olmadan Zamanlama Denetimi Olmaz

Bu bölümün en önemli uyarısı, sık düşülen bir yanılgıya yöneliktir: **"Vivado bana
zamanlama hatası vermedi, demek ki kodum mükemmel"** — yanlış.
Saat kısıtı (XDC dosyasında `create_clock` komutuyla ya da arayüzden, örneğin 100 MHz olarak) tanımlanmazsa, Vivado'nun o saatle sürülen yolları karşılaştıracağı bir hedef periyot olmaz; bu yollar kısıtsız (unconstrained) kalır ve üzerlerinde setup/hold denetimi yapılmaz. Bu nedenle zamanlama özetinde ihlal görünmemesi, tasarımın hedef hıza yetiştiğini göstermez; `check_timing` çıktısındaki ve zamanlama özetindeki saat eksikliği ve kısıtsız yol uyarılarına bakılmalıdır.

## 17.2 Sentez vs Uygulama: Slack Neden Değişir

Sentez (Synthesis) sonrası zamanlama raporu kablo gecikmelerini tahmin eder; Uygulama (Implementation / Place & Route) sonrası rapor ise gerçek yerleştirme ve yönlendirmeye dayanır. Bu yüzden iki aşamanın slack değerleri genellikle farklı çıkar. Temsili bir örnek olarak, sentez aşamasında görünen bir zamanlama ihlali (örn. −1,5 ns slack), uygulama aşamasında gerçek yerleştirme ve yönlendirme sonucunda küçülebilir (örn. −0,4 ns'ye); sentezdeki gecikme tahmini iyimser kalmışsa ya da yollar yönlendirmede uzamışsa slack kötüleşebilir de. Örnekteki −0,4 ns hâlâ bir ihlaldir: zamanlama koşulu ancak slack ≥ 0 olduğunda sağlanır. Ama burada önemli bir sınır var: **araç elinden geleni yapar, ama donanımın fiziği yetmiyorsa zamanlama ihlalini gideremeyebilir (slack'i sıfır ya da pozitif değere taşıyamayabilir)**. Gerçek bir ihlal kaldığında önce kısıtların ve saat hedefinin doğruluğu, ardından kritik yol incelenir; gerekirse tasarımda bir değişiklik yapılır (örneğin Bölüm 11.2'deki boru hattına ayırma), uygulama seçeneklerini değiştirmek ya da hedef frekansı gözden geçirmek de seçenekler arasındadır. EDA aracı optimize eder, mucize yaratmaz.

## 17.3 Yönlendirme Gecikmesi: Neden Kablo, Kapıdan Pahalı?

Bölüm 16.2'de anılan yönlendirme gecikmesinin somutlaşmış hâli: FPGA'da bir LUT'tan diğerine düz bir çizgi gitmez — çip içi bağlantılar (interconnect/MUX ağı) bir labirente benzer, bu yüzden çoğu zaman mantık gecikmesinden (yol üzerindeki hücrelerin, örneğin LUT'ların gecikmesi) çok **kablo/yönlendirme gecikmesi** baskın çıkar. Vivado'nun Device (çip) ekranı yönlendirilmiş bağlantıların iç içe geçmiş güzergâhını gösterir. Gecikmenin ne kadarının mantıktan, ne kadarının yönlendirmeden geldiği ise zamanlama yolu raporunda ayrı ayrı okunur (bkz. Bölüm 17.4). Burada öğretici bir soru sorulabilir: "Araç neden komşu LUT yerine yonganın karşı köşesindekini kullandı?" Olası nedenler arasında, hücrenin bağlı olduğu öteki hücrelerin ya da sabit G/Ç pinlerinin yonganın o tarafında bulunması ve yoğun tasarımlarda o bölgedeki yönlendirme kaynaklarının başka bağlantılarca kullanılması (yönlendirme tıkanıklığı) sayılabilir. Bu soru, yerleştirme kararlarının göründüğü kadar basit olmadığını gösterir.

## 17.4 Somut Örnek: fsm_adas.v Üzerinde create_clock

Bölüm 16.6'nın sözdizimi, burada gerçek bir dosyaya uygulanır. Örnek olarak 200 MHz hedefi için:

```tcl
create_clock -period 5.0 -name clk [get_ports clk]
```

5 ns periyot, 200 MHz'e karşılık gelir. Bu satır `fsm_adas.v`'nin `clk` portunda (bkz. Bölüm 15.4) `clk` saatini tanımlar; bu tek saatli örnekte kısıtlanan, `clk` ile sürülen register'dan register'a yollardır; giriş/çıkış portlarından geçen yollar ayrıca kısıt gerektirir. Burada `fsm_adas.v` içindeki `fsm_adas` modülünün sentezde üst modül (top) olarak seçildiği varsayılır; `get_ports clk` üst düzeydeki `clk` portunu arar. Bu satır olmadan, Bölüm 15'te doğrulanan öncelik mantığı fonksiyonel olarak doğru çalışsa bile, Vivado o tasarımın 200 MHz'de (ya da başka herhangi bir hızda) gerçekten yetişip yetişmediğini hiç sormamış olurdu. Akış şöyledir: kısıt XDC dosyasına eklenir, sentez ve uygulama çalıştırılır, ardından uygulama sonrası zamanlama özeti (Report Timing Summary) açılır. Bu özette `clk` için setup tarafında WNS (Worst Negative Slack), hold tarafında WHS (Worst Hold Slack) değerinin negatif olmamasına bakılır. Negatif slack varsa özette `clk` altındaki ilgili setup ya da hold yollarından en düşük slack'li olan açılır; yol raporunda başlangıç ve bitiş noktaları ile veri yolu gecikmesinin (Data Path Delay) mantık ve yönlendirme payları okunur. Olası nedenler ve çözüm yolları için bkz. Bölüm 17.2 ve 17.3. Ayrıca `check_timing` ile saat tanımı eksik ya da kısıtsız kalmış bir uç olup olmadığı denetlenir (bkz. Bölüm 17.1).

## 17.5 Vivado Olmadan: Açık Kaynak Akışla Ölçülen Değerler

Vivado bu kitabın doğrulandığı bulut makinesinde yoktu. Artix-7 için bir de açık kaynak akış vardır: Yosys sentezi, **nextpnr** yerleştirme ile yönlendirmeyi yapar ve zamanlama raporunu verir. Aygıtın iç yapısı Project X-Ray'in çıkardığı veri tabanından gelir; bu parçaları openXC7 projesi bir araya getirir. Kitaptaki FPGA ölçümleri bu akışla alındı (`dogrulama/fpga/fpga.sh`).

`fsm_adas.v`, Bölüm 17.4'teki kısıt ve deponun `week9/constr.xdc` dosyasındaki pinlerle, Basys 3 kartının aygıtı olan `xc7a35tcpg236-1`'e yerleştirildi:

| Ölçüt | Değer |
|---|---|
| Kaynak | 95 LUT, 13 CARRY4, 47 flip-flop |
| Yazmaçtan yazmaca en uzun yol, 8 yerleştirme | en iyi 8,26 ns, ortanca 8,67 ns, en kötü 9,10 ns |
| 5 ns hedefe göre slack | −3,26 ile −4,10 ns arası |
| Ortanca yoldaki pay | %78 bağlantı, %22 hücreler ve yazmaç |

Tablo bu bölümün üç iddiasını da gerçek bir örnekte gösterir:

- **Kısıt olmadan soru sorulmamıştır.** Tasarım işlevsel olarak doğrudur ama 200 MHz'de çalışamaz; ulaşabildiği frekans yaklaşık 115 MHz'dir. Bunu ancak 5 ns'lik kısıtla yapılan rapor söyler.
- **Bağlantı, mantıktan pahalıdır.** Gecikmenin beşte dörde yakını kablolarda geçer (17.3).
- **Araç mucize yaratmaz.** Yerleştirme rastgele bir başlangıçtan yola çıkar; aynı devre sekiz ayrı başlangıçla yerleştirildiğinde sonuçlar 0,84 ns oynadı, ama hiçbiri hedefe yaklaşmadı. Açık bu kadar büyükse çözüm araç ayarında değil, tasarımdadır.

Bu sayılar Vivado'nun vereceği sayılar değildir. nextpnr'ın gecikme modeli Vivado'nunkine göre ayarlanmıştır ama onun yerini tutmaz, G/Ç tamponlarının gecikmesini içermez ve Vivado aynı devreyi daha iyi yerleştirebilir. Aynı akışla ölçülmüş iki tasarımı karşılaştırmak ise anlamlıdır; Bölüm 21.6, 37.4 ve 53.3'te böyle yapılmıştır.

*Kaynak: Mantıksal Devre Tasarımı, Ders 18; ders, Bölüm 12 ve Bölüm 14'teki yöntemleri pekiştiren iki alıştırmayla biter. `fsm_adas.v` dosyası için bkz. github.com/mbaykenar/digital-logic-design, verilog/week8/. 17.5 bu kitabın eklemesidir.*
