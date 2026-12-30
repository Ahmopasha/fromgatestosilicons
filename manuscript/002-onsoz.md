# Önsöz

Bu kitap beş ayrı ders serisinden derlendi. Beşi de Mehmet Burak
Aykenar'ın YouTube'da yayımladığı, toplam 132 videoluk dört yıla yayılmış
bir anlatının parçaları: mantıksal devre tasarımı, VHDL ile FPGA
programlama, bilgisayar mimarisi, Zynq üzerinde donanım/yazılım tasarımı
ve açık kaynak araçlarla çip tasarımı.

Seriler yan yana konduğunda ortaya çıkan şey şu: beşi aslında tek bir
hikâyeyi anlatıyor. Bir mantık kapısıyla başlıyorsun, sonunda kendi tasarımının yerleşimini (GDSII) çıkarıyorsun.
Ama bu hikâye beş ayrı oynatma listesine dağılmış hâlde; onu baştan sona bir bütün olarak görmek zor.
Videolar da ders sırasını izliyor: konular dersin akışı içinde işleniyor, sen ise altı ay sonra "Karnaugh haritası nasıldı" diye dönüyorsun ve hangi videonun 34. dakikasında olduğunu bilmiyorsun.

Kitap bu iki sorunu çözmek için var. Bölümler **konu eksenine göre**
dizildi, video sırasına göre değil. Beş seri, kapıdan silikona giden tek
bir yol olacak şekilde beş kısma yerleştirildi.

## Bu kitabın eklediği şey

Bu kitap ders anlatımını yazıya dökmekle yetinmiyor. İddiası şurada:

**Teknik iddialar, kaynakların izin verdiği ölçüde kaynak kodla ve belgelerle karşılaştırıldı.** Depolar klonlandı, kaynak dosyalar okundu, beş kısımdaki kodların büyük bölümü çalıştırıldı,
sayısal sonuçların bir bölümü yeniden hesaplandı ya da ölçüldü. Vivado ve kart gerektiren adımlar çalıştırılmadı; nelerin neden yapılamadığı kitabın sonunda, "Bu kitabın bilinen boşlukları" sayfasında yazıyor. Doğrulanamayan şeyler
uydurulmadı; "videoya özgü, doğrulanamadı" diye işaretlendi. Teknik iddiaların hangi düzeyde doğrulandığı Yöntem ve Kaynaklar bölümünde tanımlanan işaretlerle gösteriliyor.

**Bulunan hatalar gizlenmedi.** Kaynak materyalde — video anlatımında, slaytlarda, depo kodunda — ve başvurulan üçüncü taraf kaynaklarda bu sürüm itibarıyla toplam 37 hata ve tutarsızlık kayda geçti. Hepsi Ek C'de, kaynağı ve doğrusuyla birlikte
listelendi.
Bu bir eleştiri listesi değil; materyali kullanacak bir sonraki kişi için var.

**Kısımlar tek bir sıraya yerleştirildi.** Beş seri ayrı ayrı izlendiğinde görünmeyen bağlar, kısımlar sırayla okunduğunda ortaya çıkıyor. Bölüm 17'de Vivado'da yaptığın zamanlama analizi, Kısım V'te OpenSTA raporlarında yeniden karşına çıkıyor.

**İki dil arasında köprü kuruldu.** Kaynak seriler bir yerde Verilog, bir
yerde VHDL kullanıyor.
Ek D aynı devreyi iki dilde yan yana veriyor; oradaki test girdileriyle çalıştırıldıklarında ikisi de aynı çıktıyı verdi.

## Bu kitabın olmadığı şey

Bu kitap videoların yerine geçmez. Hocanın tahtada bir şeyi çizerken kurduğu sezgiyi, bir hatayı canlı ayıklarken gösterdiği refleksi bu kitap ancak kısmen aktarabiliyor.
Bununla birlikte bölümler baştan sona sırayla okunabilecek biçimde dizildi; kitap aynı zamanda bir **başvuru kaynağı** olarak da kullanılabilir: yanında açık durur, aradığını bulursun, videoya geri dönmen gerekiyorsa Ek A sana hangi videoya gideceğini söyler.

Alıştırma yok; kaynak serilerdeki sınavlar ilgili bölümlerde çözümleriyle veriliyor.

## Kaynak, izin ve emek

Buradaki teknik içeriğin temeli Mehmet Burak Aykenar'ın emeğine
dayanıyor. Bu kitap onun anlattıklarını düzenleyen ve kaynaklarla karşılaştıran bağımsız bir derlemedir.
Kitap ayrıca Oğuz Ergin'in ve Onur Mutlu'nun açık ders slaytlarıyla karşılaştırıldı; bu karşılaştırmadan gelen kısa eklemelerin kaynağı ilgili bölümde yazılıdır (bkz. "Nasıl doğrulandı").

**Kitap, hocanın verdiği yayın izniyle yayımlanıyor ve düzeltmelerle güncellenmeye devam ediyor.**
İzin, ders serilerinin sahibi Mehmet Burak Aykenar tarafından Eylül 2026'da, kitabın o tarihteki tamamı ve kaynak materyalde bulunan hata ve tutarsızlıkların listesi kendisine gösterildikten sonra açıkça verilmiştir.
Kitap ücretsizdir ve hiçbir gelir elde edilmemektedir.

