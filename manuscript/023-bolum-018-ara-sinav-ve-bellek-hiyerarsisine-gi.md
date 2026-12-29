# Bölüm 18 — Ara Sınav ve Bellek Hiyerarşisine Giriş

Bu bölüm iki parçadan oluşur: önceki bölümlerin konularını kapsayan
ara sınavın değerlendirilmesi (ara sınav sorularının kitaptaki
karşılıkları ve aynı becerileri kullanan bir tasarım örneği) ve yepyeni
bir konunun (bellek hiyerarşisi) başlangıcı.

## 18.1 Hocanın Sınav Değerlendirmesi

Hoca dersin ilk yarısında sınav sorularını tek tek çözüyor ve neyi ölçmek istediğini anlatıyor.
İlk dört soru, yani 60 puanlık bölüm, derste çözülen örneklerin sayıları değiştirilmiş hâlidir; hoca derse çalışmış bir öğrencinin buradan 60'ta 60 almasını beklediğini söylüyor.
Beşinci soru ise düşünmeye yöneliktir. Birçok öğrenci onu farklı anlamış; hoca, kendi içinde mantıklı olan başka çözümleri de değerlendireceğini belirtiyor.
100 puanın üstüne eklenen altıncı soru ek puandır ve zamanlama analizinin gerçek hayattaki önemini vurgulamak için konmuştur.

K-Map sorusundaki öğüdü Bölüm 4.4'ün kuralıyla aynıdır: her 1, X'ler de kullanılarak alınabilecek **en büyük** grupla alınmalıdır.
Üçüncü fonksiyonda iki 1'i tek başına gruplamak `wxz` terimini verir; iki yanındaki X'ler de katılınca terim `wx`'e iner, yani AND kapısının bir girişi eksilir.
Hoca çözümlerini kimseye denetletmediğini söyleyip yanlış görenlerden bildirmelerini de istiyor; anlatırken K-Map yanıtında kendi yaptığı bir yazım yanlışını (`w'z` yerine başka bir terim) fark edip düzeltiyor.

## 18.2 Sınav Soruları: Kitapla Buluşma Noktaları

Sınavın metni ve hocanın çözümü ders deposundadır (15 Kasım 2022;
`exams/midterm/bil265_264_arasinav.pdf` ve
`bil265_264_arasinav_soln.pdf`). Altı sorunun hepsi bu kitabın işlediği
becerileri sınar:

| Soru | Puan | Konu | Bölüm |
|---|---|---|---|
| 1 | 12 | Taban dönüşümleri (3'lük, 16'lık, 10'luk, 2'lik) | 1.1–1.2 |
| 2 | 8 | 0,623'ü 8 kesir bitiyle yazmak ve geri dönüşteki kayıp | 1.3 |
| 3 | 20 | Don't-care'li dört K-Map | 4.3–4.4 |
| 4 | 20 | Verilen Verilog kodunun kapı şeması ve doğruluk tablosu | 6.2, 7.2 |
| 5 | 40 | Dama tahtasında düz ve çapraz hareket: durum geçiş diyagramı, giriş ve çıkış bit genişlikleri | 11.4, 12.2, 13.1 |
| 6 | 15 | En küçük periyot ve en yüksek frekans | 16.3 |

Sayısal iki soru, ilgili bölümlerin formülleriyle birkaç satırda çözülür.
İkinci soruda sonlanmayan açılım 8 basamakta kesilir:

```
0,623 (10) ≈ 0,10011111 (2) = 0,62109375 (10)      kayıp: 0,00190625
```

Altıncı soruda kritik yol 4 AND kapısı (1 ns) ve 5 bağlantıdan (0,5 ns)
geçer; `Tcq` 0,3 ns, `Tsetup` 0,2 ns'dir:

```
Tcomb,max   = 4 × 1 + 5 × 0,5 = 6,5 ns
Tperiod,min = 0,3 + 6,5 + 0,2 = 7 ns   →   fmax = 1 / 7 ns ≈ 142,86 MHz
```

Dördüncü sorudaki kod, Bölüm 7.2'deki tam toplayıcının ta kendisidir;
soru bunu port adlarını değiştirerek gizler.

> **Düzeltme.** Kitabın 1.1 ve önceki sürümlerinde sınav dört soruluk
> gösteriliyor, sorulardan birinin de aşağıdaki şifreli kasa olduğu
> yazıyordu. Bu bilgi yalnızca video özetine dayanıyordu ve depodaki sınav
> metniyle uyuşmadığı için düzeltildi.

