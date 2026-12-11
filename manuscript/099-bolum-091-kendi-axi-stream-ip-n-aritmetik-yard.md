# Bölüm 91 — Kendi AXI-Stream IP'n: Aritmetik Yardımcı İşlemci

Serinin son yayınlanmış dersi. Bölüm 90'da hazır bir FIFO kullanılmıştı;
burada sıfırdan bir AXI-Stream IP'si yazılıyor — üstelik sadece veri
taşıyan değil, **veriyi işleyen** bir IP.

Depoda tasarımın tamamı var: `ders17/axis_coprocessor_v1_0.vhd`
(236 satır) ve `ders17/axis_coprocessor_v1_0_S00_AXI.vhd` (394 satır).
İkisini de derledim ve **kendi testbench'imle çalıştırdım.**

## 91.1 Fikir: yardımcı işlemci

Hocanın çerçevesi: ARM Cortex-A9, görüntü işleme ya da telekomünikasyon
gibi yoğun matematik gerektiren işlerde yorulur. Çözüm, matematiği yapan
özel donanımı PL'ye gömüp AXI-Stream ile beslemektir.

Bu, Bölüm 87'nin DMA argümanının bir adım ötesi. Orada işlemci **veri
taşımaktan** kurtarılıyordu; burada **hesaplamaktan**. İkisi de aynı
ilkenin uygulaması: işlemci karar versin, tekrar eden işi donanım
yapsın.

Bölüm 74.2'deki FPGA evrimi anlatısıyla da örtüşüyor. Orada "sık
kullanılan ve genel amaçlı mantıkla verimsiz gerçeklenen bir işlev varsa
onu sert bloğa çevir" demiştim; DSP blokları böyle doğmuştu. Yardımcı
işlemci aynı fikrin bir kademe yukarısı: işlev artık tek bir çarpma
değil, bir algoritma.

## 91.2 Üç arayüz

IP'nin portları (Bölüm 82.7'de saymıştım, şimdi generic'leriyle birlikte):

| Arayüz | Tür | Genişlik | İş |
|---|---|---|---|
| `s00_axi` | AXI4-Lite slave | 32 bit | Hangi işlem yapılacak |
| `s00_axis` | AXI-Stream slave | **64 bit** | Gelen iki operand |
| `m00_axis` | AXI-Stream master | **64 bit** | Sonuç |

Kaynaktaki generic'ler:

```vhdl
C_S00_AXI_DATA_WIDTH   : integer := 32;
C_S00_AXI_ADDR_WIDTH   : integer := 4;
C_S00_AXIS_TDATA_WIDTH : integer := 64;
C_M00_AXIS_TDATA_WIDTH : integer := 64;
```

64 bitlik stream'in mantığı: her `tdata` bir değil **iki** 32 bitlik
sayı taşıyor. Üst yarı bir operand, alt yarı diğeri. Böylece tek bir
akış çevriminde bir işlem tamamlanabiliyor.

> **Sihirbazın engeli.** Hoca, Vivado'nun "Create and Package IP"
> sihirbazında AXI-Stream için 64 bit seçmeye izin vermediğini görüp
> generic'i VHDL kaynağına elle girerek değiştirdiğini gösteriyor.
> Depodaki dosyada `:= 64` olarak duruyor, yani müdahale kalıcı.
> Sihirbaz bir kolaylık aracıdır, sınır değil.

Kontrol/veri ayrımı yine Bölüm 82.7'deki kalıp: **kontrol Lite'tan, veri
Stream'den.** Aynı kalıbı Bölüm 83.2'de (Lite + Full) ve Bölüm 89.1'de
(Lite + CDMA master) görmüştük.

## 91.3 Kullanıcı mantığı

Hoca yine `-- MBA START/END` işaretlerini kullanmış (Bölüm 83.4).
AXI-Lite tarafındaki katkısı tek satır:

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
- **Toplama ve çıkarma işaret genişletiliyor** — sonucun 31. biti üst 32
  bite kopyalanıyor.
- **Çarpma 32×32 = 64 bit**, doğal olarak tam genişlikte.

Akış kontrolü iki küçük process'te:

```vhdl
P_TREADY : if (m00_axis_tready = '1') then s00_axis_tready <= '1'; ...
P_TLAST  : if (s00_axis_tlast = '1')   then m00_axis_tlast  <= '1'; ...
```

IP kendisi tampon tutmuyor: çıkış tarafı hazırsa giriş tarafı da hazır
olduğunu söylüyor, paket sonu işareti girişten çıkışa aktarılıyor.
Bölüm 82.6'da anlattığım backpressure zinciri burada tek satırla
gerçekleniyor.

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
32×32 çarpma, PL dokusunda uzun bir kombinasyonel yol. Bu yol doğrudan
IP sınırına çıksaydı, kendisine bağlanan sonraki bloğun gecikmesi de
aynı yola eklenirdi ve zamanlama kapanmayabilirdi. Yazmaç, yolu IP
sınırında kesiyor.

