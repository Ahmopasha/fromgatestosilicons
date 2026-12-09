# Bölüm 23 — Final Sınavı: Üç Kapsamlı Tasarım Sorusu

Bir düzeltme önce: bu, playlist'in gerçek son videosuymuş — "Ders23
(Son)" dediğimiz bir önceki video aslında sondan bir önceki videoydu;
playlist'in kendisi baştan beri 24 video olarak listeleniyordu (ilk
araştırmamda da öyle çıkmıştı). Gemini'nin gözünden kaçmış olabilir,
önemli değil, şimdi tamamlıyoruz.

Bu bölümü önce gerçek final sınavı PDF'i (`exams/final/
Bil2652022GuzFinal.pdf`) ve üç sorunun resmi çözüm dosyalarıyla
(`verilog/final/soru1-3.v`) kurmuştum — üçünü de okuyup çalıştırıp
doğrulamıştım. Şimdi Ders24'ün Gemini özeti de geldi; sözlü katmanı
(sınav kuralları, hocanın vurguları) aşağıya ekliyorum. Bir uyuşmazlık
da çıktı: özet, Soru 2'yi "PWM Generator" olarak tarif ediyor — ama
gerçek sınav PDF'i ve kod (23.3'te zaten yazdığım gibi) bir
pozisyon/hız simülatörü. PWM'le ilgisi yok; muhtemelen bu video
slaytsız, canlı kodlama olduğu için (kendi kapanış notunda da öyle
diyor) transkript özeti bu kadar uzun, notsuz bir oturumda bir yerde
karışmış olabilir. Kod ve PDF daha güvenilir kaynak, onlara sadık
kaldım.

## 23.1 Sınav Çerçevesi

BİL 265/264/264L Final Sınavı, 16 Aralık 2022 — 135 dakika, 3 soru,
100 puan (30+40+30). İlginç bir kısıt: sınav sırasında tek yardımcı
kaynak Vivado'nun kendi "Language Templates" menüsü (Bölüm 19.3) —
başka hiçbir not/kağıt yok. Hocanın notu, gerçek mühendislerin de
Verilog söz dizimini ezbere bilmediği, önemli olanın şablonu alıp
içine doğru mimariyi/matematiği kurabilmek olduğu. Bölüm 18.1'in
değerlendirme felsefesi ("kod çalışması değil, donanımı doğru hayal
etmek önemli") burada da geçerli: her üç soru da iyi tanımlanmış modül
arayüzleriyle veriliyor, öğrencinin işi arayüzü değiştirmeden içini
doğru doldurmak.

**İki kodlama disiplini sınavda somutlaşıyor:** Bölüm 9.2/12.7'nin
blocking/non-blocking kuralı (ardışıl blokta `<=`) üç çözümde de
istisnasız uygulanmış — sınav koşulunda bile kural sağlam kalıyor.
Ayrıca `soru2.v`'nin asenkron resetini (`posedge clk, posedge rst`)
düşününce Bölüm 10.5'in "asenkron risklidir" uyarısına ek bir gerekçe
var: bir durum makinesi tanımsız/kilitli bir duruma düşerse, saati
beklemeden anında sıfıra dönebilmek FPGA'in donmasını engelleyen bir
güvenlik ağı — hız/risk dengesinin lehte döndüğü bir durum. (Not:
Gemini'nin özeti bu asenkron-reset noktasını Soru 3'e (debounce)
bağlıyordu; gerçek `soru3.v` senkron reset kullanıyor — bkz. 23.4.)

## 23.2 Soru 1: İşaretli-Büyüklük Çarpıcı (Çarpma Operatörü Yasak)

**İstenen:** 5-bit işaretli-büyüklük (Bölüm 2.2) sayıların çarpımı —
ama Verilog'un `*` ya da `/` operatörünü **kullanmadan**. Hocanın
gerekçesi: `*` yazmak Vivado'ya arkada hazır bir DSP/IP bloğu
çağırtır; bir donanım tasarımcısının çarpmanın aslında kaydırma+toplama
olduğunu kapı seviyesinde bilmesi gerekir.

**Çözüm — klasik kaydırmalı-toplama (shift-add) çarpıcı:**
```verilog
// isaret: iki girisin isaret bitinin XOR'u (Bolum 3'un XOR'u, carpma kuralı)
mult_o[8] = number1_i[4] ^ number2_i[4];

