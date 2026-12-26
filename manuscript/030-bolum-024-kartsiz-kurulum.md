# Bölüm 24 — Kartsız kurulum

## 24.1 Ne kurulacak

Kart olmadan, yalnızca simülasyonla ilerlemek için Vivado kurmak gerekmez; GHDL ve GTKWave yeter:

```bash
sudo apt update                    # paket listelerini günceller
sudo apt install ghdl gtkwave      # Debian / Ubuntu
ghdl --version                     # kurulan GHDL sürümünü gösterir
```

GHDL simülasyonu çalıştırır, GTKWave ise GHDL'nin ürettiği dalga formu dosyasını görüntüler. Gereken indirme sistemde kurulu bağımlılıklara göre değişir (`apt`, onay ekranında miktarı gösterir); Vivado'nun onlarca GB'lık kurulumuna kıyasla çok küçüktür. Ubuntu 24.04 (noble) deposundaki `ghdl` paketi 4.1.0 sürümüdür; başka dağıtımlarda sürüm farklı olabilir. Windows'ta aynı komutlar WSL içindeki Ubuntu'da kullanılabilir (GTKWave'in pencere açabilmesi için WSL'nin grafik desteği, yani WSLg ya da bir X sunucusu gerekir); öteki sistemler için GHDL'nin ve GTKWave'in resmî kurulum yönergelerine bakılır.

Bu kısım VHDL ile FPGA Programlama Dersleri serisini izler; ders numaraları bu serideki videoları gösterir, ders–bölüm eşlemesi Ek A.2'deki tablodadır.

**GHDL neyi yapar:** VHDL kodunu analiz eder, tasarım hiyerarşisini kurar (*elaborate*), simüle eder, dalga formu üretir. `assert` deyimlerini işletir. Bu, serideki kod yazma, testbench ve simülasyonla doğrulama içeriğinin büyük bölümünü karşılar; serinin deposundaki ders VHDL dosyaları Vivado IP çekirdeği ya da Xilinx'e özgü primitif örneklemez, bu yüzden bu dosyaların GHDL ile simülasyonu için Vivado'nun kütüphaneleri gerekmez. Synopsys paketlerini (`std_logic_unsigned`, `std_logic_arith` gibi) kullanan dosyalar GHDL'de `-fsynopsys` seçeneğiyle analiz edilir; seçenekler ilgili bölümlerde verilir. Zamanlama (*timing*) raporuna dayanan dersler ile saat alanı geçişini işleyen Ders 39 kısmen, MicroBlaze/SoC derslerinin (Ders 40–44 ve 48) adımları ise bu kurulumla tekrarlanamaz (aşağıda).

**Bu kurulum neyi vermez:** Bu kısımda okurdan GHDL'yi yalnızca simülasyon için kullanması beklenir. GHDL'nin bir sentez modu (`ghdl --synth`) vardır ve Artix-7 için açık kaynak akışlar da bulunur; ancak bunlar derslerde gösterilen Vivado'nun LUT ve flip-flop sayımını (bu kavramlar 24.2'de açıklanır) ve zamanlama raporlarını birebir vermez. Kitap hazırlanırken birkaç modülün hücre sayısı GHDL ve Yosys ile ölçüldü; bu sayılar geçtikleri yerde aracıyla birlikte verilir. Bu yüzden "bu kod kaç LUT harcıyor", "maksimum frekans ne", "zamanlama tutuyor mu" sorularının derslerde gösterilen cevapları Vivado'nun raporlarına dayanır ve bu kurulumla görülemez.