Bu, Bölüm 77.2'de Ders 3'ün tasarımında gördüğümüz kalıbın olgun hali.
Orada saatin işlevsel bir gerekçesi yoktu; hoca sentezleyiciyi
flip-flop kullanmaya zorlamak için koymuştu ve GHDL'nin sentez kipiyle
bunu doğrulamıştım. Burada gerekçe gerçek: **IP sınırlarında yazmaç,
tasarımı birleştirilebilir kılar.**

## 91.5 Doğrulama: üç işlemin çalıştırılması

Depodaki IP'yi değiştirmeden bir testbench yazıp çalıştırdım. AXI-Lite
üzerinden `slv_reg0`'a işlem kodu yazılıyor, stream'den operandlar
sürülüyor, çıkış okunuyor.

```
=== operation = 00 : TOPLAMA ===
  7 + 5        -> 0x000000000000000C  beklenen 12   [OK]
  100 + (-30)  -> 0x0000000000000046  beklenen 70   [OK]
=== operation = 01 : CIKARMA ===
  7 - 5        -> 0x0000000000000002  beklenen 2    [OK]
  5 - 7        -> 0xFFFFFFFFFFFFFFFE  beklenen -2   [OK]
=== operation = 10 : CARPMA ===
  7 * 5        -> 0x0000000000000023  beklenen 35   [OK]
  65536*65536  -> 0x0000000100000000  beklenen 2^32 [OK]
=== operation = 11 : tanimsiz ===
  7 ? 5        -> 0x000000000000000C  toplama mi? [OK]
```

Üç işlem de çalışıyor. `"11"` kodu beklendiği gibi varsayılan dala
düşüp toplama yapıyor. İşlem kodları video özetindekiyle uyuşuyor:
0 toplama, 1 çıkarma, 2 çarpma.

## 91.6 Bulunan bir tutarsızlık: işaretli mi, işaretsiz mi?

Testbench'e bir sınır durumu da koydum:

```
  (-2) * 3 -> 0x00000002FFFFFFFA    isaretli olsaydi -6 beklenirdi
```

Sonuç `-6` değil. `0xFFFFFFFE × 3 = 0x2FFFFFFFA` — yani çarpma
operandları **işaretsiz** yorumluyor.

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

Yani IP **karma davranıyor**: toplama ve çıkarma işaretli, çarpma
işaretsiz. Küçük pozitif sayılarla fark görünmez; negatif operandlı bir
çarpmada görünür.

Bu bir "hata" mı? Videoda operandların işaretli olduğuna dair bir iddia
yok, dolayısıyla spesifikasyona aykırılık denemez. Ama IP'yi kullanacak
biri için bilinmesi gereken bir davranış — ve bu kitabın simülasyonla
ortaya çıkardığı bir ayrıntı.

## 91.7 Araç notu: bu dosya GHDL'de kolay derlenmiyor

Yukarıdaki kütüphane üçlüsü pratik bir soruna yol açıyor.
`std_logic_arith` ve `std_logic_unsigned` IEEE standardı değil,
Synopsys'in eski paketleri; `numeric_std` ise standart. Üçü birlikte
kullanılınca operatörler çakışıyor.

GHDL varsayılan ayarlarla iki aşamada reddediyor:

```
error: use of synopsys package "std_logic_arith" needs the -fsynopsys option
...
error: operator "=" is overloaded
error: (you may want to use the -fexplicit option)
```

Çalışan bayrak dizisi:

```bash
ghdl -a --std=08 -fsynopsys -fexplicit -frelaxed <dosyalar>
```

`-fsynopsys` Synopsys paketlerini açıyor, `-fexplicit` çakışan
operatörlerde açık tanımı tercih ettiriyor. Vivado bu karışımı sessizce
kabul ettiği için sorun ancak başka bir araca geçilince ortaya çıkıyor.

Modern pratikte önerilen yol yalnızca `numeric_std` kullanıp
`signed`/`unsigned` tiplerini açıkça yazmaktır; o zaman hem
taşınabilirlik sorunu hem de 91.6'daki karma davranış kendiliğinden
ortadan kalkar.

## 91.8 Hocanın güç itirafı

Videoda dürüst bir kabul var: kod, veri gelsin gelmesin toplayıcıyı,
çıkarıcıyı ve çarpıcıyı sürekli çalıştırıyor. Güç tüketimi açısından
mantıksız; ama anlaşılır olsun diye en basit yöntem seçilmiş.

Kaynakta bu doğrulanıyor — üç hesap da eşzamanlı, koşulsuz atamalarla
yapılıyor (Bölüm 91.3). Seçim `result` sinyalinde, hesaplardan
**sonra**.

Maliyeti Bölüm 75.2'deki tabloyla düşünmek gerekiyor: XC7Z020'de 220 DSP
dilimi var, 32×32 çarpma birkaçını tutar. Kaynak açısından sorun yok.
Sorun anahtarlama etkinliğinde: kullanılmayan çarpıcı da her saat
çevriminde giriş değişimlerine tepki verip güç harcıyor.

