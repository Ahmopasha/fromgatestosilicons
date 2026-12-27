# Yol haritası

Kitabın nihai hâline gelmesi için sıradaki işler.

## Üçüncü aşama: "yapılamadı" denenlerden yapılabilecekler

Kitabın "Bu kitabın bilinen boşlukları" sayfasındaki maddelerden, bulutta ve bilgisayara
araç kurmadan yapılabilecek olanlar. Sıra, kitaba katkısına göredir.

1. **Caravel'e yerleştirme (Bölüm 110–112).** OpenLane bulutta çalıştığına göre I2C tasarımı
   sarmalayıcıya yerleştirilip GDSII'ye kadar götürülebilir; `mpw_precheck` denetimleri de denenir.
   Kısım V'teki en büyük boşluğu kapatır.
2. **Vivado yerine açık kaynak FPGA akışı (Bölüm 17, 28, 36, 53, 54).** Yosys + nextpnr ile
   yerleştirme, yönlendirme ve zamanlama raporu alınabilir; openXC7 projesi 7 serisi aygıtları (Nexys 4 DDR
   ve ZedBoard kartlarındakiler) hedefliyor. Sayılar Vivado'nunkiyle aynı olmaz, ama rapor okumayı gerçek
   bir örnekle gösterir. openXC7'nin bulutta kurulabildiği henüz denenmedi.
3. **Üretim öncesi simülasyon.** OpenLane'den çıkan I2C netlist'i, bir testbench ve SDF
   gecikmeleriyle simüle edilir (Bölüm 103, 108).
4. **Hatalı bulunan IP'lerin düzeltilmiş hâli.** Ders 17'deki veri kaybeden AXI-Stream IP'si,
   AXI4-Lite okuma kanalı ve Ders 18'in tamamlanmamış testbench'i (Bölüm 80, 91).
5. **Önbellek ve tam RV32I işlemci (Bölüm 63–72).** Verilog'la yazılıp resmî `riscv-tests` ile sınanır.
6. **VHDL'den çipe.** Kısım II'deki bir tasarım (UART ya da LFSR) GHDL + Yosys + OpenLane ile GDSII'ye
   götürülür; Kısım II ile V'i birbirine bağlar.
7. **Kalan Zynq programları.** PL gerektirmeyenler QEMU'da çalıştırıldı; AXI IP'lerine erişenler için
   yazılım modeli denenebilir (Bölüm 89, 90).
8. **Çip görüntüsü.** Üretilen GDSII'nin KLayout ile alınmış resmi Kısım V'e eklenir.

Derleyenin yardımı gerekir: `○` işaretli yerlerin videolarının YouTube'daki "Transkripti göster" metni.
Buluttan video açılamıyor; metin elle kopyalanırsa bu ifadeler hocanın sözüyle karşılaştırılabilir.

Bulutta yapılamaz: Vivado/Vitis ekranları ve raporları, kart üzerinde ölçüm, MATLAB, silikon ölçümü.

## Öncelikli
1. Tablolardaki sayısal verilerin ortalanması
2. Paragrafların "yapay zekâyla konuşur gibi" değil, anlatır gibi olması
   — script'le yapılamaz, kısım kısım okunarak düzeltilmeli

## Teknik
3. Tablo ve şekil numaralandırması (Tablo 45.1 gibi)
4. Widow/orphan kontrolü, kod bloklarının sayfa bölünmesi
5. Siyah-beyaz baskı prova'sı (basım kararı verilirse)

