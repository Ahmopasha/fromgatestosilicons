# Bölüm 39 — SoC

**Video:** https://www.youtube.com/watch?v=YgLvaMlidfE

Bu bölümde FPGA'nın içine bir işlemci yerleştirilmesi ele alınır. SoC (System on Chip, yonga üstü sistem), işlemci, bellek ve çevre birimlerinin tek bir yonga üzerinde bir ara bağlantı yapısıyla birleştirildiği sistemdir. FPGA içine bir işlemci, bellek, çevre birimleri ve bunları bağlayan bir ara bağlantı yerleştirildiğinde FPGA üzerinde bir SoC kurulmuş olur. Bu bölüm kavramlara odaklanır; Vivado ve MicroBlaze IP'siyle yapılan uygulamalar Bölüm 40'ta ele alınır.

## 39.1 Hard-CPU ve soft-CPU

**Hard-CPU** — çipin silikonuna fiziksel olarak kazınmış işlemci. Zynq-7000'deki ARM Cortex-A9 ya da Zynq UltraScale+ MPSoC'taki Cortex-A53 gibi. Yapısı değiştirilemez; soft-CPU'lara göre belirgin biçimde hızlıdır.

**Soft-CPU** — mevcut FPGA kaynakları (LUT, flip-flop, BRAM) kullanılarak sentezlenen işlemci. MicroBlaze (AMD/Xilinx) veya Nios II (Intel/Altera) gibi. MicroBlaze, Xilinx'in (AMD) tescilli bir IP çekirdeğidir ve Vivado araç zinciriyle kullanılır; açık kaynak soft-CPU'lar da vardır. İstenildiğinde silinip değiştirilebilir; hard-CPU'lara göre daha yavaştır.

Bu bölümün dayandığı derste MicroBlaze, 32 KB yerel bellek, AXI UARTLite, AXI GPIO ve bunları bağlayan ara bağlantıdan oluşan küçük bir sistem kurulup sentezlenir. Sistemin tamamı 1.919 LUT kullanır; bu, Nexys 4 DDR kartındaki Artix-7 XC7A100T'nin 63.400 LUT'unun yaklaşık **%3'üdür**. Yerel bellek 135 BRAM'ın 8'ini tutar. Kullanım işlemcinin yapılandırmasına göre değişir; burada kaynakların büyük bölümü diğer tasarım için boş kalır.

## 39.2 Neden paralel bir çipe sıralı bir işlemci konur

Üç sebep:

**Algoritma kolaylığı.** C'de `float y = x * 5.5f;` yazmak yeterlidir. Aynı kayan noktalı işlemi VHDL'de donanım olarak tasarlamak belirgin biçimde daha zahmetlidir. Sıralı ve karmaşık matematik işlemlerini yazılımda gerçeklemek çok daha az tasarım emeği ister; ancak donanımda gerçeklenen bir devre kadar hızlı çalışmaları beklenmez. MicroBlaze'de donanım kayan nokta birimi (FPU) isteğe bağlıdır; eklenmezse kayan nokta işlemleri yazılım kütüphanesiyle yürütülür ve daha yavaştır.

**Kütüphaneler.** Ethernet üzerinden TCP/IP, USB yığını ya da FAT32 dosya sistemi gibi karmaşık yazılım katmanlarını VHDL ile sıfırdan tasarlamak yerine hazır C kütüphaneleri kullanılabilir; donanım tarafında ilgili denetleyici IP'si yine gerekir.

**Esneklik.** Bir mikrodenetleyicide (ör. STM32) UART sayısı seçilen yongada sabittir ve modele göre değişir. FPGA içindeki MicroBlaze'e ise mantık kaynakları ve G/Ç pinleri yettiği sürece çok daha fazla UART (ör. 20 tane) bağlanabilir, çünkü çevre birimleri tasarımcı tarafından üretilir.

## 39.3 AXI

MicroBlaze tabanlı tasarımlarda işlemci ile çevre birimleri arasındaki iletişim **AXI** (Advanced eXtensible Interface) arayüzü üzerinden yürür. AXI, ARM'ın AMBA (Advanced Microcontroller Bus Architecture) belirtiminin bir parçasıdır; Xilinx (AMD), AXI'yi IP'lerini birbirine ve işlemciye bağlamak için standart arayüz olarak benimsemiştir. AXI'nin AXI4, AXI4-Lite ve AXI4-Stream türleri vardır; AXI UARTLite ve AXI GPIO, AXI4-Lite arayüzlüdür. AXI Interconnect adı verilen bir blok ortada durur, işlemci ile AXI UARTLite, AXI GPIO gibi birimleri bağlar. Her birime bir adres aralığı atanır ve birimin yazmaçları bu aralıkta yer alır. C kodunda bir yazmacın adresine yazmak donanımı doğrudan etkiler; örneğin AXI GPIO'nun veri yazmacına yazılan değer, çıkış olarak yapılandırılmış pinlere yansır. Bu yönteme bellek eşlemeli G/Ç denir.

Bölüm 37.2'deki (Ders 33) mülakat soru belgesinin SoC kategorisindeki ilk soru da AXI protokolü üzerinedir.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 40'ına dayanır. Bu ders slayt ve Vivado IP Integrator anlatımıdır; github.com/mbaykenar/apis_anatolia deposunda ders40 klasörü yoktur.*