## 18.3 Tasarım Örneği: 3-5-7 Şifreli Kasa Kontrolcüsü

Bu örnek sınavdan değildir; Bölüm 13 ve 14'ün yöntemini küçük bir
tasarımda bir araya getirmek için yazıldı. Kasa 3-5-7 hanelerini bu
sırayla bekler, yanlış hanede hata verip başa döner:

```verilog
module kasa_kontrolcusu
(
    input clk, rst_n, digit_valid_i,
    input [3:0] sifre_i,
    output reg acik_o,
    output reg hata_o
);
localparam S0=2'b00, S1=2'b01, S2=2'b10, S_OPEN=2'b11;
reg [1:0] state;

always @(posedge clk, negedge rst_n) begin
    if (!rst_n) begin
        state <= S0; acik_o <= 1'b0; hata_o <= 1'b0;
    end
    else if (digit_valid_i) begin
        hata_o <= 1'b0;
        case (state)
            S0: if (sifre_i==4'd3) state<=S1; else begin state<=S0; hata_o<=1'b1; end
            S1: if (sifre_i==4'd5) state<=S2; else begin state<=S0; hata_o<=1'b1; end
            S2: if (sifre_i==4'd7) begin state<=S_OPEN; acik_o<=1'b1; end
                else begin state<=S0; hata_o<=1'b1; end
            S_OPEN: state<=S_OPEN;
            default: state<=S0;
        endcase
    end
end
endmodule
```

Şifrenin haneleri `sifre_i` girişinden birer birer verilir; bu giriş, girilen haneyi 4 bitlik ikili sayı olarak taşır.
`S0`, `S1` ve `S2` durumlarının her biri yalnızca sıradaki haneyi denetler: `S0` 3'ü, `S1` 5'i, `S2` 7'yi bekler; bu durumlarda beklenmeyen bir hanede `S0`'a dönülür ve `hata_o` 1 yapılır.
`digit_valid_i` yeni bir hanenin girildiğini işaretler; hane, bu sinyalin 1 olduğu yükselen saat kenarında örneklenir.
`digit_valid_i`'nin her hane için yalnızca bir saat çevrimi boyunca 1 olduğu varsayılır; sinyal daha uzun süre 1 kalırsa aynı hane birden çok kez örneklenir.
`hata_o` bir sonraki geçerli haneye kadar değerini korur.
`S_OPEN` durumundan yalnızca `rst_n` ile çıkılır.
`rst_n` etkin düşük ve eşzamansızdır: 0'a çekildiğinde devre saat kenarını beklemeden `S0` durumuna döner, `acik_o` ve `hata_o` 0 olur; haneler `rst_n` yeniden 1 olduktan sonra girilir.

Simülasyon çıktısı (her senaryo `rst_n` ile sıfırlamadan sonra başlar):

```
Senaryo 1 — DOĞRU şifre 3-5-7:
3 girildi -> acik=0 hata=0
5 girildi -> acik=0 hata=0
7 girildi -> acik=1 hata=0   (kasa açıldı)

Senaryo 2 — YANLIŞ şifre 3-9-...:
3 girildi -> acik=0 hata=0
9 girildi -> acik=0 hata=1   (S0'a döndü)
5 girildi -> acik=0 hata=1   (S0'dan bakıldığında 5≠3, yine hata)
```

000'dan 999'a bütün üç haneli girişler de denendi; kasa yalnızca 357'de
açıldı.

## 18.4 Bellek Hiyerarşisi: Volatile vs Non-Volatile

İlk ayrım, güç kesildiğinde verinin korunup korunmamasına göredir: **Volatile** (uçucu; güç kesilince veri kaybolur: SRAM, DRAM) vs **Non-Volatile** (kalıcı; güç kesilse de veri kalır: Flash, sabit disk, manyetik teyp, CD/DVD, FRAM).
Flash; USB belleklerde, SSD'lerde ve QSPI arayüzlü bellek yongalarında kullanılır.
İşlemciye yakın katmanlardan (yazmaçlar, önbellek)
ana belleğe ve kalıcı depolamaya doğru gidildikçe erişim tipik olarak
yavaşlar, kapasite artar ve bit başına maliyet düşer; hiyerarşi adı bu
sıralamadan gelir.

## 18.5 SRAM vs DRAM: Hız-Maliyet Ödünleşimi

