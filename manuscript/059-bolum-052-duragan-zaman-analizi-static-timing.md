# Bölüm 52 — Statik Zamanlama Analizi (Static Timing Analysis)

Bölüm 49.6'da bir kombinasyonel devrenin kritik yolu hesaplanmıştı: tek
bitlik tam toplayıcı için 1,5 ns. Ama o hesap eksikti — flip-flop'ların
kendi zamanlama gereksinimleri hesaba katılmamıştı. Bu bölüm o eksiği
kapatıyor ve **maksimum saat frekansının** flip-flop gecikmelerini de
içeren temel formülünü veriyor. Statik zamanlama analizi, devreye giriş
vektörü uygulayıp simülasyon yapmadan, yolların gecikmelerini toplayarak
zamanlama koşullarının sağlanıp sağlanmadığını denetler.

## 52.1 Analizin çerçevesi

Bütün analiz tek bir şema üzerine kurulur: iki flip-flop ve
aralarındaki mantık.

```
 X_i ──> D1 [FF1] Q1 ──wire──> [Kombinasyonel mantık] ──wire──> D2 [FF2] Q2 ──> Y_o
              ▲                                                     ▲
              └──────────────────── CLK ────────────────────────────┘
```

- **FF1:** Kaynak (source) flip-flop
- **FF2:** Hedef (destination) flip-flop
- **Combinational delay:** Sinyalin kombinasyonel devre elemanlarından
  geçerken uğradığı gecikme
- **Wire delay (routing delay):** Sinyalin bağlantı yolu üzerinde
  ilerlerken uğradığı gecikme

Bir saat çevrimi boyunca olması gereken şey şudur: FF1'in çıkışı
kenarda güncellenir, sinyal kombinasyonel mantıktan geçer, FF2'nin
girişine ulaşır ve **bir sonraki kenardan önce kararlı hâle gelir.**

Her saat kenarında veri bir flip-flop ilerler: FF2, `Q1`'in bir
önceki çevrimdeki değeri için kombinasyonel mantığın ürettiği sonucu
yakalar.

## 52.2 Setup ve hold süresi

İki temel flip-flop parametresi:

**Setup süresi (setup time, T_setup):** Flip-flop çıkış sinyalinin tutarlı olması
için, giriş sinyalinin saatin yükselen kenarından **önce** kararlı
beklemesi gereken en kısa süre.

**Hold süresi (hold time, T_hold):** Aynı tutarlılık için, giriş sinyalinin
yükselen kenardan **sonra** kararlı kalması gereken en kısa süre.

Kural tek cümledir: **bu aralıkta flip-flop'un giriş
sinyali değişim göstermemelidir.** Kenarın etrafındaki
`[−T_setup, +T_hold]` penceresi bir yasak bölgedir; sinyal burada
değişirse flip-flop'un yakaladığı değer belirsizleşir.

Üçüncü bir parametre de analizde geçiyor: **T_cq** (clock-to-Q), yani
saat kenarından flip-flop çıkışının geçerli hâle gelmesine kadar geçen
süre.

## 52.3 Setup analizi ve maksimum frekans

Sinyalin bir çevrimde kat etmesi gereken yol: FF1'den çıkması
(`T_cq`), mantıktan ve yollardan geçmesi (`T_comb`: kapı ve bağlantı
(wire) gecikmelerinin toplamı), ve FF2'nin setup penceresinden önce
yerinde olması (`T_setup`).

Türetme:

```
T_period − T_setup  ≥  T_cq + T_comb(max)
T_period            ≥  T_cq + T_comb(max) + T_setup

T_period(min) = T_cq + T_comb(max) + T_setup

f_max = 1 / (T_cq + T_comb(max) + T_setup)
```

Buradaki `T_comb(max)`, iki flip-flop arasındaki en uzun (en yavaş)
yolun gecikmesidir; `f_max`'ı devredeki en yavaş yol belirler. Formül,
saat kenarının iki flip-flop'a aynı anda ulaştığını varsayar.

Ve tasarımın ne kadar rahat geçtiğini ölçen büyüklük:

```
Setup slack = T_period − (T_cq + T_comb(max) + T_setup)
```

- **Pozitif slack:** zamanlama karşılanıyor, hatta pay var.
- **Negatif slack:** yol çok yavaş; bu saat frekansında devre
  güvenilir çalışmaz.
- **Sıfır slack:** koşul pay bırakmadan, tam sınırda karşılanır;
  zamanlamanın karşılanma koşulu `slack ≥ 0`'dır.

