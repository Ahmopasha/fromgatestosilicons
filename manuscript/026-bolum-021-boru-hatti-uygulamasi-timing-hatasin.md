# Bölüm 21 — Boru Hattı Uygulaması: Timing Hatasını Çözmek

Önceki bölümde ortaya çıkan zamanlama hatası bu bölümde iki adımda ele
alınır: önce kritik yolu iki aşamaya bölerek zamanlamayı düzeltmeyi
amaçlayan `pipeline_solved.v`, sonra yinelenen ara yazmaçları kaldıran
`pipeline_shared.v`.

## 21.1 Kesim Noktası: Veriyi ve Kontrolü Birlikte Geciktirmek

Boru hattına ayırmada kolay gözden kaçan hatalardan biri şudur: veri yoluna bir flip-flop konup veri bir saat çevrimi geciktirildiğinde, o veriyle buluşacak kontrol sinyalleri de aynı miktarda geciktirilmezse, yazmaçtan (register) çıkan 1. örneğin verisi 2. örneğin kontrol kararıyla buluşur; iki örneğin kontrol kararı farklıysa veri yanlış dalla işlenir ve çıkış yanlış olabilir. `pipeline_solved.v`'de kontrolün de veriyle aynı miktarda geciktirilmesi kuralı uygulanır: `ctrl_result_pipe <= ctrl_result;`
satırı, `gr`/`sm` kararını da veri kadar (bir saat çevrimi) geciktiriyor —
`gr`/`sm` artık anlık `ctrl_result`'a değil, gecikmeli
`ctrl_result_pipe`'a bakıyor.

## 21.2 İlk Çözüm: `pipeline_solved.v`

Kesim noktası devrenin ortasından geçiyor — `e` için altı işlem
(`a^b`, `c^d`, `a-b`, `c-d`, `a+b`, `c+d`) ve `f` için de altı işlem (`a&b`, `c&d`, `-a+b`, `-c+d`, `a+b`,
`c+d`) bir ara boru hattı katmanında (`e_pipe1..6`, `f_pipe1..6`)
yazmaçlara alınıyor, nihai `e`/`f` bu yazmaçlardaki ara sonuçlardan bir kenar
sonra hesaplanıyor. Yazmaçların tuttuğu ifadeler şöyledir:

| Yazmaç | İfade | Genişlik |
|---|---|---|
| `e_pipe1`, `e_pipe2` | `a^b`, `c^d` | 8 bit |
| `e_pipe3`, `e_pipe4` | `a-b`, `c-d` | 9 bit |
| `e_pipe5`, `e_pipe6` | `a+b`, `c+d` | 9 bit |
| `f_pipe1`, `f_pipe2` | `a&b`, `c&d` | 8 bit |
| `f_pipe3`, `f_pipe4` | `-a+b`, `-c+d` | 9 bit |
| `f_pipe5`, `f_pipe6` | `a+b`, `c+d` | 9 bit |
| `ctrl_result_pipe` | `ctrl_result` | 9 bit |

Kodun ilgili kısmı:

```verilog
// 1. aşama (giriş yazmaçlarından (a..d) bir kenar sonra kaydedilir):
e_pipe3 <= (a - b);   e_pipe4 <= (c - d);
f_pipe3 <= (-a + b);  f_pipe4 <= (-c + d);   // <- f için AYRI hesap
...
// 2. aşama (boru hattı yazmaçlarından bir kenar sonra):
if (sm) begin
    e <= e_pipe3 + e_pipe4;
    f <= f_pipe3 + f_pipe4;
end
```

## 21.3 Simülasyon: Aynı Sonuç, Bir Çevrim Daha Geç

Bölüm 20.5'teki test vektörü (`a=10,b=3,c=20,d=5,ctrl1=100,ctrl2=50`) burada da kullanılır. Depoda bu modüller için testbench olmadığından
aşağıdaki değerler kitap için yazılan bir testbench ile alındı: girdiler 1. kenarda giriş yazmaçlarına (`a..d`, `ctrl1`,
`ctrl2`) alınır; 2. kenarda `e_pipe*`/`f_pipe*` ve `ctrl_result_pipe`
kaydedilir, bu kenarda `e`/`f` reset'ten gelen sıfır ara yazmaçlardan
hesaplandığı için 0'dır; 3. kenarda `e`/`f` sonuca ulaşır. Burada 1. kenar, reset bırakıldıktan sonraki ilk saat kenarıdır; girdiler izleme boyunca sabit tutulur ve ilk iki satırdaki sıfırlar reset durumundan gelir.

