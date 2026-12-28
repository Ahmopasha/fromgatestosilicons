# Bölüm 91 — Kendi AXI-Stream IP'n: Aritmetik Yardımcı İşlemci

Serinin son yayınlanmış dersi. Bölüm 90'da hazır bir FIFO kullanılmıştı;
burada sıfırdan bir AXI-Stream IP'si yazılıyor — üstelik sadece veri
taşıyan değil, **veriyi işleyen** bir IP.

Depoda tasarımın tamamı var: `ders17/axis_coprocessor_v1_0.vhd`
(236 satır) ve `ders17/axis_coprocessor_v1_0_S00_AXI.vhd` (395 satır).
Bu bölümdeki davranış açıklamaları bu iki kaynak dosyaya dayanır;
sonuçlar, dosyalar değiştirilmeden GHDL ile çalıştırılarak alınmıştır
(testbench'in çekirdeği Ek I.5'te).

## 91.1 Fikir: yardımcı işlemci

Hocanın çerçevesi: işlemcinin zaten yapacak çok işi olabilir (işletim
sistemi, bir İHA'nın kontrol algoritması, telekomünikasyon hesapları).
Sıralı hesaplar genellikle işlemcide kalır; ama bazı ağır işlemler onun
vaktinin çoğunu alır. Önerilen yol, bu işlemleri yapan özel donanımı PL'ye
koyup AXI-Stream ile beslemektir. Hoca, her aktarımda tek bir toplama, çıkarma ya da çarpma yapan bu örneğin
gerçekçi olmadığını da ekliyor.
PL tek yol değildir: Cortex-A9'da vektör işlemleri için NEON birimi de
vardır (DS190).

Bu, Bölüm 87'nin DMA argümanının bir adım ötesi. Orada işlemci **veri
taşımaktan** kurtarılıyordu; burada **hesaplamaktan**. İkisi de aynı
ilkenin uygulaması: işlemci karar versin, tekrar eden işi donanım
yapsın.

Bölüm 74.2'deki FPGA evrimi anlatısıyla da örtüşüyor. Orada, sık
kullanılan ve genel amaçlı mantıkla verimsiz gerçeklenen işlevlerin sert
bloğa çevrildiği anlatılmıştı; DSP blokları böyle doğmuştu. Yardımcı
işlemci aynı fikrin bir kademe yukarısıdır: donanıma aktarılan işlev tek
bir çarpma yerine bütün bir algoritma olabilir. Bu bölümdeki IP ise her
aktarımda tek bir toplama, çıkarma ya da çarpma yapar; burada yapıyı
gösteren sade bir örnek olarak ele alınır.

## 91.2 Üç arayüz

IP'nin portları (Bölüm 82.7'de sıralanmıştı; burada generic'leriyle birlikte verilir):

| Arayüz | Tür | Genişlik | İş |
|---|---|---|---|
| `s00_axi` | AXI4-Lite slave | 32 bit | Hangi işlem yapılacak |
| `s00_axis` | AXI-Stream slave | **64 bit** | Gelen iki işlenen (operand) |
| `m00_axis` | AXI-Stream master | **64 bit** | Sonuç |

Kaynaktaki generic'ler:

```vhdl
C_S00_AXI_DATA_WIDTH   : integer := 32;
C_S00_AXI_ADDR_WIDTH   : integer := 4;
C_S00_AXIS_TDATA_WIDTH : integer := 64;
C_M00_AXIS_TDATA_WIDTH : integer := 64;
```

64 bitlik stream'in mantığı: her `tdata` bir değil **iki** 32 bitlik
sayı taşıyor. Üst yarı (`tdata(63 downto 32)`) birinci işlenen, alt yarı
(`tdata(31 downto 0)`) ikinci işlenendir; çıkarma üst − alt biçiminde
yapılır. Böylece her akış çevriminde bir işlem başlatılabilir; sonuç
çıkış yazmacı nedeniyle bir çevrim sonra görünür (Bölüm 91.4).

> **Sihirbazın engeli.** Hoca, Vivado'nun "Create and Package IP"
> sihirbazında AXI-Stream için 64 bit seçmeye izin vermediğini görüp
> generic'i VHDL kaynağına elle girerek değiştirdiğini gösteriyor.
> Depodaki dosyada `:= 64` olarak duruyor, yani müdahale kalıcı.
> Sihirbaz bir kolaylık aracıdır, sınır değil.

Kontrol/veri ayrımı yine Bölüm 82.7'deki kalıp: **kontrol Lite'tan, veri
Stream'den.** Aynı kalıp Bölüm 83.2'de (Lite + Full) ve Bölüm 89.1'de
(Lite + CDMA master) görülmüştü.

## 91.3 Kullanıcı mantığı

Hoca yine `-- MBA START/END` işaretlerini kullanmış (Bölüm 83.4).
AXI-Lite tarafındaki mantık katkısı tek atamadır; `operation` bir çıkış
portuyla tepe modüle taşınır:

```vhdl
operation <= slv_reg0(1 downto 0);
```

Yani `slv_reg0`'ın alt iki biti işlemi seçiyor. Tepe modüldeki hesap
kısmı:

```vhdl
result <= add_result when operation = "00" else
          sub_result when operation = "01" else
          mul_result when operation = "10" else
          add_result;

add_result(31 downto 0)  <= s00_axis_tdata(63 downto 32) + s00_axis_tdata(31 downto 0);
add_result(63 downto 32) <= (others => add_result(31));
sub_result(31 downto 0)  <= s00_axis_tdata(63 downto 32) - s00_axis_tdata(31 downto 0);
sub_result(63 downto 32) <= (others => sub_result(31));
mul_result               <= s00_axis_tdata(63 downto 32) * s00_axis_tdata(31 downto 0);
```

Üç ayrıntı:

- **Üç hesap da her zaman yapılıyor**, sonra biri seçiliyor. Toplayıcı,
  çıkarıcı ve çarpıcı paralel duruyor.
- **Toplama ve çıkarmanın sonucuna işaret genişletme uygulanıyor** —
  sonucun 31. biti üst 32 bite kopyalanıyor.
- **Çarpma 32×32 = 64 bit**, doğal olarak tam genişlikte.

Akış kontrolü üç küçük saatli process'te (parçalar kısaltılmıştır):

```vhdl
P_TREADY : if (m00_axis_tready = '1') then s00_axis_tready <= '1'; ...
P_TLAST  : if (s00_axis_tlast = '1')   then m00_axis_tlast  <= '1'; ...
P_TVALID : if (s00_axis_tvalid = '1' and m00_axis_tready = '1') then m00_axis_tvalid <= '1'; ...
```

Üçü de `s00_axis_aclk`'nin yükselen kenarında çalışır ve senkron
reset'lidir. Çıkışlar yazmaçlandığı için her biri girişini bir çevrim
geriden izler.

IP tampon tutmaz: `s00_axis_tready`, `m00_axis_tready`'yi bir çevrim
geriden izler; paket sonu işareti girişten çıkışa kopyalanır.

> **Kolay karıştırılan nokta.** Bu akış denetimi öğretim amacıyla sade
> tutulmuştur ve Bölüm 82.6'da anlatılan backpressure zincirinin tam bir
> gerçeklemesi değildir. `tready` bir çevrim gecikmeli aktarıldığı ve
> `m00_axis_tdata` el sıkışması beklenmeden her çevrim yenilendiği için,
> alıcı `tready`'yi düşürdüğünde veri kaybolabilir. `tready` yeniden
> yükseldiğinde ise, `m00_axis_tvalid` `s00_axis_tready`'ye bakmadan
> üretildiğinden, henüz kabul edilmemiş girişin sonucu çıkışa verilir;
> giriş kabul edildiğinde aynı sonuç ikinci kez aktarılabilir.
> `m00_axis_tvalid` de `m00_axis_tready`'ye bağlıdır ve el sıkışma olmadan geri düşebilir;
> AXI4-Stream belirtimi, kaynağın `tvalid`'i yükseltmek için `tready`'yi
> beklemesine ve el sıkışmadan önce `tvalid`'i geri çekmesine izin
> vermez. `tlast` ise `tvalid`'den bağımsız kopyalanır. Alıcı hep hazırsa
> (Bölüm 90.5'teki gibi) sorun görünmez. Genel çözüm, el sıkışmaya bağlı
> bir yazmaç dilimi ya da küçük bir FIFO'dur (skid buffer); ilki Bölüm
> 91.10'da yazılıp sınanmıştır.

Bu eksik simülasyonda ölçüldü. IP'ye 1'den 1.000'e kadar numaralanmış
veriler gönderildi; gönderen taraf AXI4-Stream kurallarına uyuyordu:

| Alıcı | Kabul edilen giriş | Çıkışta aktarılan | Kaybolan | İki kez gelen | El sıkışmadan geri çekilen `tvalid` |
|---|---|---|---|---|---|
| Hep hazır | 1.000 | 1.000 | 0 | 0 | 0 |
| Çevrimlerin %30'unda hazır değil | 1.000 | 673 | **480** | **153** | 326 |

Yani IP, yalnızca alıcının hiç duraklamadığı bir akış hattında güvenle
kullanılabilir. Kayıp sayısı alıcının ne sıklıkta durakladığına bağlıdır;
buradaki sayılar tek bir rastgele düzene aittir.

## 91.4 "Registered output" kuralı

Hocanın mülakat sorusu olarak vurguladığı kural: çıkışa veriyi
kombinasyonel olarak bağlamak yerine bir flip-flop üzerinden vermek
gerekir. Kaynakta uygulanmış:

```vhdl
P_TDATA : process (s00_axis_aclk)
begin
if rising_edge(s00_axis_aclk) then
    if s00_axis_aresetn = '0' then
        m00_axis_tdata <= (others => '0');
    else
        m00_axis_tdata <= result;
    end if;
end if;
end process P_TDATA;
```

Gerekçesi zamanlama. `result` bir çarpıcının çıkışından geliyor —
32×32 çarpma sentezde birkaç DSP48E1 bloğuna yayılır (blok çarpıcısı
25×18'dir); bloklar arası toplama ve ardından gelen seçici uzunca bir
kombinasyonel yol oluşturur. Bu yol doğrudan
IP sınırına çıksaydı, kendisine bağlanan sonraki bloğun gecikmesi de
aynı yola eklenirdi ve zamanlama kapanmayabilirdi. Yazmaç, yolu IP
sınırında kesiyor. Girişten yazmaca kadar olan yol (işlenenler →
çarpıcı → seçici) ise yine tek saat çevrimine sığmalıdır.

Bu, Bölüm 77.2'deki tasarımda görülen kalıbın olgun hali. Orada saatin
işlevsel bir gerekçesi yoktu; hoca sentezleyiciyi flip-flop kullanmaya
yönlendirmek için koymuştu. Burada gerekçe gerçek: **IP sınırındaki
yazmaç zamanlamayı kapatmayı kolaylaştırır;** birleştirilebilirlik için
el sıkışmanın da doğru olması gerekir (Bölüm 91.3).

## 91.5 Sonuçlar: üç işlem

Sınama düzeni şöyledir: AXI-Lite üzerinden `slv_reg0`'a işlem kodu
yazılır, stream'den işlenenler sürülür, çıkış okunur.

| `operation` | İşlem (üst, alt) | Simülasyonda `m00_axis_tdata` |
|---|---|---|
| `00` | 7 + 5 | `0x000000000000000C` |
| `00` | 100 + (−30) | `0x0000000000000046` |
| `01` | 7 − 5 | `0x0000000000000002` |
| `01` | 5 − 7 | `0xFFFFFFFFFFFFFFFE` |
| `10` | 7 × 5 | `0x0000000000000023` |
| `10` | 65.536 × 65.536 | `0x0000000100000000` |
| `11` | 7, 5 (varsayılan dal: toplama) | `0x000000000000000C` |

Bu değerleri veren testbench'in çekirdeği Ek I.5'tedir. Aynı testbench'te
her işlem için 2.000 rastgele operand çifti de denendi; hiçbirinde fark
çıkmadı.

İşlem kodları: 0 toplama, 1 çıkarma, 2 çarpma; 3 (`"11"`) varsayılan dala
düşer ve toplama yapar.

## 91.6 Bulunan bir tutarsızlık: işaretli mi, işaretsiz mi?

Bir sınır durumu: (−2) × 3 için çıkış `0x00000002FFFFFFFA`'dır. İşaretli çarpma olsaydı −6, yani
`0xFFFFFFFFFFFFFFFA` beklenirdi. `0xFFFFFFFE × 3 = 0x2FFFFFFFA`
olduğundan çarpma işlenenleri **işaretsiz** yorumluyor.

Oysa toplama ve çıkarma işaretli davranıyor: `5 - 7` sonucu
`0xFFFF...FE`, yani −2 olarak işaret genişletilmiş.

Kökeni kaynak dosyanın kütüphane satırlarında:

```vhdl
use ieee.std_logic_arith.all;
use ieee.std_logic_unsigned.all;
use ieee.numeric_std.all;
```

`std_logic_unsigned`, `+`, `-` ve `*` operatörlerini **işaretsiz**
tanımlar. Toplama ve çıkarma da işaretsiz hesaplanır; ama hoca elle
işaret genişletme eklediği için (`(others => add_result(31))`) o iki
işlem sonuçta işaretli gibi davranır. Çarpmada böyle bir elle müdahale
yok — zaten 64 bit doğal olarak çıkıyor — ve işaretsiz kalıyor.
2'ye tümleyen gösterimde 32 bitlik toplam ve fark, işaretli ve işaretsiz
yorumda aynı bit dizisidir; işaretli görünüm yalnızca üst 32 bitin
işaret bitiyle doldurulmasından gelir. Sonuç 32 bitlik işaretli aralığa
sığmazsa taşma kaybolur ve üst yarı da yanlış olur: `0x7FFFFFFF + 1`
için çıkış `0xFFFFFFFF80000000`'dır.

Yani IP **karma davranıyor**: sonuç 32 bitlik işaretli aralığa sığdığı
sürece toplama ve çıkarma işaretli okunabilir, çarpma ise işaretsizdir.
Küçük pozitif sayılarla fark görünmez; negatif işlenenli bir çarpmada
görünür.

Bu bir "hata" mı? Hoca videoda toplama ve çıkarmanın sonucunun negatif
olabileceğini, işaret genişletmesini bu yüzden eklediğini söylüyor. Çarpma
için ise sentezleyicinin zaten iki kat genişlikte sonuç verdiğini, böyle bir
şeye gerek olmadığını belirtiyor; işlenenlerin negatif olduğu durumdan söz
etmiyor. Demek ki işaretli kullanım düşünülmüş, ama çarpma kolu bunun
dışında kalmıştır. IP'yi negatif sayılarla kullanacak birinin çarpmada
`signed` türüne geçmesi gerekir.

## 91.7 Araç notu: GHDL için ek bayraklar

Yukarıdaki kütüphane üçlüsü pratik bir soruna yol açıyor.
`std_logic_arith` ve `std_logic_unsigned` IEEE standardı değil,
Synopsys'in eski paketleri; `numeric_std` ise standart. `std_logic_unsigned`,
`std_logic_vector` için kendi `=` operatörünü tanımlar; bu, tür
bildirimiyle örtük gelen `=` ile çakışır ve `numeric_std` olmasa da
ortaya çıkar. VHDL-2008'de açık tanım örtük olanı gizlediği için bu çakışma
yalnızca daha eski standartlarda hata verir. Ayrıca `std_logic_arith` ile `numeric_std`, `signed` ve
`unsigned` türlerini ayrı ayrı tanımlar; ikisi birlikte açıldığında bu
adlar belirsizleşir.

GHDL'de Synopsys paketleri için `-fsynopsys`, VHDL-2008 öncesi
standartlarda örtük ve açık operatör tanımlarının çakışması için ayrıca
`-fexplicit` bayrağı gerekir. GHDL 4.1.0 ile denendiğinde:

| Seçenekler | Sonuç |
|---|---|
| `--std=08` ya da `--std=93` | `use of synopsys package "std_logic_arith" needs the -fsynopsys option` |
| `--std=93 -fsynopsys` | `operator "=" is overloaded` |
| `--std=93 -fsynopsys -fexplicit` | derlenir |
| `--std=08 -fsynopsys` | derlenir |

Bu kitapta sonuncusu kullanıldı:

```bash
ghdl -a --std=08 -fsynopsys <dosyalar>
```

`-fsynopsys` Synopsys paketlerini açıyor. `-fexplicit` ise çakışan
operatörlerde açık tanımı tercih ettirir; `--std=08` bu kuralı zaten
uyguladığı için burada gerekmez. Derste dosya Vivado ile
kullanıldığı için sorun orada görünmez; başka bir araca geçildiğinde
ortaya çıkabilir.

Modern pratikte önerilen yol yalnızca `numeric_std` kullanıp
`signed`/`unsigned` tiplerini açıkça yazmaktır; o zaman taşınabilirlik
sorunu ortadan kalkar; işaretli mi işaretsiz mi hesaplanacağı da her
işlem için kodda açıkça yazılmak zorunda olduğundan 91.6'daki karma
davranış gözden kaçmaz.

## 91.8 Hocanın güç itirafı

Videoda dürüst bir kabul var: kod, veri gelsin gelmesin toplayıcıyı,
çıkarıcıyı ve çarpıcıyı sürekli çalıştırıyor. Güç tüketimi açısından
mantıksız; ama anlaşılır olsun diye en basit yöntem seçilmiş.

Kaynakta görülen şudur: üç hesap da eşzamanlı, koşulsuz atamalarla
yapılıyor (Bölüm 91.3). Seçim `result` sinyalinde, hesaplardan
**sonra**.

Maliyeti Bölüm 75.2'deki tabloyla düşünmek gerekiyor: XC7Z020'de 220 DSP
dilimi var, 32×32 çarpma birkaçını tutar. Kaynak açısından sorun yok.
Sorun anahtarlama etkinliğinde: çarpma seçili olmasa da `s00_axis_tdata`
her değiştiğinde çarpıcı anahtarlama yapar ve dinamik güç harcar.

Gerçek bir tasarımda bilinen bir çözüm, `operation` sinyalini kullanarak
kullanılmayan yolların girişlerini sabitlemektir (operand isolation); bu
çözüm burada denenmemiştir. Öğretim kodunda atlanması makuldür; bir
üründe ise güç bütçesine ve eklenen mantığın zamanlamaya etkisine
bakılarak değerlendirilmelidir.

## 91.9 Serinin sonu ve depodaki fazlalık

**Bu, oynatma listesinin son videosu.** Yöntem ve Kaynaklar bölümünde
kaydedilen, depodaki `ders18` klasörünün neden hiçbir videoya karşılık
gelmediği sorusu da böylece açıklanıyor: liste 17 video içeriyor ve ders
numaralandırması da 17'de bitiyor. On sekizinci bir video yok.

Ama depoda `ders18/` klasörü **var**:
`tb_coprocessor_axistream_v1_0.vhd`, 253 satır, UVVM tabanlı bir
AXI-Stream testbench'i. Hoca videonun sonunda bir sonraki derste bu
IP'nin ModelSim ve UVVM ile doğrulanacağını, bir sonrakinde de ZedBoard'da
çalıştırılacağını söylüyor. Yani dosya, oynatma listesinde yer almayan bir
dersin hazırlığı gibi görünüyor.

Kaynak okunduğunda bu testbench'in tamamlanmamış olduğu görülür:

| Sorun | Ayrıntı |
|---|---|
| Varlık adı uyuşmuyor | Testbench `work.coprocessor_axistream_v1_0` örnekliyor; depodaki varlığın adı `axis_coprocessor_v1_0` |
| Tanımsız sabitler | `C_S00_AXIS_TDATA_WIDTH`, `C_M00_AXIS_TDATA_WIDTH`, `c_axifull_data_width` ve `c_axifull_addr_width` bildirilmemiş |
| Eksik port bağlantısı | DUT'un AXI4-Lite portları bağlanmamış; bağlanmayan giriş portlarının varsayılan değeri olmadığından bu bir derleme hatasıdır |
| Değişkene sinyal ataması | `v_data_array` ve `v_exp_data_array` değişkenlerine `<=` ile atama yapılmış, `:=` olmalı |

BFM çağrıları da iki farklı imzayla karışık yazılmıştır.

Dosya, UVVM'nin güncel sürümüyle GHDL'de derlenmek istendiğinde de bu
sorunların hepsinde hata alınır; ayrıca BFM çağrılarının üçünde aşırı
yükleme çözülemez. (GHDL varlığı baştan bulamadığı için eksik port
bağlantısını bildirmeye sıra gelmez; o satır kaynaktan okunmuştur.)

Dosya tamamlanmadan bırakılmış bir taslaktır; burada yalnızca başlıca
eksikleri verilmiştir.

Bu kitap için taslak tamamlandı ve GHDL ile çalıştırıldı. Tablodaki
eksiklere ek olarak BFM arayüzlerinin yönleri düzeltildi (taslakta gönderen
ve alan taraf yer değiştirmişti), beklenen veri listesine unutulan ilk sonuç
eklendi, bayt sırası BFM'ninkine uyduruldu ve bekleme ayrı bir process'e
taşındı. Son değişiklik zorunludur: gönderme ve bekleme aynı process'te art
arda çağrıldığında, gönderen taraf hiç açılmayan alıcıyı bekler ve
simülasyon kilitlenir. Toplam 96 satır eklendi ya da değişti; değişiklikleri
uygulayan betik `dogrulama/kisim-4/duzeltme/ders18_tamamla.py` dosyasındadır.

Tamamlanan testbench IP'ye on sözcüklük bir paket gönderir ve on sonuç bekler.
Dört ayrı alıcı davranışının hiçbirinde IP sınamayı geçemedi:

| Alıcı | Sonuç |
|---|---|
| `tready`'yi ancak `tvalid`'i görünce yükseltiyor (UVVM BFM'inin varsayılanı) | **Kilitlenme**: 1.000 çevrim sonra zaman aşımı |
| Aynı alıcı, üçüncü sözcükte 4 çevrim duruyor | Aynı kilitlenme |
| Baştan hazır | İlk sonuç iki kez geliyor; `tlast` beklenen yerde değil |
| Baştan hazır, üçüncü sözcükte 4 çevrim duruyor | On sonuç yerine yalnızca üç sözcük geliyor (ikisi aynı sonuç), sonra zaman aşımı |

Kilitlenmenin nedeni 91.3'teki notta geçen kuraldır. Alıcının `tready` için
`tvalid`'i beklemesi serbesttir; kaynağın `tvalid` için `tready`'yi beklemesi
yasaktır. Bu IP yasak olanı yaptığından iki taraf birbirini bekler.
91.3'teki ölçümde bu durum görülmemişti, çünkü oradaki alıcı `tvalid`'e
bakmıyordu. UVVM gibi hazır bir doğrulama kitaplığının yararı burada
ortaya çıkıyor: kitaplık, protokolün izin verdiği ama testbench yazanın aklına
gelmeyen bir davranışı kendiliğinden sınıyor.

## 91.10 Akış denetiminin düzeltilmiş hâli

IP'nin hesabı doğru, akış denetimi eksiktir. Eksik, üç ayrı process yerine
tek bir koşulla giderilir: çıkış yazmacı ya boşsa ya da içindeki veri bu
çevrimde alınıyorsa yeni veri kabul edilir. `dolu`, yazmaçta alıcının henüz
almadığı bir sonuç bulunduğunu gösterir:

```vhdl
hazir    <= not dolu or m_tready;
s_tready <= hazir;
m_tvalid <= dolu;

P_CIKIS : process (clk)
begin
if rising_edge(clk) then
    if rstn = '0' then
        dolu <= '0';
    elsif hazir = '1' then        -- hazir = '0' iken tvalid, tdata ve tlast değişmez
        dolu    <= s_tvalid;
        m_tdata <= std_logic_vector(result);
        m_tlast <= s_tlast;
    end if;
end if;
end process P_CIKIS;
```

91.3'te sayılan kusurların hepsi bu yapıda kendiliğinden ortadan kalkar:

- `m_tvalid`, `m_tready`'ye bakmaz; kilitlenme olmaz.
- `hazir = '0'` iken üç çıkış birden yerinde kalır; sunulan veri geri çekilmez
  ve üzerine yazılmaz.
- `s_tready`, `m_tready`'yi aynı çevrimde izler; kabul edilen her veri tam bir
  kez çıkışa geçer.
- `tlast`, ait olduğu veriyle birlikte taşınır.

Bu yapıya yazmaç dilimi (register slice) denir. Her çevrimde bir veri
aktarabilir. Bedeli, `m_tready`'den `s_tready`'ye giden kombinezonsal yoldur;
art arda çok sayıda dilim bağlandığında bu yol uzar. O durumda iki yazmaçlı
skid buffer kullanılır.

Düzeltilmiş IP, hocanın AXI4-Lite dosyasına bağlanıp aynı testbench'lerden
geçirildi:

| Sınama | Hocanın IP'si | Düzeltilmiş IP |
|---|---|---|
| 91.5 ve 91.6'daki değerler | Hepsi doğru | Hepsi doğru |
| Her işlemde 2.000 rastgele çift | Fark yok | Fark yok |
| 1.000 veri, alıcı %30 duraklıyor | 480 kayıp, 153 yineleme | 0 kayıp, 0 yineleme |
| Geri çekilen `tvalid` | 326 | 0 |
| Tamamlanmış ders18 testbench'i, dört alıcı | Dördünde de hata | Dördünde de başarılı |

Tek bir gönderen ve tek bir alıcıyla, rastgele beklemelerle yapılan bu
sınamalar kanıt değildir; biçimsel doğrulama yapılmadı. Kod
`dogrulama/kisim-4/duzeltme/axis_coprocessor_duzeltilmis.vhd` dosyasındadır.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 17. dersine dayanır; kod: github.com/mbaykenar/zynq-soc-hw-sw-design deposunun ders17 ve ders18 klasörleri. ✔ Kodla doğrulandı: arayüzler ve generic'ler, kullanıcı mantığı, çıkış yazmacı, kütüphane satırları. ✔ Çalıştırılarak doğrulandı (GHDL): 91.5 ve 91.6'daki sonuçlar, 91.3'teki kayıp ve yineleme, derleme bayrakları, ders18 testbench'inin derleme hataları ve tamamlanmış hâlinin sonuçları, 91.10'daki düzeltilmiş IP. ◐ Belgeden doğrulandı: DSP sayısı ve AXI4-Stream el sıkışma kuralları. ○ Videoya özgü: yardımcı işlemci gerekçesi, sihirbazdaki 64 bit kısıtı, yazmaçlı çıkış vurgusu ve güç tüketimi yorumu.*
