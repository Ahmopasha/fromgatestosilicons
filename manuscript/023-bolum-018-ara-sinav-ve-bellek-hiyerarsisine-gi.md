# Bölüm 18 — Ara Sınav ve Bellek Hiyerarşisine Giriş

Bu ders iki parça: bir ara sınav çözümü (ilk 9 haftanın tamamını
kapsıyor) ve yepyeni bir konunun (bellek hiyerarşisi) başlangıcı.

## 18.1 Değerlendirme Felsefesi: Kod Çalışması Yetmez

Hocanın notu, bu kitabın baştan beri sürdürdüğü yaklaşımı doğruluyor:
*"Benim için önemli olan kodun çalışması değil, donanımı doğru hayal
edip etmediğiniz. K-Map'te X'leri yanlış alırsanız donanım maliyetini
iki katına çıkarırsınız, ben oradan puan kırarım."* Bölüm 4.4'ün
don't-care kuralı burada bir not verme kriterine dönüşüyor — soyut bir
"iyi pratik" değil, gerçekten puan kaybettiren bir hata.

## 18.2 Sınav Soruları: Kitapla Buluşma Noktaları

Dört sorunun üçü, bu kitabın zaten işlediği becerileri doğrudan test
ediyor — kesin sayılar slayda özgü olduğu için tekrar üretmiyorum,
ama karşılıkları net:

- **Soru 1** (taban dönüşümleri, kesirli sayılarda hassasiyet kaybı) →
  Bölüm 1.2–1.3.
- **Soru 2** (don't-care'li 4 girişli K-Map) → Bölüm 4.3–4.4.
- **Soru 3** (3 flip-flop'lu devreden state table çıkarma, Mealy VE
  Moore çıkış analizi) → Bölüm 12.1–12.2'nin metodu, farklı bir devre
  üzerinde.

## 18.3 Somut Çözüm: 3-5-7 Şifreli Kasa Kontrolcüsü

**Soru 4** yeterince somut (3 haneli şifre: 3-5-7, yanlışta hataya
düşüp başa dönme) — bu yüzden Bölüm 14'ün yöntemiyle gerçekten yazıp
test ettim:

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

Doğrulama:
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

Bu, hocanın "code review" örneğindeki `if (sifre==4'd5) state<=S2;`
satırının (ikinci hane kontrolü) tam olarak nerede oturduğunu da
gösteriyor — S1 durumundaki karşılaştırma satırı.

## 18.4 Bellek Hiyerarşisi: Volatile vs Non-Volatile

En üst seviye ayrım: **Volatile** (güç kesilince veri kaybolur: SRAM,
DRAM) vs **Non-Volatile** (güç kesilse de veri kalır: Flash/USB/SSD/
QSPI, manyetik teyp, CD/DVD, FRAM).

## 18.5 SRAM vs DRAM: Hız-Maliyet Ödünleşimi

| | SRAM | DRAM |
|---|---|---|
| Hücre başına | 6 transistör (flip-flop benzeri) | 1 transistör + 1 kapasitör |
| Hız | Çok hızlı | Yavaş |
| Maliyet/alan | Pahalı, yer kaplar | Ucuz, yoğun |
| Refresh gerekir mi | Hayır ("static") | Evet, sürekli ("dynamic") |
| Kullanım alanı | CPU yazmaçları, önbellek (cache), **FPGA'in Block RAM'i** | Ana bellek (RAM), harici bellek |

Kapasitör tabanlı DRAM hücresi milisaniyeler mertebesinde şarjını
kaybeder — bu yüzden donanım sürekli "hatırlatma" (refresh) turları
atmak zorunda, ve bu ekstra iş DRAM'i SRAM'e göre yavaşlatan asıl
sebep.

## 18.6 HDD vs SSD: Hareketli Parça Riski

**HDD (Hard Disk Drive):** dönen manyetik disk (platter) + okuyucu
kafa (head) — fiziksel, hareketli parçalar. Düşme/sarsılma sırasında
(G kuvveti) kolayca bozulur.

**SSD (Solid State Drive):** Flash tabanlı, hareketli hiçbir parça
yok. Bu yüzden askeri, havacılık (aviyonik) ve madencilik gibi titreşimli/
zorlu ortamlarda artık neredeyse tek mühendislik çözümü.

## 18.7 Önizleme: FPGA'in Üç Bellek Türü

hafta10.pdf'in devamında (Ders 20'nin konusu) FPGA'in kendi içindeki
üç saklama biçimi tanıtılıyor — sadece isimlerini not ediyorum, detayı
bir sonraki bölüme bırakıyorum:
- **Flip-Flop:** en yaygın, tekil bit saklama.
- **Distributed RAM (LUTRAM):** LUT'ların RAM olarak kullanılması —
  Bölüm 5.2'nin "LUT aslında bir RAM'dir" fikrinin doğrudan devamı.
  Slaytın kendi ifadesiyle de bu bağlantı açıkça kuruluyor.
- **Block RAM:** özel olarak tasarlanmış, ayrı bir saklama birimi.

Üçü de altta SRAM teknolojisine dayanıyor (18.5'in "FPGA'in Block
RAM'i" satırı) — teorinin donanıma nasıl döküldüğünü bir sonraki
derste göreceğiz.

---

*Bölüm 18 kaynağı: Ders 19 ve `hafta10.pdf` (volatile/non-volatile
ayrımı, SRAM/DRAM kullanım alanları, FPGA'in üç bellek türü slayttan
birebir doğrulandı). Kasa kontrolcüsü (18.3) repoda/slaytta yok — Soru
4'ün senaryosuna dayanarak bu kitap için yazılıp Icarus Verilog ile
doğrulandı; diğer üç sınav sorusunun kesin sayısal detayları slayda
özgü olduğu için tekrar üretilmedi. Değerlendirme felsefesi ve
HDD/SSD'nin zorlu-ortam kullanımı videoya özgü.*

---
