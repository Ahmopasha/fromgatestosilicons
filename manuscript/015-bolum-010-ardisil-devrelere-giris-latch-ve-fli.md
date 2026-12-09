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

En temel hafıza elemanı, iki çapraz-beslemeli (cross-coupled) kapıdan
kurulan **SR (Set/Reset) Latch**:

| R | S | Q | Q̄ | Durum |
|---|---|---|---|---|
| 1 | 0 | 0 | 1 | Reset |
| 0 | 1 | 1 | 0 | Set |
| 0 | 0 | Q_önceki | Q̄_önceki | Hold (hafıza) |
| 1 | 1 | 0 | 0 | **Geçersiz** — Q ve Q̄ aynı anda 0 |

Son satır asıl problem: Q ve Q̄ normalde birbirinin tümleyeni olmalı;
R=S=1 bu invaryantı bozuyor. Çözüm devreyi "S ve R hiçbir zaman aynı anda
1 olmasın" diye tasarlamaktan geçiyor — ama bunu genel bir devrede
garanti etmek zor. Gerçek çözüm bir sonraki adımda: **mandal tipini
değiştirmek.**

## 10.3 D-Latch: Seviye-Duyarlı Çözüm

D-Latch, S ve R'yi tek bir D girişinden türeterek ikisinin aynı anda 1
olmasını yapısal olarak imkânsız kılar:

```verilog
// d_latch.v
always@(clk,d_i) begin
    if (clk == 1'b1) begin
        q <= d_i;
    end
end
```

Davranışı gerçekten simüle ettim:

```
t   clk d | q   açıklama
5   0   0 | x   clk=0, d değişse de q etkilenmez
7   0   1 | x   d=1 oldu ama clk hâlâ 0 -> q HÂLÂ ESKİ (hafıza!)
9   1   1 | 1   clk=1 oldu -> q ANINDA d'yi izliyor (şeffaf)
11  1   0 | 0   clk=1 İKEN d değişti -> q yine anında takip etti
13  0   1 | 0   clk=0'a düştü, d=1 oldu -> q kapanış anındaki değeri KORUYOR
```

CLK=1 iken Q, D'yi anında takip eder (**şeffaf/transparent**); CLK=0'a
düştüğü an Q, o andaki değerde **dondurulur** ve D ne yaparsa yapsın
değişmez. Bu **level-sensitive** (seviye-duyarlı) davranış.

## 10.4 D Flip-Flop: Kenar-Tetiklemeli Hafıza

Latch'in "CLK=1 olduğu sürece şeffaf" davranışı zamanlama analizini
zorlaştırır. Flip-Flop bunun yerine sadece **kenarda** (0→1 geçişinde)
tepki verir — bunu unutmamak, yeni başlayan tasarımcıların en sık
düştüğü tuzaklardan biri olarak vurgulanıyor.

```verilog
// d_ff.v
always@(posedge clk) begin
    q <= d_i;
end
```

```
t   clk d | q   açıklama
2   0   0 | x   başlangıç
3   0   1 | x   d değişti (1) ama henüz kenar yok -> q hâlâ eski
7   1   1 | 1   posedge clk geçti -> q artık d'yi yakaladı
10  0   0 | 1   d tekrar değişti, kenar yok -> q DEĞİŞMEDİ
```

Latch ile yan yana: **Latch = level-sensitive** (CLK yüksekken sürekli
izler), **Flip-Flop = edge-sensitive** (sadece kenarda, saniyenin
milyarda biri kadar bir anda örnekler, gerisinde değeri korur). Kod
yazarken atama için `<=` (non-blocking) kullanılması sequential
tasarımın kuralı — Bölüm 11'de bunun neden önemli olduğuna gireceğiz.

## 10.5 Reset: Asenkron mu Senkron mu?

Repo `d_ff_rst.v`'de **active-low** (`rst_n`) asenkron reset kullanıyor
— slaytlarda hem active-high hem active-low varyantı ayrı ayrı
gösterilmiş, repo sadece birini (active-low) saklamış:

```verilog
// d_ff_rst.v — ASENKRON, active-low
always@(posedge clk, negedge rst_n) begin   // saat VEYA reset kenarında tetiklen
    if (rst_n == 1'b0) q <= 1'b0;
    else                q <= d_i;
end
```

