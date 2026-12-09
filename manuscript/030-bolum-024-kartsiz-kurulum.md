# Bölüm 24 — Kartsız kurulum

## 24.1 Ne kuracaksın

Vivado kurmama kararı verdin, o yüzden kurulum kısa:

```bash
sudo apt install ghdl gtkwave      # Debian / Ubuntu
```

Toplam birkaç yüz MB, dakikalar içinde biter. Bu kitaptaki bütün komutlar GHDL 4.1 ile gerçekten çalıştırılıp doğrulandı.

**GHDL neyi yapar:** VHDL kodunu analiz eder, elaborate eder, simüle eder, dalga formu üretir. `assert` ifadelerini işletir. Bu, 26 dersin tamamını kapsıyor — serideki kod yazma, testbench ve doğrulama işinin hepsi.

**GHDL neyi yapmaz:** Sentez yapmaz. Yani "bu kod kaç LUT harcıyor", "maksimum frekansım ne", "timing tutuyor mu" sorularının cevabını **hiçbir şekilde** göremezsin. Bunlar Vivado'nun işi ve açık kaynak dünyada Artix-7 için pratik bir karşılığı yok.

Bunun bedeli belli derslerde ödenecek. Aşağıdaki haritada işaretledim; şimdiden bilmen gereken şu: **Ders 34, 35, 38 ve 39'un kodu GHDL'de sorunsuz simüle olur ama asıl konusu olan timing raporunu göremezsin.** O dersler "bak, araç timing hatası verdi, şimdi boru hattı ekleyip tekrar bakalım" üzerine kurulu. Kodu anlarsın, gösterilen sonucu göremezsin. Ders 40–44 (MicroBlaze) ise tamamen kapalı — MicroBlaze kapalı kaynak bir Xilinx IP'si, açık kaynak bir muadili yok.

Fikrini değiştirirsen Vivado ML Edition Standard ücretsiz; maliyeti 60+ GB disk ve saatlerce kurulum. İndirirken cihaz ailesinden sadece Artix-7'yi seçmen yeterli.

## 24.2 Yazdığın kod neye dönüşüyor?

Bu kitabın geri kalanını anlamlı kılan üç kelime. Hoca Ders 1'de anlatıyor, kod yazmadan önce oturması gerekiyor.

**LUT (Look-Up Table)** — Kombinasyonel mantığın gerçekleştiği yer. `s4 <= a and b;` yazdığında bir AND kapısı üretilmiyor; girişlere karşılık çıkışları tutan küçük bir doğruluk tablosu dolduruluyor. FPGA'de "kapı" yok, tablo var.

**Flip-Flop** — Veri tutan eleman. `process (clk)` içinde `rising_edge(clk)` altında bir sinyale atama yaptığın her yerde bir flip-flop doğuyor.

**Slice** — LUT ve flip-flop'ların paketlendiği fiziksel birim. Xilinx 7 serisinde bir slice'ta 4 LUT ve 8 flip-flop bulunuyor. Vivado'nun sentez raporunda "kaç slice kullandın" derken kastettiği bu.

Aradaki köprü şu: **kombinasyonel kod LUT'a, ardışıl kod flip-flop'a dönüşür.** Ders 9'daki mux'ın üç yazımı da aynı LUT'u üretiyor; Ders 10'daki 28 bitlik `timer` sinyali 28 flip-flop demek. Sentez raporuna baktığında bu iki sayının neden o kadar olduğunu kestirebiliyorsan kodu gerçekten okuyorsun demektir.

Bir de FPGA'in işlemciden farkını buraya sabitle: işlemcide sabit bir donanım vardır ve sen ona sırayla buyruk verirsin. FPGA'de işlemcideki gibi sabitlenmiş bir veri yolu yoktur; sen donanımı kuruyorsun ve kurduğun her şey **aynı anda** çalışıyor. VHDL'de `begin` ile `end` arasındaki satırların sıralı komut olmamasının sebebi bu.

## 24.3 `.xdc` dosyaları ne olacak?

Neredeyse her ders klasöründe bir `Nexys-4-DDR-Master.xdc` var. Bu **kısıt** dosyası: hangi sinyalin fiziksel olarak hangi FPGA bacağına bağlanacağını ve hangi voltaj standardında çalışacağını söyler. Kartın yoksa simülasyon için tamamen gereksiz — testbench sinyalleri doğrudan sürüyor. Sadece sentez/implementation adımında lazım.

Hoca Ders 3'te bu dosyanın gerekliliğini kasten hata alarak gösteriyor: XDC olmadan Generate Bitstream çalıştırınca **"Unspecified I/O Standard"** hatası geliyor. Sebep şu: sentez ve implementation XDC olmadan sorunsuz tamamlanır, çünkü mantığı kurmak için pin bilgisi gerekmez. Ama bitstream fiziksel bir çipe yüklenecek bir dosyadır ve hangi bacağın ne olduğunu bilmeden üretilemez. Yani **XDC'siz sentez yapabilirsin, bitstream üretemezsin.** Kartsız çalışırken zaten bitstream'e ihtiyacın olmayacak.

> **Vivado sürüm notu:** Hoca derslerde Vivado 2016.1 kullanıyor. Sen çok daha yeni bir sürüm kuracaksın; menü yerleşimi ve bazı diyalogların görünümü farklı olacak. Akış (Create Project → Add Sources → Run Synthesis → Run Implementation → Generate Bitstream) aynı kaldı, isimler de aynı. Ders 3'te kart listesinde Nexys4 DDR'ı bulamazsan Digilent'in board files paketini indirip Vivado'nun `data/boards/board_files` klasörüne kopyalaman gerekiyor — bu adım hâlâ geçerli.

---
