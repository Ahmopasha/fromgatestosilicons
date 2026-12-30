# Bölüm 82 — AXI: Protokolün Kendisi

İlk yedi derste AXI çoğunlukla arka planda kaldı. Hocanın ifadesiyle,
buraya kadar IP'ler menülere tıklanarak, o kabloların içinde ne aktığı
bilinmeden bağlandı. Bu ders o kabloların içini açıyor.

Teorik bir ders — ekranda ARM'ın kendi spesifikasyon PDF'leri var, kod
yazılmıyor. Ama anlatılan sinyal yapısının depoda karşılığı bulunduğu
için örnekler gerçek IP'lerin port listeleri üzerinden veriliyor.

## 82.1 AMBA: kökeni ve lisansı

AXI (Advanced eXtensible Interface), ARM'ın **AMBA** (Advanced
Microcontroller Bus Architecture) standardının bir parçası. Hocanın
vurguladığı nokta lisans modeli: standart telifsiz (royalty-free)
olduğu için Xilinx gibi firmalar bunu benimseyebilmiş.

Lisansın telifsiz olduğu ARM'ın kendi belgesinden doğrulanabiliyor. AMBA AXI
spesifikasyonunun başındaki lisans metni, ARM'ın uyumlu ürün geliştirmek,
üretmek ve satmak için süresiz, dünya çapında ve **telif ücreti
gerektirmeyen** bir kullanım hakkı tanıdığını söylüyor. Spesifikasyon
ARM'ın sitesinden ücretsiz indirilebiliyor.

Sonucu şu: Zynq'te PS ile PL arasındaki bellek eşlemeli veri trafiği
ARM'ın tasarladığı bir protokolle akıyor, ama Xilinx bunun için ARM'a
telif ödemiyor. (EMIO sinyalleri, kesmeler ve PL saatleri AXI değildir.)
Intel/Altera, Microchip ve birçok IP satıcısı da aynı protokolü
kullanıyor; telifsiz lisans bu yaygınlığın etkenlerinden biridir.

## 82.2 Beş kanal

Bellek eşlemeli AXI'nin temel yapısı, okuma ve yazmanın **ayrı** kanallara bölünmesi:

| Kanal | Kısaltma | Yön | Taşıdığı |
|---|---|---|---|
| Write Address | AW | master → slave | Nereye yazılacak |
| Write Data | W | master → slave | Yazılacak veri |
| Write Response | B | slave → master | Yazma sonucu |
| Read Address | AR | master → slave | Nereden okunacak |
| Read Data | R | slave → master | Okunan veri |

ARM belirtiminin güncel sürümleri master için Manager, slave için
Subordinate terimini kullanır; bu bölümde araçlarda ve kodda geçen adlar
korunmuştur.

Beş kanalın her biri kendi el sıkışmasını yapar; okuma ve yazma yolları
birbirinden bağımsızdır. Yine de sıra kuralları vardır: yazma yanıtı (B)
ancak adres ve son veri kabul edildikten sonra, okuma verisi (R) ancak
okuma adresi kabul edildikten sonra gelebilir. Kanalların ayrı olmasının
iki pratik sonucu var:

- Bir okuma ile bir yazma **aynı anda** yürüyebilir.
- Master, yanıtı beklemeden birden fazla işlem başlatabilir (AXI4-Lite'ta
  kimlik sinyali olmadığından yanıtlar sırayla döner).

Adres ve verinin ayrı kanallarda olması ilk bakışta gereksiz karmaşıklık
gibi görünür. Ayrımın yararı en çok burst'te görülür: bir adresin
ardından çok sayıda veri akarken adres kanalı boş kalır ve bir sonraki
işlemin adresi önden verilebilir.

## 82.3 `valid` / `ready` el sıkışması

AXI'nin bütün kanalları aynı el sıkışmayı kullanır. Her kanalda el
sıkışmayı yürüten iki sinyal vardır:

- **`valid`** — kaynak der ki: "verim hazır, kanalda duruyor".
- **`ready`** — hedef der ki: "alabilirim".

Kaynak, o kanalda bilgiyi gönderen taraftır: AW, W ve AR'de master, B ve
R'de slave; hedef karşı taraftır.

**Aktarım, ikisinin aynı yükselen saat kenarında birlikte '1' olduğu
çevrimde gerçekleşir.** Başka hiçbir koşul yok.

