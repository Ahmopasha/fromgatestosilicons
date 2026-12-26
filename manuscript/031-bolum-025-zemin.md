# Bölüm 25 — Zemin

Bu bölümde yeni kod yazılmaz; ileriki bölümlerin kodundan yalnızca kısa parçalar örnek olarak anılır. Yine de atlanmamalıdır: 25.1 kodun neye dönüştüğünü, 25.3 kodun neye bağlandığını anlatır.

## 25.1 FPGA nedir

**Video:** https://www.youtube.com/watch?v=PstK7sQ3Tdk

### İşlemci ile fark

Bir işlemcinin içinde ALU, yazmaç dosyası, bellek arayüzü fiziksel olarak sabittir. Bu sabit donanım bir *instruction set* (buyruk kümesi) anlar. C kodu yazılır, derleyici buyruklara çevirir, donanım o buyruk akışını temelde sıralı bir modelle işler.

FPGA'da (*Field-Programmable Gate Array*, alanda programlanabilir kapı dizisi) mantığın kendisi sabit değildir. İçinde binlerce programlanabilir mantık bloğu ve aralarında programlanabilir bağlantılar (interconnect) vardır. FPGA "programlandığında" komut yüklenmez; **bloklar ve aralarındaki bağlantılar şekillendirilerek yeni bir donanım kurulur.**

Bu ayrım kitabın geri kalanının temeli. VHDL'de bir `architecture` gövdesindeki eşzamanlı deyimlerin neden sıralı komut olmadığı, neden hepsinin aynı anda çalıştığı buradan anlaşılır: yazılan şey bir program değil, bir devre tarifidir. Bir `process` gövdesindeki deyimler ise sıralı yorumlanır, ama onlar da bir devre tarif eder.

### Üç yapı taşı

| Yapı | Ne işe yarar | VHDL'de karşılığı |
|---|---|---|
| **LUT** (Look-Up Table) | Kombinasyonel mantık | `q <= a and b;`, `when/else`, kombinasyonel `process` |
| **Flip-Flop** | Veri tutma | `rising_edge(clk)` altında atanan sinyaller (tipik olarak bit başına bir FF) |
| **Slice** | LUT + FF paketi | — (fiziksel birim) |

Xilinx 7 serisinde bir slice'ta **6 girişli 4 LUT ve 8 flip-flop** bulunur.

