# Nasıl doğrulandı

Beş seride de aynı kaynak önceliği izlendi. Google Gemini ile çıkarılan video
özetleri hocanın sözlü vurgusunu taşıdı; GitHub depoları, ders notu PDF'leri ve
üretici belgeleri kod, tanım ve sayısal değerler için temel alındı. İkisi
çeliştiğinde **kaynak kod ve birincil belge esas alındı**, çelişki de kitaba
yazıldı.

Kitabın 1.1 ve önceki sürümlerinde kodun yalnızca bir bölümü çalıştırılmış,
kalanı için "koda göre beklenen" sonuçlar verilmişti; GHDL ve OpenLane
sonuçları kitaba hiç girmemişti. Aralık 2026'da kodlar bir bulut makinesinde
baştan çalıştırıldı ve bölümler çıkan sonuçlara göre düzeltildi. Ardından
"yapılamadı" diye yazılan işler yeniden ele alındı; açık kaynak araçlarla
yapılabilenler yapıldı.

## Ne çalıştırıldı

| Kısım | Çalıştırılan | Araçlar |
|---|---|---|
| I | Bölümlerdeki Verilog örnekleri, ödev ve sınav çözümleri; girişi az olan devrelerde bütün giriş birleşimleri | Icarus Verilog 12.0, Yosys 0.33 |
| II | Derslerin VHDL tasarımları ve testbench'leri; testbench'i olmayanlar için kitap yazdı. Ders klasöründeki 86 VHDL dosyasının hepsi analizden geçirildi | GHDL 4.1.0, Yosys 0.33 |
| III | Depodaki Verilog ve assembly dosyaları; kitap için yazılan tek çevrimli, çok çevrimli ve boru hatlı işlemciler; toplayıcı ve çarpıcılarda denklik kanıtı | Icarus Verilog, Yosys, GNU RISC-V araçları (binutils 2.42, gcc 13.2.0), kitabın RV32I yorumlayıcısı (Ek G.2) |
| IV | Hocanın AXI IP'leri, kendi UVVM testbench'leriyle; Zynq C programları, kart yerine QEMU'nun Zynq modelinde | GHDL, UVVM, ARM GCC 13.2, QEMU |
| V | Hocanın I2C tasarımı, `picorv32` ve `counter`, RTL'den GDSII'ye kadar; ayar denemeleriyle birlikte yirmiyi aşkın akış | OpenLane 1'in üç sürümü (Verilator, Yosys, OpenROAD, OpenSTA, Magic, Netgen, KLayout; Bölüm 97.6) |
| Ekler | Ek D'deki iki dilli tasarımlar, Ek E'deki testbench kalıpları, Ek G ve I'daki kodlar | GHDL, Icarus Verilog, Yosys |

"Yapılamadı" listesinden çıkan işler:

| Ne yapıldı | Nasıl | Nerede |
|---|---|---|
| I2C makrosu Caravel'e yerleştirildi, ön kontrolden geçirildi | Şablonun sabitlediği OpenLane `2023.07.19-1` ve `mpw_precheck` | Bölüm 112.8 |
| Tasarımlar Artix-7'ye yerleştirilip yönlendirildi, zamanlamaları ölçüldü | Yosys ve nextpnr (openXC7 projesinin Artix-7 veri tabanıyla); Vivado'nun yerine | Bölüm 17.5, 20.5, 21.6, 37.4, 53.3, 67.7 |
| Yönlendirilmiş netlist, SDF gecikmeleriyle üç köşede simüle edildi | Icarus Verilog 13.0 | Bölüm 103.8 |
| Kusurlu iki IP düzeltildi, yarım kalmış testbench tamamlandı | GHDL, UVVM | Bölüm 82.8, 91.9, 91.10 |
| Tam RV32I işlemci ve önbellek yazıldı | Icarus Verilog, resmî `riscv-tests` | Bölüm 67.7, 71.5 |
| Kısım II'nin UART'ı VHDL'den GDSII'ye götürüldü | GHDL, OpenLane `2023.09.21` | Bölüm 109.7 |
| AXI CDMA ve FIFO programları kartsız çalıştırıldı | QEMU ve kitabın yazdığı yazılım modeli | Bölüm 89.2, 90.3 |
| Üretilen yerleşimlerin resimleri alındı | KLayout | Bölüm 109.4, 109.7, 112.8 |