Doğrulama, düzenleme, kod çalıştırma ve bu metnin yazımı sırasında yapılmış
her hata bana aittir.
Düzeltmeler memnuniyetle karşılanır; bunları GitHub deposunun Issues sayfasına iletebilirsin: [github.com/Ahmopasha/fromgatestosilicons/issues](https://github.com/Ahmopasha/fromgatestosilicons/issues).

## Yapay zekâ kullanımı

Bu kitabın metni Claude ile birlikte yazıldı. Yapay zekânın hangi işte kullanıldığı aşağıdadır:

- **Videolar:** Derslerin sözlü içeriği kitaba, Google Gemini'nin videolardan çıkardığı özetler üzerinden girdi. Kitapta "videoya özgü" denen ya da `○` ile işaretlenen bilgiler bu özetlere dayanır. 132 videodan kırk beşinin YouTube transkripti Aralık 2026'da kitapla karşılaştırıldı ve hocaya yanlış yüklenen sözler düzeltildi; öteki derslerin özetleri videolarla karşılaştırılmadı.
- **Metin ve karşılaştırma:** Depoların ve belgelerin okunması, kodların çalıştırılması, sonuçların hesaplanması ve metnin yazımı Claude ile yürütüldü.
- **Gözden geçirme:** Aralık 2026'da bütün bölümler ve ekler birden çok yapay zekâ modeline (Claude, GPT, Gemini ve başkaları) inceletildi. Önerilerin çoğunda hangisinin uygulanacağına Claude karar verdi.
- **Derleyenin payı:** Kaynak serilerin seçimi, hocayla yazışma, kitabın geneline ilişkin kararlar ve yayımlama kararı bana aittir.

Yapay zekâ modellerinin birbirini denetlemesi, konuyu bilen bir insanın denetiminin yerini tutmaz. Bu sürüm itibarıyla kitabı baştan sona bir uzman denetlemedi. Buradaki bir bilgiyi kendi tasarımında kullanmadan önce kaynağından denetle; hangi bölümün hangi videoya dayandığı Ek A'dadır.

## Kullanım ve lisans

Bu kitaptaki malzeme iki katmanda ele alınıyor: altta yatan ders içeriği ve bu derlemenin kendisi. Derlemenin içinde metin ile bu kitap için sıfırdan yazılmış kodlar ayrı lisanslarla paylaşılıyor.

**Altta yatan ders içeriği** — anlatım, slaytlar, depolardaki kendi kodu ve ders materyalleri — Mehmet Burak Aykenar'a aittir. Bu kitap onları yalnızca
yukarıda anılan izin çerçevesinde kullanır. Bu izin bu kitaba verilmiştir;
üçüncü kişilere aynı materyali kullanma hakkı doğurmaz.
Depolarda yer alan üçüncü taraf dosyalar kendi sahiplerinin lisanslarına tabidir; bu kitaba verilen izin onları kapsamaz.

**Bu derlemenin kendisi** — bölüm düzeni, yazılan açıklamalar,
doğrulama kayıtları ve bu kitap için hazırlanan tablolar ve ekler (kitapta "bu kitap için yazıldı" diye işaretlenen kodlar ve kitabın deposundaki `araclar/` klasörü ile `dogrulama/` klasöründeki betikler ve testbench'ler hariç) —
[Creative Commons BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) ile paylaşılmaktadır.
Mehmet Burak Aykenar'ın izni, kitabın ücretsiz olarak paylaşılmasını kapsar.
Lisansa göre bu derlemeyi ticari olmayan amaçlarla çoğaltabilir, paylaşabilir (yeniden dağıtabilir) ve uyarlayabilirsin. Paylaşırken kaynak göstermen, lisansa bağlantı vermen ve değişiklik yaptıysan bunu belirtmen gerekir. Ticari amaçla kullanamazsın. Uyarlamanı paylaşırsan aynı lisansla (ya da lisansın izin verdiği uyumlu bir lisansla) paylaşman gerekir.

Bu kitap için sıfırdan yazılmış kodlar ise [MIT lisansı](https://opensource.org/license/mit) ile paylaşılmaktadır; MIT yalnızca `araclar/` klasöründeki kodları, `dogrulama/` klasöründeki betikleri ve testbench'leri ve kitapta "bu kitap için yazıldı" diye işaretlenen kodları kapsar.
Kitap için yazılan kodlar Ek G'de (Bu kitap için yazılan yardımcı kodlar) ve Ek I'de (Kaynak kodlar) toplanıyor.
Bu kodları serbestçe kullanabilirsin; tek koşul, kodun tamamını ya da önemli bir bölümünü içeren her kopyaya lisansın telif ve izin bildirimini eklemendir.
Lisans metni ve telif bildirimi kitabın GitHub deposundaki ([github.com/Ahmopasha/fromgatestosilicons](https://github.com/Ahmopasha/fromgatestosilicons)) `LICENSE` dosyasındadır.
Kaynak koddan çevrilen ya da uyarlanan kodlar (Ek D'dekiler dahil) MIT kapsamında değildir; bunlar derlemenin CC BY-NC-SA 4.0 lisansına tabidir.

Kaynaktan doğrudan alınan malzeme — örneğin kaynak depolardan aynen alınan kod blokları, slaytlardan olduğu gibi alınan şekiller, sınav soruları ve çözümleri (Bölüm 18, 23 ve 62) ve doğrudan alıntılar — bu lisansların kapsamı dışındadır ve kendi koşullarına tabidir; kaynağın kendi lisansının ya da yasal alıntı hakkının izin vermediği kullanımlar için hak sahibinden ayrı izin gerekir.
Kodların kitapta nasıl işaretlendiği Yöntem ve Kaynaklar bölümünde açıklanıyor: kaynak depolardan alınan kod bloklarında dosya adı belirtilir, kitap için yazılmış kodlar (örneğin test kodları) "bu kitap için yazıldı" diye işaretlenir.

Bu derlemeden yararlanıp kaynak gösterirken hem bu kitabı hem de dayandığı ders serilerini an.
