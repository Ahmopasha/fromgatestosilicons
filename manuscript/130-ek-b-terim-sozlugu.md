# Ek B — Terim sözlüğü

Kitap **karma bir terim politikası** izler: bir kavramın yerleşik bir Türkçe
karşılığı varsa Türkçesi kullanılır; terim bir aracın, bir tasarım aşamasının
ya da bir dosya biçiminin adıysa İngilizcesi korunur. Beş kaynak kitap ayrı
zamanlarda yazıldığı için aralarında oluşan tutarsızlıklar bu politikaya göre
giderilmiştir.

Aşağıdaki tabloda **ilk geçtiği bölüm** sütunu, terimin kitapta ilk kez
kullanıldığı yeri gösterir.

---


## B.1 Kavram → Türkçe

| İngilizce | Bu kitapta | İlk geçtiği bölüm | Kullanım | Not |
|:------|:------|:-----|:---|:-------------|
| register | **yazmaç** | Bölüm 2 | 333 | — |
| register file | **yazmaç dosyası** | Bölüm 25 | 25 | `Register File` özel ad olarak da geçer |
| shift register | **kaydırmalı yazmaç** | Bölüm 12 | 9 | — |
| instruction | **buyruk** | Bölüm 6 | 441 | `komut` terminal komutu için ayrıldı |
| pipeline | **boru hattı** | Bölüm 11 | 123 | — |
| combinational | **kombinasyonel** | Bölüm 7 | 73 | — |
| sequential | **ardışıl** | Bölüm 9 | 35 | — |
| buffer | **tampon** | Bölüm 3 | 58 | `Write Buffer` teknik ad olarak korundu |
| constraint | **kısıt** | Bölüm 5 | 44 | SDC açılımında İngilizce kalır |
| adder | **toplayıcı** | Bölüm 2 | 103 | Half/Full Adder başlıkları çift verildi |
| decoder | **kod çözücü** | Bölüm 8 | 8 | — |
| multiplexer | **çoklayıcı** | Bölüm 8 | 13 | `mux` kısaltma olarak serbest |
| counter | **sayaç** | Bölüm 12 | 71 | — |
| memory | **bellek** | Bölüm 6 | 220 | — |
| cache | **önbellek** | Bölüm 18 | 93 | — |
| clock | **saat** | Bölüm 3 | 318 | — |
| delay | **gecikme** | Bölüm 3 | 147 | — |
| overflow | **taşma** | Bölüm 2 | 37 | — |
| core | **çekirdek** | Bölüm 42 | 78 | — |
| bus | **veriyolu** | Bölüm 7 | 70 | — |
| interrupt | **kesme** | Bölüm 25 | 46 | AXI Interrupt Controller ürün adı |
| hazard | **tehlike** | Bölüm 10 | 33 | — |
| driver | **sürücü** | Bölüm 74 | 46 | — |
| synthesis | **sentez** | Bölüm 4 | 207 | — |
| simulation | **simülasyon** | Bölüm 9 | 113 | — |
| verification | **doğrulama** | Bölüm 3 | 112 | — |
| signed number | **işaretli sayı** | Bölüm 2 | 8 | `işaret` bu kitapta hep bu anlamda |
| sign extension | **işaret genişletme** | Bölüm 35 | 10 | — |

## B.2 Araç/aşama → İngilizce

| İngilizce | Bu kitapta | İlk geçtiği bölüm | Kullanım | Not |
|:------|:------|:-----|:---|:-------------|
| netlist | **netlist** | Bölüm 27 | 36 | — |
| floorplan | **floorplan** | Bölüm 93 | 19 | — |
| placement | **placement** | Bölüm 26 | 9 | eylem olarak "yerleştirme" |
| routing | **routing** | Bölüm 7 | 28 | eylem olarak "yönlendirme" |
| testbench | **testbench** | Bölüm 6 | 178 | — |
| latch | **latch** | Bölüm 9 | 26 | — |
| flip-flop | **flip-flop** | Bölüm 1 | 208 | — |
| setup / hold | **setup / hold** | Bölüm 10 | 37 | "kurulum/tutma süresi" ilk tanımda |
| throughput | **throughput** | Bölüm 20 | 13 | yerleşik Türkçe karşılığı yok |
| slack | **slack** | Bölüm 16 | 26 | — |
| clock skew | **clock skew** | Bölüm 36 | 8 | — |
| metastability | **metastability** | Bölüm 3 | 21 | — |

## B.3 Kısaltma

| İngilizce | Bu kitapta | İlk geçtiği bölüm | Kullanım | Not |
|:------|:------|:-----|:---|:-------------|
| FSM | **sonlu durum makinesi** | Bölüm 11 | 41 | ilk kullanımda açılır |
| ISA | **buyruk kümesi mimarisi** | Bölüm 42 | 49 | — |
| CDC | **saat alanı geçişi** | Bölüm 37 | 6 | clock domain crossing |
| STA | **durağan zaman analizi** | Bölüm 16 | 32 | static timing analysis |
| CTS | **saat ağacı sentezi** | Bölüm 93 | 19 | clock tree synthesis |
| PDK | **süreç tasarım kiti** | Bölüm 94 | 68 | process design kit |
| RTL | **yazmaç transfer düzeyi** | Bölüm 4 | 32 | register transfer level |
| BFM | **veriyolu işlevsel modeli** | Bölüm 82 | 9 | bus functional model |

---

## B.4 Bilinçli olarak çevrilmeyenler

Bazı terimlerin Türkçeleştirilmesi kitabı kullanışsız kılardı; sektörde ve
araç çıktılarında yalnızca İngilizcesi geçiyor. `netlist`, `floorplan`,
`placement`, `routing`, `slack`, `testbench`, `latch`, `flip-flop`,
`throughput` bu gruptadır. Aynı şekilde `Register File`, `Write Buffer`,
`AXI Interrupt Controller`, `Half Adder` gibi **özel adlar** ve ürün adları
olduğu gibi bırakılmıştır.

Ters yönde bir uyarı: `komut` bu kitapta **terminal komutu** demektir.
İşlemcinin yürüttüğü birim için `buyruk` kullanılır. Kaynak kitaplarda bu
ayrım her yerde tutulmuyordu; birleştirmede düzeltildi.
