# Ek B — Terim sözlüğü

Kitap **karma bir terim politikası** izler: bir kavramın yerleşik bir Türkçe
karşılığı varsa Türkçesi kullanılır (sentez, simülasyon gibi aşama adları da
buna girer); araç ve dosya biçimi adlarında ve okurun araç çıktılarında ve
belgelerde İngilizcesiyle karşılaşacağı bazı aşama, devre elemanı ve zamanlama
terimlerinde İngilizcesi korunur.
Başlıca terimlerin hangi gruba girdiği B.1 ve B.2 tablolarında verilir.

Aşağıdaki tablolarda **ilk geçtiği bölüm** sütunu, terimin ya da
kısaltmanın bölüm metinlerinde ilk kez kullanıldığı yeri gösterir; terimin
ayrıntılı anlatıldığı bölüm daha sonra gelebilir.

## B.1 Kavram → Türkçe

| İngilizce | Bu kitapta | İlk geçtiği bölüm | Not |
|:------|:------|:-----|:-------------|
| register | **yazmaç** | Bölüm 1 | — |
| register file | **yazmaç dosyası** | Bölüm 25 | `Register File` blok adı olarak da geçer |
| shift register | **kaydırmalı yazmaç** | Bölüm 12 | — |
| instruction | **buyruk** | Bölüm 6 | `komut` terminal komutu için ayrıldı |
| pipeline | **boru hattı** | Bölüm 11 | — |
| combinational | **kombinasyonel** | Bölüm 3 | — |
| sequential | **ardışıl** | Bölüm 9 | — |
| buffer | **tampon** | Bölüm 3 | `Write Buffer` blok adı olarak da geçer |
| constraint | **kısıt** | Bölüm 5 | SDC (Synopsys Design Constraints) açılımında İngilizce kalır |
| adder | **toplayıcı** | Bölüm 2 | Half/Full Adder başlıklarda Türkçe karşılığıyla birlikte verilir |
| decoder | **kod çözücü** | Bölüm 8 | — |
| multiplexer | **çoklayıcı** | Bölüm 8 | `mux` kısaltma olarak serbest |
| counter | **sayaç** | Bölüm 12 | — |
| memory | **bellek** | Bölüm 1 | — |
| cache | **önbellek** | Bölüm 18 | — |
| clock | **saat** | Bölüm 3 | — |
| delay | **gecikme** | Bölüm 3 | — |
| overflow | **taşma** | Bölüm 2 | — |
| core | **çekirdek** | Bölüm 24 | — |
| bus | **veriyolu** | Bölüm 63 | — |
| interrupt | **kesme** | Bölüm 25 | AXI Interrupt Controller ürün adı |
| hazard | **tehlike** | Bölüm 11 | — |
| driver | **sürücü** | Bölüm 3 | donanımda çıkış sürücüsü, yazılımda aygıt sürücüsü |
| synthesis | **sentez** | Bölüm 4 | — |
| simulation | **simülasyon** | Bölüm 6 | — |
| verification | **doğrulama** | Bölüm 3 | — |
| signed number | **işaretli sayı** | Bölüm 2 | `işaret`, terim olarak sayının artı/eksi işaretini (sign) anlatır |
| sign extension | **işaret genişletme** | Bölüm 2 | — |

## B.2 Araç/aşama → İngilizce

| İngilizce | Bu kitapta | İlk geçtiği bölüm | Not |
|:------|:------|:-----|:-------------|
| netlist | **netlist** | Bölüm 12 | — |
| floorplan | **floorplan** | Bölüm 93 | — |
| placement | **placement** | Bölüm 26 | eylem olarak "yerleştirme" |
| routing | **routing** | Bölüm 7 | eylem olarak "yönlendirme" |
| testbench | **testbench** | Bölüm 6 | — |
| latch | **latch** | Bölüm 9 | — |
| flip-flop | **flip-flop** | Bölüm 1 | — |
| setup / hold | **setup / hold** | Bölüm 10 | "kurulum/tutma süresi" ilk tanımda |
| throughput | **throughput** | Bölüm 20 | üzerinde uzlaşılmış tek bir Türkçe karşılığı yok |
| slack | **slack** | Bölüm 16 | — |
| clock skew | **clock skew** | Bölüm 36 | — |
| metastability | **metastability** | Bölüm 3 | — |

## B.3 Kısaltma

| İngilizce | Bu kitapta | İlk geçtiği bölüm | Not |
|:------|:------|:-----|:-------------|
| FSM | **sonlu durum makinesi** | Bölüm 11 | finite state machine; ilk kullanımda açılır |
| ISA | **buyruk kümesi mimarisi** | Bölüm 42 | instruction set architecture |
| CDC | **saat alanı geçişi** | Bölüm 24 | clock domain crossing |
| STA | **durağan zaman analizi** | Bölüm 16 | static timing analysis; Bölüm 17 ve Kısım V'te **statik zamanlama analizi** olarak da geçer |
| CTS | **saat ağacı sentezi** | Bölüm 93 | clock tree synthesis |
| PDK | **süreç tasarım kiti** | Bölüm 3 | process design kit |
| RTL | **yazmaç transfer düzeyi** | Bölüm 4 | register transfer level |
| BFM | **veriyolu işlevsel modeli** | Bölüm 82 | bus functional model |

## B.4 Bilinçli olarak çevrilmeyenler

Bazı terimler bilinçli olarak çevrilmedi: okur bunlarla araç çıktılarında ve
belgelerde İngilizce biçimleriyle karşılaşır, Türkçe karşılıkları ise tek
biçimli değildir; İngilizcesini korumak, okurun kitapla araç çıktıları arasında
bağ kurmasını kolaylaştırır. B.2 tablosundaki terimler (`netlist`, `floorplan`,
`placement`, `routing`, `slack`, `testbench`, `latch`, `flip-flop`,
`throughput` ve diğerleri) bu gruptadır. `AXI Interrupt Controller` gibi ürün
adları olduğu gibi bırakılmıştır. `Register File` ve `Write Buffer` blok adı
olarak geçtikleri yerlerde İngilizceleriyle de yazılır; `Half Adder` ve
`Full Adder` başlıklarda Türkçe karşılıklarıyla birlikte verilmiştir.

Ters yönde bir uyarı: `komut` bu kitapta **terminal komutu** demektir.
İşlemcinin yürüttüğü birim için `buyruk` kullanılır.
