# Bölüm 87 — DMA: Veriyi İşlemcinin Sırtından Almak

Teorik bir ders; ekranda TRM ve blok şemalar var, kod yok. Ama anlattığı
şey, kitabın Bölüm 79.4'ten beri biriken bir sorunun adını koyuyor.

> **Seri hakkında bir not.** Seriye bu dersten önce yaklaşık bir yıl ara verilmiştir. Hoca nedenini iş değişikliğine, çip tasarımı videolarına ve o dönem verdiği üniversite dersine bağlıyor. Sonraki derslerde araç sürümü 2021.1'dir (Bölüm 85.2).

## 87.1 Sorun: bin iterasyonluk `for` döngüsü

Hocanın verdiği örnek, RAM'daki bir veri bloğunu bir çevre biriminin
FIFO'suna yazmaktır. Blok 1.000 sözcükse C'de bunu yazmanın doğal yolu bir
döngüdür:

```c
for (int i = 0; i < 1000; i++)
    Xil_Out32(PERIPH_ADDR, buffer[i]);
```

Burada `buffer` 32 bitlik sözcüklerden oluşan bir dizidir; `PERIPH_ADDR` çevre biriminin veri yazmacıdır, bu yüzden her turda aynı adrese yazılır.

Çekirdek bu iş boyunca meşgul kalır: araya giren kesmeleri işleyebilir, ama ana akış döngü bitene kadar başka iş yapamaz. Yalnızca veri taşır; büyük veri blokları için bu, işlemci zamanının verimsiz bir kullanımıdır.

Bu, Bölüm 79.4'teki yoklama sorununun kardeşi. Orada işlemci **bekleyerek**
boşa harcanıyordu; burada **taşıyarak**. İkisinin de çözümü aynı fikirde:
işi işlemcinin dışına çıkarmak.

## 87.2 DMA'nın fikri

DMA (Direct Memory Access, doğrudan bellek erişimi), verinin işlemci tek tek taşımadan aktarılmasıdır; bu işi DMA denetleyicisi adlı özel bir donanım birimi yapar. Alışveriş
şöyle değişir:

| | `for` döngüsü | DMA |
|---|---|---|
| İşlemcinin verdiği komut | 1.000 ayrı okuma ve yazma | "Şu adresten şu kadar veriyi şuraya taşı" |
| İşlemci bu sırada | Taşımayla meşgul | Serbest, başka iş yapabilir |
| Bitiş bildirimi | Döngü bitince | **Kesme (interrupt)** ya da durum yoklaması |

DMA işi bitirince işlemciye kesme gönderebilir. Kesmenin yolu DMA'nın yerine bağlıdır: PS'deki DMA denetleyicisinin (PS DMAC, Bölüm 87.5) kesmesi PS içinde doğrudan kesme denetleyicisine (GIC) gider; PL'deki bir DMA IP'sinin, örneğin Bölüm 89'daki AXI CDMA'nın, kesmesi ise `IRQ_F2P` portu üzerinden gelir.

Yani Bölüm 79.4'te kesme önerisiyle bırakılan konu ile bu ders aynı yere
çıkıyor: işlemciyi meşgul etmemek.

## 87.3 Zynq'te beş yol

Hoca, dersin sonunda bir slayttan Zynq'te PS, PL ve bellek arasında veri aktarmanın beş yöntemini sıralıyor. Aynı karşılaştırma, Zynq-7000 başvuru kılavuzunda da (UG585, "Data Movement Method Comparison Summary") yer alır:

