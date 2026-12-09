# Bölüm 82 — AXI: Protokolün Kendisi

İlk yedi derste AXI hep vardı ama hiç görünmedi. Hocanın kendi
ifadesiyle: menülere tıklayıp IP'leri bağladılar, o kabloların içinde ne
aktığını bilmeden. Bu ders o kabloların içini açıyor.

Teorik bir ders — ekranda ARM'ın kendi spesifikasyon PDF'leri var, kod
yazılmıyor. Ama anlatılan her şeyin depodaki karşılığı bulunabildiği
için bu bölüm büyük ölçüde koddan doğrulanabildi.

## 82.1 AMBA: kökeni ve lisansı

AXI (Advanced eXtensible Interface), ARM'ın **AMBA** (Advanced
Microcontroller Bus Architecture) standardının bir parçası. Hocanın
vurguladığı nokta lisans modeli: standart telifsiz (royalty-free)
olduğu için Xilinx gibi firmalar bunu benimseyebilmiş.

Bu iddia ARM'ın kendi belgesinden doğrulanabiliyor. AMBA AXI
spesifikasyonunun başındaki lisans metni, ARM'ın uyumlu ürün geliştirmek,
üretmek ve satmak için süresiz, dünya çapında ve **telif ücreti
gerektirmeyen** bir kullanım hakkı tanıdığını söylüyor. Spesifikasyon
ARM'ın sitesinden ücretsiz indirilebiliyor.

Sonucu şu: Zynq'te PS ile PL arasındaki bütün trafik ARM'ın tasarladığı
bir protokolle akıyor, ama Xilinx bunun için ARM'a telif ödemiyor. Aynı
sebeple Intel/Altera, Microchip ve sayısız IP satıcısı da aynı protokolü
kullanıyor — AXI'nin fiilî standart haline gelmesinin nedeni teknik
üstünlüğünden çok bu lisans modeli.

## 82.2 Beş kanal

AXI'nin temel yapısı, okuma ve yazmanın **ayrı ve bağımsız** kanallara
bölünmesi:

| Kanal | Kısaltma | Yön | Taşıdığı |
|---|---|---|---|
| Write Address | AW | master → slave | Nereye yazılacak |
| Write Data | W | master → slave | Yazılacak veri |
| Write Response | B | slave → master | Yazma sonucu |
| Read Address | AR | master → slave | Nereden okunacak |
| Read Data | R | slave → master | Okunan veri |

Beş kanalın hepsi birbirinden bağımsız çalışır. Bunun iki pratik sonucu
var:

