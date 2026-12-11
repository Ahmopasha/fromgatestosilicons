# Bölüm 87 — DMA: Veriyi İşlemcinin Sırtından Almak

Teorik bir ders; ekranda TRM ve blok şemalar var, kod yok. Ama anlattığı
şey, kitabın Bölüm 79.4'ten beri biriken bir sorunun adını koyuyor.

> **Seri hakkında bir not.** Ders 12 ile Ders 13 arasında bir yıl var
> (Mayıs 2022 – Ocak 2023). Hoca aranın sebebini açıklıyor: iş
> değişikliği (Bölüm 84.1'de sözü edilen YongaTek geçişi) ve TOBB
> ETÜ'de verdiği mantıksal tasarım dersleri. Bu ara, Bölüm 85.2'de
> `.xsa` dosyasında bulduğum sürüm sıçramasını da açıklıyor: 2020.1
> ile başlayan seri, aradan sonra 2021.1 ile devam etmiş.

## 87.1 Sorun: bin iterasyonluk `for` döngüsü

Hocanın kurduğu senaryo: RAM'dan 1000 veri alıp bir çevre birimine
yazmak. C'de bunu yazmanın doğal yolu bir döngüdür:

```c
for (int i = 0; i < 1000; i++)
    Xil_Out32(PERIPH_ADDR, buffer[i]);
```

İşlemci bu döngü boyunca kilitlenir. Kesme işleyemez, hesap yapamaz,
başka hiçbir faydalı iş göremez. Sadece veri taşır — ki bu, bir
işlemcinin yapabileceği en değersiz iştir.

Bu, Bölüm 79.4'teki yoklama sorununun kardeşi. Orada işlemci **bekleyerek**
boşa harcanıyordu; burada **taşıyarak**. İkisinin de çözümü aynı fikirde:
işi işlemcinin dışına çıkarmak.

## 87.2 DMA'nın fikri

DMA (Direct Memory Access) araya konan bir yardımcı işlemcidir. Alışveriş
şöyle değişir:

| | `for` döngüsü | DMA |
|---|---|---|
| İşlemcinin verdiği komut | 1000 ayrı yazma | "Şu adresten şu kadar veriyi şuraya taşı" |
| İşlemci bu sırada | Kilitli | Serbest, başka iş yapıyor |
| Bitiş bildirimi | Döngü bitince | **Kesme (interrupt)** |

Son satır önemli. DMA işi bitirince işlemciye kesme gönderir. Bölüm 76.4'teki depo taramasında `IRQ_F2P` portunun sekiz yerde kullanıldığını
görmüştük — o kullanımların çoğu tam olarak bu bildirim içindir.

Yani Bölüm 79.4'te "profesyonel projelerde kesme kullanılmalı" diye
bırakılan konu ile bu ders aynı yere çıkıyor: işlemciyi meşgul etmemek.

## 87.3 Zynq'te dört yol

Hoca PS'den PL'ye veri aktarmanın dört yöntemini sıralıyor:

| Yöntem | Nerede | Kullanım alanı |
|---|---|---|
| **CPU programmed I/O** (AXI4-Lite) | İşlemcinin kendisi | Ayar ve kontrol |
| **PS DMAC** | PS içinde, sert blok | Orta ölçekli aktarım |
| **AXI CDMA** | PL içinde, IP olarak | Bellekten belleğe |
| **AXI HP portu + AXI DMA / VDMA** | PL içinden doğrudan DDR'ye | Video, Ethernet, yüksek hız |

Bu liste kitabın önceki bölümleriyle birebir örtüşüyor. Birincisi Bölüm 79 ve 8'de kullanıldı. İkincisi Bölüm 76.2'de sayılan sekiz kanallı DMA
denetleyicisi. Dördüncüsü Bölüm 76.4'teki HP portları — depo taramasında
`S_AXI_HP0`'ın sekiz yerde kullanıldığını görmüştük.

## 87.4 Rakamların büyüklük mertebesi

Video, birinci yöntem için **25 MB/s** gibi bir kapasite veriyor. Bu tek
sayı bağlamsız kaldığında pek bir şey söylemiyor; merdivenin tamamını
kurmak için kalan basamakları hesapladım.

**Üst basamak — DDR'nin kendisi.** ZedBoard'un DDR yapılandırması depodaki
Tcl'de duruyor:

```
CONFIG.PCW_UIPARAM_DDR_FREQ_MHZ {525}
CONFIG.PCW_UIPARAM_DDR_PARTNO  {MT41K128M16 JT-125}
CONFIG.PCW_DDR_RAM_HIGHADDR    {0x1FFFFFFF}
```

525 MHz DDR saati, çift veri hızı, 32 bit veri yolu:

```
525 MHz × 2 × 4 bayt = 4.200 MB/s
```

(Üçüncü satır ayrıca 512 MB'ı **dördüncü** kez doğruluyor:
`0x1FFF_FFFF` üst adres.)

**Alt basamak — AXI4-Lite.** Bölüm 82.3'te kendi simülasyonumla bir
AXI4-Lite işleminin **3 saat çevrimi** sürdüğünü ölçmüştüm. 100 MHz'de:

```
4 bayt / 30 ns = 133 MB/s
```

Bu, IP sınırındaki **teorik üst sınır**. Videonun verdiği 25 MB/s bunun
%19'u. Aradaki fark nereden geliyor? İşlemcinin her aktarım için buyruk çözmesi, AXI Interconnect'in gecikmesi, PS'nin iç ara bağlantısı ve —en
önemlisi— işlemcinin bu işlemleri boru hattına sokamaması. Yani 25 MB/s
protokolün değil, **yöntemin** sınırı.

**Orta basamaklar — HP portu.** Bölüm 76.4'te HP portlarının 64 bit
olduğunu belgelemiştim. 100 MHz'de teorik tavan 800 MB/s. Xilinx'in
kendi ölçümünde (ZC702 kartında, HD video trafiğiyle) dört HP portunun
her biri **376 MB/s** sürdürülebilir aktarım sağlamış, toplam 1.510
MB/s — ve bu, DDR bant genişliğinin %35'i olarak raporlanmış. O
orandan geriye hesaplayınca DDR'nin 4.314 MB/s olduğu çıkıyor; benim
ZedBoard için hesapladığım 4.200 MB/s ile aynı mertebede. İki bağımsız
yoldan aynı sayıya varılıyor.

Merdiven şöyle:

| Basamak | MB/s | Kaynak |
|---|---|---|
| CPU programmed I/O | ~25 | video |
| AXI4-Lite teorik tavanı | 133 | Bölüm 82.3 simülasyonundan hesaplandı |
| HP portu (biri, sürdürülebilir) | ~376 | Xilinx ZC702 ölçümü |
| HP portu (biri, teorik) | 800 | 64 bit × 100 MHz |
| DDR toplam | ~4.200 | ZedBoard Tcl'inden hesaplandı |

En alttan en üste **170 kat**. Dersin bütün mesajı bu tabloda:
veriyolu seçimi bir üslup tercihi değil, iki mertebe farkı.

> Bu rakamlar farklı kaynaklardan ve farklı koşullardan geliyor;
> birbirine karşı ölçülmüş bir dizi değil. Ders 14 ve 15'te aynı kart
> üzerinde, aynı yöntemle alınmış gerçek ölçümler gelecek.

## 87.5 PS DMAC nedir?

Bölüm 76.2'de DS190'dan "8 kanallı DMA denetleyicisi, dördü PL'ye
ayrılmış" diye almıştım. Bu birimin kimliği ARM'ın **PrimeCell PL330**
DMA denetleyicisi — yani Bölüm 82.1'de anlatılan AMBA ailesinin bir
üyesi. Cortex-A9 gibi o da ARM tasarımı, Xilinx'in silikona gömdüğü bir
sert blok.

Sekiz kanalın dördünün PL'ye ayrılmış olması, PL'deki bir IP'nin PS
DMAC'den aktarım isteyebilmesi anlamına geliyor. Ders 14'ün konusu tam
olarak bu.

## 87.6 Scatter-gather

Videoda geçen kavram. Basit bir DMA aktarımı tek bir bitişik blok taşır:
"şuradan şuraya, bu kadar bayt". Gerçek sistemlerde veri genellikle
bitişik değildir — bellekte dağınık parçalar halinde durur.

Scatter-gather, DMA'ya tek bir aktarım yerine bir **tanımlayıcı
(descriptor) listesi** vermeyi sağlar. Her tanımlayıcı bir kaynak, bir
hedef ve bir uzunluk taşır; DMA listeyi baştan sona kendi işler.
İşlemci listeyi bir kez kurar ve sonuna kadar karışmaz.

Ağ paketleri ve video kareleri için vazgeçilmezdir: bir paketin başlığı
bir yerde, gövdesi başka yerde olabilir; scatter-gather ikisini tek
aktarımda birleştirir.

## 87.7 Hocanın sektörel uyarısı

Bu derste teknik olmayan ama serinin en dikkat çekici yorumlarından biri
geliyor. Hoca sektörde "millî işlemci", "kendi işlemcimizi yapalım"
türü söylemlerin yalnızca CPU odaklı olmasını eleştiriyor: işlemci,
bellek ve I/O olmadan tek başına hiçbir işe yaramayan bir yapıdır.
Dünya yarı iletken cirosunun dörtte birinin bellek pazarından geldiğini
hatırlatarak, donanım mühendislerinin işlemci kadar bellek ve veriyolu
mimarilerine de hakim olması gerektiğini savunuyor.

Ciro payı rakamı hocanın verdiği bir sayı; bellek pazarının payı
yıldan yıla ciddi biçimde dalgalandığı için burada bir doğrulama
yapılmadı. Ama argümanın teknik omurgası bu kitabın kendi bulgularıyla
destekleniyor: Bölüm 87.4'teki merdivende işlemcinin doğrudan yaptığı
aktarım en alt basamakta. İşlemciyi hızlandırmak o tabloyu değiştirmez;
değiştiren şey veriyolu ve bellek mimarisidir.

Aynı fikrin bu kitaptaki diğer izleri: Bölüm 77'de işlemcisiz bir tasarım
aynı işi 10 nanosaniyede yapıyordu, Bölüm 79'daki işlemcili sürüm
mikrosaniyelerde. Bölüm 81.8'de "en iyi yöntem yok, işe bağlı" demiştik.

## 87.8 Sıradaki: ölçüm

Hoca önümüzdeki derslerde bu yöntemleri tek tek Vivado'da uygulayıp
**hız ölçümü** yapacaklarını söylüyor.

Ölçüm düzeneği Bölüm 86.4'te zaten bulunmuştu: linker script'teki
`.mba_ocm_section` ve `.mba_bram_section` bölümleri, aynı tamponu üç
farklı fiziksel belleğe yerleştirmek için. Depoda `ders14` (PS DMA) ve
`ders15` (AXI CDMA) klasörleri hazır bekliyor.

Bölüm 76.5'teki uyarıyı üçüncü kez tekrarlamak gerekiyor: o ölçümler
`Xil_DCacheDisable()` ile, veri önbelleği kapalıyken alınacak.
Yöntemleri birbiriyle karşılaştırmak için geçerli olacaklar; mutlak
sistem başarımı olarak değil.

---

## Bölüm 87 kaynak notu

- **87.1, 87.2** — ○ Videoya özgü. Bölüm 79.4'le kurulan bağ bana ait.
- **87.3** — ○ Videoya özgü (dört yöntem listesi) + ◐/✔ önceki
  bölümlerin doğrulanmış bulgularıyla eşleştirildi.
- **87.4** — **Karma; her satırın kaynağı tabloda.** 25 MB/s videodan,
  doğrulanmadı. 133 MB/s Bölüm 82.3'teki kendi simülasyon ölçümümden
  hesaplandı. DDR 4.200 MB/s `ders16/system.tcl`'deki
  `PCW_UIPARAM_DDR_FREQ_MHZ {525}` ve 32 bit veri yolundan hesaplandı.
  376 MB/s ve 1.510 MB/s Xilinx'in kendi ZC702 ölçümünden (Embedded
  Design Tutorials); o ölçüm **başka bir kart** üzerinde yapılmış,
  ZedBoard değil.
- **87.5** — ◐ Belgeden doğrulandı. Sekiz kanal / dördü PL'ye ayrılmış
  bilgisi DS190'dan (Bölüm 76.2); PS DMAC'nin ARM PrimeCell PL330 olduğu
  bağımsız kaynaktan.
- **87.6** — ○ Videoya özgü (kavram). Ayrıntılı açıklama benim eklemem.
- **87.7** — ○ Videoya özgü. **Ciro payı rakamı doğrulanmadı**; bellek
  pazarının payı yıllara göre büyük dalgalanma gösterdiği için tek bir
  sayı olarak aktarılmadı. Argümanın kitabın kendi bulgularıyla
  desteklenmesi benim değerlendirmem.
- **87.8** — ○ Videoya özgü + ✔ Bölüm 86.4'teki linker script bulgusu.
