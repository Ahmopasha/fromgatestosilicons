# Ek F — GHDL Komut ve Hata Sözlüğü

Bu ekteki seçenekler ve hata iletileri GHDL 4.1.0'a göredir; F.3'teki iletiler, belirtilen dosyalar çalıştırılırken görülmüş ya da GHDL'nin kaynak kodundan alınmıştır; başka sürümlerde iletilerin metni değişebilir. Kurulum Bölüm 24'tedir.

## F.1 Üç adım

```bash
ghdl -a --std=08 -fsynopsys tasarim.vhd tb_tasarim.vhd   # analiz
ghdl -e --std=08 -fsynopsys tb_tasarim                   # elaborasyon
ghdl -r --std=08 -fsynopsys tb_tasarim --wave=w.ghw      # çalıştırma
gtkwave w.ghw
```

Alt modüller üst modüllerden **önce** analiz edilir. `-e` ve `-r` adımlarında dosya adı değil, birim (entity) adı verilir.

## F.2 Seçenekler

| Seçenek | Ne yapar | Ne zaman gerekir |
|---|---|---|
| `--std=08` | VHDL-2008'i seçer | `process(all)`, `std.env`, `std_logic_textio` gerektirmeyen `hread` gibi 2008 özelliklerinde; üç adımda da aynı değer verilir |
| `-fsynopsys` | `std_logic_arith`, `std_logic_unsigned` gibi Synopsys paketlerine izin verir | Serinin bu paketleri kullanan dosyalarında, üç adımda da |
| `-fexplicit` | İki işleç çakışırsa açıkça tanımlananı seçer | `operator "=" is overloaded` hatasında, üç adımda da; `--std=08` ile gerekmez, çünkü 2008 kuralı açık bildirimi zaten öne alır; kalıcı çözüm `numeric_std` kullanmaktır |
| `-frelaxed` | Bazı kuralları gevşetir, ilgili hataları uyarıya çevirir | F.3'te belirtilen durumlarda; `--std`'den **sonra** yazılır, çünkü `--std` bu seçeneği sıfırlar; üç adımda da verilir |
| `--wave=x.ghw` | Dalga formu dosyası üretir | Sonuç GTKWave'de incelenecekse (`-r` adımında, birim adından sonra) |
| `--stop-time=2ms` | Simülasyonu verilen anda durdurur | Kendini sonlandırmayan testbench'lerde (`-r` adımında, birim adından sonra) |

## F.3 Hata iletileri

**`use of synopsys package "std_logic_arith" needs the -fsynopsys option`**
Adımlardan birinde `-fsynopsys` verilmemiştir. Seçenek `-a`, `-e` ve `-r` adımlarının üçünde de yazılır.

**`not static choice exclude others choice`** *(ör. `lfsr.vhd`, Bölüm 34.1)*
Bir aggregate içinde generic'e bağlı bir seçim `others` ile birlikte kullanılmıştır. Çözüm: başlangıç değerini `f_seed` gibi bir fonksiyonla üretmek.

**`body of function ... does not conform with specification`** *(ör. `block_ram.vhd`, Bölüm 33.1)*
Alt programın gövdesi bildirimiyle birebir uyuşmuyordur; bu dosyada gövdede `in` sözcüğü eksiktir. Çözüm: gövdeye `in` eklemek. `-frelaxed`, eksik `in` durumunda bu hatayı uyarıya çevirir.

**`choice is not locally static`** *(ör. `i2c_master.vhd`, Bölüm 35.3)*
`case` seçimleri generic'e bağlıdır; standart, bu değerlerin analiz sırasında bilinmesini ister. Çözüm: `case` yerine `if/elsif` kullanmak. `-frelaxed` bu hatayı gidermez.

**`type of a shared variable must be a protected type`**
VHDL-2002 ve sonrasında paylaşılan değişkenin türü `protected` olmalıdır. Bu kurala uymayan kodda (eski tasarımlarda ya da UVVM gibi kitaplıklarda, Ek H) `-frelaxed` hatayı uyarıya çevirir.