- Bir okuma ile bir yazma **aynı anda** yürüyebilir.
- Master, yanıtı beklemeden birden fazla işlem başlatabilir (AXI4-Full'de;
  Lite'ta sınırlı).

Adres ve verinin ayrı kanallarda olması ilk bakışta gereksiz karmaşıklık
gibi görünür. Gerekçesi burst'te ortaya çıkıyor: bir adres verip yüzlerce
veri yollayabilmek için adresin veriden ayrılmış olması gerekir.

## 82.3 `valid` / `ready` el sıkışması

AXI'nin tamamı tek bir kuralın üzerine kurulu. Her kanalda iki sinyal
vardır:

- **`valid`** — kaynak der ki: "verim hazır, kanalda duruyor".
- **`ready`** — hedef der ki: "alabilirim".

**Aktarım, ikisinin aynı yükselen saat kenarında birlikte '1' olduğu
çevrimde gerçekleşir.** Başka hiçbir koşul yok.

Bunu soyut bırakmamak için Bölüm 80.7'deki testbench'e her saat çevriminde
kanal durumlarını basan bir izleyici ekledim. Depodaki IP'ye tek bir
32 bitlik yazma yapıldığında gerçekleşen tam dizi:

```
çev | AWv AWr | Wv Wr | Bv Br
 2  |  0   0  |  0  0 |  0  0     boşta
 3  |  1   0  |  1  0 |  0  1     master hazır, slave henüz değil
 4  |  1   1  |  1  1 |  0  1     ← AW ve W aktarımı BU çevrimde oldu
 5  |  0   0  |  0  0 |  1  1     ← B aktarımı: yazma tamamlandı
 6  |  0   0  |  0  0 |  0  0     boşta
```

Üçüncü çevrimde master hem adresi hem veriyi sunuyor ama slave hazır
değil, aktarım olmuyor. Dördüncü çevrimde slave iki kanalda da `ready`
veriyor — aktarım burada gerçekleşiyor. Beşinci çevrimde slave yanıt
kanalından "tamam" diyor.

Okuma tarafı da aynı kalıpta:

```
çev | ARv ARr | Rv Rr
17  |  1   0  |  0  1     master adresi sundu
18  |  1   1  |  0  1     ← AR aktarımı
19  |  0   0  |  1  1     ← R aktarımı: veri geldi
```

**Her iki işlem de üç saat çevrimi sürüyor.** 100 MHz'de 30 nanosaniye.
Bölüm 79.4'teki yoklama döngüsü tahminini bu rakam netleştiriyor: IP'nin
kendi tarafındaki maliyet bir okuma artı bir yazma için 60 ns. Gerçek
sistemdeki toplam süre bundan daha uzun olur — arada AXI Interconnect,
PS'in iç ara bağlantısı ve işlemcinin kendi buyruk yürütmesi var. Yani
60 ns bir **alt sınır**, ölçüm değil.

El sıkışmanın kritik bir kuralı daha var: **`valid` bir kez '1'
yapıldıktan sonra, aktarım gerçekleşene kadar '1' kalmak zorundadır.**
Master fikrini değiştirip işlemi geri çekemez. Bu kural olmasaydı kilit
(deadlock) durumları kaçınılmaz olurdu. Bölüm 80.1'deki "bu satırın
ötesini değiştirme" uyarısının arkasındaki asıl sebep de bu tür
kurallar.

## 82.4 Üç AXI türü

Hoca Zynq'te üç AXI türü kullanıldığını özetliyor. Depoda üçünün de
gerçek örneği bulunduğu için, aralarındaki farkı sayarak göstermek
mümkün:

| Tür | Depodaki örnek | Sinyal sayısı |
|---|---|---|
| **AXI4-Lite** | `ders6/mba_ledsw_v1_0.vhd` (`s00_axi`) | **21** |
| **AXI4-Full** | `ders9/uart_axifull_v1_0.vhd` (`s01_axi`) | **46** |
| **AXI4-Stream** | `ders17/axis_coprocessor_v1_0.vhd` (`s00_axis`) | **6** |

Bu üç sayı, üç protokolün felsefesini özetliyor.

**AXI4-Lite — 21 sinyal.** Tek tek yazmaç okuma/yazma. Burst yok. Kontrol
ve durum yazmaçları için. Bölüm 80 ve 8'de kullanılan tür.

**AXI4-Full — 46 sinyal.** Burst destekli. Adres bir kez verilir,
arkasından onlarca veri peş peşe akar. Yüksek başarım gereken veri
aktarımı için.

**AXI4-Stream — 6 sinyal.** Adres kavramı **yok**. Veri su gibi akar.
Kamera, ADC, sayısal filtre gibi sürekli veri kaynakları için.

## 82.5 Lite'tan Full'e: 25 ek sinyal

İki protokolün sinyal kümelerini karşılaştırdım ve dikkate değer bir
sonuç çıktı: **Lite'ta olup Full'da olmayan hiçbir sinyal yok.** Lite,
Full'ün tam bir alt kümesi. Full'ün eklediği 25 sinyal şunlar:

| Grup | Sinyaller | Sayı | İş |
|---|---|---|---|
| Kimlik | `awid`, `bid`, `arid`, `rid` | 4 | İşlemleri etiketler; yanıtlar sırasız dönebilir |
| Burst tanımı | `awlen`, `awsize`, `awburst`, `arlen`, `arsize`, `arburst` | 6 | Kaç veri, her biri kaç bayt, adres nasıl ilerleyecek |
| Burst sonu | `wlast`, `rlast` | 2 | "Bu son veri" işareti |
| Nitelik / QoS | `awlock`, `awcache`, `awqos`, `awregion`, `arlock`, `arcache`, `arqos`, `arregion` | 8 | Önbellekleme, kilitleme, hizmet kalitesi |
| Kullanıcı | `awuser`, `wuser`, `buser`, `aruser`, `ruser` | 5 | Serbest kullanım alanı |

Bu tabloyu okumanın kolay yolu: **ilk üç grup burst'ün bedelidir.**
Kimlik sinyalleri olmadan birden fazla işlemi aynı anda yürütemezsiniz;
uzunluk/boyut sinyalleri olmadan slave kaç veri geleceğini bilemez;
`last` sinyali olmadan burst'ün nerede bittiği anlaşılmaz.

Son iki grup ise isteğe bağlı süslemeler. `qos` ve `region` çoğu basit
tasarımda sabit sıfır bağlanır; `user` sinyalleri de çoğu zaman
kullanılmaz.

Bölüm 80.2'de not ettiğim satır sayısı farkı (393'e karşı 652) bu 25
sinyalin protokol mantığındaki karşılığı.

