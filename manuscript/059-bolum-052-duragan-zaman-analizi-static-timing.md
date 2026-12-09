# Bölüm 52 — Durağan Zaman Analizi (Static Timing Analysis)

Bölüm 49.6'da bir kombinasyonel devrenin kritik yolunu hesaplamıştık: tek
bitlik tam toplayıcı için 1.5 ns. Ama o hesap eksikti — flip-flop'ların
kendi zamanlama gereksinimleri hesaba katılmamıştı. Bu bölüm o eksiği
kapatıyor ve **maksimum saat frekansının** tam formülünü veriyor.

## 52.1 Analizin çerçevesi

Slayt bütün analizi tek bir şema üzerine kuruyor: iki flip-flop ve
aralarındaki mantık.

```
 X_i ──> D1 [FF1] Q1 ──wire──> [Birleşik mantık] ──wire──> D2 [FF2] Q2 ──> Y_o
                  ▲                                            ▲
                  └──────────────── CLK ───────────────────────┘
```

- **FF1:** Kaynak (source) flip-flop
- **FF2:** Hedef (destination) flip-flop
- **Combinational delay:** Sinyalin kombinasyonel devre elemanlarından
  geçerken uğradığı gecikme
- **Wire delay (routing delay):** Sinyalin bağlantı yolu üzerinde
  ilerlerken uğradığı gecikme

Bir saat çevrimi boyunca olması gereken şey şudur: FF1'in çıkışı
kenarda güncellenir, sinyal birleşik mantıktan geçer, FF2'nin
girişine ulaşır ve **bir sonraki kenardan önce kararlı hâle gelir.**

Slaytın zamanlama diyagramı bunu `X_i[n-1]`, `X_i[n]`, `X_i[n+1]`
etiketleriyle gösteriyor: her veri bir çevrim boyunca bir flip-flop
ilerliyor, dolayısıyla `Q2` her zaman `Q1`'in bir çevrim gerisinde.

## 52.2 Setup ve hold time

İki temel flip-flop parametresi, slayttan:

**Setup time (T_setup):** Flip-flop çıkış sinyalinin tutarlı olması
için, giriş sinyalinin saatin yükselen kenarından **önce** kararlı
beklemesi gereken süre.

**Hold time (T_hold):** Aynı tutarlılık için, giriş sinyalinin
yükselen kenardan **sonra** kararlı kalması gereken süre.

Slaydın koyduğu kural tek cümle: **bu aralıkta flip-flop'un giriş
sinyali değişim göstermemelidir.** Kenarın etrafındaki
`[−T_setup, +T_hold]` penceresi bir yasak bölgedir; sinyal burada
değişirse flip-flop'un yakaladığı değer belirsizleşir.

Üçüncü bir parametre de analizde geçiyor: **T_cq** (clock-to-Q), yani
saat kenarından flip-flop çıkışının geçerli hâle gelmesine kadar geçen
süre.

## 52.3 Setup analizi ve maksimum frekans

Sinyalin bir çevrimde kat etmesi gereken yol: FF1'den çıkması
(`T_cq`), mantıktan ve yollardan geçmesi (`T_comb`), ve FF2'nin setup
penceresinden önce yerinde olması (`T_setup`).

Slayttaki türetme:

```
T_period − T_setup  >  T_cq + T_comb
T_period            >  T_cq + T_comb + T_setup

T_period(min) = T_cq + T_comb + T_setup

f_max = 1 / (T_cq + T_comb + T_setup)
```

Ve tasarımın ne kadar rahat geçtiğini ölçen büyüklük:

```
Setup slack = T_period − (T_cq + T_comb + T_setup)
```

- **Pozitif slack:** zamanlama karşılanıyor, hatta pay var.
- **Negatif slack:** yol çok yavaş; bu saat frekansında devre
  güvenilir çalışmaz.

Sentez araçlarının rapor ettiği "timing met / timing violated" kararı
tam olarak bu sayının işaretidir.

### Bölüm 49.6'ya geri dönüş

Bölüm 49.6'da tek bitlik tam toplayıcı için `T_comb = 1.5 ns`
bulmuştuk ve oradaki `f_max` tahmini `1/1.5 ns = 666.7 MHz`'di.
O tahmin **iyimserdi**, çünkü flip-flop'lar hesaba katılmamıştı.

Örnek flip-flop değerleriyle (`T_cq = 0.3 ns`, `T_setup = 0.2 ns`):

| Yol | T_comb | T_period(min) | f_max |
|-----|--------|---------------|-------|
| Tek bit tam toplayıcı | 1.5 ns | 2.0 ns | **500 MHz** |
| 32-bit ripple-carry | 48.0 ns | 48.5 ns | **20.6 MHz** |
| Arka arkaya iki FF (T_comb = 0) | 0 ns | 0.5 ns | 2000 MHz |

Tek bitlik toplayıcı için 666.7 MHz değil, 500 MHz. Flip-flop'ların
kendi payı (0.5 ns) toplam bütçenin dörtte birini yiyor.

Slack'in nasıl çalıştığını görmek için aynı yolu üç hedef frekansta
değerlendirelim:

| Hedef | T_period | Setup slack | Sonuç |
|-------|----------|-------------|-------|
| 100 MHz | 10.00 ns | +8.00 ns | geçer, bol pay var |
| 200 MHz | 5.00 ns | +3.00 ns | geçer |
| 500 MHz | 2.00 ns | 0.00 ns | tam sınırda |

500 MHz'in üzerindeki her hedef negatif slack üretir.

