# Bu kitabın bilinen boşlukları

Dürüstlük gereği bunların da yazılması gerekiyor.

**Kaynak boşlukları.** Kısım II'de iki dersin (27.1'deki hiyerarşik
toplayıcı ve 40.5'teki lwIP TCP/IP) video özeti elde edilemedi; bu iki alt
bölüm yalnızca depo kodu okunarak yazıldı, hocanın sözlü vurguları eksik
olabilir. Kısım III'teki tek
çevrimli, çok çevrimli ve boru hatlı işlemciler için depoda kod yoktur; bu
bölümler slayt ve videoya dayanır, tasarım çizim ve denetim düzeyinde
anlatılır.

**Donanım gerektirenler.** Bu kitabın yazıldığı ortamda hiçbir fiziksel
kart yoktu. Kısım IV'teki süre ölçümleri, ILA dalga formları ve kart
üstü çalıştırma gösterimleri yalnızca videoya dayanıyor. Kısım IV için tam
liste Bölüm 92.4'te. Kısım II'nin Vivado, SDK ve kart gerektiren dersleri
de çalıştırılmadı (Bölüm 24 ve 40). Kart gerektirmeyen VHDL kodları da
çalıştırılmadı: GHDL kullanılmadığı için Kısım II ve IV'teki VHDL kodları
ile Ek D'deki tasarımların sonuçları koda göre beklenen sonuçlardır,
simülasyon çıktısı değildir.

**Video eşlemesi olmayan bölümler.** 112 bölümün 4'ünde video eşlemesi yok: Bölüm 1,
2, 73 ve 92. Bunlar kitabın kendi eklediği giriş, kapanış ve yöntem
malzemesidir. Diğer 108 bölümün eşlemesi Ek A'dadır.

**Kısım V'in raf ömrü kısa.** Kısım I ve III yavaş eskiyen konular
anlatıyor: Boole cebiri, boru hattı, önbellek yerellik ilkesi on yıl
sonra da aynı. Kısım II ve IV'ün kavramları da kalıcıdır, ama Vivado ve
Vitis adımları sürüme göre değişebilir; Xilinx SDK'nin yerini ise 2019.2
sürümüyle Vitis aldı. En hızlı eskiyecek olan Kısım
V'tir: belirli araç, PDK ve çip çerçevesi sürümlerine sabitlenmiş bir akışı anlatıyor —
OpenLane 1, SKY130 ve Caravel'in 2022–2024 arasındaki sürümleri. Bu akış kitap
hazırlanırken baştan sona çalıştırılmadı; Kısım V'te yalnızca Yosys ve
Verilator adımları çalıştırıldı. Kavramlar (floorplan, CTS,
routing, sign-off) kalıcıdır, ama komutlar ve değişken adları değişmiş
olabilir. OpenLane 1'in yerini OpenLane 2 / LibreLane aldı; Caravel'i
geliştiren ve çip gönderim programlarını yürüten Efabless Mart 2025'te kapandı ve varlıklarını Eylül 2025'te ChipFoundry satın aldı.
Kısım V'i takip etmeden önce bu projelerin güncel belgelerine bakılması,
çip gönderim adımlarının da güncel duruma göre denetlenmesi gerekir.