```
kenar1  e=0  f=0
kenar2  e=0  f=0
kenar3  e=22 f=1002   <- Bölüm 20.5'teki sonuç (boru hattı olmayan sürümde 2. kenarda geliyordu)
kenar4  e=22 f=1002
```

Sonuç Bölüm 20.5'teki ile aynıdır (`e=22`, `f=1002`, yani 10 bitlik
2'ye tümleyen olarak −22) ve **3. kenarda** görünür — boru hattı
olmayan sürümde 2. kenardaydı. Yani sonuç, boru hattı olmayan sürüme
göre bir çevrim daha geç gelir. Bu izleme yalnızca bu test vektörünün sonucunu ve gecikmesini gösterir; başka girdilerde neyin değiştiği 21.4'tedir. Zamanlamanın karşılanıp karşılanmadığını simülasyon değil,
zamanlama raporu gösterir (21.6). Bölüm 20.2'nin "boru hattına ayırma latency'yi
azaltmaz, artırabilir" uyarısı burada somut olarak görülür: eklenen tek boru hattı katmanı kadar, bir çevrimlik ek gecikme.

## 21.4 İkinci Geçiş: Kaynak Paylaşımı (`pipeline_shared.v`)

Kritik yolu iki aşamaya bölmeyi amaçlayan bu çözüm ara katmanda yinelenen yazmaçlar barındırır: `f_pipe5..6`, `e_pipe5..6`'nın (`a+b`, `c+d`) birebir kopyasıdır; `f_pipe3..4` (`-a+b`, `-c+d`) ise `e_pipe3..4`'ün (`a-b`, `c-d`) 9 bitlik yazmaç değeri olarak (mod 512) işaret tersidir. Vivado'nun bunu kendiliğinden fark edip
paylaştırmasına güvenmek yerine tasarım, ara yazmaçları yeniden kullanacak biçimde elle değiştirilir. `f_pipe3..6` yazmaçları tamamen kaldırılır; `f`, `gr` dalında doğrudan `e_pipe5..6`'dan (`e_pipe5 - e_pipe6`), `sm` dalında ise `e_pipe3..4`'ün **negatifinden** (`-e_pipe3 - e_pipe4`) türetilir:

```verilog
// f_pipe3, f_pipe4, f_pipe5, f_pipe6 KALDIRILDI
if (sm) begin
    e <= e_pipe3 + e_pipe4;
    f <= -e_pipe3 - e_pipe4;   // <- ayrı kayıt yok; e_pipe3 ve e_pipe4'ün negatifi
end
```

Kaynak koddaki yazmaç bildirimlerinden sayıldığında `pipeline_solved.v`'de
13 boru hattı yazmacı vardır (`e_pipe1..6` + `f_pipe1..6` +
`ctrl_result_pipe`), `pipeline_shared.v`'de ise 9 (`ctrl_result_pipe` +
`e_pipe1..6` + `f_pipe1..2`) — 4 yazmaçlık (yaklaşık %31) azalma.
`f_pipe1..2` (`a&b`, `c&d`)
kalır, çünkü bu AND sonuçlarının `e` tarafında karşılığı yoktur.
Kalkan dört yazmaç 9 bitliktir (toplam 36 FF); bunları ilk aşamada besleyen hesaplar da kalkar. Bu değişiklik `sm` dalında 10 bitlik `f` çıkışını her girdide korumaz (aşağıdaki code review gözleminde ele alınır). Sentez aracı birebir kopya yazmaçları (`f_pipe5..6` ile `e_pipe5..6`) kendisi de birleştirebileceği ve negatif alma ikinci aşamaya taşındığı için, raporlanan LUT/FF farkı ve zamanlama etkisi sentez sonucuna bağlıdır. Yosys 0.33 ile 7 serisi hedefine yapılan sentez bunu gösterdi: `pipeline_solved.v` koddaki 181 flip-flop yerine 163 flip-flop kapladı, çünkü araç birebir kopya olan `f_pipe5..6`'yı (18 FF) kendisi birleştirdi; `pipeline_shared.v` 145 flip-flop kapladı. LUT sayısı ikisinde de 138'di. Elle yapılan paylaşımın bu araçtaki net kazancı 36 değil 18 flip-flop oldu.

