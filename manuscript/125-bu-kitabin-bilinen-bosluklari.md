# Bu kitabın bilinen boşlukları

Dürüstlük gereği bunların da yazılması gerekiyor.

## Yapılamayanlar ve nedenleri

| Yapılamayan | Neden | Yerine ne yapıldı |
|---|---|---|
| Vivado ve Vitis (Kısım II'de SDK) adımları: Vivado'nun sentez ve zamanlama raporları, block design'ı açmak, bitstream üretmek | AMD hesabı ister ve onlarca gigabayt yer kaplar; doğrulamanın yapıldığı bulut makinesine kurulmadı | Kodlar GHDL ile simüle edildi. Seçilen tasarımlar açık kaynak bir akışla (Yosys, nextpnr) Artix-7'ye yerleştirildi ve zamanlamaları ölçüldü; bu sayıların Vivado'nunkilerle aynı olması beklenmez. Block design'lar Tcl betiklerinden okundu |
| Kart üzerinde çalıştırma, ILA ölçümleri, süre ölçümleri | Fiziksel kart yoktu | Zynq C programları QEMU'da çalıştırıldı; bu, işlevi sınar, hızı sınamaz. PL'deki IP'leri kullanan programlar (Bölüm 89, 90), IP'lerin yerine kitabın yazdığı yazılım modeliyle çalıştırıldı; model programı sınar, IP'yi sınamaz |
| Videoları izleyerek denetlemek | YouTube, bulut makinesinden gelen istekleri bot denetimiyle engelliyor | Video başlıkları denetlendi; videoların içeriği Gemini özetlerinden geldi ve özetlerin kendisi hata içerebilir. Yirmi bir dersin transkripti elle alınıp kitapla karşılaştırıldı ve bulunan aktarım yanlışları düzeltildi ("Nasıl doğrulandı"); öteki derslerde bu yapılmadı. Yalnızca videoya dayanan bilgiler ○ ile ya da metin içinde belirtildi |
| Xilinx IP çekirdekleri (Bölüm 56'daki kayan nokta birimi) ve MATLAB (Bölüm 55'teki süzgeç) | Kapalı ve lisanslı | IP'nin yerine davranış modeli yazıldı; süzgecin tepkisi depodaki katsayılardan hesaplandı |
| MicroBlaze ve lwIP dersleri (Bölüm 39–40) | Vivado, SDK ve kart gerektirir | Kaynak kod okundu |
| Caravel'in `make` hedefleri (Bölüm 111) | Docker ister; kullanılan bulut makinesinde yoktu | Aynı sürümlerdeki araçlar Docker'sız çalıştırıldı: makro sarmalayıcıya yerleştirildi, ön kontrol geçti (Bölüm 112.8) |
| Bütün Caravel çipinin (yönetim SoC'u dahil) simülasyonu | Yapılmadı; yalnızca kullanıcı alanı ele alındı | Makronun kendi netlist'i simüle edildi (Bölüm 103.8) |
| Çip üretmek | Ücretli bir üretim turu gerekir | Kısım V'teki sonuçlar araç raporlarıdır, silikon ölçümü değildir |
| Uzman denetimi | Kitabı baştan sona bir uzman henüz okumadı | Kod çalıştırıldı, iddialar kaynaklarla karşılaştırıldı; bu, bir uzmanın okumasının yerini tutmaz |

Kısım IV için ayrıntılı liste Bölüm 92.4'te, Kısım II için Bölüm 24'tedir.

## Kaynak boşlukları

Kısım II'de iki dersin (27.1'deki hiyerarşik toplayıcı ve 40.5'teki lwIP
TCP/IP) video özeti elde edilememişti; bu iki alt bölüm depo kodundan
yazıldı, sonra dersin otomatik altyazısıyla karşılaştırılıp tamamlandı.
Altyazılar bozuk olduğundan hocanın bazı sözlü vurguları yine eksik olabilir.
Kısım III'teki tek
çevrimli, çok çevrimli ve boru hatlı işlemciler için depoda kod yoktur;
bölümler slayt ve videoya dayanır. Slaytlardaki tasarımın çalıştığını sınamak
için üç işlemci de kitap için Verilog'la yazıldı; bunlar yalnızca dersin
yedi buyruğunu destekler. RV32I'nin tamamını destekleyen boru hatlı bir
işlemci ile önbellek de ayrıca yazıldı ve resmî `riscv-tests` ile sınandı
(Bölüm 67.7, 71.5). Bu testlerden yalnızca hizasız bellek erişimini sınayan
`ma_data` geçmez, çünkü işlemci hizasız erişimi desteklemez.

**Video eşlemesi olmayan bölümler.** 112 bölümün 2'sinde video eşlemesi yok:
Bölüm 73 ve 92. Bunlar kendi kısımlarının kapanışıdır. Eşlemeler Ek A'dadır.

## Kısım V'in raf ömrü kısa

Kısım I ve III yavaş eskiyen konular
anlatıyor: Boole cebiri, boru hattı, önbellek yerellik ilkesi on yıl
sonra da aynı. Kısım II ve IV'ün kavramları da kalıcıdır, ama Vivado ve
Vitis adımları sürüme göre değişebilir; Xilinx SDK'nin yerini ise 2019.2
sürümüyle Vitis aldı. En hızlı eskiyecek olan Kısım
V'tir: belirli araç, PDK ve çip çerçevesi sürümlerine sabitlenmiş bir akışı anlatıyor —
OpenLane 1, SKY130 ve Caravel'in 2022–2024 arasındaki sürümleri. Bu sürümler
Aralık 2026'da hâlâ indirilip çalıştırılabiliyordu (Bölüm 97.6). Kavramlar
(floorplan, CTS, routing, sign-off) kalıcıdır, ama komutlar ve değişken adları değişmiş
olabilir. OpenLane 1'in yerini OpenLane 2 / LibreLane aldı; Caravel'i
geliştiren ve çip gönderim programlarını yürüten Efabless Mart 2025'te kapandı ve varlıklarını Eylül 2025'te ChipFoundry satın aldı.
Kısım V'i takip etmeden önce bu projelerin güncel belgelerine bakılması,
çip gönderim adımlarının da güncel duruma göre denetlenmesi gerekir.
