# Buradan sonrası

Kitap bittiğinde elinde bir yol haritası olur, ustalık olmaz. Ustalık
kendi tasarımını yazıp kendi hatalarını ayıklamaktan gelir.

Somut bir sonraki adım arıyorsan: Kısım II ve Kısım V'te öğrendiklerini
birleştirip **kendi küçük tasarımını RTL'den GDSII'ye kadar götür**.
UART (Bölüm 31), FIFO (Bölüm 33) ya da SPI master (Bölüm 35) iyi
başlangıçlardır. Bu kodlar yalnızca VHDL ile yazıldı; kitap için GHDL'de
simüle edildiler, ama çip akışından geçirilmediler. Kendi değişikliğini akışa
vermeden önce bir testbench ile sına (kitabın testbench'leri depodaki
`dogrulama/kisim-2` klasöründedir). Bölüm 31 ve
35'teki modüllerin reset girişi yoktur: FPGA'da sinyallere verilen başlangıç
değerleri çip akışında geçerli değildir ve RTL simülasyonu bu farkı
göstermeyebilir; durum tutan elemanlara (FSM, sayaç) reset ekle. Kısım V'teki
akış Verilog girdi beklediği için önce Verilog karşılığını hazırlaman ya da
VHDL destekleyen bir sentez yolu kurman gerekir. Hazır bir Verilog başlangıcı
istersen hocanın [github.com/mbaykenar/openlane-designs](https://github.com/mbaykenar/openlane-designs) deposundaki
`simpleuart` (UART), `spimemio` (SPI flash bellek denetleyicisi) ve
`i2c_master_top` (I2C master) tasarımlarını kaynak kodu ve `config.tcl`
dosyalarıyla kullanabilirsin. Tasarımların özgün kaynağı ve lisansı dosya
başlıklarında yazılıdır. Bu ayar dosyaları Kısım V'te anlatılan OpenLane 1
içindir; OpenLane 2 / LibreLane ile kullanırken uyarlaman gerekebilir. Sentezden sign-off'a kadar
bütün aşamaları kendi tasarımınla geçmek, Kısım V'in 20 bölümde
anlattıklarını pekiştirir.

Doğrulama tarafına ilgin varsa Ek E'deki testbench kalıplarıyla başla ve
tasarımlarından biri için kendini sınayan (self-checking) bir doğrulama ortamı
kur. Doğrulama, çip tasarımının önemli bir parçasıdır ve bu kitapta sınırlı
ölçüde işlenmiştir.
