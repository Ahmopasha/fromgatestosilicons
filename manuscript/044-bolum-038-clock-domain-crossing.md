# Bölüm 38 — Clock Domain Crossing

## 38.1 CDC kısıtları

**Video:** https://www.youtube.com/watch?v=PuddicUhxRo

**Dosya:** `VHDL_ile_FPGA_PROGRAMLAMA/ders38/` — depoda ders39 klasörü yoktur; derste kullanılan kod bu klasördedir.

### Durum

Bu bölümde farklı hızlarda çalışan iki saat alanı (100 MHz'lik `clka` ve 133,33 MHz'lik `clkb`) arasında tek bitlik bayraklar iki yönde aktarılır: bir bayrak `clka` alanından `clkb` alanına gider, bir başkası `clkb` alanından `clka` alanına döner. Devre bayrağı senkronizatörle taşıyacak biçimde kurulmuştur; ancak Vivado bunu bilmez: aksi bildirilmedikçe tüm saatleri birbiriyle ilişkili kabul edip aralarındaki yolları da analiz eder. 10 ns ve 7,5 ns periyotlu iki saatin kenarları arasındaki en kötü aralık 2,5 ns olduğundan (Bölüm 37.7) bu yollara çok dar bir gereksinim uygulanır ve derste olduğu gibi **timing violation** raporlanabilir. Bu yollardaki ihlal, aracın iki saati ilişkili saymasından kaynaklanır. Devrenin hangi koşullarda bayrak kaybetmeden çalıştığı Bölüm 37.7'de (Ders 38) incelendi. Bu hata, Vivado'ya doğru bilgi verilerek giderilir. Bu bölümdeki kısıt ve timing analizi adımları bir sentez/uygulama aracı (burada Vivado) gerektirir.

Derste iki yöntem gösterilir:

**`set_false_path`** — Bu yollar analizden tümüyle çıkarılır ve hata kalkar. Sakıncası: araç bu yollara bir gecikme üst sınırı uygulamaz; yerleştirme ve yönlendirme sonrasında oluşabilecek aşırı gecikmeler de raporlanmaz.

Genel biçimi aşağıdaki örnekteki gibidir. Bu satır depodaki `top.xdc` dosyasında yer almaz, derste Vivado'da eklenir; `top.xdc` saatleri `-name` vermeden tanımladığı için saat adları port adlarıdır (`clka`, `clkb`):

```tcl
set_false_path -from [get_clocks <kaynak>] -to [get_clocks <hedef>]
```

`-from`/`-to` yalnızca belirtilen yönü kapsar (bu, aşağıdaki `set_max_delay` için de geçerlidir); iki yönde de yol varsa her yön için ayrı satır yazılır.

**`set_max_delay -datapath_only`** — Derste tercih edilen yöntem. Bu yollar olağan biçimde değil, verilen azami gecikmeye göre analiz edilir. Derste azami gecikme olarak hedef saatin periyodu kullanılır: hedef saat `clkb` ise 7,5 ns, `clka` ise 10 ns. Uygun değer CDC yapısına bağlıdır; bu seçim genel bir kural değildir. `-datapath_only` seçeneğiyle yalnızca veri yolu gecikmesi dikkate alınır; saat kayması (skew) hesaba katılmaz, bu yollarda hold denetimi de yapılmaz.

Genel biçimi (örnek; bu satır da depoda yer almaz). `<değer>` nanosaniye cinsinden, birimsiz ve ondalık noktayla yazılır (7,5 ns için `7.5`):

```tcl
set_max_delay -datapath_only -from [get_clocks <kaynak>] -to [get_clocks <hedef>] <değer>
```

### Kısıtların sınırı

Kısıt girmek, **devrenin doğru çalışacağını garanti etmez.** Kısıt, araca bu yolları nasıl analiz edeceğini söyler (`set_max_delay` ayrıca yerleştirme ve yönlendirmenin uyacağı üst sınırı belirler); CDC mantığının işlevsel olarak doğru olduğunu kanıtlamaz.

Saatler arası geçişlerin yapısal olarak doğru kurulduğunu denetlemek ayrı bir iştir: CDC doğrulaması (verification). CDC mantığının işlevsel davranışı simülasyonla incelenebilir; `ders37/tb_cdc_flag.vhd` (Bölüm 37.6) ve `ders38/tb_cdc_flag.vhd` (Bölüm 37.7) bu amaçla kullanılabilecek hazır testbench'lerdir. RTL simülasyonu metastability'yi ve yerleşimden doğan gecikmeleri modellemediği için bu inceleme, yapısal CDC doğrulamasının yerini tutmaz; bu doğrulama örneğin Vivado'nun `report_cdc` komutu ya da Siemens Questa CDC, Aldec ALINT-PRO, Cadence Conformal/Jasper CDC gibi özel araçlarla yapılır.

### Senkronizatör

Senkronizatör küçük ama çok kullanılan bir modüldür ve Bölüm 37.1'de (Ders 32) kodu ve açıklamasıyla ayrıntılı olarak anlatıldı. Bu bölümdeki `cdc_flag` devresi bu modülü örneklemez; aynı senkronizasyonu kendi içindeki `shreg` adlı kaydırmalı yazmaçla yapar ve `ASYNC_REG` özniteliği de bu yazmaç üzerindedir. Senkronizatör modülünün tam kaynağı depodaki `VHDL_ile_FPGA_PROGRAMLAMA/ders32/synchonizer.vhd` dosyasındadır (dosya adı depoda bu yazımla geçer).

Kaydırmalı yazmaç, peş peşe bağlı flip-flop'lardan oluşan bir zincirdir. Asenkron gelen sinyal zincirin ilk flip-flop'unu metastability'ye düşürebilir; bu durumun bir saat periyodundan uzun sürme olasılığı çok küçüktür ve sonraki flip-flop'lar kararsızlığın dışarı sızma olasılığını üstel olarak düşürür. Bu yapı, tek bitlik ve hedef saatte örneklenebilecek kadar uzun süre sabit kalan sinyaller için Bölüm 36.1'de (Ders 30) ele alınan metastability probleminin standart çözümüdür; tek çevrimlik darbeler ve çok bitli veriler başka yapılar gerektirir: darbeler için örneğin Bölüm 37.6'daki toggle yöntemi (`cdc_flag`) ya da el sıkışma, çok bitli veriler için örneğin el sıkışma ya da asenkron FIFO.

`shreg` yazmacındaki `ASYNC_REG` özniteliği Vivado'ya bu flip-flop'ların bir senkronizatör zinciri olduğunu bildirir: sentezde zincirin eniyilemeyle bozulması (ör. LUT tabanlı kaydırmalı yazmaca dönüştürülmesi) önlenir, yerleştirmede flip-flop'lar birbirine yakın konur. Öznitelik RTL simülasyonunun davranışını değiştirmez; GHDL simülasyonunda bir etkisi yoktur.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 39'una dayanır. Depoda ders39 klasörü yoktur; derste kullanılan kod github.com/mbaykenar/apis_anatolia deposunun VHDL_ile_FPGA_PROGRAMLAMA/ders38 klasöründedir.*
