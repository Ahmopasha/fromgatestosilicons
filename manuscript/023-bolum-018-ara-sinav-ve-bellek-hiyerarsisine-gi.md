# Bölüm 18 — Ara Sınav ve Bellek Hiyerarşisine Giriş

Bu bölüm iki parçadan oluşur: önceki bölümlerin konularını kapsayan
ara sınavın değerlendirilmesi (ara sınav sorularının kitaptaki
karşılıkları ve tasarım sorusunun çözümü) ve yepyeni bir konunun
(bellek hiyerarşisi) başlangıcı.

## 18.1 Değerlendirme Felsefesi: Kod Çalışması Yetmez

Dersin hocasının ara sınava ilişkin değerlendirmesi, bu kitabın baştan beri sürdürdüğü yaklaşımı doğruluyor.
Hoca, önemli olanın kodun çalışması değil donanımın doğru hayal edilmesi olduğunu; K-Map'te X'lerin sadeleştirmede uygun kullanılmamasının donanım maliyetini gereksiz yere artırdığını (onun vurgusuyla iki katına çıkardığını) ve bundan puan kırdığını belirtiyor.
Buradaki "iki kat" hocanın vurgusudur; gerçek artış fonksiyona göre değişir, ancak X'lerin uygun seçilmemesi sadeleştirme fırsatını kaçırabilir ve gereksiz terim/kapı getirebilir.
Bölüm 4.4'ün
don't-care kuralı burada bir not verme kriterine dönüşüyor — soyut bir
"iyi pratik" değil, gerçekten puan kaybettiren bir hata.

## 18.2 Sınav Soruları: Kitapla Buluşma Noktaları

Dört sorunun üçü, bu kitabın zaten işlediği becerileri doğrudan test ediyor — bu soruların sayısal ayrıntıları burada verilmez, ama karşılıkları net:

- **Soru 1** (taban dönüşümleri, kesirli sayılarda hassasiyet kaybı) →
  Bölüm 1.2–1.3.
- **Soru 2** (don't-care'li 4 girişli K-Map) → Bölüm 4.3–4.4.
- **Soru 3** (3 flip-flop'lu devreden state table çıkarma, Mealy VE
  Moore çıkış analizi) → Bölüm 12.1–12.2'nin metodu, farklı bir devre
  üzerinde.

## 18.3 Somut Çözüm: 3-5-7 Şifreli Kasa Kontrolcüsü

**Soru 4** yeterince somut (3 haneli şifre: 3-5-7, yanlışta hataya
düşüp başa dönme) — bu yüzden Bölüm 14'ün yöntemiyle yazılıp test
edildi:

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

Doğrulama (her senaryo `rst_n` ile sıfırlamadan sonra başlar):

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

*Bu bölüm Mantıksal Devre Tasarımı, Ders 19'a dayanır. 18.3'teki kasa
kontrolcüsü, ara sınavdaki tasarım sorusundan yola çıkılarak bu kitap
için yazılmıştır.*