Zamanlama analizi araçlarının "timing met / timing violated" kararı,
bütün yollar için hesaplanan bu tür slack değerlerine dayanır; setup ya
da hold için en kötü slack negatifse zamanlama karşılanmamıştır.

### Bölüm 49.6'ya geri dönüş

Bölüm 49.6'da tek bitlik tam toplayıcı için `T_comb = 1,5 ns`
bulunmuştu ve oradaki `f_max` tahmini `1/1,5 ns = 666,7 MHz`'di.
O tahmin **iyimserdi**, çünkü flip-flop'lar hesaba katılmamıştı.

Örnek flip-flop değerleriyle (`T_cq = 0,3 ns`, `T_setup = 0,2 ns`):

| Yol | T_comb | T_period(min) | f_max |
|-----|--------|---------------|-------|
| Tek bit tam toplayıcı | 1,5 ns | 2,0 ns | **500 MHz** |
| 32-bit ripple-carry | 26,3 ns | 26,8 ns | **37,3 MHz** |
| Arka arkaya iki FF (T_comb = 0) | 0 ns | 0,5 ns | 2.000 MHz |

32 bitlik değer, Bölüm 49.6'daki gecikmelerle ilk basamağın 1,5 ns'sine
sonraki 31 basamağın 0,8'er ns'si eklenerek bulunur:
`1,5 + 31 × 0,8 = 26,3 ns`. Bağlantı (wire) gecikmesi toplayıcı
satırlarında Bölüm 49.6'daki gibi net başına 0,1 ns, son satırda sıfır
kabul edilmiştir; gerçek devrede bağlantılar daha yavaşsa `f_max` daha
düşük çıkar.

Tek bitlik toplayıcı için 666,7 MHz değil, 500 MHz. Flip-flop'ların
kendi payı (0,5 ns) toplam bütçenin dörtte birini yiyor.

Slack'in nasıl çalıştığını görmek için aynı yol üç hedef frekansta
değerlendirilebilir:

| Hedef | T_period | Setup slack | Sonuç |
|-------|----------|-------------|-------|
| 100 MHz | 10,00 ns | +8,00 ns | geçer, bol pay var |
| 200 MHz | 5,00 ns | +3,00 ns | geçer |
| 500 MHz | 2,00 ns | 0,00 ns | tam sınırda |

500 MHz'in üzerindeki her hedef negatif slack üretir.

> Bu örnekte kullanılan `T_cq = 0,3 ns` ve `T_setup = 0,2 ns`
> değerleri örnektir; gerçek değerler kullanılan teknolojiye, hücre kütüphanesine, besleme
> gerilimine ve sıcaklığa göre değişir. Bölüm 49.6'daki kapı
> gecikmelerinin "25 °C için" verilmesinin sebebi de budur.

## 52.4 Hold analizi

Setup analizi sinyalin **çok yavaş** olmasıyla ilgiliydi. Hold analizi
tam tersiyle: sinyalin **çok hızlı** olması.

Sorun şu: FF1'in yeni çıkışı, FF2 daha eski değerini yakalayamadan
FF2'nin girişine ulaşırsa, FF2 yanlış çevrimin verisini yakalayabilir ya
da yakaladığı değer belirsizleşir.

Koşul:

```
T_cq + T_comb(min)  ≥  T_hold

Hold slack = T_cq + T_comb(min) − T_hold
```

Hold analizinde `T_comb(min)` en kısa (en hızlı) yolun gecikmesidir;
`T_cq` için de saat kenarından çıkışın değişmeye başlamasına kadar geçen
en kısa süre alınır ve bu değer setup analizinde kullanılan `T_cq`
değerinden küçük olabilir.

Dikkat edilecek nokta: **bu eşitsizlikte `T_period` hiç yok.** Yani
hold ihlali saat frekansını düşürerek çözülemez. Setup problemi saati
yavaşlatarak giderilebilir; hold problemi ise bu yolla giderilemez,
yolun kendisine gecikme eklemek gerekir.

En riskli durum, `T_comb = 0` olduğunda ortaya çıkıyor — yani iki
flip-flop'un arasında hiç mantık olmadığı, doğrudan bağlı oldukları
**"back to back 2 FF"** durumu (bağlantı gecikmesi ihmal edilmiştir):

```
T_cq ≥ T_hold
```

Burada tek güvence, flip-flop'un kendi clock-to-Q gecikmesinin en az
hold süresi kadar olmasıdır. Hücre kütüphaneleri bunu genelde sağlar;
saat iki flip-flop'a aynı anda ulaştığı sürece doğrudan bağlantı
çoğunlukla sorun çıkarmaz. Yine de hold kontrolü her tasarımda yapılır
ve gerektiğinde araçlar yola gecikme ekler. İhlalin gerçek devrede
nasıl doğduğu bir sonraki alt bölümde ele alınır.

