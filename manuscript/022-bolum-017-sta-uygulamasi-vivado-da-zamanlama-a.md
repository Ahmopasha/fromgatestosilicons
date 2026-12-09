# Bölüm 17 — STA Uygulaması: Vivado'da Zamanlama Analizi

Bu ders Bölüm 16'nın teorisini Vivado'nun arayüzünde gösteriyor —
yeni bir Verilog modülü yok, Bölüm 15'in `fsm_adas.v`'si sentezlenip
üzerinde analiz yapılıyor. GUI ekranları (Device görünümü, Timing
Report menüleri) ve gerçek slack sayıları görsel/etkileşimli olduğu
için elimde doğrulama aracı yok (Icarus Verilog bir simülatör,
sentezleyici değil — yerleştirme/yönlendirme ya da gerçek gecikme
sayıları üretmez). Bu bölüm raporlanan içerik olarak aktarılıyor.

## 17.1 Kısıt Olmadan Analiz Olmaz

En kritik uyarı, sık düşülen bir yanılgıyı hedef alıyor: **"Vivado bana
zamanlama hatası vermedi, demek ki kodum mükemmel"** — yanlış. XDC
dosyasıyla ya da arayüzden "saatim 100 MHz'dir" demezseniz, Vivado
zamanlama analizini **hiç yapmaz** — hata raporlamaması, kontrol
etmediği için sessiz kalması demektir, geçtiği anlamına gelmez.

## 17.2 Sentez vs Uygulama: Slack Neden İyileşir (Ama Sıfırlanamaz)

Sentez (Synthesis) aşamasında görünen bir zamanlama hatası (örn. −1.5 ns
slack), Uygulama (Implementation / Place & Route) aşamasına geçildiğinde
Vivado'nun yerleştirme-yönlendirme algoritmaları sayesinde iyileşebilir
(örn. −0.4 ns'e). Ama hocanın notu net: **araç elinden geleni yapar,
donanımın fiziği yetmiyorsa hatayı sıfırlayamaz** — bu noktada mühendisin
koda müdahalesi (örn. Bölüm 11.2'nin boru hattına ayırmayı) şart olur. EDA aracı
optimize eder, mucize yaratmaz.

## 17.3 Yönlendirme Gecikmesi: Neden Kablo, Kapıdan Pahalı?

Bölüm 16.2'nin "wire delay" kavramının somutlaşmış hâli: FPGA'de bir
LUT'tan diğerine düz bir çizgi gitmez — çip içi bağlantılar (interconnect/
MUX ağı) bir labirente benzer, bu yüzden çoğu zaman kapı gecikmesinden
çok **kablo/yönlendirme gecikmesi** baskın çıkar. Vivado'nun Device
(çip) ekranı bunu beyaz bağlantı çizgilerinden oluşan görsel bir
karmaşa olarak gösteriyor. Hocanın sorduğu soru öğretici: "neden
yanındaki LUT'u kullanmadı da karşı köşeye gitti? Belki oradaki
kablolar meşguldü" — yerleştirme kararlarının, göründüğü kadar basit
olmadığını vurguluyor.

## 17.4 Somut Örnek: fsm_adas.v Üzerinde create_clock

Bölüm 16.6'nın sözdizimi, burada gerçek bir dosyaya uygulanıyor:
```tcl
create_clock -period 5.0 -name clk [get_ports clk]
```
5 ns periyot = 200 MHz — `fsm_adas.v`'nin `clk` portuna (bkz. Bölüm 15.2) doğrudan bağlanan bir kısıt. Bu satır olmadan, Bölüm 15'te
doğruladığımız öncelik mantığı fonksiyonel olarak doğru çalışsa bile,
Vivado o tasarımın 200 MHz'de (ya da başka herhangi bir hızda) gerçekten
yetişip yetişmediğini hiç sormamış olurdu.

Dersin geri kalanı iki sınav-tarzı alıştırma: (1) Morris Mano'dan yine
3 flip-flop'lu, OR/XOR kapılı farklı bir devrenin analizi (Bölüm 12.2'nin
metoduyla, ama farklı bir devre — kesin denklemler slayda özgü,
elimde değil), (2) "lazerli sınır kapısı + yüz tanıma" senaryosundan
sıfırdan bir ASMD tasarımı (Bölüm 14'ün metoduyla). İkisi de süreç
olarak zaten işlediğimiz yöntemlerin tekrarı; spesifik sayısal
detayları uydurmadım.

---

*Bölüm 17 kaynağı: Ders 18. Vivado GUI içeriği (slack sayıları, Device
görünümü, kritik yol dökümü) tamamen videoya özgü ve doğrulanamaz —
elimde sentez/yerleştirme aracı yok. `create_clock` satırı Bölüm 16.6'nın sözdizimiyle tutarlı. İki ödev sorusunun kesin sayısal
detayları slayda özgü olduğu için uydurulmadı, sadece yöntemleri
önceki bölümlere bağlanarak özetlendi.*

---