| Yöntem | Güçlü yanı | Zayıf yanı | Uygun olduğu iş |
|---|---|---|---|
| **CPU programmed I/O** | Yazılımı basit, PL kaynağı az | En düşük hız | Ayar ve kontrol |
| **PS DMAC** (PS içinde, sert blok) | Orta hız, çok kanal, PL kaynağı az | DMA programlaması biraz daha karmaşık | PL kaynağının kısıtlı olduğu tasarımlar |
| **PL'de DMA, AXI HP portu** | En yüksek hız, birden çok port, kendi FIFO'ları | Yalnızca DDR ve OCM'ye erişir; PL tasarımı karmaşık | Video ve ağ gibi büyük veri akışları |
| **PL'de DMA, AXI ACP portu** | Yüksek hız, isteğe bağlı önbellek tutarlılığı | İşlemcinin ara bağlantısını paylaşır; PL tasarımı karmaşık | Küçük ve tutarlılık isteyen veri kümeleri |
| **PL'de DMA, AXI GP portu** | Orta hız, PS çevre birimlerine de erişir | PL tasarımı karmaşık | PS'nin G/Ç birimlerine PL'den erişim |

Bu yöntemlerin bir kısmı önceki bölümlerde geçti. Birincisi Bölüm 79 ve 81'de kullanıldı. İkincisi Bölüm 76.2'de sayılan sekiz kanallı DMA denetleyicisidir ve Bölüm 88'de ölçülür. Üçüncüsü Bölüm 76.4'teki HP portlarına dayanır; depoda `S_AXI_HP0` yalnızca Bölüm 89'un tasarımında kullanılır.

PL'deki DMA tek bir IP değildir. Bölüm 89'da HP portuna bağlanan IP, AXI CDMA'dır (Central DMA); video ve akış verisi için AXI DMA ve AXI VDMA (Video DMA) da vardır. Aralarındaki fark HP portu değildir: AXI CDMA bellek eşlemeli iki adres arasında, AXI DMA ve VDMA ise bellek ile AXI4-Stream arayüzlü bir IP arasında veri taşır.

## 87.4 Rakamların büyüklük mertebesi

Hocanın slaydı birinci yöntem için kaba bir tahmin olarak **25 MB/s** veriyor. Bu tek sayı bağlamsız kaldığında pek bir şey söylemiyor; karşılaştırma için öbür basamaklar aşağıda hesaplanmış ya da belgelerden aktarılmıştır.

**Üst basamak — DDR'nin kendisi.** ZedBoard'un DDR yapılandırması, depodaki `ders14` klasörünün Tcl betiğinde duruyor:

```
CONFIG.PCW_UIPARAM_DDR_FREQ_MHZ {525}
CONFIG.PCW_UIPARAM_DDR_PARTNO  {MT41K128M16 JT-125}
```

525 MHz DDR saati, çift veri hızı, 32 bit veri yolu (kartta 16 bitlik iki yonga yan yana bağlıdır; parça adındaki `M16` tek yonganın genişliğidir):

```
525 MHz × 2 × 4 bayt = 4.200 MB/s
```

**Alt basamak — AXI4-Lite.** Bölüm 82.3'teki IP'de bir AXI4-Lite işleminin, simülasyonda **3 saat çevrimi** sürer. 100 MHz'de:

```
4 bayt / 30 ns = 133 MB/s
```

Bu, işlemler arada boş çevrim olmadan art arda gelirse Bölüm 82.3'teki IP'nin 100 MHz'de ulaşması beklenen değerdir; AXI4-Lite protokolünün genel tavanı değildir. Videonun verdiği 25 MB/s bunun
%19'u. Fark; döngünün buyruk yükünden, ara bağlantı gecikmelerinden ve çevre birimi adreslerine (ARM'da 'Device' ya da 'Strongly-ordered' türü bellek bölgesi) erişimlerin sırayla yapılmasından kaynaklanabilir: işlemci her erişimin tamamlanmasını beklemek zorunda kalabilir.

