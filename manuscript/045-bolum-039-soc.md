# Bölüm 39 — SoC

**Video:** https://www.youtube.com/watch?v=YgLvaMlidfE
**Ekran:** Vivado IP Integrator + slayt
⚠ Senin için kapalı — MicroBlaze kapalı kaynak bir Xilinx IP'si, açık kaynak muadili yok

40. dersten itibaren seri kulvar değiştiriyor: FPGA'in içine bir işlemci konuyor. Ders 40-44 ve 48 bu konuda ve hiçbirini yapamayacaksın. Yine de kavramları bil, mülakat sorusu olarak karşına çıkar.

## 39.1 Hard-CPU ve soft-CPU

**Hard-CPU** — çipin silikonuna fiziksel olarak kazınmış işlemci. Zynq serisindeki ARM Cortex-A9/A53 gibi. Değiştirilemez, çok hızlıdır.

**Soft-CPU** — mevcut FPGA kaynakları (LUT, flip-flop, BRAM) kullanılarak sentezlenen işlemci. MicroBlaze veya Nios II gibi. İstediğin zaman silip değiştirebilirsin, daha yavaştır.

MicroBlaze, Nexys4'teki Artix-7'nin yaklaşık **%3'ünü** kullanıyor (1919 LUT). Yani işlemciyi koyduktan sonra kartın hâlâ %97'si boş.

## 39.2 Neden paralel bir çipe sıralı bir işlemci koyulur

Üç sebep:

**Algoritma kolaylığı.** C'de `float x = 5.5;` yazarsın. Aynı kayan noktalı işlemi VHDL'de donanım olarak tasarlamak aşırı zahmetli. Sıralı ve karmaşık matematik işlemleri yazılımda çok daha ucuz.

**Kütüphaneler.** Ethernet, USB, FAT32 dosya sistemi gibi protokolleri VHDL ile sıfırdan yazmak yerine hazır C kütüphanelerini kullanırsın.

**Esneklik.** Bir STM32'de UART sayısı 4-5 ile sınırlıdır. FPGA içindeki MicroBlaze'e 20 tane UART bağlayabilirsin, çünkü çevre birimlerini sen üretiyorsun.

## 39.3 AXI

İşlemci ile çevre birimleri arasındaki iletişim **AXI** veri yolu üzerinden yürür. AXI Interconnect adı verilen bir blok ortada durur, işlemci ile AXI UARTLite, AXI GPIO gibi birimleri bağlar. Her birimin bir bellek adresi olur; C kodunda o adrese yazmak, donanımdaki o porta sinyal göndermek demektir.

AXI, Xilinx ekosisteminin en önemli standardı ve Ders 33'teki soru bankasında da geçiyor.

---