// buyukluk: number2'nin her '1' bitinde number1'i o kadar sola kaydirip topla
if (number2_i[0]) num1[3:0] = number1_i[3:0];         // kaydirma yok
if (number2_i[1]) num2[4:1] = number1_i[3:0];         // 1 kaydir
if (number2_i[2]) num3[5:2] = number1_i[3:0];         // 2 kaydir
if (number2_i[3]) num4[6:3] = number1_i[3:0];         // 3 kaydir
mult_o[7:0] = num1 + num2 + num3 + num4;
```
Bu, Bölüm 1.4'ün "sola kaydırma = 2'nin katlarıyla çarpma" kuralının
dört kopyasını yan yana dizip toplayan, elle yazılmış bir çarpıcı —
okulda "uzun çarpma" (long multiplication) olarak öğretilenin donanım
karşılığı.

**Doğrulama:** 4-bit büyüklüğün tüm 16×16 kombinasyonunu, dört işaret
kombinasyonuyla (toplam 1024 durum) tek tek test ettim — sıfır hata.
Sınavın kendi iki örneği de (10110×00110→100100100, yani −6×6=−36;
00110×00110→000100100, yani 6×6=36) birebir tutuyor.

**Beklenmedik ama güzel bir bağlantı:** işaret biti (`number1_i[4]^
number2_i[4]`) büyüklükten tamamen bağımsız hesaplanıyor — yani
büyüklük 0 çıksa bile (örneğin −0 × 5), işaret biti yine de 1
olabiliyor: donanım "negatif sıfır" üretiyor. Bu bir hata değil,
Bölüm 2.3'ün tam olarak uyardığı şey: işaretli-büyüklük gösterimi
yapısal olarak +0 ve −0'ı ayrı ayrı temsil edebiliyor. İkiye
tümleyenin (Bölüm 2.3) tercih edilme sebeplerinden biri tam bu —
burada canlı bir örneğini gördük.

## 23.3 Soru 2: Pozisyon/Hız Simülatörü

**İstenen:** bir aracın başlangıç konumu/hızı ve hedef konumu
verildiğinde, her "saniye" (parametrik saat frekansından türetilen)
konumu güncelleyen, hedefe ulaşıldığı anı (ve o ana kadar geçen saniye
sayısını) bir kere kilitleyip bir daha değiştirmeyen bir devre.

**Çözümün iskeleti** — iki parça, tanıdık bir mimari:
```verilog
// 1) Zamanlayıcı: Bolum 12.5-12.6'nin sayaç teknigi, parametrik
if (timer_clk == c_clkfreq-1) begin
    timertick <= 1; timer_clk <= 0; timer_second <= timer_second+1;
end