Bunu soyut bırakmamak için, depodaki `mba_ledsw_v1_0` IP'sine (Bölüm 80)
tek bir 32 bitlik yazma yapıldığında simülasyonda (GHDL) görülen çevrim
dizisi aşağıdadır. Sütunlarda `v` `valid`'i, `r` `ready`'yi gösterir; örneğin
`AWv`, `awvalid` demektir.

```
çev | AWv AWr | Wv Wr | Bv Br
 1  |  0   0  |  0  0 |  0  0     boşta
 2  |  1   0  |  1  0 |  0  1     master hazır, slave henüz değil
 3  |  1   1  |  1  1 |  0  1     ← AW ve W aktarımı BU çevrimde oldu
 4  |  0   0  |  0  0 |  1  1     ← B aktarımı: yazma tamamlandı
 5  |  0   0  |  0  0 |  0  0     boşta
```

İkinci çevrimde master hem adresi hem veriyi sunuyor ama slave hazır
değil, aktarım olmuyor. Üçüncü çevrimde slave iki kanalda da `ready`
veriyor — aktarım burada gerçekleşiyor. Dördüncü çevrimde slave yanıt
kanalından "tamam" diyor.

Okuma tarafındaki dizi de aynı kalıptadır:

```
çev | ARv ARr | Rv Rr
 1  |  1   0  |  0  1     master adresi sundu
 2  |  1   1  |  0  1     ← AR aktarımı
 3  |  0   0  |  1  1     ← R aktarımı: veri geldi
```

**Bu IP'de, master adresi ve veriyi birlikte sunar ve
`bready`/`rready`'yi baştan '1' tutarsa her iki işlem de üç saat çevrimi
sürer.** 100 MHz'de bu 30 nanosaniye eder.
Bölüm 79.4'teki yoklama döngüsü tahminini bu rakam netleştiriyor: IP'nin
kendi tarafındaki maliyet bir okuma artı bir yazma için 60 ns. Gerçek
sistemdeki toplam süre bundan daha uzun olur — arada AXI Interconnect,
PS'nin iç ara bağlantısı ve işlemcinin kendi buyruk yürütmesi var. Yani
60 ns bir **alt sınır**; simülasyondan gelir, kartta ölçülmüş değildir.

El sıkışmanın iki kuralı daha var. Birincisi: **`valid` bir kez '1'
yapıldıktan sonra, aktarım gerçekleşene kadar '1' kalmak zorundadır**;
kaynak sunduğu bilgiyi bu süre içinde ne geri çekebilir ne de
değiştirebilir. İkincisi: kaynak, `valid`'i '1'
yapmak için `ready`'yi bekleyemez; hedef ise `ready` vermek için
`valid`'i bekleyebilir. Kilitlenmeyi (deadlock) önleyen bu ikinci
kuraldır: iki taraf da birbirini beklerse aktarım hiç başlamaz. Bölüm
80.1'deki "bu satırın ötesini değiştirme" uyarısına uymak, bu tür
kuralları gerçekleyen hazır mantığın bozulmasını da önler (hazır mantığın
kendi eksiği için bkz. 82.8).

## 82.4 Üç AXI türü

Hoca Zynq'te üç AXI türü kullanıldığını özetliyor. Depoda üçünün de
gerçek örneği bulunduğu için, aralarındaki farkı sayarak göstermek
mümkün:

| Tür | Depodaki örnek | Sinyal sayısı |
|---|---|---|
| **AXI4-Lite** | `ders6/mba_ledsw_v1_0.vhd` (`s00_axi`) | **21** |
| **AXI4-Full** | `ders9/uart_axifull_v1_0.vhd` (`s01_axi`) | **46** |
| **AXI4-Stream** | `ders17/axis_coprocessor_v1_0.vhd` (`s00_axis`) | **6** |

Bu sayılar, saat ve reset dahil, depodaki IP'lerin kullandığı
sinyallerdir; yine de üç protokolün yaklaşımını özetler. ARM belirtimindeki adlar AXI4, AXI4-Lite
ve AXI4-Stream'dir; "AXI4-Full", AXI4 için Xilinx çevresinde yaygın
kullanılan addır.

**AXI4-Lite — 21 sinyal.** Tek tek yazmaç okuma/yazma. Burst yok. Kontrol
ve durum yazmaçları için. Bölüm 80 ve 81'de kullanılan tür.

**AXI4-Full — 46 sinyal.** Burst destekli. Adres bir kez verilir,
arkasından onlarca veri peş peşe akar. Yüksek başarım gereken veri
aktarımı için.