Her sınamanın betiği ve alınan çıktı kitabın deposundadır:
`dogrulama/kisim-1` … `kisim-5`, `fpga` ve `ekler` klasörlerinde betikler,
`dogrulama/ciktilar` altında çıktılar. Betikler kitaptaki kod bloklarını
doğrudan bölüm dosyalarından okur; yani sınanan kod, basılan kodun
kendisidir. Nasıl yineleneceği `dogrulama/README.md` dosyasında yazar.

## İddialar nasıl denetlendi

Çalıştırılamayan bilgiler kaynağıyla karşılaştırıldı. Elle okumanın yanında,
yinelenebilen denetimler betiğe bağlandı. Kısım V'te kod alıntılarının
OpenLane, PDK ve Caravel depolarında gerçekten geçip geçmediği satır satır
arandı; ayar değişkenlerinin varsayılanları OpenLane'in kendi çözümlediği
yapılandırmayla, PDK sayıları kütüphane dosyalarıyla, dosya yolları gerçek
çalışma dizinleriyle karşılaştırıldı. Kısım IV'te adres, saat ve genişlik
değerleri Tcl betiklerinden bir programla okundu.

## Bu denetim neyi değiştirdi

- **Kitabın kendi yanlışları düzeltildi.** En belirgini Bölüm 102.5'tedir:
  kitap, flatten'in hücre sayısını düşürdüğünü söyleyen hocayı yanlış
  sanıyordu. Yanlış olan, sentezi OpenLane dışında taklit eden ölçümdü;
  OpenLane'in kendisi hocayı doğruladı. Bölüm 18'deki ara sınav da video
  özetine göre yanlış anlatılmıştı, sınavın depodaki metnine göre yeniden
  yazıldı. Bölüm 106.6 da STA'nın CTS'den sonra gerçek saat ağacını
  kullandığını söylüyordu; raporlar kullanmadığını gösterdi.
- **Yalnızca okumakla görülmeyen hatalar ortaya çıktı.** Bölüm 109.7'deki UART
  bütün çip denetimlerinden geçti, ama reset'i olmadığı için netlist'i
  çalışmadı. Bölüm 67.7'deki işlemcinin bir hatası da ancak önbellek ayarları
  değiştirilince göründü.
- **Kaynaklarda yeni hatalar bulundu.** Bir kısmı yalnızca kod
  çalıştırılınca görünüyordu: bir çevrim erken okunan bellek, hiç artmayan bir
  LED sayacı, alıcı duraklayınca veri kaybeden bir IP. Ek C'deki kayıt sayısı
  38'den 50'ye çıktı; aşağıdaki transkript karşılaştırmasından sonra 36'ya indi, iki
  dersin slaytlarıyla karşılaştırmada bulunan bir kayıtla 37 oldu.
- **Videodaki sayıların bir bölümü doğrulandı.** 673 linter uyarısı ve 157
  `wb_clk_i` satırı birebir elde edildi (Bölüm 101.7 ve 106.2).

## Video transkriptleriyle karşılaştırma

Kitabın yalnızca videoya dayanan bilgileri Gemini özetlerinden gelmişti. Bu
bilgilerin en çok yer tuttuğu kırk beş dersin YouTube transkripti Aralık
2026'da kitapla karşılaştırıldı:

| Ders | Bölüm |
|---|---|
| Mantıksal Devre Tasarımı, Ders 14 ve 19 | 13, 18 |
| VHDL ile FPGA Programlama, Ders 2, 6, 32, 33, 40, 48 ve 49 | 25, 27.1, 37.1, 37.2, 39, 40.5, 41 |
| Bilgisayar Mimarisi, Ders 1–3, 10, 18, 20 ve 26 | 42–45, 53, 54, 63, 64, 71, 72 |
| Zynq SoC, Ders 3–7, 9 ve 11–17 | 77–81, 83, 85–91 |
| Çip Tasarımı, Ders 1–16 | 93–112 |

Özetler ders akışını ve sayıların çoğunu doğru aktarmıştı, ama bazı sözleri
hocaya yanlış yüklemişti. Kitap bunların bir bölümünü "hocanın hatası" diye
düzeltiyordu; düzeltilecek bir hata yoktu. Örnekler:

- Bölüm 105.5: hoca tıkanıklığa karşı alanı büyütmeyi öneriyor; kitap tersini
  önerdiğini yazmıştı.