Gerçek bir tasarımda çözüm, `operation` sinyalini kullanarak
kullanılmayan yolların girişlerini sabitlemek (operand isolation)
olurdu. Öğretim kodunda atlanması makul; üründe atlanması değil.

## 91.9 Serinin sonu ve depodaki fazlalık

**Bu, oynatma listesinin son videosu.** Kitabın başında Yöntem ve Kaynaklar bölümünde
kaydettiğim bulmaca da böylece çözülüyor: liste 17 video içeriyor ve
ders numaralandırması da 17'de bitiyor. On sekizinci bir video yok.

Ama depoda `ders18/` klasörü **var**:
`tb_coprocessor_axistream_v1_0.vhd`, 252 satır, UVVM tabanlı bir
AXI-Stream testbench'i. Hoca videonun sonunda bir sonraki derste bu
IP'nin ModelSim ve UVVM ile doğrulanacağını söylüyor — yani dosya,
çekilmemiş bir dersin hazırlığı.

Bu testbench'i çalıştırmayı denedim. Bölüm 82.9 ve 83.7'de hocanın diğer
iki UVVM testbench'ini başarıyla çalıştırmıştım; bu üçüncüsü
**çalışmıyor** ve sebebi tamamlanmamış olması:

| Sorun | Ayrıntı |
|---|---|
| Varlık adı uyuşmuyor | Testbench `work.coprocessor_axistream_v1_0` örnekliyor; depodaki varlığın adı `axis_coprocessor_v1_0` |
| Tanımsız sabitler | `c_s00_axis_tdata_width` ve `c_m00_axis_tdata_width` testbench'te bildirilmemiş |
| Eksik port bağlantısı | DUT'un AXI4-Lite portlarının hiçbiri bağlanmamış, `s00_axi_aclk` dahil |

Varlığı yeniden adlandırıp denediğimde kalan iki sorun sürdü. Yani
dosya, üzerinde çalışılmış ama bitirilmemiş bir taslak.

Bunu tamamlamak mümkündü — eksik sabitleri bildirip Lite portlarını
bağlamak zor değil. **Yapmadım.** Çekilmemiş bir dersin testbench'ini
tamamlayıp "Ders 18 böyleydi" demek, bu kitabın baştan beri kaçındığı
şey olurdu. Depoda ne varsa o kayda geçti.

Kitabın kendi doğrulaması ise Bölüm 91.5'te duruyor: aynı IP, kendi
yazdığım testbench'le, üç işlem birden sınanmış durumda. Hocanın
planladığı doğrulama yapılmadı; IP'nin çalıştığı yine de gösterildi.

---

## Bölüm 91 kaynak notu

- **91.1** — ○ Videoya özgü (yardımcı işlemci felsefesi). Bölüm 87 ve
  Bölüm 74.2 ile kurulan bağlantılar bana ait.
- **91.2** — **✔ Kodla doğrulandı.** Generic'ler ve port listesi
  `ders17/axis_coprocessor_v1_0.vhd`'den; 64 bitlik değerin kaynakta
  kalıcı olduğu görülebiliyor. Sihirbaz engeli ○ videoya özgü.
- **91.3** — **✔ Kodla doğrulandı.** Kullanıcı mantığının tamamı
  `-- MBA START/END` blokları arasından birebir alındı;
  `operation <= slv_reg0(1 downto 0)` eşlemesi S00_AXI dosyasından.
- **91.4** — ○ Videoya özgü (kural ve mülakat vurgusu) + ✔ Kodla
  doğrulandı (`P_TDATA` process'i kaynakta). Zamanlama gerekçesi ve
  Bölüm 77.2 ile kurulan karşılaştırma bana ait.
- **91.5** — **✔ Kodla doğrulandı.** Testbench bu ortamda yazıldı,
  depodaki IP değiştirilmeden çalıştırıldı; çıktı gerçek koşum
  çıktısıdır. Kod ve komutlar Ek I.5'te.
- **91.6** — **✔ Simülasyonla bulundu.** İşaretli/işaretsiz karma
  davranış bu kitabın tespiti; videoda ve kaynak yorumlarında geçmiyor.
  Kütüphane satırları kaynaktan.
- **91.7** — **✔ Araçla doğrulandı.** Hata mesajları GHDL 4.1.0'ın
  gerçek çıktısı; çalışan bayrak dizisi denenerek bulundu.
- **91.8** — ○ Videoya özgü (itiraf) + ✔ Kodla doğrulandı (üç hesabın
  koşulsuz yapıldığı kaynakta). Operand isolation önerisi bana ait,
  denenmedi.
- **91.9** — **✔ Depodan ve araçla doğrulandı.** Oynatma listesinin 17
  video içerdiği bu çalışmanın başında doğrudan kontrol edildi.
  `ders18` testbench'inin üç eksiği GHDL'nin derleme hatalarından
  çıkarıldı. Testbench bilinçli olarak tamamlanmadı.