**Orta basamaklar — HP portu.** Bölüm 76.4'te tanıtılan HP portları 32 ya da 64 bit olarak yapılandırılabilir; burada 64 bit alınmıştır. Bu genişlikte ve 100 MHz'de yön başına kuramsal tavan 800 MB/s'dir; saat yükseltilirse bu değer artar. Xilinx'in eğitim belgesi ZC702 için DDR'nin kuramsal tavanını 4.264 MB/s olarak verir (1.066 milyon aktarım/s × 4 bayt). Aynı belgedeki örnekte dört HP portunun her birinden sıkıştırılmamış 1080p60 video için **376 MB/s** istenmiş ve bu hız sürdürülmüştür; belgenin verdiği toplam 1.510 MB/s, bu tavanın yaklaşık %35'idir. Aynı belgenin zorlama testinde dört HP portu, okuma ve yazma birlikte, toplam 3.254 MB/s'ye (aynı kuramsal tavanın %76'sı) ulaşmıştır. ZedBoard için hesaplanan 4.200 MB/s ayrı bir kartın, aynı türden kuramsal tepe değeridir.

Basamaklar aşağıdaki tabloda toplanmıştır. İlk iki satır ayrı yöntemler değildir; ikisi de AXI4-Lite üzerinden programlı G/Ç yoludur: 25 MB/s işlemcinin yürüttüğü aktarımın bütünü için kaba tahmin, 133 MB/s ise yalnızca Bölüm 82.3'teki IP'nin arayüzü için beklenen değerdir.