İki sürüm aynı test vektörüyle kenar kenar izlendiğinde sonuç yine
`e=22`, `f=1002`, yine 3. kenarda görünür; yani bu test vektörü için
sonuç aynıdır. Bu test vektöründe eşitliğin nedeni şudur:
`-e_pipe3 - e_pipe4`, cebirsel olarak `(-a+b) + (-c+d)` ile aynı değeri
verir; bu test vektöründe `a-b` ve `c-d` farkları pozitif olduğundan
9 bitlik `e_pipe3` ve `e_pipe4` yazmaçları bu değerleri doğru taşır. `pipeline_solved.v`'de ise `f_pipe3=505` ve `f_pipe4=497` (9 bitte −7 ve −15) tutulur; 10 bitlik toplam 505+497=1.002 olur, çünkü iki 512'lik sapma toplamda 1.024 eder ve 10 bitte düşer. Aşağıdaki karşı örnekler de aynı testbench ile simüle edildi. Yalnızca `sm` dalı sınandı; öteki dallara 8 bitlik kontrol girişleriyle zaten ulaşılamaz (Bölüm 20.6).

Burada Bölüm 20.6'daki gibi bir code review gözlemi de yapılabilir:
`e_pipe3`/`e_pipe4` 9 bitlik yazmaçlardır, özgün modülde ise `(a-b)` gibi
ifadeler 10 bitlik atama bağlamında hesaplanır. 9 bitlik yazmaç işaretsiz
olarak 10 bite genişletildiği için, `sm` dalında `a-b` ve `c-d` farklarından yalnızca biri negatif olduğunda (yani `a<b` ve `c<d` koşullarından yalnızca biri sağlandığında) `e` çıkışı özgünden 512 farklı çıkar.
Örneğin kontrol girdileri önceki vektördekiyle aynı kalırken (`ctrl1=100, ctrl2=50`, `sm` dalı) `a=3, b=10, c=20, d=5` için özgün modülde
`e=(−7)+15=8` iken `pipeline_solved.v`'de `e_pipe3=505` (9 bitte −7)
olur ve `e=505+15=520` çıkar.

`f_pipe3 + f_pipe4` yerine `-e_pipe3 - e_pipe4` koymak da 10 bitlik `f` çıkışında her girdide aynı değeri vermez. Bir `e_pipe` yazmacının işaretsiz değeri r ise, r=0 için iki sürümde de ilgili terim 0'dır; r≠0 için `pipeline_solved.v`'deki 9 bitlik `f_pipe` değeri 512−r, `pipeline_shared.v`'deki 10 bitlik −r ise 1.024−r'dir, yani terim başına fark 512'dir. Bu yüzden `sm` dalında `a-b` ve `c-d` farklarından tam olarak biri sıfır olduğunda (`a=b` ya da `c=d`, ama ikisi birden değil) iki boru hattılı sürümün `f` çıkışları da birbirinden 512 farklı çıkar; iki fark da sıfırdan farklıysa iki 512'lik sapma toplamda 1.024 eder ve 10 bitte düşer, iki sürüm aynı `f` değerini verir. Örneğin `a=3, b=10, c=5, d=5` (`ctrl1=100, ctrl2=50`) için (burada `c-d=0`, `a-b≠0`) özgün modülde ve `pipeline_solved.v`'de `f=7+0=7` iken `pipeline_shared.v`'de `e_pipe3=505` olduğundan `f=-505-0`, yani 10 bitte 519 hesaplanır. Aynı genişlik sorunu `pipeline_solved.v`'deki `f_pipe3`/`f_pipe4` için de geçerlidir: `sm` dalında `a>b` ve `c>d` koşullarından yalnızca biri sağlandığında onun `f` çıkışı da özgünden 512 farklı çıkar (örneğin `a=10, b=3, c=5, d=5` için özgün 1.017, yani −7; `pipeline_solved.v` 505+0=505); `pipeline_shared.v`'nin `f` çıkışı ise `e` ile aynı koşulda özgünden sapar. 