> Bu tablodaki `T_cq` ve `T_setup` değerleri örnektir; gerçek
> değerler kullanılan teknolojiye, hücre kütüphanesine, besleme
> gerilimine ve sıcaklığa göre değişir. Slaydın Bölüm 49.6'daki kapı
> gecikmelerini "25 °C için" diye nitelemesinin sebebi de budur.

## 52.4 Hold analizi

Setup analizi sinyalin **çok yavaş** olmasıyla ilgiliydi. Hold analizi
tam tersiyle: sinyalin **çok hızlı** olması.

Sorun şu: FF1'in yeni çıkışı, FF2 daha eski değerini yakalayamadan
FF2'nin girişine ulaşırsa, FF2 yanlış çevrimin verisini kapar.

Slayttaki koşul:

```
T_cq + T_comb  >  T_hold

Hold slack = T_cq + T_comb − T_hold
```

Dikkat edilecek nokta: **bu eşitsizlikte `T_period` hiç yok.** Yani
hold ihlali saat frekansını düşürerek çözülemez. Setup problemi
yavaşlatarak çözülür, hold problemi çözülmez — yolun kendisine gecikme
eklemek gerekir.

Slaydın özellikle işaret ettiği en riskli durum, `T_comb = 0`
olduğunda ortaya çıkıyor — yani iki flip-flop'un arasında hiç mantık
olmadığı, doğrudan bağlı oldukları **"back to back 2 FF"** durumu:

```
T_cq > T_hold
```

Burada tek güvence, flip-flop'un kendi clock-to-Q gecikmesinin hold
time'ından büyük olmasıdır. Hücre kütüphaneleri bunu genelde sağlar,
bu yüzden hold ihlali pratikte nadirdir.

### Hold ihlali ne zaman gerçekten olur: clock skew

Hocanın sözlü olarak eklediği kısım burayı tamamlıyor ve slaytta
yazmıyor.

Şimdiye kadarki analizin sessiz varsayımı, saat kenarının iki
flip-flop'a **aynı anda** ulaştığıydı. Gerçek bir çipte saat, binlerce
flip-flop'a bir **saat dağıtım ağı (clock distribution network)**
üzerinden ulaşır ve bu ağ kötü tasarlanmışsa kenar bir flip-flop'a
diğerinden geç varır. Bu farka **clock skew** denir.

Hedef flip-flop saati geç alırsa, kendi hold penceresi de geç açılır —
oysa kaynak flip-flop çıkışını çoktan değiştirmiştir. Arka arkaya
bağlı iki flip-flop'ta (`T_comb = 0`) bu, `T_cq > T_hold` güvencesini
yok edebilir ve gerçek bir hold ihlali doğurur.

Yani hold ihlali mantık tasarımının değil, **fiziksel saat dağıtımının**
sorunudur. Bu, kitaptaki ilk "RTL doğru ama çip çalışmıyor" örneği.

## 52.5 Videoya özgü: reset neden her modülde var?

Hocanın bu derste anlattığı ve slaytlarda karşılığı olmayan bir
tasarım gerekçesi var — ve Bölüm 50.3 ile Bölüm 51'daki bütün modüllerde
neden bir reset pini bulunduğunu açıklıyor.

**ASIC (çip) tasarımında** reset zorunludur; yonga güç aldığında
flip-flop'ların başlangıç değeri tanımsızdır ve onları bilinen bir
duruma sokmanın başka yolu yoktur.

**FPGA tarafında** durum üreticiye göre değişiyor. Xilinx gibi SRAM
tabanlı FPGA'lerde cihaz konfigürasyon sırasında flip-flop'lara bir
başlangıç değeri yükleyebiliyor. Ama Microchip gibi **Flash tabanlı**
FPGA'lerde bu güvence yok; reset atılmadığı sürece devre çalışmıyor.

Hocanın buradan çıkardığı pratik kural: taşınabilir tasarım için
bütün modüllere reset pini standart olarak konur. Depodaki `dff.v`,
`counter.v`, `shreg.v`, `register.v`, `fsm_moore.v` ve `fsm_mealy.v`
dosyalarının hepsinde `rstn` bulunmasının sebebi budur.

---

**Bölüm 52 kaynak notu**

- **52.1** — `lecture04.pdf` s.14-15. Şema, kaynak/hedef flip-flop
  tanımları ve `X_i[n]` zamanlama diyagramı slayttadır.
- **52.2** — s.16. Setup ve hold time tanımları ile yasak pencere
  kuralı slayttan birebir alınmıştır.
- **52.3** — s.17. Türetme, `T_period(min)`, `f_max` ve slack
  formülleri slayttadır. Bölüm 49.6 ile birleştirilen sayısal tablolar
  (500 MHz, 20.6 MHz, üç hedef frekans için slack) bu kitapta
  hesaplanmıştır; kullanılan `T_cq = 0.3 ns` ve `T_setup = 0.2 ns`
  değerleri **bu kitabın seçtiği örnek değerlerdir**, slaytta sayısal
  bir örnek yoktur.
- **52.4** — s.17 alt kısım. `T_cq + T_comb > T_hold` koşulu ve
  "back to back 2 FF" durumu slayttadır. Clock skew'un hold ihlaline
  yol açması **hocanın sözlü anlatımından**; slaytta clock skew
  geçmiyor. "Hold ihlali frekans düşürerek çözülemez" çıkarımı bu
  kitabın eklemesidir.
- **52.5** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- Bu bölümde kod yok; analiz tamamen formüller üzerinden ilerliyor.

---
