# Önsöz

Bu kitap beş ayrı ders serisinden derlendi. Beşi de Mehmet Burak
Aykenar'ın YouTube'da yayımladığı, toplam 132 videoluk dört yıla yayılmış
bir anlatının parçaları: mantıksal devre tasarımı, VHDL ile FPGA
programlama, bilgisayar mimarisi, ZYNQ üzerinde donanım/yazılım tasarımı
ve açık kaynak araçlarla çip tasarımı.

Serileri tek tek izlerken fark ettiğim şey şuydu: beşi aslında tek bir
hikâyeyi anlatıyor. Bir mantık kapısıyla başlıyorsun, sonunda kendi
tasarımını silikona gönderiyorsun. Ama bu hikâye beş ayrı oynatma
listesine dağılmış hâlde, kimse onu baştan sona bir bütün olarak
görmüyor. Videolar da doğaları gereği kronolojik: hoca haftalık ders
işliyor, sen ise altı ay sonra "Karnaugh haritası nasıldı" diye
dönüyorsun ve hangi videonun 34. dakikasında olduğunu bilmiyorsun.

Kitap bu iki sorunu çözmek için var. Bölümler **konu eksenine göre**
dizildi, video sırasına göre değil. Beş seri, kapıdan silikona giden tek
bir yol olacak şekilde beş kısma yerleştirildi.

## Bu kitabın eklediği şey

Bir ders anlatımını yazıya dökmek tek başına pek değer üretmez. Bu kitabın
iddiası şurada:

**Teknik iddialar, kaynakların izin verdiği ölçüde bağımsız olarak doğrulandı.** Ekranda geçen her kod parçası, mümkün olan her
yerde bulunup çalıştırıldı. Depolar klonlandı, kaynak dosyalar okundu,
testbench'ler koşturuldu, sayılar yeniden ölçüldü. Doğrulanamayan şeyler
uydurulmadı; "videoya özgü, doğrulanamadı" diye işaretlendi. Her iddianın
hangi düzeyde doğrulandığı Yöntem ve Kaynaklar bölümünde tanımlanan
işaretlerle gösteriliyor.

**Bulunan hatalar gizlenmedi.** Kaynak materyalde — video anlatımında,
slaytlarda, depo kodunda, hatta üretici dokümanlarında — toplam 62 hata ve
tutarsızlık bulundu. Hepsi Ek C'de, kaynağı ve doğrusuyla birlikte
listelendi. Bu bir eleştiri listesi değil; dört yıla yayılmış, çoğu tek
kişi tarafından hazırlanmış bir ders külliyatında bu kadar az hata
çıkması dikkate değer. Liste, materyali kullanacak bir sonraki kişi için
var.

**Kısımlar birbirine bağlandı.** Beş seri ayrı ayrı izlendiğinde
görünmeyen bağlar var. Kısım I'de öğrendiğin statik zamanlama analizi,
Kısım V'te OpenSTA çıktısı olarak geri geliyor. Kısım III'te tasarladığın
işlemcinin boru hattı, Kısım IV'te ZYNQ'un içindeki gerçek ARM
çekirdeğinde karşına çıkıyor. Bu bağlar metin içinde açıkça kuruldu.

**İki dil arasında köprü kuruldu.** Kaynak seriler bir yerde Verilog, bir
yerde VHDL kullanıyor. Ek D aynı devreyi iki dilde yan yana veriyor ve
ikisinin de aynı sonucu ürettiğini simülasyonla gösteriyor.

## Bu kitabın olmadığı şey

Bu kitap videoların yerine geçmez. Hocanın tahtada bir şeyi çizerken
kurduğu sezgiyi, bir hatayı canlı ayıklarken gösterdiği refleksi yazıya
dökmek mümkün değil. Kitap bir **referans**tır: yanında açık durur,
aradığını bulursun, videoya geri dönmen gerekiyorsa Ek A sana hangi
videoya gideceğini söyler.

Bir ders kitabı da değil. Alıştırma yok, sınav sorusu yok — kaynak
serilerdeki sınavlar dışında.

## Kaynak, izin ve emek

Buradaki teknik içeriğin tamamı Mehmet Burak Aykenar'ın emeğine
dayanıyor. Bu kitap onun anlattıklarını düzenleyen, doğrulayan ve
birbirine bağlayan bağımsız bir derlemedir.

**Bu kitap, ders serilerinin sahibi Mehmet Burak Aykenar'ın açık izniyle
yayımlanmaktadır.** İzin Eylül 2026'da, kitabın tamamı ve kaynak
materyalde bulunan tutarsızlıkların listesi kendisine gösterildikten
sonra verilmiştir. Kitap ücretsizdir ve hiçbir gelir elde edilmemektedir.

Doğrulama, düzenleme, kod koşturma ve bu metnin yazımı sırasında yapılmış
her hata bana aittir. Düzeltmeler memnuniyetle karşılanır.

## Kullanım ve lisans

İki ayrı katman var ve ayrı ayrı ele alınmaları gerekiyor.

**Altta yatan ders içeriği** — anlatım, slaytlar, depo kodu ve ders
materyalleri — Mehmet Burak Aykenar'a aittir. Bu kitap onları yalnızca
yukarıda anılan izin çerçevesinde kullanır. Bu izin bu kitaba verilmiştir;
üçüncü kişilere aynı materyali kullanma hakkı doğurmaz.

**Bu derlemenin kendisi** — bölüm düzeni, yazılan açıklamalar,
doğrulama kayıtları, tablolar, ekler ve bu kitap için yazılmış kodlar —
Creative Commons BY-NC-SA 4.0 ile paylaşılmaktadır. Yani kaynak
göstererek çoğaltabilir ve türev çalışma üretebilirsin; ticari
kullanım kapsam dışıdır ve türev çalışma aynı lisansla paylaşılmalıdır.

Kaynak gösterirken hem bu kitabı hem de asıl kaynağı anmak gerekir.

---