// 2) Pozisyon guncelleme + kilitli "ulasti" bayragi
if (timertick) pos_o <= pos_o + vel;                    // her saniye ilerle
if ((pos_o >= dest_pos) && (reached_o == 1'b0)) begin    // SADECE ilk seferde
    reached_o <= 1'b1;
    dest_reach_second_o <= timer_second;
end
```
`reached_o==1'b0` şartı, Bölüm 10'un flip-flop hafızasını tam anlamıyla
kullanıyor: bayrak bir kere 1 olunca şart hep yanlış kalır, bir daha
asla değişmez — "bir kere tetiklenip kilitlenen" mandal deseni.

**Doğrulama:** sınavın kendi verdiği örneği (start_pos=20, dest_pos=90,
start_vel=5, vel dizisi 20,30,22,7,13...) küçültülmüş bir saat
frekansıyla baştan sona sürdüm — `pos_o` dizisi (25, 45, 75, 97, 104)
sınavdaki tabloyla birebir eşleşti; `reached_o`/`dest_reach_second_o`
da (4. saniyede kilitlenerek) doğru çalıştı.

## 23.4 Soru 3: Buton Titreşim Giderici (Debouncer)

**İstenen:** mekanik bir butonun/anahtarın açılıp kapanırken ürettiği
"sıçramaları" (bounce — birden fazla hızlı 0/1 geçişi) filtreleyip,
girdi 1 ms boyunca gerçekten kararlı kaldıktan sonra çıkışı
değiştiren bir devre.

**Çözüm — 4 durumlu FSM (Bölüm 13'ün şablonuna çok yakın):**

| Durum | Anlamı | Çıkış |
|---|---|---|
| `S_ZERO` | kararlı 0 | 0 |
| `S_ZERO2ONE` | 0→1 geçişi, 1ms'lik doğrulama sayacı işliyor | 0 |
| `S_ONE` | kararlı 1 | 1 |
| `S_ONE2ZERO` | 1→0 geçişi, doğrulama sayacı işliyor | 1 |

Geçiş mantığı: `S_ZERO2ONE`'dayken giriş erken 0'a dönerse (sıçrama)
zamanlayıcı iptal edilip `S_ZERO`'ya dönülür; 1 ms dolana kadar giriş
1'de kalırsa `S_ONE`'a geçilir. Simetriği `S_ONE2ZERO` için de aynı.

**Reset notu:** `soru3.v` reset'i **senkron** kuruyor (`always@(posedge
clk) begin if(rst)...`, rst hassasiyet listesinde yok) — Gemini'nin
özeti buraya asenkron reset ("posedge clk or posedge reset") atfetmişti,
ama o kalıp gerçekte `soru2.v`'de (23.1'in notu). Debounce zaten
saatle senkronize bir sinyali işlediği için senkron reset burada
tamamen yeterli — Bölüm 10.5'in ayrımını hatırlarsak, asenkron resetin
asıl gerekçesi (anında, saati beklemeden tepki) bu soruda gerekmiyor.

**Doğrulama:** girişe gerçekçi bir sıçrama deseni verdim (1-0-1-0-1
hızlı geçişler) — çıkış bu sırada hep 0'da kaldı (filtrelendi,
Bölüm 9.3'ün "gerçek değişimi yakalama" ilkesinin tersi ama aynı
disiplinle). Sonra girişi gerçekten 1'de sabitleyip 1ms'den fazla
bekledim — çıkış doğru şekilde 1'e döndü; aynısını 0 yönünde de
doğruladım.

---

*Bölüm 23 kaynağı: `exams/final/Bil2652022GuzFinal.pdf` (soru
metinleri, modül arayüzleri, sınavın kendi örnekleri) ve
`verilog/final/soru1.v`, `soru2.v`, `soru3.v` — üçü de bu kitap için
yazılan testbench'lerle çalıştırılıp doğrulandı (soru1: 1024 durumun
tamamı; soru2: sınavın kendi örnek tablosu; soru3: sıçramalı ve temiz
geçiş senaryoları). Ders 24'ün Gemini özeti de işlendi: Language
Templates kuralı ve çarpma-yasağı gerekçesi slayt/PDF ile tutarlı;
blocking/non-blocking ve asenkron-reset-güvenliği notları videoya özgü.
İki noktada özet ile PDF/kod arasında fark bulundu ve PDF/kod esas
alındı — Soru 2'nin "PWM" değil pozisyon/hız problemi olması (23.1),
ve asenkron reset örneğinin Soru 3 değil Soru 2'ye ait olması (23.4).
Video slaytsız, canlı kodlama formatında olduğu için (hocanın kendi
kapanış notu) bu tür kaymalar diğer derslere göre daha olası.*

---