Bunun bedeli belli derslerde ödenir; baştan bilinmesi gereken şu: **Ders 34, 35 ve 38'in (Bölüm 37) kodu GHDL'de simüle edilebilir, ama asıl konuları olan, derste gösterilen Vivado zamanlama raporu görülemez. Ders 39'un (Bölüm 38) kodu da simüle edilebilir, ama RTL (yazmaç aktarım düzeyi) simülasyonu metastabiliteyi (flip-flop çıkışının, ne kadar süreceği önceden kestirilemeyen bir süre boyunca kararsız kalması; Bölüm 38) göstermez.** Ders 34, 35 ve 38, aracın verdiği zamanlama hatasının boru hattı (uzun kombinasyonel yolu araya yazmaç (register) koyarak bölme; Bölüm 37) eklenerek giderilmesi ve raporun yeniden incelenmesi üzerine kuruludur. Ders 39 ise saat alanı geçişini ele alır; bu sorun boru hattıyla değil senkronizasyon yapılarıyla çözülür. GHDL burada yalnızca yapının işlevsel davranışını gösterir; senkronizasyonun neden gerektiği simülasyon çıktısından görülemez. Ders 40–44 ve 48'deki (MicroBlaze/SoC; Bölüm 39–40) uygulama akışı ise bu kurulumla tekrarlanamaz: derslerdeki akış, AMD/Xilinx'in tescilli yumuşak işlemci çekirdeği olan MicroBlaze IP'sine, IP Integrator aracına ve Xilinx'in yazılım araçlarına dayanır.

Vivado da kurulmak istenirse, aracın ücretsiz Standard sürümü bu iş için yeterlidir. Tam kurulum onlarca GB yer tutar ve uzun sürebilir; kurulumda cihaz ailesi olarak yalnızca derslerdeki Nexys 4 DDR kartının FPGA ailesi olan Artix-7'yi seçmek gereken alanı belirgin biçimde azaltır (kesin boyut sürüme göre değişir; kurucu, seçilen bileşenlere göre gereken alanı gösterir).

## 24.2 Yazılan kod neye dönüşüyor?

Derslerdeki sentez sonuçlarını ve kaynak kullanımı tartışmalarını izlemek için üç kavram gerekir. Serinin eğitmeni (bundan sonra "Hoca") bunları Ders 1'de anlatıyor; kod yazmadan önce oturmaları gerekiyor.

**LUT (Look-Up Table)** — Kombinasyonel mantığın gerçekleştiği yer. `s4 <= a and b;` yazıldığında ayrı bir AND kapısı üretilmiyor; bu işlev, girişlere karşılık çıkışları tutan küçük bir doğruluk tablosunda gerçekleştiriliyor. Sentez böyle bir işlevi çevresindeki mantıkla aynı LUT'ta birleştirebilir. FPGA'da kombinasyonel mantık ayrı sabit kapılarla değil, ağırlıklı olarak yapılandırılabilir doğruluk tablolarıyla (LUT) kurulur.

**Flip-Flop (FF)** — Etkin saat kenarında bir bitlik veriyi örnekleyip bir sonraki etkin kenara kadar tutan eleman. `process (clk)` içinde `rising_edge(clk)` altında atanan her sinyalin her biti, kural olarak bir flip-flop'a dönüşür (sentez bu sayıyı değiştirebilir; örneğin kullanılmayan yazmaçları siler).

**Slice** — LUT ve flip-flop'ların paketlendiği fiziksel birim. Xilinx 7 serisinde bir slice'ta 4 LUT ve 8 flip-flop bulunuyor. Sentez raporu LUT ve flip-flop sayılarını verir; kaç slice kullanıldığı ise implementation (mantığın FPGA kaynaklarına yerleştirilip bağlantılarının yönlendirildiği aşama) sonrası kullanım raporunda görünür.

Aradaki köprü, temel model olarak şu: **yazmaçlar flip-flop'a, aralarındaki kombinasyonel mantık ağırlıklı olarak LUT'a dönüşür.** Ders 9'daki mux'ın üç yazımı (NAND ifadeleriyle kapı düzeyinde yazım, eşzamanlı koşullu atama ve `process` içinde if/else; Bölüm 28.1) da aynı mantık işlevini tarif eder; sentez bunları tipik olarak aynı LUT yapısına indirger. Ders 10'daki 28 bitlik `timer` sinyali kural olarak 28 flip-flop'a karşılık gelir (kitap için yapılan Yosys sentezinde de `timer` 28, 8 bitlik sayaç 8, toplam 36 flip-flop tuttu; Bölüm 28.2); artırma mantığı ayrıca LUT ve carry zinciri (toplama için ayrılmış hızlı elde hattı) kullanır. Derste gösterilen sentez raporundaki LUT ve flip-flop sayılarını koddan kestirebilmek, kodun hangi donanıma dönüştüğünü kavramaya yardımcı olur.

