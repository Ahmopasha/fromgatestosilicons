# Bölüm 16 — Durağan Zaman Analizi (Static Timing Analysis)

Bu bölüm tamamen teorik — bu derste Verilog modülü yok, sadece bir
satırlık XDC kısıt kodu var. Bölüm 10.4'ün "flip-flop kenarda örnekler"
ilkesini niceliksel/fiziksel bir temele oturtuyor.

## 16.1 Neden Önemli?

**Hocanın notu — kariyer:** üniversite müfredatlarında STA genelde
yüzeysel geçilir; Verilog bilgisine "timing analysis" yeteneğini
ekleyen yeni mezun, çip/FPGA sektöründe mülakatlarda ciddi bir avantaj
kazanır — "altı bilezik" benzetmesiyle vurgulanıyor.

**Fiziksel gerçeklik:** elektronlar ışık hızına yakın hareket etse de,
1 GHz gibi frekanslarda (1 nanosaniyelik periyot) ışığın bile o kısacık
sürede gidebileceği mesafe sınırlı. Nano/pikosaniyelik kablo
mesafeleri, modern çipte devrenin çalışıp çalışmayacağını belirleyen
gerçek bir fiziksel kısıt — soyut bir mühendislik kuralı değil.

## 16.2 Zamanlama Yolu: Launch Edge, Latch Edge

İki flip-flop arasındaki senkron veri yolu: **launch edge** (veriyi
gönderen FF'in saat kenarı) ile **latch edge** (alıcı FF'in veriyi
yakaladığı saat kenarı) arasında veri, bir kombinasyonel blok ve
kablolama üzerinden akar. Bu yolun ne kadar sürebileceği iki kısıtla
sınırlanır: **Setup Time** (veri, alıcı kenardan ÖNCE ne kadar süre
kararlı kalmalı) ve **Hold Time** (veri, alıcı kenardan SONRA ne kadar
süre kararlı kalmalı).

## 16.3 Setup Time ve Maksimum Frekans

```
Tperiod > Tcq + Tcomb + Tsetup
   (Tcq: gönderen FF'in clock-to-Q gecikmesi)
   (Tcomb: mantık + yönlendirme/kablolama gecikmesi birlikte)
   (Tsetup: alıcı FF'in setup time gereksinimi)

Period (min)     = Tcq + Tcomb + Tsetup
Frequency (max)  = 1 / (Tcq + Tcomb + Tsetup)
Slack            = Tperiod − (Tcq + Tcomb + Tsetup)
```
**Slack pozitifse** yol zamanında tamamlanıyor demektir (güvenli);
**negatifse** devre bu frekansta çalışmaz. Ders 18'in "uygulamalı"
sözü verdiği kavram bu — Vivado raporlarında bu sayıyı gerçekten
göreceğiz.

*(Not: bazı kaynaklar bu formüle kablo/kapı yönlendirmesini `Tcomb`'dan
ayrı bir `T_routing` olarak ve saat çarpıklığını `T_skew` olarak ayrıca
ekler — daha ayrıntılı bir kırılım, temel prensip aynı: gönderilen veri,
bir sonraki kenardan `Tsetup` kadar önce oturmuş olmalı.)*

**Çözümü:** setup ihlali varsa saat frekansını düşürmek (örn. 100 MHz'den
50 MHz'e) veriye daha fazla zaman tanır ve sorunu çözer.

## 16.4 Hold Time: Neden Frekans Düşürerek Çözülemez

```
Tcq + Tcomb > Thold

Özel durum — "back-to-back 2 FF" (aralarında mantık yok, Tcomb=0):
Tcq > Thold
```
Bu formülde **saat periyodu hiç yer almıyor** — hold time, verinin
*çok hızlı* gidip bir sonraki kenarın hemen ardından değişmesiyle
ilgili, periyotla değil. Frekansı düşürmek bir sonraki kenarı daha da
uzağa iter, ama hold ihlali kenardan hemen SONRAKI kısacık pencerede
oluyor — o pencereye periyodun uzunluğu dokunmaz. Tek çözüm donanımı
fiziksel olarak değiştirmek: yola bilerek gecikme/tampon eklemek.
Setup ucuz (frekans düşür), hold pahalı (yeniden kablola) — hocanın
kıyasladığı mühendislik maliyeti farkı bu.

## 16.5 Metastabilite: Zincirleme Çöküş

Sinyal 0V veya besleme voltajı (örn. 5V) yerine ara bir değerde (örn.
2.5V) askıda kaldığında flip-flop hangi yöne karar vereceğini
bilemez — bu **metastable** durum, tam olarak setup/hold ihlalinin
fiziksel sonucu. Hocanın notu: bu askıdaki sinyal bir sonraki FF'e
iletilirse, o FF de karar veremez — hata bir FF'ten diğerine sıçrayarak
tüm çipi kilitleyebilir (kendi tasarımlarında yaşadığı bir tecrübe
olarak aktarıyor).

## 16.6 XDC/SDC: Saat Kısıtı Tanımlamak

STA araçlarına (Vivado, Synopsys) hedef frekansı bildirmenin sözdizimi:
```tcl
create_clock -name devclk -period 10 [get_ports clk]
```
10 ns periyot = 100 MHz. Kenar zamanlamasını da (duty cycle) belirtmek
için `-waveform`:
```tcl
create_clock -period 10.000 -waveform {0.000 5.000} [get_ports clk]
create_clock -period 5.000  -waveform {0.000 2.500} [get_ports clk]
```
İlki %50 duty-cycle'lı 100 MHz, ikincisi aynı oranda 200 MHz.

---

*Bölüm 16 kaynağı: Ders 17 ve `hafta09.pdf` — setup/hold formülleri,
slack tanımı, back-to-back özel durumu ve create_clock örnekleri
slayttan birebir alındı (bu derste kod yok, doğrulama simülasyonla
değil kaynak metinle yapıldı). "9. Hafta: STA" syllabus satırı, bu
dersin doğru sırada olduğunu bağımsız olarak doğruladı. Kariyer notu,
ışık-hızı benzetmesi ve metastabilite deneyimi videoya özgü.*

---
