# Bu kitap nasıl okunur

152 bin kelimeyi baştan sona okumak zorunda değilsin. Kitap altı farklı
yoldan girilecek şekilde düzenlendi.

**Sıfırdan başlıyorsan — tam yol.** Kısım I → II → III → IV → V. Kapıdan
silikona giden anlatı bu. Kısım I ve III birbirini besler; Kısım II'nin
VHDL anlatımını atlayıp Verilog'la devam edebilirsin, ama dilden bağımsız
olan Bölüm 32 (doğrulama kültürü), 34 (sentezlenebilirlik) ve 36–37'yi
(zamanlama) yine de oku.

**FPGA'ya odaklanacaksan.** Kısım I (Bölüm 1–23) ve Kısım II (Bölüm
24–41) yeter. FPGA mantığının işlemci sistemiyle aynı yongada nasıl bir
SoC oluşturduğunu Zynq örneğinde görmek istersen Kısım IV'ten Bölüm 74–76
ve 82–83'ü ekle. Kısım V'i atlayabilirsin.

**İşlemci mimarisi çalışıyorsan.** Kısım III (Bölüm 42–73) çekirdek.
Verilog temellerini bilmiyorsan önce Kısım I'den Bölüm 6–13'ü oku; yoksa
Bölüm 49'da zorlanırsın. Sonrasında Kısım IV'ten Bölüm 74–79, aynı
kavramların Zynq'in içindeki ARM çekirdeğinde, yani ticari bir
işlemcide nasıl göründüğünü anlatır.

**Çip tasarımına gelmişsen.** Kısım V (Bölüm 93–112) doğrudan
okunabilir, ama iki ön koşulu var: sentez (Bölüm 8.5, 12.1, 17.2 ve 34) ve statik
zamanlama analizi (Bölüm 16–17, 36–37 ve 52). Bunlardan birini bilmiyorsan
Bölüm 103'te duvara çarparsın.

**Doğrulama ve simülasyon peşindeysen.** Bölüm 27 (VHDL testbench), Bölüm 32 (doğrulama kültürü), Ek D (VHDL ↔ Verilog köprüsü), Ek E (VHDL testbench kalıpları) ve Ek F (GHDL komut ve hata sözlüğü); Verilog testbench örneği ise Bölüm 7.5'te.
Kitap boyunca tekrar tekrar kullanılan testbench kalıpları Bölüm 27 ve Ek E'dedir; Ek D ile Ek F bu kalıplarla çalışırken başvuracağın kaynaklardır.

**Kart ya da lisanslı araç yoksa.** Bu kitabın yazıldığı ortamda da
fiziksel donanım yoktu. Kısım I, II, III neredeyse tamamen açık kaynak
araçlarla (GHDL, Icarus Verilog, RISC-V araç zinciri) takip edilebilir.
İstisnalar Bölüm 24'te listelenir. Kısım V zaten baştan sona açık kaynak araç zinciriyle ilerler.
Kısım IV, kapalı kaynak olan Vivado ve Vitis'in ücretsiz sürümüyle izlenebilir; kart gerektiren komutlar ve kart üzerindeki gösterimler Bölüm 92.4'te tek tek listelenir.
VHDL araçlarının (GHDL) kurulumu Bölüm 24'te; Icarus Verilog ve RISC-V araç zincirinin kurulumu kitabın baş kısmındaki Yöntem ve Kaynaklar bölümünde, Kısım V araçlarınınki Bölüm 97 ve 111'de.

## İşaretler

Metinde geçen `✔` (kaynak koddan doğrulandı ya da çalıştırıldı), `◐`
(doküman veya betikten doğrulandı, çalıştırılmadı) ve `○` (yalnızca
videoya dayanıyor) işaretleri bir iddianın hangi düzeyde doğrulandığını
gösterir.
Ayrıntılı tanımlar Yöntem ve Kaynaklar bölümünde (0.2 Doğrulama seviyeleri) verilir.
İşaretler Kısım III–V'te kullanılır; Kısım I ve II'de işaret yoktur: iki kısmın kodları kitap için derlenip çalıştırılmıştır (Icarus Verilog ve GHDL). "Koda göre beklenen" denen sonuçlar koddan çıkarılmış, doğrulanamayanlar "videoya özgü, doğrulanamadı" notuyla belirtilmiştir.
İşaretlerin bu kısımların her birinde nasıl yerleştirildiği Yöntem ve Kaynaklar'da o kısmın başlığı altında anlatılır.
Bir iddianın yanında kendi işareti varsa o geçerlidir.
Kendi işareti yoksa, iddiayı kapsayan en yakın işaretli başlığın (alt başlık ya da onun üst başlığı) işareti geçerlidir.

Sayılar Türkçe yazım kuralına göre verilir: kesirler virgülle (`1,5`), binlikler
noktayla (`20.000`) ayrılır. Kodda, komutlarda, araç çıktılarında ve sürüm
numaralarında özgün yazım korunur. Kayan ve sabit noktalı sayılarda "nokta" tam
kısım ile kesri ayıran yeri anlatır; metinde o yer de virgülle gösterilir.

Çalıştırılarak elde edilen sonuçlar metinde böyle belirtilir; "koda göre
beklenen" denen sonuçlar kaynak kod okunarak çıkarılmıştır. Vivado ve
Vitis komutları ile kart üzerindeki gösterimler çalıştırılmamıştır.
Neyin nasıl doğrulandığı ve nelerin neden yapılamadığı kitabın sonundaki
"Nasıl doğrulandı" ve "Bu kitabın bilinen boşlukları" sayfalarında topluca
anlatılır. Kendin yinelemek istersen betikler ve çıktılar kitabın GitHub
deposundaki `dogrulama` klasöründedir.