| | SRAM (Static RAM) | DRAM (Dynamic RAM) |
|---|---|---|
| Yaygın hücre yapısı | 6 transistör (her biri 2 transistörlü, çapraz bağlı iki evirici + 2 erişim transistörü; latch benzeri) | 1 transistör + 1 kapasitör |
| Erişim hızı | Çok hızlı | SRAM'a göre yavaş |
| Bit başına maliyet/alan | Pahalı, yer kaplar | Ucuz, yoğun |
| Tazeleme (refresh) gerekir mi | Hayır ("static") | Evet, periyodik ("dynamic") |
| Kullanım alanı | Önbellek (cache), **FPGA'nın Block RAM'ı** | Ana bellek (gündelik dilde "RAM" denen sistem belleği), yonga dışı (harici) DRAM |

Kapasitör elektrik yükü sızdırdığı için DRAM hücrelerine periyodik olarak tazeleme (refresh) uygulanmalıdır; bu bir miktar ek yük getirir ve tazeleme sırasında erişim kısa süre bekleyebilir.
DRAM'ın SRAM'a göre yavaş olmasının asıl nedeni ise erişim mekanizmasıdır: hücredeki çok küçük elektrik yükü bit hattında algılama yükselteciyle okunur, okuma hücredeki yükü bozduğu için (yıkıcı okuma) veri geri yazılır ve erişim satır etkinleştirme ile bit hatlarını erişime hazırlama (ön şarj) adımlarını içerir.

Bu adımların her erişimde yinelenmesi gerekmez. Etkinleştirilen satırın tamamı algılama yükselteçlerinde tutulur; bu yapıya **satır tamponu** (row buffer) denir. Sonraki erişim aynı satıra gelirse yalnızca sütun seçilir. Başka bir satıra gelirse önce açık satır ön şarjla kapatılır, sonra yeni satır etkinleştirilir. DRAM'da art arda gelen adreslere erişmek bu yüzden dağınık adreslere erişmekten daha hızlıdır; "rastgele erişimli" adı, her adrese doğrudan gidilebildiğini söyler, her erişimin eşit sürdüğünü değil.

## 18.6 HDD vs SSD: Hareketli Parça Riski

**HDD (Hard Disk Drive):** dönen manyetik disk (platter) + okuma/yazma
kafası (head) — fiziksel, hareketli parçalar. Özellikle çalışırken ani
darbe ve sarsıntıya (yüksek ivmeye) karşı hassastır; kafa diske
çarparak kalıcı hasar verebilir.

**SSD (Solid State Drive):** çoğunlukla Flash tabanlıdır ve hareketli parça içermez.
Bu sayede darbe ve titreşime HDD'den çok daha dayanıklıdır; bu nedenle askeri, aviyonik ve madencilik gibi titreşimli/zorlu ortamlarda yaygın olarak tercih edilir.

## 18.7 Önizleme: FPGA'nın Üç Bellek Türü

FPGA'larda kullanıcı tasarımına sunulan başlıca üç saklama biçimi vardır; burada yalnızca kısaca tanıtılır, ayrıntı bir sonraki bölümde ele alınır:

- **Flip-Flop:** en yaygın, tekil bit saklama.
- **Distributed RAM (LUTRAM):** buna uygun LUT'ların RAM olarak kullanılması — Bölüm 5.2'nin "LUT aslında bir RAM'dır" fikrinin doğrudan devamı.
- **Block RAM:** özel olarak tasarlanmış, ayrı bir saklama birimi.

Yaygın SRAM tabanlı FPGA'larda Distributed RAM ve Block RAM, SRAM hücrelerine dayanır (SRAM'ın genel özellikleri için 18.5'teki tablonun SRAM sütununa bakınız); flip-flop'lar ise saat kenarıyla tetiklenen, ayrı saklama elemanlarıdır.
Teorinin donanıma
nasıl döküldüğü bir sonraki bölümde incelenecek.

*Bu bölüm Mantıksal Devre Tasarımı, Ders 19'a (18.1 dersin transkriptine) ve ders deposundaki ara sınav
metni ile çözümüne dayanır. 18.3'teki kasa kontrolcüsü bu kitap için
yazılmıştır. 18.5'teki satır tamponu açıklaması bu kitabın eklemesidir;
konu Oğuz Ergin'in Bilgisayar Mimarisi dersinin "ODD'ler, Bellek
Teknolojileri, Yerellik" sunumunda (s. 19) ve Onur Mutlu'nun Digital Design
and Computer Architecture dersinde (Bahar 2026, Ders 21, s. 111–112 ve 128)
da işlenir.*
