# Nasıl doğrulandı

Beş seride de aynı kaynak önceliği izlendi. Google Gemini ile çıkarılan video
özetleri hocanın sözlü vurgusunu taşıdı; GitHub depoları, ders notu PDF'leri ve
üretici belgeleri kod, tanım ve sayısal değerler için temel alındı. İkisi
çeliştiğinde **kaynak kod ve birincil belge esas alındı**, çelişki de kitaba
yazıldı.

Kitabın 1.1 ve önceki sürümlerinde kodun yalnızca bir bölümü çalıştırılmış,
kalanı için "koda göre beklenen" sonuçlar verilmişti; GHDL ve OpenLane
sonuçları kitaba hiç girmemişti. Aralık 2026'da kodlar bir bulut makinesinde
baştan çalıştırıldı ve bölümler çıkan sonuçlara göre düzeltildi.

## Ne çalıştırıldı

| Kısım | Çalıştırılan | Araçlar |
|---|---|---|
| I | Bölümlerdeki Verilog örnekleri, ödev ve sınav çözümleri; girişi az olan devrelerde bütün giriş birleşimleri | Icarus Verilog 12.0, Yosys 0.33 |
| II | Derslerin VHDL tasarımları ve testbench'leri; testbench'i olmayanlar için kitap yazdı. Ders klasöründeki 86 VHDL dosyasının hepsi analizden geçirildi | GHDL 4.1.0, Yosys 0.33 |
| III | Depodaki Verilog ve assembly dosyaları; kitap için yazılan tek çevrimli, çok çevrimli ve boru hatlı işlemciler; toplayıcı ve çarpıcılarda denklik kanıtı | Icarus Verilog, Yosys, GNU RISC-V araçları (binutils 2.42, gcc 13.2.0), kitabın RV32I yorumlayıcısı (Ek G.2) |
| IV | Hocanın AXI IP'leri, kendi UVVM testbench'leriyle; Zynq C programları, kart yerine QEMU'nun Zynq modelinde | GHDL, UVVM, ARM GCC 13.2, QEMU |
| V | Hocanın I2C tasarımı, `picorv32` ve `counter`, RTL'den GDSII'ye kadar; ayar denemeleriyle birlikte yirmiyi aşkın akış | OpenLane 1'in üç sürümü (Verilator, Yosys, OpenROAD, OpenSTA, Magic, Netgen, KLayout; Bölüm 97.6) |
| Ekler | Ek D'deki iki dilli tasarımlar, Ek E'deki testbench kalıpları, Ek G ve I'daki kodlar | GHDL, Icarus Verilog, Yosys |

Her sınamanın betiği ve alınan çıktı kitabın deposundadır:
`dogrulama/kisim-1` … `kisim-5` ve `ekler` klasörlerinde betikler,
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
  yazıldı.
- **Kaynaklarda yeni hatalar bulundu.** Bir kısmı yalnızca kod
  çalıştırılınca görünüyordu: bir çevrim erken okunan bellek, hiç artmayan bir
  LED sayacı, alıcı duraklayınca veri kaybeden bir IP. Ek C'deki kayıt sayısı
  38'den 50'ye çıktı.
- **Videodaki sayıların bir bölümü doğrulandı.** 673 linter uyarısı ve 157
  `wb_clk_i` satırı birebir elde edildi (Bölüm 101.7 ve 106.2).

## İşaretler

Kısım III, IV ve V'te doğrulama durumu `✔ / ◐ / ○` işaretleriyle gösterilir;
anlamları kısımdan kısma değişir (Kısım III'te ○ kullanılmaz), bu yüzden
ilgili kısımdaki açıklamaya bakılmalıdır. Kısım I ve II'de bu işaretler
kullanılmaz; bir sonucun çalıştırılarak alındığı metinde belirtilir.

Sınamalar, bütün girişlerin denendiği ya da denkliğin kanıtlandığı
belirtilmedikçe, denenen girişlerle sınırlıdır; hatasız geçen bir sınama
kodun her durumda doğru olduğunu göstermez. Gözden kaçan hatalar olabilir.
Nelerin yapılamadığı ve nedenleri sonraki sayfadadır.