Bir de FPGA'nın işlemciden farkı burada sabitlenmeli: işlemcide sabit bir donanım vardır ve ona sırayla buyruk verilir. FPGA'da işlemcideki gibi sabitlenmiş bir veri yolu yoktur; donanımın kendisi kurulur ve kurulan her şey **aynı anda** çalışır. VHDL'de mimari (`architecture`) gövdesindeki deyimlerin sıralı komut değil, aynı anda çalışan donanım tanımları olması bu modelle örtüşür; `process` içindeki deyimler ise kendi içinde sırayla yorumlanır.

## 24.3 `.xdc` dosyaları ne olacak?

Derslerdeki Vivado projelerinin neredeyse hepsinde bir `Nexys-4-DDR-Master.xdc` var. Bu, pin ataması, I/O standardı (ör. LVCMOS33) ve saat gibi zamanlama kısıtlarını içeren **kısıt** (XDC, *Xilinx Design Constraints*) dosyasıdır. Simülasyon bu dosyayı hiç kullanmaz; giriş sinyallerini testbench doğrudan sürer. Karta yüklenecek bitstream (FPGA'ya yüklenen yapılandırma dosyası) için pin ve I/O standardı kısıtları, anlamlı bir zamanlama raporu için ise saat kısıtı gerekir.

Hoca Ders 3'te bu kısıtların gerekliliğini kasten hata alarak gösteriyor: portlara I/O standardı atanmadan Generate Bitstream çalıştırılınca **"Unspecified I/O Standard"** hatası geliyor. **Sentez ve implementation pin ve I/O standardı kısıtları olmadan da yapılabilir; bu kısıtlardan biri bile eksikse Vivado bitstream üretimini varsayılan olarak engeller.** Kısıt verilmeyen pinleri Vivado kendi seçer; ancak kart bilinmeden seçilen pinler ve varsayılan I/O standardı karttaki bağlantılarla çakışabilir, aşırı durumlarda FPGA'ya ya da karttaki bileşenlere zarar verebilir. Vivado bu yüzden üretimi DRC (Design Rule Check, tasarım kuralı denetimi) hatalarıyla durdurur; eksik I/O standardı ve eksik pin konumu ayrı ayrı hata olarak bildirilir. Kartsız çalışırken bitstream'e zaten ihtiyaç olmaz; saat kısıtı tanımlanmadan tamamlanan bir akış ise zamanlamanın tuttuğu anlamına gelmez, çünkü araç yolları karşılaştıracağı bir hedef süre bilmez.

> **Vivado sürüm notu:** Hoca derslerde Vivado 2016.1 kullanıyor. Vivado kurulursa, büyük olasılıkla çok daha yeni bir sürüm kullanılacak; menü yerleşimi ve bazı diyalogların görünümü farklı olacak. Vivado tarafındaki akış (Create Project → Add Sources → Run Synthesis → Run Implementation → Generate Bitstream) ve bu adımların adları büyük ölçüde aynı kaldı. MicroBlaze derslerindeki yazılım adımlarında ise Xilinx SDK'nin yerini 2019.2 sürümünden itibaren Vitis almıştır; donanım `.hdf` yerine `.xsa` dosyası olarak dışa aktarılır. Bu dersler izlenecekse Vitis de kurulmalıdır; güncel kurucularda ürün olarak Vitis seçildiğinde Vivado da birlikte kurulur (seçenek adları sürüme göre değişebilir). Ders 3'te kart listesinde Nexys4 DDR (yeni adıyla Nexys A7; birebir karşılığı Nexys A7-100T modelidir) bulunamazsa, güncel sürümlerde kart dosyaları Vivado'nun kart seçim ekranından yüklenebilir ya da Digilent'in board files paketi kendi yönergesine göre elle kurulabilir (eski sürümlerde paket Vivado'nun `data/boards/board_files` klasörüne kopyalanır).

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisine hazırlık olarak yazılmıştır; Ders 1, 3, 9 ve 10'daki anlatımlara dayanır. Serinin kodları github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ klasöründedir.*