| Basamak | MB/s | Kaynak |
|---|---|---|
| CPU programmed I/O | ~25 | video (kaba tahmin) |
| AXI4-Lite (Bölüm 82.3'teki IP, işlem başına 3 çevrim, 100 MHz) | 133 | RTL simülasyonundan hesaplandı |
| HP portu (biri, istenen ve sürdürülen video trafiği) | ~376 | Xilinx ZC702 eğitim belgesi |
| HP portu (biri, kuramsal, yön başına, 100 MHz'de) | 800 | 64 bit × 100 MHz |
| DDR (kuramsal tepe) | ~4.200 | ZedBoard betiğinden hesaplandı |

CPU programmed I/O için verilen kaba tahmin (~25 MB/s) ile DDR'nin kuramsal tepe değeri (~4.200 MB/s) arasında yaklaşık **170 kat** vardır. Bu, bir yöntemden öbürüne geçince elde edilecek hızlanma değildir; biri bir yöntem tahmini, öbürü belleğin üst sınırıdır. Yine de aktarım yolunun seçiminin başarımı belirgin biçimde etkileyebileceğini gösterir.

> Bu rakamlar farklı kaynaklardan ve farklı koşullardan geliyor;
> birbirine karşı ölçülmüş bir dizi değil.
> PS DMAC ve AXI CDMA için burada değer verilmemiştir; Bölüm 88 ve 89'da ikisi için de aynı kartta ve aynı yöntemle alınmış, videodan aktarılan ölçümler yer alır.

## 87.5 PS DMAC nedir?

Bölüm 76.2'de DS190'dan aktarıldığı gibi PS'deki DMA denetleyicisi 8 kanallıdır ve bunların dördü PL'ye ayrılmıştır. Bu birim, ARM'ın **PrimeCell DMA-330 (PL330)** çekirdeğidir: Bölüm 82.1'de anlatılan AMBA belirtimlerine uyumlu, AXI arayüzlü bir ARM IP'si. Cortex-A9 gibi o da ARM tasarımı, Xilinx'in silikona gömdüğü bir
sert blok.

PL'deki bir IP, PS DMAC'den aktarımı, denetleyicinin PL'ye açılan dört çevre birimi istek arayüzü (peripheral request interface) üzerinden isteyebilir. Bölüm 88'de ise bu yol kullanılmaz; orada aktarımı işlemci başlatır ve veri bellekten belleğe taşınır.

## 87.6 Scatter-gather

DMA belgelerinde sık geçen bir kavramdır. Basit bir DMA aktarımı tek bir bitişik blok taşır:
"şuradan şuraya, bu kadar bayt". Gerçek sistemlerde veri her zaman bitişik değildir; bellekte dağınık parçalar halinde durabilir.

Scatter-gather, DMA'ya tek bir aktarım yerine bir **tanımlayıcı
(descriptor) listesi** vermeyi sağlar. Bellekten belleğe aktarımda her tanımlayıcı bir kaynak, bir hedef ve bir uzunluk taşır; DMA listeyi baştan sona kendi işler.
İşlemci listeyi bir kez kurar ve sonuna kadar karışmaz.

Özellikle ağ paketlerinde yararlıdır: bir paketin başlığı bir yerde, gövdesi başka yerde olabilir; scatter-gather ikisini ek bir kopyalama yapmadan tek bir tanımlayıcı listesiyle taşır.

## 87.7 Hocanın sektörel uyarısı

Hoca, "millî işlemci" söyleminin yalnızca CPU'ya odaklanmasını eleştirir: bellek ve G/Ç olmadan işlemci tek başına işe yaramaz. Bellek satışlarının dünya yarı iletken cirosunun yaklaşık %20–25'ini oluşturduğunu söyleyerek yalnızca işlemciye odaklanılmaması gerektiğini savunur. Ona göre gömülü sistem mühendisi, veri yollarını, bellekleri ve çevre birimlerini birlikte düşünüp sistemi kurgulayabilen kişidir; yapay zekâ kod yazmada ilerlese de mimariyi bilmek değerini korur.

Bölüm 87.4'teki tablo bu görüşle uyumludur: yalnızca işlemciyi hızlandırmak, veriyolu ve bellek kaynaklı sınırları tek başına ortadan kaldırmaya genellikle yetmez; veriyolu ve bellek mimarisi de belirleyicidir.

Yöntem seçiminin sonucu etkilediği bu kitapta daha önce de görülmüştü: Bölüm 77'deki işlemcisiz tasarım en çok bir saat çevriminde (10 ns) yanıt verir; Bölüm 79'daki işlemcili sürüm için kaba tahmin birkaç yüz nanosaniye düzeyindedir (Bölüm 79.6). Bölüm 81.8'de belirtildiği gibi en iyi yöntem yoktur; seçim işe bağlıdır.

## 87.8 Sıradaki: ölçüm

Hoca bu yöntemlerin her biriyle ilgili örnekler çekmeyi planladığını söylüyor. Sonraki iki ders bunu **hız ölçümü** ile yapıyor: Bölüm 88 PS DMAC'yi, Bölüm 89 AXI CDMA'yı ele alır.

Ölçüm düzeneği Bölüm 86.4'te tanıtılmıştı: özel bir linker bölümü (section) belirtilmeyen tampon varsayılan olarak DDR'de durur; linker script'teki `.mba_ocm_section` ve `.mba_bram_section` adlı section'larla OCM'ye ya da BRAM'a da yerleştirilebilir. Böylece aynı tampon üç farklı bellekte denenebilir. Bu section'lar Bölüm 88'in tasarımında kullanılır; Bölüm 89'un kodu OCM ve BRAM için sabit adresler kullanır. Depoda `ders14` (PS DMA, Bölüm 88) ve `ders15` (AXI CDMA, Bölüm 89) klasörleri hazır bekliyor.

Bölüm 76.5'teki uyarı burada da geçerlidir: ölçümler `Xil_DCacheDisable()` ile, veri önbelleği kapalıyken alınır. Bu ölçümler yöntemleri yalnızca bu koşulda karşılaştırır; önbellek açıkken hem mutlak değerler hem de yöntemler arasındaki oranlar değişebilir.

*Bu bölüm, ZYNQ SoC HW/SW Tasarımı serisinin 13. dersine dayanır. ◐ Belgeden ya da betikten doğrulandı: PS DMA denetleyicisinin kimliği (UG585) ve kanal yapısı (DS190), ZedBoard DDR saat ayarı (depodaki `ders14` klasörünün betiği) ve veri yolu genişliği (ZedBoard Hardware User's Guide), ZC702 bant genişliği değerleri (Xilinx Embedded Design Tutorials). ○ Videoya özgü: beş yöntem slaydı ve oradaki 25 MB/s tahmini, sektöre ilişkin değerlendirme.*
