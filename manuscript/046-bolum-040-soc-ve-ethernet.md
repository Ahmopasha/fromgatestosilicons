# Bölüm 40 — SoC ve Ethernet

⚠ **Bu bölümün tamamı senin kurulumunda kapalı.** MicroBlaze kapalı kaynak bir Xilinx IP'si, Vitis/SDK ayrı bir araç, Ethernet fiziksel kart gerektiriyor. Tek satır GHDL komutu yok.

Yine de yazıyorum, çünkü Ders 33'ün mülakat soru bankasında **System-on-Chip** diye bir kategori var ve ilk sorusu doğrudan AXI. Bu dersleri yapamayacaksın ama kavramlarını bilmen isteniyor.

Kısa tutuyorum. Kod açıklaması veya alıştırma koymuyorum — koyarsam sahte bir derinlik olur.

## 40.1 MicroBlaze SoC donanımı

**Video:** https://www.youtube.com/watch?v=cuLbHRAvKfk

Vivado'nun IP Integrator arayüzünde, **tek satır VHDL yazmadan**, sürükle-bırak ile bir bilgisayar kuruluyor: MicroBlaze işlemci, AXI Interconnect, AXI GPIO, AXI UART Lite, AXI Timer, AXI Interrupt Controller, ve DDR2 için MIG (Memory Interface Generator).

Serinin 40 dersi boyunca kod yazıldı; burada hiç yazılmıyor. Hazır blokları AXI veriyoluna bağlamak yeterli.

**Üç uyarı:**

MicroBlaze ve DDR2 kontrolcüsü eklenince tasarım 10.000 LUT sınırını aşıyor ve sentez **saatler** sürebiliyor. Hocanın tavsiyesi: her basit iş için işlemci koyma, sadece gerçekten karmaşık haberleşme veya yazılım algoritması gerekiyorsa.

Ethernet Lite IP'si Vivado 2018 ve sonrasında sorun çıkarabiliyor; hoca bu tasarımı 2016.1'de yapmış. Eski IP kullanırken sürüm uyumuna dikkat.

Xilinx IP'leri varsayılan olarak **active low** reset ile çalışıyor. Clocking Wizard'da reset'i "Active High" bırakırsan sistem hiç ayağa kalkmaz.

## 40.2 Tcl ile proje paylaşma

**Video:** https://www.youtube.com/watch?v=eZ7fzeEhBFA

Vivado projeleri gigabaytlarca yer kaplıyor. Zip'leyip göndermek profesyonel değil — hem büyük, hem Git gibi versiyon kontrol sistemleri zip içeriğini takip edemiyor.

Doğru yöntem: `write_bd_tcl` ve `write_project_tcl` komutlarıyla projeyi birkaç kilobaytlık Tcl script'ine çevirmek. Karşı taraf `source script.tcl` diyor ve proje saniyeler içinde yeniden inşa ediliyor.

**Tuzak:** Vivado'nun ürettiği ham Tcl dosyası mutlak dosya yolları içeriyor (`C:\User\Desktop\...`). Başka bilgisayarda çalışması için bunları göreli yola (`../src/`) elle çevirmen gerekiyor. Ders 45'teki testbench'in Windows yollarıyla aynı problem — kod paylaşmanın klasik derdi.

**Kariyer notu:** hoca yurt dışı ASIC/FPGA ilanlarında VHDL kadar **Tcl scripting** de arandığını söylüyor. Büyük şirketlerde sentez ve implementation süreçleri GUI'den değil, arka planda çalışan Tcl kodlarıyla otomatikleştiriliyor.

Bu, Vivado kursan bile öğrenmeye değer tek şey olabilir.

## 40.3 C ile kesme

**Video:** Ders 43: https://www.youtube.com/watch?v=xu-6MjIfvKA — Ders 44: https://www.youtube.com/watch?v=iAO8SgvMOEM

41. derste kurulan donanıma Xilinx SDK ile C kodu yazılıyor. 43'te AXI GPIO (switch ve LED), 44'te AXI UART Lite.

