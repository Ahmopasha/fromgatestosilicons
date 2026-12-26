# Nasıl doğrulandı

Beş seride de aynı kaynak önceliği izlendi; çalıştırarak doğrulamanın
kapsamı ise kısımdan kısma değişti. Google Gemini ile çıkarılan video
özetleri hocanın sözlü vurgusunu taşıdı; GitHub depoları, ders notu PDF'leri ve üretici
veri sayfaları kod, tanım ve sayısal değerler için temel alındı. İkisi
çeliştiğinde **kaynak kod ve birincil belge esas alındı**, çelişki de
kitaba yazıldı.

Kodların bir bölümü açık kaynak araçlarla çalıştırıldı: Kısım I ve
III'teki Verilog için Icarus Verilog 12.0; Kısım III'teki RISC-V örnekleri
için GNU araç zinciri (binutils 2.42, gcc 13.2.0) ve kitap için yazılan
küçük bir RV32I yorumlayıcısı; Kısım V için Yosys 0.33 ve Verilator 5.020.
GHDL çalıştırılmadı: Kısım II ve IV'teki VHDL kodları ile Ek D'deki
tasarımlar için verilen sonuçlar koda göre beklenen sonuçlardır; komutlar
GHDL 4.1.0'a göre yazılmıştır. Vivado, Vitis, fiziksel kart, OpenLane, OpenROAD,
OpenSTA, Magic, Netgen, KLayout ve Caravel akışı çalıştırılmadı; bu
adımların anlatımı videolara, depolara ve belgelere dayanır. Ek D'deki iki
tasarım VHDL ve Verilog'la yan yana verilir; iki sürümün aynı davranması
koda göre beklenir ve ekteki komutlarla sınanabilir.

Bu süreçte kitap için yazılan açıklamaların da yanlış çıktığı oldu, video
özetlerinin kodla uyuşmadığı da. Saptanan hatalar düzeltildi, kaynak
materyalde bulunanlar Ek C'de toplandı; gözden kaçanlar olabilir. Doğrulanamadığı
bilinen noktaların metinde belirtilmesine çalışıldı. Kısım III, IV ve V'te
doğrulama durumu `✔ / ◐ / ○` işaretleriyle gösterilir; işaretlerin anlamı
kısımdan kısma değişir (Kısım III'te ○ kullanılmaz), bu yüzden ilgili
kısımdaki açıklamaya bakılmalıdır. Kısım I ve II'de bu işaretler
kullanılmaz.