## 82.6 AXI-Stream: adresin olmadığı yer

Altı sinyal:

```
aclk  aresetn  tvalid  tready  tdata  tlast
```

`valid`/`ready` el sıkışması aynen duruyor — protokol ailesinin ortak
paydası. `tdata` veri. `tlast` paketin sonunu işaretliyor.

Eksik olan şey **adres**. Ne `awaddr` var ne `araddr`. Çünkü stream'de
"nereye" sorusunun anlamı yok: veri bir noktadan çıkıp bir noktaya
gidiyor, arada bir bellek haritası bulunmuyor.

Bunun bedeli de var: bir stream'i durdurup içinden bir değer okuyamaz,
rastgele erişim yapamazsınız. Veri gelir, alırsınız; almazsanız
`tready`'yi düşürüp kaynağı beklettirirsiniz (backpressure).

## 82.7 Bir IP'de birden fazla arayüz

Depodaki iki IP, protokollerin nasıl birlikte kullanıldığını gösteriyor.
Bu kalıp Zynq tasarımının standardı:

**`ders9/uart_axifull_v1_0.vhd`** — iki AXI portu:
- `s00_axi` → AXI4-Lite (21 sinyal): kontrol yazmaçları
- `s01_axi` → AXI4-Full (46 sinyal): toplu veri

**`ders17/axis_coprocessor_v1_0.vhd`** — üç port:
- `s00_axi` → AXI4-Lite: hangi işlemin yapılacağını seçen kontrol
  (`operation` portu buradan besleniyor)
- `s00_axis` → AXI-Stream slave: gelen veri akışı
- `m00_axis` → AXI-Stream master: sonuç akışı

Kalıp tek cümlede: **kontrol Lite'tan, veri Full ya da Stream'den.**
İşlemci ayarları Lite üzerinden yapar (nadiren, tek tek), asıl veri
başka bir yoldan yüksek hızda akar. Bölüm 76.4'teki port tablosunun
neden GP ve HP diye ikiye ayrıldığı da aynı mantık.

## 82.8 "Tekerleği yeniden icat etmeyin"

Hocanın bu dersteki mesleki öğüdü: AXI protokolünü, özellikle
`valid`/`ready` el sıkışmasını VHDL'de sıfırdan yazmak hata yapmaya çok
müsait bir iştir. Xilinx'in "Create and Package IP" sihirbazı bu iskeleti
güvenilir biçimde üretiyor; geliştiricinin işi yalnızca "user logic"
kısmına odaklanmak.

Bölüm 80 ve 8'in rakamları bu öğüdü doğruluyor:

| | Satır |
|---|---|
| Sihirbazın ürettiği protokol iskeleti | 393 |
| Hocanın yazdığı kullanıcı mantığı | 3 |
| Hocanın **sildiği** (yoruma aldığı) satır | 3 |

516 satırlık tasarımın 510'u yazılmadı. Ve Bölüm 81.4'te görüldüğü gibi,
asıl beceri gerektiren kısım yazmak değil, doğru yerlerden **çıkarmaktı**.

## 82.9 BFM ve UVVM: doğrulama katmanı

Videonun sonunda hoca, daha önce yazdığı bir **UVVM** testbench'ini
gösterip AXI **BFM** (Bus Functional Model) yapısını anlatıyor.

BFM'nin fikri şu: testbench'te `awvalid`, `awready`, `wdata` gibi
sinyalleri tek tek sürmek yerine, protokolü bilen hazır bir model
kullanırsınız ve tek satırda "şu adrese şunu yaz" dersiniz. Bölüm 80.7'de elle yazdığım `axi_yaz` / `axi_oku` yordamları aslında ilkel bir
BFM'di; UVVM bunun olgun ve endüstride kullanılan hali.

**Videoda gösterilen dosyayı buldum.** Bu depoda değil — hocanın diğer
deposunda, `apis_anatolia/website/axilite_uvvm/` klasöründe. İçindeki
`mba_ledsw_v1_0.vhd` ve `mba_ledsw_v1_0_S00_AXI.vhd` dosyaları
`ders6/`dekilerle **birebir aynı** (bayt bayt karşılaştırıldı). Yanında
206 satırlık `tb_axilite.vhd` duruyor.

Testbench'in çekirdeği üç satır:

```vhdl
sw_i <= x"3C";
-- anahtar degerini oku ve kontrol et; bu axi lite yazmaclarindan reg0
axilite_check(c_reg0_addr, x"0000003C", "0x3C expected");
-- anahtar degerini led yazmacina yaz; bu reg1
axilite_write(c_reg1_addr, x"0000003C", "0x3C is written");
check_value(led_o, x"3C", ERROR, "");
```

