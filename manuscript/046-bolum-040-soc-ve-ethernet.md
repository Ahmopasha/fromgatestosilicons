# Bölüm 40 — SoC ve Ethernet

**Kapsam notu.** Bu bölüm, serinin MicroBlaze, Xilinx SDK ve Ethernet derslerini kavram düzeyinde özetler. Bu dersler kapalı kaynak MicroBlaze IP'sini, Vivado ile SDK/Vitis'i (derslerde Vivado 2016.1 ile birlikte kullanılan Xilinx SDK, 2019.2 sürümünden itibaren yerini Vitis'e bırakmıştır) ve fiziksel bir kartı (derslerde Digilent Nexys 4 DDR) gerektirir. Bölümde ayrıntılı kod açıklaması ve alıştırma yoktur; koda yalnızca kavramları örneklemek için değinilir.

Konular, Bölüm 37.2'deki (Ders 33) mülakat soru bankasının **System-on-Chip** kategorisiyle ilişkilidir; bu kategorinin ilk sorusu doğrudan AXI'dir.

## 40.1 MicroBlaze SoC donanımı

**Video:** Ders 41: https://www.youtube.com/watch?v=gMsl-HLbNjs

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders41/` — Xilinx IP belgeleri (pg079-axi-timer, pg099-axi-intc, pg115-mdm, pg135-axi-ethernetlite, pg142-axi-uartlite, pg144-axi-gpio, pg146-mii-to-rmii, ug586_7Series_MIS)

Vivado'nun IP Integrator arayüzünde, **tek satır VHDL yazmadan**, sürükle-bırak ile bir bilgisayar kuruluyor: MicroBlaze işlemci, AXI Interconnect, AXI GPIO, AXI UART Lite, AXI Timer, AXI Interrupt Controller, saat üretimi için Clocking Wizard, Processor System Reset, DDR2 için MIG (Memory Interface Generator), AXI Ethernet Lite ve MII–RMII dönüştürücü (bkz. 40.4). AXI (Advanced eXtensible Interface), ARM'ın AMBA belirtim ailesinden, yonga içindeki bloklar (işlemci, bellek denetleyicisi, çevre birimleri) arasında kullanılan bir arayüz protokolüdür. Her AXI bağlantısı, bir yönetici (master) ile bir yönetilen (slave) taraf arasında noktadan noktaya kurulur; belirtimin güncel sürümleri bu taraflara Manager ve Subordinate der.

Önceki derslerde VHDL kodu yazıldı; burada blok tasarım arayüzü kullanılıyor. Çevre birimleri ve bellek denetleyicisi AXI arayüzleriyle AXI Interconnect üzerinden işlemciye bağlanır; saat, reset, kesme ve MII–RMII bağlantıları ile dış pinlerin kısıtları da tanımlanır.

**Üç uyarı:**

MicroBlaze ve DDR2 denetleyicisi (MIG) eklenince tasarım belirgin biçimde büyür ve sentez/implementation süresi, kullanılan bilgisayara bağlı olarak ciddi ölçüde uzar. Derste hoca, tasarımın 10.000 LUT düzeyine çıktığını ve sentezin **saatler** sürebildiğini söylüyor. Hocanın tavsiyesi: işlemci her basit iş için değil, yalnızca gerçekten karmaşık bir haberleşme protokolü ya da yazılım algoritması gerektiğinde kullanılmalıdır.

Derste tasarım Vivado 2016.1 ile yapılmıştır; sonraki sürümlerde IP sürümleri ve ayarları farklı olabilir. Depodaki blok tasarım betiği (script, `ublaze.tcl`) çalıştırıldığı Vivado sürümünü denetler; 2016.1 dışındaki bir sürümde hata iletisi verip tasarımı kurmadan durur (bkz. 40.2).

AXI arayüzlerinin reset sinyali (ARESETn), AMBA AXI belirtimi gereği **etkin düşüktür**; ancak bir IP'nin her reset girişi böyle değildir: Clocking Wizard'ın reset girişi varsayılan olarak etkin yüksektir (MicroBlaze'in Reset girişi de etkin yüksektir; bu giriş Processor System Reset IP'si üzerinden sürülür). Bu yüzden reset kaynağının kutupluluğu, bağlandığı her reset girişiyle eşleştirilmelidir. Karttaki etkin düşük reset düğmesi (Nexys 4 DDR'de CPU_RESETN) Clocking Wizard'a bağlanıp reset türü "Active Low" yapılmazsa, düğmeye basılmadığı sürece giriş '1' olduğundan saat üreteci reset'te kalır; saat üretilmez ve sistem başlamaz.

## 40.2 Tcl ile proje paylaşma

**Video:** Ders 42: https://www.youtube.com/watch?v=86xKgap83ac

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders42/` — `build.tcl`, `ublaze.tcl`, `board.prj`, `constr.xdc`

Vivado projeleri yüzlerce megabayttan gigabaytlara kadar yer kaplayabiliyor. Projeyi sıkıştırıp (.zip) göndermek iyi bir yöntem değil: arşiv büyüktür ve Git gibi sürüm denetim sistemleri zip'i tek bir ikili dosya olarak saklar; içindeki dosyalarda neyin değiştiğini gösteremez.

Sürüm denetim sistemiyle izlenmeye uygun yöntem, projeyi iki küçük Tcl betiğine çevirmektir: `write_project_tcl` proje yapısını (derste `build.tcl`), `write_bd_tcl` blok tasarımı (`ublaze.tcl`) üretir. HDL, kısıt (.xdc), IP ayar dosyaları (ör. MIG için `board.prj`) ve C kaynak dosyaları betiklerle birlikte (ör. aynı Git deposunda) paylaşılır. Vivado Tcl konsolunda `source build.tcl` çalıştırıldığında proje yeniden kurulur (depodaki `build.tcl`, blok tasarımı kurmak için `ublaze.tcl`'yi çağırır); sentez ve implementation ardından yeniden çalıştırılır. Betikler kart tanımını kullandığından Vivado'da Digilent'in Nexys 4 DDR kart dosyalarının (board files) kurulu olması gerekir. `write_bd_tcl` çıktısı, üretildiği Vivado sürümünde çalıştırılmalıdır.

**Tuzak:** `write_project_tcl` kaynak dosya yollarını betikteki `origin_dir` değişkenine göre göreli yazar (`-paths_relative_to` seçeneğiyle referans dizini seçilebilir); ancak proje klasörü dışından eklenmiş dosyalar üretilen betikte mutlak yolla yer alabilir. Betikteki `origin_dir` varsayılan olarak Vivado'nun çalışma dizinini gösterir; bu yüzden betik, Tcl konsolunda önce `cd` ile bulunduğu klasöre geçilerek `source build.tcl` ile ya da komut satırından `vivado -source <yol>/build.tcl -tclargs --origin_dir <yol>` ile çalıştırılır (`<yol>`, betiğin ve yanındaki dosyaların bulunduğu klasördür). Proje, Vivado'nun çalışma dizini altındaki `./ders42` klasöründe oluşturulur. Üretilen betiğin başındaki yorumlarda özgün projenin mutlak yolları kalabilir; paylaşmadan önce bunlar ve proje klasörü dışında kalan kaynakların konumu gözden geçirilmeli, bu kaynaklar betikle birlikte bir klasöre konup yolları göreli yapılmalıdır (depodaki `build.tcl`, `board.prj`, `ublaze.tcl` ve `constr.xdc` dosyalarını `$origin_dir`'e göre göreli okur; başındaki yorumlarda ise özgün projenin mutlak yolları durmaktadır). Bölüm 30'daki (Ders 45) testbench'te görülen Windows yolu bağımlılığı da aynı türden bir sorundur.

**Kariyer notu:** Hoca yurt dışı ASIC/FPGA ilanlarında VHDL kadar **Tcl betik yazımı** da arandığını söylüyor. Sentez ve implementation adımları, özellikle büyük ekiplerde, GUI yerine sıklıkla Tcl betikleriyle otomatikleştirilir. Tcl, birçok FPGA ve ASIC aracının ortak betik dilidir; komutlar ise araca özgüdür.

## 40.3 C ile kesme

**Video:** Ders 43: https://www.youtube.com/watch?v=IMkRTfxfJZI — Ders 44: https://www.youtube.com/watch?v=wZGdh3nVYqI

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders43/` ve `ders44/` — `helloworld.c`

40.1'de kurulan donanıma SDK ile C kodu yazılıyor. İlk derste AXI GPIO (switch ve LED), ikincisinde AXI UART Lite.

Ana fikir, çevre birimini sürekli sorgulamak (**polling**) yerine, olay olduğunda işlemcinin o anki akışını kesip ilgili işleyiciye (handler) geçmesini sağlayan **kesme** mimarisini kurmaktır.

**Mülakatlık dört bilgi:**

**Interrupt handler kısa olmalı.** Handler içine uzun işlem konmamalı. Handler kesmeyi kaynağında temizler (bkz. sonraki madde) ve uzun işi kendisi yapmak yerine bir bayrağı 1 yapar (set eder); asıl iş `main`'deki `while(1)` döngüsünde yapılır: döngü bayrağı 1 gördüğünde önce bayrağı 0 yapar, sonra işi yapar; böylece iş sürerken gelen yeni bir kesmenin bayrağı silinmez. Bu, gömülü yazılımda yaygın ve önerilen bir yaklaşımdır.

**Kesme türü ayarı ve kesmenin temizlenmesi.** Kenar tetiklemeli bir kesme, sinyalin etkin kenarında (yapılandırmaya göre yükselen ya da düşen kenarda) bir kez algılanır; seviye tetiklemeli bir kesme ise sinyal etkin seviyede kaldığı sürece istekte bulunmayı sürdürür. Kesme kaynağının çıkış türü ile kesme denetleyicisindeki giriş ayarı birbiriyle uyumlu olmalıdır. AXI Interrupt Controller'da bu ayar, Vivado'da belirlenen bir donanım parametresidir ve yazılımdan değiştirilmez.

Derste kullanılan blok tasarımında AXI Interrupt Controller'ın tüm girişleri kenar duyarlı ayarlanmıştır; C tarafında `XIntc_Initialize`, `XIntc_Connect`, `XIntc_Enable` ve `XIntc_Start` çağrıları kullanılır, tetikleme türünü değiştiren ayrı bir çağrı yoktur. AXI GPIO'nun kesme çıkışı seviye türündedir: kaynağında temizlenene kadar yüksek kalır. Dersteki kenar duyarlı ayar bu kaynakla birebir eşleşmez; yine de handler her kesmede kaynağı temizlediği için çıkış düşer, sonraki olayda yeni bir yükselen kenar oluşur; bu nedenle tasarımın, koda ve donanım ayarlarına göre, çalışması beklenir.

Seviye duyarlı ayarda kaynağında (ör. AXI GPIO kesme durum yazmacında) temizlenmeyen kesme, handler'dan çıkılır çıkılmaz yeniden tetiklenir ve sistem kilitlenmiş gibi görünür. Dersteki gibi kenar duyarlı ayarda ise kesme kaynağında temizlenmezse çıkış yüksek kalır; yeni kenar oluşmadığı için sonraki kesmeler kaçırılır. Her iki durumda da kesme kaynağında temizlenmelidir; dersteki GPIO handler'ı bunu `XGpio_InterruptClear` ile yapar.

**`xparameters.h`.** IP'lerin taban adresleri Vivado'da (Address Editor) atanır ve tasarım değiştikçe değişebilir; bu yüzden koda elle yazılmaz. SDK, Vivado'dan dışa aktarılan donanım tanımından bu başlık dosyasını üretir; adresler ve aygıt kimlikleri oradaki makrolarla kullanılır.

**Baud rate hikâyesi.** Derste Vivado'daki UART IP'sinin baud hızı ile terminalin baud hızı farklı olduğu için terminale bozuk karakterler geliyor. AXI UART Lite'ın baud hızı donanımda IP parametresi (`C_BAUDRATE`) olarak sabittir ve yazılımdan değiştirilemez. Bölüm 31'de (Ders 16) anlatılan "iki taraf aynı hızda olmalı" kuralının canlı bir örneğidir: bu kez FPGA tarafında hız donanımda sabittir, PC tarafında ise terminal yazılımından ayarlanır.

## 40.4 Ethernet

**Video:** Ders 47: https://www.youtube.com/watch?v=fFjHhVNQc-0

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders47/` — `Ders47-Microblaze Ethernet Uygulaması - Ethernet Nedir.pptx`, `LAN8720a.pdf`, `pg135-axi-ethernetlite.pdf`, `pg146-mii-to-rmii.pdf`

Ders, ağ teorisini slayt ve şematik üzerinden anlatır; kod ve kart gösterimi yoktur.

### PHY ve MAC ayrımı

Sık karıştırılan iki kavram:

**MAC** (Media Access Control) — veriyi paketleyen, içine MAC adresini ve hata denetim kodunu (FCS/CRC) koyan, alım yönünde de gelen çerçevenin adresini ve FCS'sini denetleyen **dijital** yapı. Bu sistemde MAC işlevini AXI Ethernet Lite IP'si, onu süren yazılımla (sürücü ve açık kaynaklı TCP/IP kütüphanesi lwIP; bkz. 40.4'ün sonu ve 40.5) birlikte üstlenir: çerçevenin adres ve tür alanlarını yazılım hazırlar; Ethernet Lite çekirdeği ise önsözü (preamble), çerçeve başlangıç sınırlayıcısını (SFD, Start Frame Delimiter) ve FCS'yi ekleyip çerçeveyi PHY'ye gönderir.

**PHY** (Physical Layer) — MAC'ten gelen dijital veriyi hat kodlamasıyla kabloda iletilecek sinyallere çevirip kabloyu süren, alım yönünde de kablodaki sinyali yeniden dijital veriye çeviren fiziksel katman alıcı-vericisi. Nexys 4 DDR'de bu, karta lehimli ayrı bir entegredir.

İkisi MII (Media Independent Interface) ya da RMII (Reduced MII) gibi standart bir arayüzle konuşuyor. AXI Ethernet Lite MII sunduğu için Nexys 4 DDR'deki RMII bağlantılı PHY'ye (LAN8720A) MII–RMII dönüştürücü IP'si (`mii_to_rmii`) üzerinden bağlanır. Hoca kartın şematiğini açıp RJ-45 soketinden PHY çipine, oradan RMII pinleriyle FPGA'ya giden yolu gösteriyor.

### 64 bayt kuralı

IEEE 802.3'e göre bir Ethernet çerçevesi, hedef adresten FCS'ye kadar en az **64 bayt** olmak zorundadır (önsöz ve SFD bu hesaba dahil değildir). 14 bayt başlık ve 4 bayt FCS düşülünce veri alanı en az 46 bayttır (IEEE 802.1Q VLAN etiketi taşımayan temel çerçevede). Çerçevenin veri alanına konan veri 2 bayt ise gönderen, kalan 44 baytı dolguyla (**padding**), genellikle sıfırlarla doldurur; dolgunun MAC çekirdeğinde mi yazılımda mı yapıldığı kullanılan çekirdeğe bağlıdır (PG135'e göre AXI Ethernet Lite gönderimde dolguyu kendisi ekler). TCP/IP ile gönderilen veride IP ve TCP başlıkları da bu veri alanının içindedir. 64 baytın altında kalan çerçeveler alıcıda "runt frame" sayılıp atılır.

### Ethernet için neden işlemci kullanılıyor

Hocanın görüşüne göre genel amaçlı TCP/IP yığınını yalnızca VHDL ile yazmak aylar sürebilecek, çok emek isteyen bir iştir. Ham Ethernet çerçeveleri ya da UDP gibi basit protokoller işlemcisiz de gerçeklenebilir, TCP/IP için de donanım (HDL) çekirdekleri bulunur; derste izlenen ve yaygın olan yol ise MicroBlaze gibi bir işlemci üzerinde açık kaynaklı **lwIP** (Lightweight IP) kütüphanesini çalıştırmaktır.

Bölüm 39'da (Ders 40) "FPGA'ya neden işlemci konur" sorusuna verilen üç cevaptan biri buydu — kütüphane erişimi. Ethernet bu cevabın somut bir örneğidir.

## 40.5 lwIP TCP/IP

**Video:** Ders 48: https://www.youtube.com/watch?v=L0SA3FzKYQ8

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders48/` — `echo.c`, `main.c`, `lwip141_v1_4.pdf`, `rawapi.txt`, `xapp1026.pdf`

Serinin son teknik dersi olan bu ders, 40.4'teki teorinin uygulamasıdır: MicroBlaze üstünde lwIP ile PC ve FPGA arasında bir TCP/IP echo sunucusu kurulur. Echo sunucusu, kendisine gelen TCP verisini gönderene aynen geri yollayan ve uçtan uca bağlantıyı sınamaya yarayan basit bir uygulamadır. Derste lwIP'nin raw (geri çağırma tabanlı) API'si kullanılır: bağlantı dinlenip kabul edilir, alınan veri geri yazılır. Raw API işletim sistemi istemez; socket API'si ister, bu yüzden derste seçilmez. Proje, Xilinx SDK'nin hazır "lwIP Echo Server" şablonundan oluşturulur. Koda göre sunucu TCP port 7'yi dinler; `echo.c`'deki karşılama metni port 6001'den söz etse de koddaki `unsigned port = 7;` satırı geçerlidir ve bağlantı port 7'ye kurulmalıdır. Koda göre DHCP kapalıysa kart 192.168.1.10 sabit adresini (alt ağ maskesi 255.255.255.0) kullanır. DHCP etkinse önce ağdaki DHCP sunucusundan adres istenir; yanıt gelmezse (ör. kart doğrudan PC'ye bağlıysa) aynı sabit adres atanır. Kart sabit adresle çalışıyorsa PC de aynı alt ağda (192.168.1.x), 192.168.1.10'dan farklı bir adrese ayarlanmalıdır.

Derste bağlantı PC'den Tera Term ile, TCP üzerinden kurulur. Hoca önce şablonun `recv_callback` fonksiyonunu değiştirir: kart, gelen her pakete aynı veriyi değil, 0'dan 9'a kadar artıp başa dönen bir rakam ve satır sonu göndererek yanıt verir. Böylece yanıtın gerçekten kartta üretildiği görülür. Ardından bu bölüm yorum satırına alınır ve sunucu echo davranışına döndürülür; depodaki `echo.c` bu son hâldir, sayaç kodu içinde yorum olarak durur.

Bellek de tasarımı belirler. Hoca programın yaklaşık 750 KB yer istediğini söyler; karttaki XC7A100T'nin blok RAM'lerinin tamamı 4.860 Kb, yani yaklaşık 607 KB'dir. Program bu yüzden blok RAM'e sığmaz, kartın DDR2 belleğinde çalıştırılır.

Uygulama MicroBlaze, SDK/Vitis, fiziksel kart ve ağ bağlantısı gerektirir. Dersteki kod Xilinx SDK ve lwIP 1.4.1 kütüphanesiyle hazırlanmıştır; Vitis'te ve kütüphanenin yeni sürümlerinde uyarlama gerekebilir.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 41–44, 47 ve 48'ine dayanır. Dosyalar github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders41–ders44, ders47 ve ders48 klasörlerindedir.*