LUT, adının söylediği gibi bir arama tablosudur: girişler bir adres gibi kullanılır, çıkış o adreste saklanan bittir; yani LUT'un içinde bir doğruluk tablosu saklanır. `q <= a and b;` yazıldığında FPGA'da ayrı bir AND kapısı kullanılmaz; fonksiyon, girişlere karşılık çıkışları tutan küçük bir tabloyla gerçeklenir (sentez aracı onu komşu mantıkla aynı LUT'ta birleştirebilir). Bölüm 28.1'de görülecek mux'ın üç ayrı yazımı aynı mantık fonksiyonunu, yani aynı doğruluk tablosunu tarif eder; bu yüzden sentezde aynı LUT içeriğine inmeleri beklenir.

Bölüm 28.2'deki `timer` sinyalinde durum şöyledir: `signal timer : integer range 0 to c_timer2seclim` bildiriminde `c_timer2seclim` sabiti 200_000_000'dir (`c_clkfreq*2`); bu aralık 28 bit gerektirir ve 28 flip-flop tutar (Yosys 0.33 ile doğrulandı, Bölüm 28.2). `range` yazılmazsa sentez araçları integer'ı genellikle 32 bit olarak ele alır; kullanılmayan bitler budanmazsa 4 flip-flop'a kadar kaynak boşa gidebilir. Aralık yazmanın nedeni budur.

### FPGA'nın üç avantajı

**Alanda programlanabilirlik.** Yeniden programlanabilir FPGA'larda ürün sahadayken bile içindeki donanım baştan şekillendirilebilir — uzaydaki bir uydunun devresi uzaktan güncellenebilir. ASIC'te (*Application-Specific Integrated Circuit*, uygulamaya özgü tümleşik devre) ise mantık üretim sırasında sabitlenir; çip üretildikten sonra devresi değiştirilemez.

**Paralellik.** İşlemcinin programlama modeli sıralıdır; paralelliği çekirdek ve yürütme birimi sayısıyla sınırlıdır. FPGA'da ayrı ayrı kurulan devreler fiziksel olarak aynı anda çalışır. Sinyal işleme, video, kriptografi gibi alanlarda iş yüküne özgü paralel işleme yolları (datapath) kurulabilmesi önemli bir kazanç sağlayabilir.

**Çevrim düzeyinde determinizm (cycle-by-cycle).** Senkron bir tasarımda bir işlemin kaç saat çevriminde tamamlanacağı tasarım aşamasında sabitlenebilir; araya bir işletim sistemi ya da yazılım kesmesi girmez (dış bellek erişimi gibi bir yanıtın beklendiği arayüzlerde toplam süre değişebilir). Bu öngörülebilirlik, sıkı zamanlama isteyen gerçek zamanlı sistemlerde FPGA'yı güçlü bir seçenek yapar.

---

## 25.2 Sektör ve kariyer

**Video:** https://www.youtube.com/watch?v=3kpfeeaU1zk

Bu alt bölüm teknik içerik taşımaz; hocanın sektöre ve iş piyasasına ilişkin değerlendirmelerini aktarır. Hocanın değerlendirmesine göre **Türkiye'deki FPGA işlerinin %90-95'i savunma sanayisinde**; dünyada tablo daha dengeli — telekom, veri merkezleri ve otomotiv ciddi paya sahip. Yine hocaya göre yurt dışında ABD, İngiltere, Hollanda ve Almanya öne çıkıyor; Asya'da yerel insan kaynağı bol olduğundan dışarıdan iş bulmak zor.

Pratik bir uyarısı da var: ilanlar her zaman "FPGA Tasarımcısı" demez. "Elektronik Devre Tasarımcısı" başlıklı bir ilanın yetkinlik listesinde VHDL/FPGA çıkabilir.

*(Ders Aralık 2020 tarihlidir; bu değerlendirmeler eskimiş olabilir.)*

---

## 25.3 Kartı tanımak ve doküman okumak

**Video:** https://www.youtube.com/watch?v=90mfBvlKiEU

Bu ders bir donanım tanıtımından çok bir **doküman okuma dersi** olarak değerlidir. Ders, Digilent Nexys 4 DDR kartı (yeni adıyla Nexys A7-100T; Xilinx Artix-7 XC7A100T FPGA'sı) üzerinden ilerler. Kartın Reference Manual'ı ve şematiği (Schematic), kodu ilgilendiren donanım bilgilerinin kaynağıdır: saat frekansı ve yapılandırma yolları Reference Manual'dan okunur; bir sinyalin hangi FPGA pinine bağlandığı şematikte ilgili hat izlenerek bulunur. Aşağıdaki üç madde bu belgelerden çıkar.

### Kodu ilgilendiren üç şey

**100 MHz kristal osilatör.** Bölüm 28.2'deki `c_clkfreq := 100_000_000` sabitinin kaynağı, bu kartta saat sinyalini üreten 100 MHz'lik osilatördür. Saat periyodu 10 ns.

**Yapılandırma (configuration) modları.** Bu karttaki FPGA gibi SRAM tabanlı FPGA'lar enerji kesilince yapılandırmasını kaybeder (flash ya da antifuse tabanlı aileler bu açıdan farklıdır). Bu kartta FPGA'ya yapılandırma dosyasını (bitstream) yüklemenin dört yolu vardır: JTAG (karttaki USB-JTAG bağlantısı üzerinden; bitstream doğrudan FPGA'ya yüklenir, enerji kesilince kaybolur; geliştirmede bu kullanılır), Quad-SPI Flash (bitstream kalıcı bellekte saklanır; kart uygun yapılandırma modunda açıldığında oradan yüklenir), USB bellek (kartın USB host bağlantısına takılır) ve microSD kart; son ikisinde de bitstream kalıcı ortamdaki dosyadan açılışta yüklenir. Quad-SPI Flash'tan yapılandırma Bölüm 35.5'te işlenir.

**7 parçalı göstergede tarama (multiplexing).** Bu kartta göstergenin 8 hanesi segment hatlarını ortak kullanır; her hanenin yalnızca kendi etkinleştirme hattı vardır. Bu yüzden aynı anda farklı hanelerde farklı rakamlar gösterilemez. Çözüm: haneleri sırayla, her birini milisaniye düzeyinde bir süre yakmak; bütün hanelerin taranması yeterince hızlı yinelendiğinde göz hepsini sürekli yanıyor sanır. Bölüm 29'un mimarisi tamamen bu kısıtın üstüne kurulu.

### Hocanın kariyer tavsiyesi

Hoca, "FPGA kodluyorum" diyen birinin en az bir kez elektronik kart tasarlayıp (Altium, Proteus vb.) ürettirmiş olmasını şiddetle tavsiye ediyor. Gerekçesi somut: profesyonel projelerde çoğu zaman hazır bir geliştirme kartı değil, firmanın özel ürettiği kart kullanılır. Kod yazılırken çipin hangi bacağının nereye, hangi dirençle, hangi voltaj seviyesinde bağlandığının şematikten okunması gerekir.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 1, 2 ve 8'ine dayanır. Bu derslerde kod yoktur.*
