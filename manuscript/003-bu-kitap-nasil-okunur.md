# Bu kitap nasıl okunur

152 bin kelimeyi baştan sona okumak zorunda değilsin. Kitap altı farklı
yoldan girilecek şekilde düzenlendi.

**Sıfırdan başlıyorsan — tam yol.** Kısım I → II → III → IV → V. Kapıdan
silikona giden anlatı bu. Kısım I ve III birbirini besler; Kısım II'yi
atlarsan VHDL'siz kalırsın ama Verilog'la yola devam edebilirsin.

**FPGA'e odaklanacaksan.** Kısım I (Bölüm 1–23) ve Kısım II (Bölüm
24–41) yeter. Kısım IV'ten Bölüm 74–76 ve 82–83'ü ekle: FPGA'in SoC'a
nasıl dönüştüğünü görürsün. Kısım V'i atlayabilirsin.

**İşlemci mimarisi çalışıyorsan.** Kısım III (Bölüm 42–73) çekirdek.
Öncesinde Kısım I'den Bölüm 6–13'ü (Verilog temelleri) okumadıysan
Bölüm 49'da zorlanırsın. Sonrasında Kısım IV'ten Bölüm 74–79 Zynq'un
gerçek bir ARM çekirdeğinde aynı kavramların nasıl göründüğünü anlatır.

**Çip tasarımına gelmişsen.** Kısım V (Bölüm 93–112) doğrudan
okunabilir, ama iki ön koşulu var: sentez (Bölüm 24–41 içinde) ve statik
zamanlama analizi (Bölüm 16–17 ve 52). İkisini bilmiyorsan Bölüm 103'te
duvara çarparsın.

**Doğrulama ve simülasyon peşindeysen.** Bölüm 27 (testbench),
Bölüm 32 (doğrulama kültürü), Ek E (testbench kalıpları), Ek F (GHDL
komut ve hata sözlüğü) ve Ek D. Kitabın en çok koşturulan kodları burada.

**Kart ya da lisanslı araç yoksa.** Bu kitabın yazıldığı ortamda da
fiziksel donanım yoktu. Kısım I, II, III neredeyse tamamen açık kaynak
araçlarla (GHDL, Icarus Verilog, RISC-V toolchain) takip edilebilir.
Kısım V zaten baştan sona açık kaynak. Kısım IV Vivado ve Vitis
gerektirir; kartsız takip edilemeyen kısımlar Bölüm 92.4'te tek tek
listelendi. Kurulum için Bölüm 24 ile başla.

## İşaretler

Metinde geçen `✔`, `◐` ve `○` işaretleri bir iddianın hangi düzeyde
doğrulandığını gösterir. Anlamları Yöntem ve Kaynaklar bölümünde
tanımlıdır. Bir başlıkta işaret yoksa, o başlığın içindeki tekil
iddialara bakılmalıdır.

Kod bloklarındaki komutlar, aksi belirtilmedikçe, bu kitap yazılırken
gerçekten çalıştırılmıştır.

---

---