Dosyanın kendi içinde, senkron hâli de yorum satırı olarak duruyor —
tek fark hassasiyet listesi:
```verilog
// always@(posedge clk) begin   // SENKRON — sadece saat kenarında tetiklenir
```

İkisini yan yana simüle ettim, reset'i **saat düşükken, kenar dışında**
düşürerek:

```
1) ilk kenardan sonra        q_async=1  q_sync=1   (ikisi de d=1'i yakaladı)
2) rst düştü (kenarda DEĞİL) q_async=0  q_sync=1   <- ASYNC anında 0, SYNC hâlâ eski
3) ilk gerçek posedge sonrası q_async=0  q_sync=0   <- şimdi SYNC de 0'a indi
```

Fark çıplak gözle görülüyor: **asenkron reset, saati beklemeden anında**
tepki veriyor; **senkron reset, ancak bir sonraki saat kenarında** devreye
giriyor. Hocanın notu: asenkron resetin saati beklememesi, tam da bu
yüzden tehlikeli — reset sinyali setup/hold penceresinin ortasında
gelirse metastable bir duruma yol açabilir. FPGA'lerde bu yüzden
**senkron reset** genelde tercih edilir.

## 10.6 Ne Zaman Reset Gerekli, Ne Zaman Gereksiz?

Xilinx'in UG949 (UltraFast Design Methodology Guide) dokümanına
dayanan, slaytta net biçimde yazan gerekçe: IC (ASIC) tasarımlarındaki
flip-flop'lar ve birçok flash tabanlı FPGA ailesi (örn. Microchip
SmartFusion), güç verildiğinde **kendi kendine başlangıç değeri
alamaz**. Xilinx'in SRAM tabanlı FPGA'ları ise güç verilince tüm
FF'ları otomatik olarak başlangıç değerine çeker. Sonuç: kodu *sadece*
Xilinx FPGA hedefleyen bir proje için reset eklemek gereksiz olabilir;
ama aynı kodun IC'ye dökülmesi ya da flash tabanlı bir FPGA'e
taşınması da isteniyorsa, reset **taşınabilirlik için gerekli.**
"Fazladan reset routing/zamanlama israfı yaratır" notu videoya özgü,
slaytta bu haliyle yazmıyordu ama yukarıdaki gerekçeyle tutarlı.

## 10.7 Kazara Latch: Aynı Kalıp, İki Farklı Niyet

Bölüm 9.3'ün "hassasiyet listesi hatası" uyarısının ikiz kardeşi burada:
bir kombinasyonel `always` bloğunda `if` yazıp `else`'i unutursanız
(ya da `case`'te `default` bırakmazsanız), sentezleyici "girdi
değişmediğinde eski değeri koru" der ve **istemeden bir latch çıkarır**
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
Burada `else`'in olmaması bir **hata değil, amacın ta kendisi** — latch'i
kasten kuruyoruz. Aynı kalıp bir toplayıcının ya da mux'ın içinde
belirirse (yani niyet kombinasyonel iken), tam olarak bu ders sonu
uyarısındaki gibi istenmeyen bir hafıza öğesi doğar. Kod şekli aynı,
tasarımcının niyeti farklı — Vivado ikisini ayırt edemez, sadece "burada
bir latch var" der; hangisinin doğru olduğuna siz karar verirsiniz.

---

*Bölüm 10 kaynağı: Ders 11, `hafta05.pdf` (SR latch durum tablosu,
D-latch/flip-flop tanımları, UG949 reset gerekçesi slayttan birebir
alındı) ve `week5/d_ff.v`, `d_ff_rst.v`, `d_latch.v`. Senkron reset
varyantı (`d_ff_rst_sync.v`), dosyadaki yorum satırından yeniden
kurulup bu kitap için ayrıca yazıldı — sadece hassasiyet listesi
farklı, gövde birebir aynı. Tüm latch/flip-flop/reset zamanlama
iddiaları Icarus Verilog simülasyonuyla doğrulandı. Gemini'nin
"active-high reset" tarifi ile repo dosyasının active-low olması
çelişki değil — slaytta ikisi de ayrı ayrı gösterilmiş, repo sadece
birini saklamış. `week5`'teki `reg4.v`, `reg8.v`, `reg_param.v`,
`add_sub_8bit_sync.v` sonraki derslere ait, bilerek dahil edilmedi.*

---