**AXI4-Stream — bu IP'de 6 sinyal.** Bellek adresi
yoktur. Veri su gibi akar. Kamera, ADC, sayısal filtre gibi sürekli veri
kaynakları için.

## 82.5 Lite'tan Full'e: 25 ek sinyal

İki protokolün sinyal kümeleri karşılaştırıldığında dikkate değer bir
sonuç çıkıyor: **Lite'ta olup Full'de olmayan hiçbir sinyal yok.** Lite,
Full'ün tam bir alt kümesi. Full'ün eklediği 25 sinyal şunlar:

| Grup | Sinyaller | Sayı | İş |
|---|---|---|---|
| Kimlik | `awid`, `bid`, `arid`, `rid` | 4 | İşlemleri etiketler; yanıtlar sırasız dönebilir |
| Burst tanımı | `awlen`, `awsize`, `awburst`, `arlen`, `arsize`, `arburst` | 6 | Kaç veri, her biri kaç bayt, adres nasıl ilerleyecek |
| Burst sonu | `wlast`, `rlast` | 2 | "Bu son veri" işareti |
| Nitelik / QoS | `awlock`, `awcache`, `awqos`, `awregion`, `arlock`, `arcache`, `arqos`, `arregion` | 8 | Önbellekleme/tamponlama, özel (exclusive) erişim, hizmet kalitesi, bölge |
| Kullanıcı | `awuser`, `wuser`, `buser`, `aruser`, `ruser` | 5 | Serbest kullanım alanı |

Bu tabloyu okumanın kolay yolu: **burst'ün doğrudan bedeli ikinci ve
üçüncü gruptur.** `len`/`size`/`burst` sinyalleri kaç veri geleceğini,
her birinin kaç bayt olduğunu ve adresin nasıl ilerleyeceğini bildirir;
`last` son veriyi açıkça işaretler (uzunluk `awlen`/`arlen`'den de
bilinir). Kimlik sinyalleri ise işlemleri etiketler ve farklı kimlikli
yanıtların sırasız dönebilmesini sağlar; kimlik olmadan da birden çok
işlem bekletilebilir, ama yanıtlar sırayla döner.

Son iki grup işlemin niteliğini bildirir: `cache` önbellekleme/tamponlama
özniteliğini, `lock` özel (exclusive) erişimi taşır. `qos` ve `region`
çoğu basit tasarımda sabit sıfıra bağlanır; `user` sinyalleri de çoğu
zaman kullanılmaz.

Bölüm 80.2'de verilen satır sayısı farkının (394'e karşı 653) bir bölümü,
burst gibi ek özelliklerin gerektirdiği protokol mantığından gelir.

## 82.6 AXI-Stream: adresin olmadığı yer

`ders17/axis_coprocessor_v1_0.vhd` dosyasındaki `s00_axis` arayüzünün
kullandığı altı sinyal:

```
aclk  aresetn  tvalid  tready  tdata  tlast
```

Belirtim ayrıca isteğe bağlı `tkeep`, `tstrb`, `tid`, `tdest` ve `tuser`
sinyallerini tanımlar; yukarıdakilerden `tlast`, `tdata` ve `tready` de
isteğe bağlıdır.

`valid`/`ready` el sıkışması aynen duruyor — protokol ailesinin ortak
paydası. `tdata` veri. `tlast` paketin sonunu işaretliyor.

Eksik olan şey **adres**. Ne `awaddr` var ne `araddr`. Çünkü stream'de
bellek adresi yoktur: veri bir kaynaktan bir hedefe akar, arada bir
bellek haritası bulunmaz. Birden çok hedef varsa yönlendirme isteğe bağlı
`tdest` sinyaliyle yapılabilir.

Bunun bedeli de var: akışın içinden istenen bir değer seçilip okunamaz,
rastgele erişim yapılamaz. Veri geldikçe alınır; alınamıyorsa `tready`
düşürülerek kaynak bekletilir (backpressure).

## 82.7 Bir IP'de birden fazla arayüz

Depodaki iki IP, protokollerin nasıl birlikte kullanıldığını gösteriyor.
Bu, Zynq tasarımlarında sık görülen bir kalıptır:

**`ders9/uart_axifull_v1_0.vhd`** — iki AXI portu:

- `s00_axi` → AXI4-Lite (21 sinyal): kontrol yazmaçları
- `s01_axi` → AXI4-Full (46 sinyal): toplu veri

**`ders17/axis_coprocessor_v1_0.vhd`** — üç port:

- `s00_axi` → AXI4-Lite: hangi işlemin yapılacağını seçen kontrol
  (`operation` portu buradan besleniyor)