- Bölüm 106.2: hoca 154 flip-flop sayıyor; kitap 155 dediğini yazmıştı.
- Bölüm 108.4: DRC için "1 mikron" örneği derste geçmiyor.
- Bölüm 89.3: 64 bitlik CDMA için söylenen 40 µs bir öngörü değil, hocanın
  kendi denemesinin sonucu.
- Bölüm 18.1: ara sınav için aktarılan "kodun çalışması değil, donanımın doğru
  hayal edilmesi" sözü ve puan kırma ölçütü derste geçmiyor.
- Bölüm 102.4: hoca dokuz sentez stratejisini derste canlı deniyor; kitap
  yalnızca slaytta gösterildiğini yazmıştı.
- Bölüm 104.5: hocanın anlattığı pin düzeni deposundaki dosyayla aynı; kitap
  farklı olduğunu yazmıştı.
- Bölüm 13.1 ve 13.2: yeni başlayanlara yöneltildiği yazılan uyarı ve üç
  bloklu şablon tavsiyesi derste geçmiyor; dersin kendi kodları iki bloklu.
- Bölüm 97.1: hoca PDK'nin `pdks/` dizinine kurulumla yüklendiğini söylüyor;
  kitap bunu söylemediğini yazmıştı.
- Bölüm 99: Ders 3'te sentezlenen tasarım `aes`; kitap hangi tasarım olduğunun
  bilinmediğini yazmış, özetteki bozuk bir sayıdan `zipdiv`'i tahmin etmişti.
- Bölüm 111.7: dersler arasındaki çip adedi farkı bir tutarsızlık değil; hoca
  ilk derste sayıyı "sanırım" diyerek tahmin ediyor.

Karşılaştırmanın iki sınırı var. Transkriptler YouTube'un otomatik
altyazısıdır; terimler ve sayılar yer yer bozuktur (en çok Çip Tasarımı Ders
2'de, VHDL Ders 6 ile 48'de ve Zynq Ders 3 ile 4'te) ve ekranda görünen sayılar metinde yer almaz. Geri
kalan 87 dersin transkripti karşılaştırılmadı; o derslerden aktarılan sözlü
anlatımda aynı türden aktarım yanlışları bulunabilir.

## Başka derslerle karşılaştırma

Kitap, aynı konuları anlatan iki dersin herkese açık slaytlarıyla da
karşılaştırıldı: Oğuz Ergin'in *Bilgisayar Mimarisi* dersi ve Onur
Mutlu'nun ETH Zürich'teki *Digital Design and Computer Architecture* dersi
(Bahar 2026). Slaytlarda karşılığı bulunan bölümler okundu. Bunların çoğu
Kısım I ve III'tedir; Kısım II ve IV'te karşılık azdır, Kısım V'te yoktur.
İki dersin videolarından yararlanılmadı.

Karşılaştırmadan on beş bölüme düzeltme ya da kısa ekleme çıktı (Bölüm 3, 10,
11, 13, 16, 18, 27, 45, 52, 57, 59, 61, 67, 71 ve 76). En belirgini dallanma
payıdır: Bölüm 61.6'daki tablo yürütülen buyrukların %34'ünün dallanma
olduğunu söyler, öteki kaynaklar bunun yarısı kadarını verir. Fark orada
yazıldı, Bölüm 67'deki hesaplar iki değerle de yapıldı. Karşılaştırma
sırasında slaytlardan metin ya da şekil alınmadı; eklemelerin kaynağı ilgili
bölümde belirtilir. İki hoca kitabı incelemedi; karşılaştırma onların onayı
anlamına gelmez.

## İşaretler

Kısım III, IV ve V'te doğrulama durumu `✔ / ◐ / ○` işaretleriyle gösterilir;
anlamları kısımdan kısma değişir (Kısım III'te ○ kullanılmaz), bu yüzden
ilgili kısımdaki açıklamaya bakılmalıdır. Kısım I ve II'de bu işaretler
kullanılmaz; bir sonucun çalıştırılarak alındığı metinde belirtilir.

Sınamalar, bütün girişlerin denendiği ya da denkliğin kanıtlandığı
belirtilmedikçe, denenen girişlerle sınırlıdır; hatasız geçen bir sınama
kodun her durumda doğru olduğunu göstermez. Gözden kaçan hatalar olabilir.
Nelerin yapılamadığı ve nedenleri sonraki sayfadadır.
