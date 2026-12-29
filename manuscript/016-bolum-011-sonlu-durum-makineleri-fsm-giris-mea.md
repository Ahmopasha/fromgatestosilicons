# Bölüm 11 — Sonlu Durum Makineleri (FSM): Giriş, Mealy ve Moore

Bu bölüm kavramsaldır ve kod içermez. Devre şemasından durum diyagramı çıkarma (FSM devre analizi) Bölüm 12'de, FSM'nin Verilog ile kodlanması ise Bölüm 13'te ele alınır.

## 11.1 Senkronizasyon: Neden Aradaki Flip-Flop'lar?

Bir devrede onlarca kapı varsa, veriler bu kapılardan **farklı
hızlarda** geçer — biri işini erken bitirirken bir diğeri hâlâ
hesaplıyor olabilir. Girişler kararlı kaldığında kombinasyonel devrenin çıkışı en geç en uzun yolun yayılım gecikmesi sonunda kararlı değerine oturur; ancak yolların gecikmeleri farklı olduğu için bu süre içinde çıkışta geçici hatalı değerler görülebilir ve çıkışı kullanan devre, değerin hangi anda geçerli hâle geldiğini kendiliğinden bilemez. Flip-flop'lar burada bir **senkronizasyon bariyeri** görevi görür: kombinasyonel devrenin işini bitirmesini beklemezler; yalnızca etkin saat kenarında girişlerindeki değeri örnekler ve bir sonraki kenara kadar saklarlar. Bunun için verinin kenardan kısa bir süre önce (**setup süresi**; kurulum süresi, setup time) ve sonra (**hold süresi**; tutma süresi, hold time) kararlı kalması gerekir; setup koşulunun saat periyoduna etkisi 11.2'de ele alınır. Saat periyodu en uzun yolu (gönderen flip-flop'un çıkış gecikmesi ve setup süresi dahil) karşılayacak kadar uzun seçildiğinde ve en kısa yollar hold koşulunu bozmadığında, ara değerler sonraki kata geçmez ve ortak saatin her etkin kenarında her yazmaç oturmuş, doğru değeri yakalar; hold koşulu saat periyodundan bağımsızdır, periyodu uzatmak hold ihlalini gidermez.

## 11.2 Boru Hattı: Uzun Kombinasyonel Yolu Bölmek

İki flip-flop arasındaki kombinasyonel yolun gecikmesi ne kadar uzunsa, veri bir sonraki FF'un girişine o kadar geç
ulaşır — bu da saat frekansını sınırlar: veri, bir sonraki etkin saat kenarından en az setup süresi kadar önce alıcı FF'un girişinde kararlı olmalıdır. Bu yüzden saat periyodu, gönderen FF'un çıkış gecikmesi, kombinasyonel yol gecikmesi ve setup süresinin toplamından kısa olamaz; sınırı bu toplamın en büyük olduğu yol, yani **kritik yol** belirler: `T_saat ≥ t_clk→Q + t_komb + t_setup`. Çözüm: yolu tek bir dev blok yerine, aralarına yazmaç yerleştirilmiş daha kısa aşamalara bölmek —
**boru hattına ayırma**. Kazanç, kritik yol kısaldığı ölçüde daha yüksek bir saat frekansına ve buna bağlı olarak daha yüksek iş hacmine ulaşılabilmesidir; bedeli, her sonucun çıkışa daha fazla saat çevriminde ulaşması ve ek flip-flop alanıdır. Boru hattına ayırmada ara yazmaçlar kombinasyonel yolun içine, bir aşamadan ötekine geçen bütün sinyalleri kesecek biçimde yerleştirilir ve hesap birden çok saat çevrimine bölünür. Bölüm 9.7'de sözü edilen 8-bit toplayıcı/çıkarıcının çıkışına 8 bitlik bir yazmaç eklenmesi ise farklı bir işlemdir: devre kombinasyonel hâlinden çıkışı yazmaçlanmış (senkron) devre hâline gelir; sonuç saat kenarında örneklenir, ancak toplama/çıkarma yolu ara yazmaçlarla bölünmediği için iç yol kısalmaz; kazanç, çıkışın saat kenarına hizalanması ve (asenkron reset dışında) iki kenar arasında sabit kalmasıdır, bedeli ise sonucun çıkışta ancak bir sonraki etkin saat kenarının ardından görünmesidir.

## 11.3 Senkron Ardışıl Devre = Kombinasyonel + Durum Yazmacı

Senkron ardışıl (sequential) bir devre iki bloktan oluşur:

- **Kombinasyonel blok:** girişler değiştiğinde saati beklemeden, yalnızca kapıların yayılım gecikmesi kadar sonra yeni değerine oturur.
- **Durum yazmacı (ardışıl blok):** saat sinyaliyle senkronize, genellikle flip-flop'lardan
  kurulu, devrenin **o anki durumunu (state)** tutan blok.

Genel modelde durum yazmacının çıkışı kombinasyonel bloğa geri beslenir; bu blok o anki durum ve girişlerden sonraki durumu ve çıkışları hesaplar, sonraki durum bir sonraki etkin saat kenarında yazmaca yüklenir.

(Karşılaştırma için: **asenkron** ardışıl devrelerde ortak bir saat sinyali yoktur; durum geri besleme yollarıyla tutulur, geçişlerin zamanlaması ise yol gecikmelerine bağlıdır. Saat dağıtımı gerekmediği için güç tüketiminde, işlemler en kötü durum saat periyodunu beklemeden ilerleyebildiği için de hızda bazı tasarımlarda avantaj sağlanabilir, ancak bu tasarıma bağlıdır; yarış ve tehlike (hazard) koşulları tasarımı ve doğrulamayı genellikle zorlaştırır. Bu alan hâlâ aktif bir akademik araştırma konusudur.)

## 11.4 Sonlu Durum Makinesi Nedir?

Sonlu durum makinesi (FSM), sonlu sayıda durumdan her an yalnızca birinde bulunan, o anki durum ve girişlere göre **sonraki durum (next state)** değerine geçen ve çıkışlarını durumdan (modele göre girişlerden de) üreten bir ardışıl devre modelidir. Bu bölümde ele alınan senkron sonlu durum makinesinde bu geçiş her etkin saat kenarında gerçekleşir. **Neden "sonlu"?** Makinenin bulunabileceği durumlar sonlu bir kümedir. Donanımda bu durumlar flip-flop'lardan oluşan durum yazmacında kodlanır; n adet flip-flop en fazla `2^n` farklı durumu ayırt edebilir. Çıkışın neye bağlı olduğuna göre sayısal tasarımda iki temel sonlu durum makinesi modeli kullanılır: çıkışların yalnızca o anki durumdan üretildiği **Moore** ve o anki durum ile girişten üretildiği **Mealy** makinesi. Sonraki durumun ve çıkışın o anki durum ile girişe bağlılığı durum tablosuyla gösterilir: tablonun her satırı, bir (o anki durum, giriş) birleşimi için sonraki durumu ve çıkışı verir; Moore makinesinde çıkış sütunu girişe bağlı değildir.

## 11.5 Moore Makinesi

Çıkış sinyalleri **sadece ve sadece o anki duruma** bağlıdır — giriş
değişse bile, durum değişmediği sürece çıkış sabit kalır. Çıkış ancak durum değiştiğinde, yani (asenkron reset dışında) etkin saat kenarının hemen ardından (yazmaç ve çıkış mantığının gecikmesi kadar sonra) değişebilir.

## 11.6 Mealy Makinesi

Çıkış sinyalleri hem **o anki duruma** hem **o anki girişe** bağlıdır.
Giriş değiştiğinde çıkış, bir sonraki saat kenarını beklemeden, yalnızca kombinasyonel yayılım gecikmesi sonunda değişebilir; bu sayede Mealy makinesi girişe aynı saat çevrimi içinde yanıt verebilir. Bunun bedeli, çıkışın girişe doğrudan kombinasyonel yolla bağlı olmasıdır: girişteki geçici değişimler çıkışa yansıyabilir ve çıkışta **glitch**, yani kısa süreli, istenmeyen bir darbe görülebilir; böyle bir darbe girişten taşınabileceği gibi çıkış mantığındaki farklı yol gecikmelerinden de doğabilir. Moore makinesinde de çıkış mantığı kombinasyonelse, durum geçişi sırasında durum bitlerinin farklı anlarda değişmesi ya da çıkış mantığındaki farklı yol gecikmeleri nedeniyle çıkışta kısa darbeler görülebilir.

**Durum sayısı.** Çıkış girişe de bağlı olduğu için Mealy makinesi aynı işi çoğu zaman daha az durumla yapar. Örnek, girişten gelen son üç bit `101` olduğunda haber veren bir algılayıcıdır (örtüşen diziler de sayılır):

| Makine | Durumlar | Çıkış ne zaman 1 olur? |
|---|---|---|
| Mealy | başlangıç, `1` görüldü, `10` görüldü | `10` görüldü durumundayken giriş 1 olduğunda, aynı çevrimde |
| Moore | başlangıç, `1` görüldü, `10` görüldü, `101` görüldü | `101` görüldü durumuna geçildikten sonra, bir çevrim sonra |

Moore makinesinin çıkışı yalnızca durumdan üretildiği için "dizi tamamlandı" bilgisi kendi durumunu ister. 1.000 rastgele bitlik bir simülasyonda iki makine de dizinin geçtiği 106 yeri buldu; Moore çıkışı her seferinde bir çevrim sonra geldi. Daha az durum her zaman daha az flip-flop demek değildir: ikili kodlamada üç durum da dört durum da 2 flip-flop ister.

## 11.7 Kısa Tarihçe

| | Moore | Mealy |
|---|---|---|
| Tam ad | Edward F. Moore | George H. Mealy |
| Yaşadığı yıllar | 1925–2003 | 1927–2010 |
| Bağlı olduğu kurum | Bell Labs, Wisconsin Üniversitesi | Bell Labs, Harvard Üniversitesi |
| Çalışmanın yayın yılı | 1956 | 1955 |

İki model de 1950'lerin ortasında Bell Labs'te çalışan araştırmacılar tarafından yayımlandı (Mealy 1955, Moore 1956).

*Bu bölüm, Mantıksal Devre Tasarımı serisinin Ders 12'sine ve hafta 6 slaytlarının FSM giriş kısmına dayanır. 11.6'daki durum sayısı karşılaştırması ve `101` örneği bu kitabın eklemesidir; Onur Mutlu'nun Digital Design and Computer Architecture dersi (Bahar 2026, Ders 4, s. 85–89) aynı karşılaştırmayı `1101` dizisiyle yapar.*
