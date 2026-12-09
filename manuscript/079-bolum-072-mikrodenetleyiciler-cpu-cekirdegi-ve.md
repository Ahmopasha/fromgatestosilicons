# Bölüm 72 — Mikrodenetleyiciler, CPU Çekirdeği ve SoC

Kitap boyunca tek bir işlemci çekirdeği tasarlandı. Bu bölüm o
çekirdeğin gerçek bir üründe nereye oturduğunu gösteriyor.

## 72.1 Mikrodenetleyici nedir?

Slaydın tanımı:

> Çok temel bir MCU; bir **CPU core**, uygulamaları çalıştıracak bir
> **bellek**, uygulamaları saklayacak dahili veya harici **kalıcı
> bellek**, **I/O çevre birimleri** ve bunların hepsini birbirine
> bağlayacak bir **veri yolu mimarisinden** oluşur.

Bu tanımdaki her öge kitapta bir bölüme karşılık geliyor:

| MCU bileşeni | Kitapta nerede |
|--------------|----------------|
| CPU core | Bölüm 63–67 (Bölüm 63-67) |
| Bellek (RAM) | Bölüm 68.3 (SRAM/DRAM) |
| Kalıcı bellek (ROM/Flash) | Bölüm 68.3 |
| I/O çevre birimleri | — (kapsam dışı) |
| Veri yolu mimarisi | Bölüm 72.3 (AMBA) |

Slayt açık kaynak bir örnek de veriyor: OpenHW Group'un
`core-v-mcu` projesi (`github.com/openhwgroup/core-v-mcu`) —
RISC-V tabanlı, tamamen açık bir MCU tasarımı.

## 72.2 CPU çekirdeği: kitabın özeti

Slaydın CPU core tanımı, aslında Bölüm 63–67'nin tek paragraflık özeti:

> Bir çekirdek basitçe şunlardan oluşur: aritmetik ve mantıksal
> işlemleri yapacak bir **ALU**, buyrukları izleyecek bir **program
> counter (PC)**, **Register File** denen küçük bir bellek, bellekten
> sonraki buyruğu getirecek bir **fetch unit**, çoklayıcılar ve ALU
> işlem seçimleri için kontrol sinyalleri üreten bir **instruction
> decoding unit**, ve belleğe erişip Register File'a veri yükleyen
> veya belleğe veri yazan bir **load/store unit**.

Bu listedeki her parça Bölüm 63.3 ve 63.6'da tasarlandı. Kitabın
Bölüm 63–67'yi bu paragrafın uzun hâli.

### Çekirdek seçenekleri ve lisans

Slayt piyasadaki durumu özetliyor:

**ARM Cortex-M serisi** — MCU'larda en çok kullanılan çekirdek.
Peşin lisans ücreti ve üretilen birim başına telif (royalty)
gerektiriyor.

**RISC-V tabanlı çekirdekler** — telifsiz (royalty-free). Çok sayıda
açık kaynak, doğrulanmış CPU çekirdeği gerçeklenmesi mevcut.

Bu, Bölüm 59.6'daki ayrımın tekrarı ve tamamlayıcısı: RISC-V'in
ücretsiz olan kısmı ISA şartnamesiydi, işlemcinin kendisi değil. Ama
slaydın notu şunu ekliyor: **doğrulanmış açık kaynak gerçeklenmeler
de var.** Yani şartname de, bazı gerçeklenmeler de ücretsiz — asıl
maliyet, kendi tasarımını yapıp doğrulamakta.

Bit genişliği seçenekleri:

- **8 ve 16 bit** — genelde eski sistemler ve uygulamalar için
- **32 bit** — gömülü uygulamalarda ana akım
- **64 bit** — üst seviye SoC'ler, MPU'lar ve masaüstü bilgisayarlar;
  Linux veya Windows gibi bir işletim sistemi çalıştırabilir
  (gömülü tarafta ARM Cortex-A53, A72 vb.)

Kitapta tasarlanan RV32I çekirdeği tam olarak ortadaki kategoriye
ait: 32 bit, gömülü uygulamaların ana akımı.

### MPU ile MCU farkı

Slayt ikisini yan yana koyuyor:

| | **64-bit MPU / SoC / Application Processor** | **32-bit MCU** |
|---|---|---|
| İşletim sistemi | Linux, Android | Bare-metal, FreeRTOS, Zephyr |
| Önbellek | L1, L2 | Yok ya da küçük L1 |
| MMU | Var | Yok |
| Bellek | Harici yüksek hızlı arayüz (DDR) | Dahili küçük RAM ve ROM |
| I/O | Yüksek hız: UHD HDMI, 10/25G ETH, PCIe | Düşük hız: UART, SPI, I2C, 10/100 ETH |
| Grafik | ARM Mali gibi hızlandırıcılar | Yok |
| Çekirdek sayısı | Çok çekirdekli | Tek çekirdek |
| Yürütme | Paralel uygulamalar, multi-threading | Sıralı akış |

Hocanın sözlü olarak eklediği özet: MPU yalnızca bir hesaplama
motorudur ve çalışmak için dışarıdan anakart, RAM ve depolamaya
muhtaçtır. MCU ise işlemci, RAM, ROM ve çevre birimlerini tek bir
milimetrik çipte birleştiren, kendi başına yetebilen küçük bir
bilgisayardır.

Tablonun ikinci satırı kitabın Bölüm 68–71'e bağlanıyor: MCU'larda
önbellek ya yok ya çok küçük. Sebebi Bölüm 68.3'teki maliyet — SRAM
GB başına 100 dolar ve bit başına 6 transistör. Birkaç dolarlık bir
MCU'da bu alan yok. Bölüm 70.4'teki "16 kB için 22 kB SRAM" hesabı
da bunun üzerine biniyor.