### Hold ihlali ne zaman gerçekten olur: clock skew

Bu kısım slaytlarda yer almaz; hocanın derste sözlü olarak eklediği
konudur. Şimdiye kadarki analizin varsayımı, saat kenarının iki
flip-flop'a **aynı anda** ulaştığıydı. Gerçek bir çipte saat, binlerce
flip-flop'a bir **saat dağıtım ağı (clock distribution network)**
üzerinden ulaşır. Kenar flip-flop'lara hiçbir zaman tam aynı anda
varmaz; iyi tasarlanmış bir ağda bu fark küçüktür, kötü tasarlanmış bir
ağda büyür. Bu farka **clock skew** denir.

Hedef flip-flop saati geç alırsa, kendi hold penceresi de o kadar geç
kapanır — oysa kaynak flip-flop çıkışını çoktan değiştirmiştir. Bu
durumda koşul `T_cq + T_comb(min) ≥ T_hold + T_skew` hâlini alır;
`T_skew`, hedef flip-flop'un saati kaynağa göre ne kadar geç aldığıdır.
Arka arkaya bağlı iki flip-flop'ta (`T_comb = 0`) `T_cq ≥ T_hold`
sağlansa bile, `T_skew` aradaki payı (`T_cq − T_hold`) aşarsa hold
ihlali doğar.

Kayma ters yönde olduğunda setup zorlanır. Hedef flip-flop saati
kaynaktan `T_skew` kadar **önce** alırsa kullanılabilir süre o kadar
kısalır ve 52.3'teki koşul `T_period ≥ T_cq + T_comb(max) + T_setup +
T_skew` hâlini alır; `f_max` düşer. İki yön Bölüm 36.2'de ayrıntısıyla
ele alınıyor.

Hold ihlali çoğunlukla çok kısa veri yolları ile saat kaymasının (clock
skew) birleşmesinden doğar; bu yüzden RTL'ye bakarak değil, yerleştirme
ve saat dağıtımı sonrasındaki zamanlama analiziyle görülür. Bu da RTL
doğru olduğu hâlde çipin çalışmayabileceğini gösteren bir örnektir.

## 52.5 Reset neden her modülde var?

Bölüm 50.3 ile Bölüm 51'deki bütün modüllerde neden bir reset pini
bulunduğunu, hoca derste sözlü olarak (slaytlarda karşılığı olmadan)
bir tasarım gerekçesiyle açıklıyor.

**ASIC (çip) tasarımında** güç verildiğinde flip-flop'ların değeri
belirsizdir; bu yüzden özellikle durum makineleri, sayaçlar ve kontrol
yazmaçları için reset gerekir. Geçerli veri gelmeden kullanılmayan bazı
veri yolu yazmaçları resetsiz bırakılabilir.

**FPGA tarafında** durum cihazın konfigürasyon teknolojisine ve
ailesine göre değişiyor. Xilinx gibi SRAM tabanlı FPGA'larda cihaz konfigürasyon sırasında flip-flop'lara bir
başlangıç değeri yükleyebiliyor. Ama Microchip gibi **Flash tabanlı**
FPGA'larda flip-flop başlangıç değerleri genellikle garanti edilmez ve
tanımsız olabilir; bu yüzden başlangıç durumuna bağlı devrelerin
öngörülebilir biçimde başlaması için reset gerekir. Kesin davranış için
ilgili ailenin belgelerine bakılmalıdır.

Hocanın buradan çıkardığı pratik kural: bütün modüllere reset pini koymak fiziksel
bir zorunluluk değil, taşınabilirlik ve güvenli başlangıç için
benimsenen bir tasarım alışkanlığıdır. Ders deposundaki `dff.v`,
`counter.v`, `shreg.v`, `register.v`, `fsm_moore.v` ve `fsm_mealy.v`
dosyalarının hepsinde `rstn` bulunması da bu alışkanlığı yansıtır.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisinin 8. dersine dayanır; slaytlar github.com/mbaykenar/computer-architecture deposunun lecture_notes/ klasöründeki lecture04.pdf ders notundandır. 52.4'teki setup yönündeki kayma açıklaması bu kitabın eklemesidir; Onur Mutlu'nun Digital Design and Computer Architecture dersinin (Bahar 2026) 6. ders slaytlarında da (s. 88) vardır. Bu derste kod yoktur.*