Ana fikir: işlemciyi sürekli sorgulama (**polling**) ile yormak yerine, olay olduğunda işlemciyi uyandıran **kesme** mimarisi kurmak.

**Dört bilgi mülakatlık:**

**Interrupt handler kısa olmalı.** Handler içine uzun işlem koyma. Handler sadece bir bayrak kaldırsın, asıl iş `main`'deki `while(1)` döngüsünde yapılsın. Gömülü yazılımın temel kuralı.

**Donanım ve yazılım ayarı aynı olmalı.** Vivado tarafında Interrupt Controller "rising edge" ayarlandıysa, C tarafında varsayılan "level sensitive" gelir. Değiştirmezsen kesme sürekli tetiklenir ve sistem kilitlenir.

**`xparameters.h`.** IP'lerin bellek adreslerini ezberlemek imkânsız; SDK donanıma bakıp bu başlık dosyasını üretiyor, adreslere oradan erişiliyor.

**Baud rate hikâyesi.** Hoca 44'te terminali 9600'e ayarlıyor ama bozuk karakter geliyor. Sebep: Vivado'da UART IP'sini eklerken varsayılan 115200'ü değiştirmeyi unutmuş. Ders 16'da anlattığım "iki taraf aynı hızda olmalı" kuralının canlı ispatı — bu sefer bir tarafı donanım, öteki yazılım.

## 40.4 Ethernet

**Video:** https://www.youtube.com/watch?v=t7YFvvPPTGE
**Dosya:** `ders47/` — Xilinx IP dokümanları

**Bu ders aslında kapalı değil.** Slayt ve şematik üzerinden ağ teorisi anlatılıyor; kod yok, kart gösterimi yok. Baştan sona izleyip anlayabilirsin, kaçıracağın hiçbir şey yok. Haritada ◆ (teori) işaretiyle duruyor.

### PHY ve MAC ayrımı

En çok karıştırılan iki kavram:

**MAC** (Media Access Control) — veriyi paketleyen, içine MAC adresini ve hata denetim kodunu (FCS/CRC) koyan **dijital** yapı. FPGA'in içinde, AXI Ethernet Lite IP'si bu işi yapıyor.

**PHY** (Physical Layer) — dijital sinyalleri analog voltajlara çeviren, gürültüden koruyan ve kabloyu süren **fiziksel, harici entegre.** Nexys4'te karta lehimli.

İkisi RMII veya MII gibi özel bir arayüzle konuşuyor. Hoca kartın şematiğini açıp RJ-45 soketinden PHY çipine, oradan RMII pinleriyle FPGA'e giden yolu gösteriyor.

### 64 bayt kuralı

Ethernet çerçevesinin toplam boyutu en az **64 bayt** olmak zorunda. Gönderdiğin veri 2 bayt olsa bile. Kısa kalan paket yolda "runt frame" sayılıp atılıyor; boşluk **padding** ile sıfırlarla dolduruluyor.

### İşlemcisiz Ethernet olmuyor

Hocanın net görüşü: sadece VHDL yazarak TCP/IP protokolünü FPGA'de kurmak aylar hatta yıllar alır. Yegâne makul çözüm MicroBlaze gibi bir işlemci koyup üstüne ücretsiz **lwIP** (Lightweight IP) C kütüphanesini gömmek.

Ders 40'ta "FPGA'e neden işlemci koyulur" sorusuna verilen üç cevaptan biri buydu — kütüphane erişimi. Ethernet o cevabın en somut örneği.

## 40.5 lwIP TCP/IP

**Video:** https://www.youtube.com/watch?v=e3lNaEyLPeI

Serinin son teknik dersi. MicroBlaze üstünde lwIP ile PC ve FPGA arasında TCP/IP echo server kuruluyor. 47. dersteki teorinin uygulaması.

Tamamen kapalı: MicroBlaze + Vitis + kart + ağ bağlantısı.

*(Not: bu dersin video özeti elimizde yok, yukarıdaki bilgi Ders 47'nin kapanışındaki tarifden çıkarıldı.)*

---