- `s00_axis` → AXI4-Stream slave: gelen veri akışı
- `m00_axis` → AXI4-Stream master: sonuç akışı

Kalıp tek cümlede: **kontrol Lite'tan, veri Full ya da Stream'den.**
İşlemci ayarları Lite üzerinden yapar (nadiren, tek tek), asıl veri
başka bir yoldan yüksek hızda akar. Bölüm 76.4'teki port tablosunun
GP ve HP diye ikiye ayrılması da benzer bir iş bölümüdür. Zynq-7000'in PS
tarafındaki GP, HP ve ACP portları AXI3'tür (AXI4'ten önceki sürüm); PL'deki
AXI4 IP'lerle aradaki protokol dönüşümünü AXI Interconnect ya da SmartConnect yapar.

## 82.8 "Tekerleği yeniden icat etmeyin"

Hocanın bu dersteki mesleki öğüdü: AXI protokolünü, özellikle
`valid`/`ready` el sıkışmasını VHDL'de sıfırdan yazmak hata yapmaya çok
müsait bir iştir. Hocaya göre Xilinx'in "Create and Package IP" sihirbazı
bu iskeleti hazır üretiyor; geliştiricinin işi büyük ölçüde "user logic"
kısmına odaklanmak.

Bölüm 80 ve 81'in rakamları, kodun ne kadarının hazır geldiğini
gösteriyor:

| | Satır |
|---|---|
| Sihirbazın ürettiği protokol iskeleti | 394 |
| Hocanın yazdığı kullanıcı mantığı | 3 |
| Hocanın yoruma aldığı satır | 3 |

`mba_ledsw_v1_0.vhd` ve `mba_ledsw_v1_0_S00_AXI.vhd` dosyalarından oluşan
517 satırlık tasarımın (394 satırı `mba_ledsw_v1_0_S00_AXI.vhd` içindeki
protokol iskeleti) büyük bölümü sihirbazdan hazır geldi; elle yapılan
iş 3 satır kullanıcı mantığı, yoruma alınan 3 satır ve eklenen port ile
port eşlemesi satırlarıdır. Bölüm 81.4'te görüldüğü gibi, asıl beceri
gerektiren kısım yazmak değil, doğru satırları bulup **devre dışı
bırakmaktı**.

**Hazır iskelet de kusursuz değil.** Bu kitap için yapılan bir sınamada
IP'ye, ilk okumanın yanıtı daha alınmamışken (`rready` 10 çevrim 0'da
tutularak) ikinci bir okuma adresi verildi. İskelet iki adresi de kabul
etti, ama yalnızca bir yanıt döndürdü: birinci okumanın verisi doğru geldi,
ikinci okumanın yanıtı hiç gelmedi. Oysa kabul edilen her adres bir yanıt
gerektirir. Yazma kanalında aynı sınama sorunsuz geçti (iki adres, iki
yanıt). Vivado şablonundaki bu kusur bağımsız olarak da
yayımlanmıştır (ZipCPU blogu, "Fixing Xilinx's Broken AXI-lite Design in
VHDL", 22 Mayıs 2021). Bir okuma bitmeden yenisini başlatmayan bir
master'da bu durum doğmaz; genel çözüm, `axi_arready`'yi bekleyen yanıt
alınana kadar 1 yapmamaktır.

Bu çözüm iskelette tek satırlık bir değişikliktir. `axi_arready`'yi üreten
process'teki koşula, bekleyen bir yanıt olmaması ya da o yanıtın bu çevrimde
alınıyor olması eklenir:

```vhdl
-- önce
if (axi_arready = '0' and S_AXI_ARVALID = '1') then
-- sonra
if (axi_arready = '0' and S_AXI_ARVALID = '1' and (axi_rvalid = '0' or S_AXI_RREADY = '1')) then
```

İki hâl aynı sınamalardan geçirildi. İkinci sınamada `valid` ve `ready`
sinyalleri rastgele çevrimlerde bekletilir ve gelen her veri, yazmaçta
bulunması gerekenle karşılaştırılır:

| Sınama | İskeletin aslı | Düzeltilmiş hâl |
|---|---|---|
| `rready` 0 iken iki okuma | 2 adres, 1 yanıt | 2 adres, 2 yanıt |
| 5.000 rastgele okuma | 3.723 yanıt | 5.000 yanıt |
| Bunlardan beklenen veriyi taşımayanlar | 2.765 | 0 |
| Rastgele yazmalar | Hepsi yanıtlandı | Hepsi yanıtlandı |

Aslındaki 2.765 yanlış verinin nedeni bozulma değil kaymadır: bir yanıt
yitince master sonraki yanıtı bir önceki adresin yanıtı sanar. Düzeltme
kaynak açısından bedelsizdir; Yosys iki hâlde de 51 LUT ve 138 flip-flop
sayıyor. Betikler `dogrulama/kisim-4` klasöründedir.

## 82.9 BFM ve UVVM: doğrulama katmanı

Videonun sonunda hoca, daha önce yazdığı bir **UVVM** (Universal VHDL
Verification Methodology) testbench'ini gösterip AXI **BFM** (Bus
Functional Model) yapısını anlatıyor.