Sabitler dosyanın başında: `c_reg0_addr = x"0"`, `c_reg1_addr = x"4"`.

**Bu testbench'i bu ortamda koşturdum.** UVVM'i kaynaktan GHDL ile
derledim (yöntem Ek H'da), hocanın dosyalarını hiç değiştirmeden
çalıştırdım. Çıktı:

```
ID_BFM      362.5 ns  axilite_check(A:x"0", x"0000003C")=> OK,
                      received data = x"3C". '0x3C expected'
ID_BFM      512.5 ns  axilite_write(A:x"4", x"0000003C") completed.
                      '0x3C is written'
ID_POS_ACK  612.5 ns  check_value(slv, x"3C") => OK. Value was x"3C".

*** FINAL SUMMARY OF ALL ALERTS ***
              ERROR        :      0         0         0         ok
              FAILURE      :      0         0         0         ok
>> Simulation SUCCESS
```

Üç şey birden kanıtlanıyor:

1. Adres `0x0` okunduğunda anahtar değeri (`0x3C`) geliyor.
2. Adres `0x4`'e yazıldığında LED'ler o değeri alıyor.
3. Hocanın kendi yorum satırları da bunu söylüyor: *"which is the reg0"*
   → anahtarlar, *"which is reg1"* → LED'ler.

Bu, Bölüm 80.8'deki uyuşmazlığın **üçüncü** bağımsız teyidi. Sırasıyla:
depodaki kaynak kodu, benim yazdığım testbench, ve şimdi hocanın kendi
UVVM testbench'i — üçü de aynı şeyi söylüyor, Ders 6'nın video özeti
yanlış.

## 82.10 Sıradaki: AXI4-Full

Hoca bir sonraki derste AXI4-Full ile yeni bir custom IP tasarlanacağını
söylüyor. Depodaki karşılığı `ders9/` klasörü: dört VHDL dosyası, toplam
1.509 satır. Bu bölümde sayılan 25 ek sinyalin ne işe yaradığı orada
somutlaşacak.

---

## Bölüm 82 kaynak notu

- **82.1** — ○ Videoya özgü (tarihçe) + ◐ Belgeden doğrulandı. Telifsiz
  lisans iddiası ARM'ın AMBA AXI spesifikasyonundaki lisans metniyle
  teyit edildi.
- **82.2** — ○ Videoya özgü + ✔ Kodla doğrulandı (kanal ayrımı
  `ders6/mba_ledsw_v1_0.vhd` port listesinden).
- **82.3** — **✔ Kodla doğrulandı.** Çevrim çevrim izler, Bölüm 80.7'nin
  testbench'ine eklenen bir izleyici process ile üretildi; gerçek koşum
  çıktısıdır. 60 ns rakamı **alt sınırdır**, sistem ölçümü değildir.
  "`valid` düşürülemez" kuralı AXI spesifikasyonundan, videoda geçmiyor.
- **82.4** — **✔ Kodla doğrulandı.** Üç sinyal sayısı da depodaki gerçek
  entity port listelerinden programatik olarak sayıldı.
- **82.5** — **✔ Kodla doğrulandı.** 25 ek sinyalin listesi, Lite ve Full
  port kümelerinin küme farkı alınarak çıkarıldı; Lite'ın Full'ün alt
  kümesi olduğu da aynı işlemle görüldü. Gruplandırma ve yorum bana ait.
- **82.6** — ✔ Kodla doğrulandı (`ders17` port listesi). Backpressure
  açıklaması benim eklemem.
- **82.7** — ✔ Kodla doğrulandı. İki IP'nin çoklu arayüz yapısı entity
  port listelerinden.
- **82.8** — ○ Videoya özgü (öğüt) + ✔ Kodla doğrulandı (satır sayıları
  Bölüm 80 ve 8'den).
- **82.9** — **✔ Kodla doğrulandı.** Videoda gösterilen testbench
  `apis_anatolia/website/axilite_uvvm/tb_axilite.vhd` olarak bulundu; IP
  dosyalarının `ders6/` ile birebir aynı olduğu `diff` ile teyit edildi.
  UVVM kaynaktan derlendi ve testbench değiştirilmeden koşturuldu;
  yukarıdaki çıktı gerçektir. (Yalnızca mesajları görünür kılmak için
  bir kopyada `disable_log_msg(ALL_MESSAGES)` satırı yoruma alındı;
  tasarım ve sınama mantığına dokunulmadı.)
- **82.10** — ○ Videoya özgü. Satır sayısı depodan.

---