Aynı şekilde MMU'nun bulunmaması, Bölüm 68.2'deki hiyerarşi
şemasının en altındaki sanal bellek katmanının MCU'larda hiç
olmadığı anlamına geliyor.

## 72.3 AMBA: bileşenleri bağlayan omurga

72.1'deki tanımın son ögesi veri yolu mimarisiydi. Bir SoC'de
çekirdek, bellek ve çevre birimleri bir standart üzerinden
konuşuyor; en yaygını ARM'ın **AMBA** ailesi.

Slayttaki sürüm ağacı:

```
AMBA (Advanced Microcontroller Bus Architecture)
├── AMBA Rev.2 [1999]
│   ├── APB  (Advanced Peripheral Bus)
│   └── AHB  (Advanced High-Performance Bus)
├── AMBA Rev.3 [2003]
│   └── AXI3 (Advanced eXtensible Interface – 3)
└── AMBA Rev.4 [2010]
    └── AXI4
        ├── AXI4-Full
        ├── AXI4-Lite
        └── AXI4-Stream
```

Bu isimler kitapta daha önce geçmişti. Bölüm 56.4'te incelenen Xilinx
kayan noktalı IP çekirdeği **AXI-Stream** arayüzü kullanıyordu:
`s_axis_a_tvalid`, `s_axis_a_tready`, `m_axis_result_tdata`. O
sinyal adlarındaki `axis` eki "AXI-Stream" demek.

Yani Bölüm 56.5'te `fpu.v`'nin çevresine yazılan `valid` darbeleri ve
`ready` beklemeleri, buradaki standardın gerektirdiği el sıkışma
protokolüydü. Kitabın en somut IP entegrasyonu örneği ile bu bölümün
soyut sürüm ağacı aynı şeyin iki ucu.

## 72.4 Bilgisayar mimarisinde eğilimler

Dersin son slaydı, alanın gittiği yönü listeliyor:

- **IoT** (Internet of Things)
- **AI Acceleration**
- **Edge Computing**
- **5G/6G**
- **Cloud Computing**
- **Computer Vision**

Liste Bölüm 42.5'teki açılışla kapanıyor: orada Google TPU'nun
sistolik dizisi, NVIDIA GPU'sunun paralel kayan noktalı birimleri ve
Apple'ın kendi çipini tasarlaması anlatılmıştı. Dönemin başında
"neden bu dersi alıyoruz" sorusuna verilen cevap, dönemin sonunda
"bundan sonra nereye" sorusunun cevabı oluyor.

Hocanın **edge computing** üzerine sözlü olarak eklediği gerekçe
listeye anlam katıyor: her sensör verisini buluta gönderip cevap
beklemek, otonom araçların fren kararı ya da güvenlik kameralarının
anlık analizi gibi kritik sistemlerde ölümcül gecikmelere yol açar.
Çözüm, veriyi üretildiği noktada, çipin kendisinde işlemek.

Bu argüman, kitabın başından beri süren bir temanın son hâli:
**gecikme mimariyi belirler.** Bölüm 64.5'te kritik yol saat
frekansını belirliyordu, Bölüm 68.1'de DRAM gecikmesi önbelleği
zorunlu kılıyordu, burada ağ gecikmesi hesaplamanın nerede
yapılacağını belirliyor. Ölçek değişiyor, mantık aynı kalıyor.

## 72.5 Videoya özgü: "hikmetini sorgulayın"

Hocanın seriyi kapatırken yaptığı konuşma slaytlarda yok ama dersin
tonunu özetliyor.

"Bulut denen bir şey var, içine her şeyi atıyorsun, hikmetinden sual
olunmaz" türünden bir yaklaşımı eleştiriyor ve mühendisin işinin tam
tersi olduğunu söylüyor: her şeyin nasıl çalıştığını sonuna kadar
sorgulamak ve o teknolojiyi üretmek. Aksi hâlde ülkenin "ara eleman
ülkesi" olarak kalmaya mahkûm olacağını belirtiyor.

Bu, Bölüm 42.7'deki açılışla simetrik bir kapanış. Dönemin ilk
dersinde 6 Şubat depreminden söz ederek mühendislik sorumluluğunu
anlatmıştı; son derste aynı sorumluluğu teknoloji üretimi üzerinden
tekrarlıyor.

---

**Bölüm 72 kaynak notu**

- **72.1** — `lecture14.pdf` s.17-18. MCU tanımı slaytta İngilizce
  alıntı olarak veriliyor; çeviri bu kitaba aittir. `core-v-mcu`
  bağlantısı s.18'de. Bileşen-bölüm eşleştirme tablosu bu kitabın
  eklemesidir.
- **72.2** — s.19-20. CPU core tanımı, lisans/telif ayrımı, bit
  genişliği kategorileri ve MPU/MCU karşılaştırma tablosu
  slayttadır. MPU'nun "yalnızca hesaplama motoru", MCU'nun "kendi
  başına yetebilen küçük bilgisayar" ifadeleri **hocanın sözlü
  anlatımından**. Önbellek yokluğunun Bölüm 68.3/29.4 maliyetiyle
  ilişkilendirilmesi bu kitabın eklemesidir.
- **72.3** — s.21. AMBA sürüm ağacı slayttan birebir alınmıştır.
  Bölüm 56.4-56.5 ile bağlantı (AXI-Stream sinyal adları) bu kitabın
  eklemesidir.
- **72.4** — s.22. Eğilim listesi slayttadır. Edge computing gerekçesi
  **hocanın sözlü anlatımından**. "Gecikme mimariyi belirler" teması
  bu kitabın düzenlemesidir.
- **72.5** — Tamamen **videoya özgü, slaytlarda doğrulanamadı**.
- **Kod durumu:** Depoda kod **yok** (—).

---