BFM'nin fikri şu: testbench'te `awvalid`, `awready`, `wdata` gibi
sinyalleri tek tek sürmek yerine, protokolü bilen hazır bir model
kullanılır ve tek satırda "şu adrese şunu yaz" denir. Bölüm 80.7'deki
`axi_yaz` / `axi_oku` yordamları ilkel bir BFM'dir. UVVM ise bu tür
BFM'leri (ör. AXI4-Lite BFM'si) hazır sunan bir VHDL doğrulama
kütüphanesidir.

Videoda gösterilen testbench bu depoda değil, hocanın
github.com/mbaykenar/apis_anatolia deposunda, `website/axilite_uvvm/`
klasöründedir. İçindeki
`mba_ledsw_v1_0.vhd` ve `mba_ledsw_v1_0_S00_AXI.vhd` dosyaları
`ders6/`dekilerle birebir aynıdır; yanında 206 satırlık `tb_axilite.vhd`
durur.

Testbench'in çekirdeği, kısaltılmış haliyle şöyledir (kaynakta adres ve
veri `v_addr`/`v_data` değişkenleriyle verilir):

```vhdl
sw_i <= x"3C";
-- read the switch value and check, which is the reg0 of axi lite registers
axilite_check(c_reg0_addr, x"0000003C", "0x3C expected");
-- write switch value to leds register, which is reg1 of axi lite registers
axilite_write(c_reg1_addr, x"0000003C", "0x3C is written");
check_value(led_o, x"3C", ERROR, "");
```

Sabitler dosyanın başında: `c_reg0_addr = x"0"`, `c_reg1_addr = x"4"`.

Testbench iki şeyi sınar:

1. Adres `0x0` okunduğunda anahtar değeri (`0x3C`) döner.
2. Adres `0x4`'e `0x3C` yazıldığında `led_o` aynı değeri alır.

Hocanın testbench'i, UVVM'nin güncel sürümü (`uvvm_util` 2.22.1) ve GHDL
4.1.0 ile değiştirilmeden derlenip çalıştırıldı (Ek H.2): iki sınama da
geçti, `ERROR` ve `FAILURE` sayısı 0, son ileti `Simulation SUCCESS`.

Kaynak kod, testbench ve hocanın yorum satırları (*"which is the reg0"*,
*"which is reg1"*) aynı yazmaç haritasını verir: `0x0` (reg0) anahtarlar,
`0x4` (reg1) LED'ler. Kolay karıştırılan bir noktadır (Bölüm 80.8).

## 82.10 Sıradaki: AXI4-Full

Hoca bir sonraki derste AXI4-Full ile yeni bir custom IP tasarlanacağını
söylüyor. Depodaki karşılığı `ders9/` klasörü: dört VHDL dosyası, toplam
1.513 satır. Bu bölümde sayılan ek sinyallerden özellikle burst ile
ilgili olanların ne işe yaradığı Bölüm 83'te somutlaşacak.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 8. dersine dayanır; kod:
github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders6, ders9 ve
ders17 klasörleri; 82.9'daki testbench için
github.com/mbaykenar/apis_anatolia deposunun axilite_uvvm klasörü.
✔ Kodla doğrulandı: sinyal sayıları, Lite–Full farkı, çoklu arayüz
yapısı, yazmaç haritası ve satır sayıları. ✔ Çalıştırılarak doğrulandı
(GHDL): çevrim dizileri, 82.8'deki okuma yanıtı kaybı, hocanın UVVM
testbench'i. ◐ Belgeden
doğrulandı: AMBA lisansı, el sıkışma ve kanal sıra kuralları (ARM AMBA
AXI). ○ Videoya özgü: hocanın hazır iskelet öğüdü ve BFM/UVVM tanıtımı.*