**`cannot find entity or configuration ...`**
Birim kütüphanede yoktur: analiz hatayla bitmiştir, ad yanlış yazılmıştır, `-e` başka bir dizinde çalıştırılmıştır ya da adımlarda farklı `--std` değerleri verilmiştir (`--std=08` ile varsayılan standart ayrı kütüphane dosyaları kullanır; üç adımda aynı değer verilir, F.2). İlk hata iletisine bakılır. Büyük/küçük harf farkı sorun çıkarmaz; GHDL adları küçük harfe çevirir.

**`... is obsoleted by ...`**
Bir birim analiz edildikten sonra, bağlı olduğu dosya yeniden analiz edilmiştir; kütüphanedeki kayıt eskimiştir. Çözüm: dosyaları bağımlılık sırasıyla yeniden analiz etmek; gerekirse çalışma kütüphanesi `ghdl --remove --std=08` ile temizlenir (`--std` değeri analizdekiyle aynı olmalıdır; `--std=08` kendi kütüphane dosyasını kullanır).

**`(assertion failure): SIM DONE` ve ardından simülasyonun hatayla bittiği iletisi**
Testbench kendini `assert false ... severity failure` ile sonlandırmıştır; beklenen durumdur.

**Simülasyon bitmiyor**
Sık görülen nedenler: saat süreci sürekli çalışırken testbench kendini sonlandırmıyordur ya da sonlandırma ifadesine ulaşılamıyordur (ör. `wait until rising_edge(...)` gelmeyecek bir kenarı bekliyordur, Ek E.7); ya da generic değeri küçültülmediği için çok uzun bir süre simüle ediliyordur (Ek E.3). Süre `--stop-time` ile sınırlanabilir (F.2).

**Dalga formu dosyası çok büyük**
Nedeni genellikle küçültülmemiş bir generic'tir (Ek E.3).

**Türkçe karakterler bozuk görünüyor**
`ders27/i2c_master.vhd` dosyası UTF-8 değil, Windows-1254 kodlamasındadır; metin düzenleyicide bu kodlamayla açılır.

## F.4 GHDL'nin reddettiği dosyalar

`apis_anatolia` deposunun `VHDL_ile_FPGA_PROGRAMLAMA` klasöründeki 86 `.vhd` dosyasının tamamı, ders ders, `--std=08 -fsynopsys` seçenekleriyle GHDL 4.1.0'dan geçirildi. 69'u analizden geçti, 17'si geçmedi. Derslerde Vivado ile kullanılan ama kendi içindeki bir uyumsuzluk yüzünden reddedilen dosyalar:

| Dosya | Bölüm | Sorun | Çözüm |
|---|---|---|---|
| `ders20/block_ram.vhd`, `ders22/block_ram.vhd`, `ders22/top.vhd` | 33 | Fonksiyon gövdesi bildirime uymuyor | Gövdeye `in` eklemek ya da `-frelaxed` |
| `ders24/lfsr.vhd`, `ders24/tb_lfsr.vhd` | 34 | Aggregate'te `others` ile birlikte yerel olarak statik olmayan seçim | `f_seed` fonksiyonu; testbench'te `(others => '0')` |
| `ders27/i2c_master.vhd`, `ders28/i2c_master.vhd` | 35 | `case` seçimi yerel olarak statik değil | `if/elsif` |

Geçmeyen öbür on dosyanın nedeni ders kodundaki bir uyumsuzluk değildir:

- `ders5/vhdl_file_example.vhd`, hiçbir araçta derlenmeyecek satırlar içeren bir söz dizimi örneğidir (Bölüm 26.3).
- `ders20/tb_block_ram.vhd` ve `ders36/top_1531.vhd`, `ram_pkg` paketini arar; paket, `block_ram.vhd` düzeltilip önce analiz edilince bulunur. `ders36` klasöründe o dosya yoktur, `ders22`'dekinin düzeltilmiş hâli kullanılabilir.
- `ders20` altındaki üç `blk_mem_gen` dosyası Vivado'nun ürettiği IP dosyalarıdır; ikisi şifrelidir.
- `ders4` klasöründeki dört dosya (`numeric_std.vhd`, `std_logic_arith.vhd`, `std_logic_textio.vhd`, `std_logic_unsigned.vhd`) IEEE ve Synopsys paketlerinin kopyalarıdır; GHDL bu paketleri kendi içinde getirir, dosyaların derlenmesi gerekmez.