Bu koşullar 200.000 girişlik bir simülasyonla da sınandı: üç sürüm yan yana çalıştırıldı ve her sapma tam olarak yukarıdaki koşullarda, 512 farkla ortaya çıktı. Girişlerin yaklaşık yarısında boru hattılı sürümlerin `e` ya da `f` çıkışı özgün modülden farklıydı. Yani depodaki iki çözüm, işaretli ara sonuçlar için bu hâliyle özgün modülün yerine geçmez; ara yazmaçları 10 bit yapmak ya da işaret genişletmesiyle toplamak gerekir.

## 21.5 Çok Aşamalı Boru Hattı: Frekans için Latency Takası

Tek kesim 200 MHz için yetmiyorsa (ya da 500 MHz gibi çok daha
yüksek bir hedef varsa), devre 3 ya da 4 aşamaya bölünebilir — erişilebilir saat frekansı
artabilir, ama her ek aşama çıkışa bir saat çevrimi daha gecikme ekler.
Bölüm 20.1'in çamaşırhane benzetmesindeki "istasyon sayısını artırmak"
fikrinin genel hâli bu: aşama sayısı arttıkça erişilebilir frekans ve
dolayısıyla throughput artabilir, ancak her aşamanın yazmaç ek yükü
nedeniyle kazanç genellikle giderek azalır; latency ise çevrim cinsinden her
aşamada bir artar — mühendislik burada bir denge noktası bulmakla
ilgili.

## 21.6 Üç Sürümün Zamanlaması

Üç modül, deponun `constr_pipeline.xdc` dosyasıyla (5 ns, Basys 3 kartının aygıtı) Bölüm 17.5'teki açık kaynak akıştan geçirildi. Her modül sekiz ayrı başlangıçla yerleştirildi; süreler yazmaçtan yazmaca en uzun yoldur:

| Modül | LUT | Flip-flop | En iyi | Ortanca | En kötü | 5 ns'yi tutan |
|---|---|---|---|---|---|---|
| `pipeline.v` | 50 | 52 | 5,60 ns | 5,81 ns | 6,42 ns | 0 / 8 |
| `pipeline_solved.v` | 130 | 163 | 4,61 ns | 4,94 ns | 5,31 ns | 5 / 8 |
| `pipeline_shared.v` | 131 | 145 | 4,68 ns | 4,96 ns | 5,31 ns | 6 / 8 |

Dersin sonucu bu akışta da görülür: boru hattı olmadan hedef hiç tutmaz, tek kesimle tutabilir. İki ayrıntı daha okunur:

- **Kazanç beklenenden küçüktür.** Yol ikiye bölündüğü hâlde süre yarıya inmez, %15 kısalır. Bir nedeni 20.6'daki budamadır: araç `pipeline.v`'de uzun kontrol yolunu tümden sildiği için ilk satırdaki devre zaten kısalmıştır. Öteki nedeni bağlantılardır; boru hattılı sürümde en uzun yolun %87'si kablolarda geçer ve kesim, kabloların kendisini kısaltmaz.
- **Kaynak paylaşımı hızı değiştirmez.** `pipeline_shared.v` 18 flip-flop daha az kullanır, süresi ise öbürününkiyle aynıdır.

Hedefi sekiz denemenin beşinde ya da altısında tutan bir tasarım sınırdadır. Böyle bir durumda 21.5'teki ikinci kesim, aracı yeni başlangıçlarla yeniden çalıştırmaktan daha güvenli bir yoldur.

*Kaynak: Mantıksal Devre Tasarımı, Ders 22; github.com/mbaykenar/digital-logic-design, verilog/week11/ (`pipeline_solved.v`, `pipeline_shared.v`). 21.6 bu kitabın eklemesidir.*
