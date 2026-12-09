# Bölüm 19 — FPGA Bellek Türleri ve Verilog'da RAM/ROM

Bölüm 18.7'nin önizlediği üç FPGA-içi bellek türünü (Flip-Flop,
LUTRAM, Block RAM) burada Verilog koduyla, gerçek repo dosyalarıyla
somutlaştırıyoruz.

## 19.1 Neden BRAM? Flip-Flop İsrafı

Çok miktarda veri (görüntü işleme, FIFO tampon gibi) flip-flop'larla
saklanırsa hem devasa kaynak israfı hem de yönlendirme (routing) çilesi
oluşur. Xilinx bu yüzden silikonun içine özel, hazır SRAM blokları
(18 Kbit ya da 36 Kbit'lik BRAM'ler) gömüyor — çok daha az güç
tüketip çok daha yüksek frekanslara çıkabiliyorlar.

## 19.2 LUTRAM (Distributed RAM): Son Çare

Bölüm 5.2'nin "LUT aslında bir RAM'dir" fikri burada pratik bir
tasarım seçeneğine dönüşüyor: BRAM'ler yetmezse ya da çok küçük bir
hafıza gerekiyorsa, Vivado 4 veya 6 girişli LUT'ları birleştirip
"Distributed RAM" oluşturabilir. Ama bu bir **son çare** — asıl tercih
BRAM.

## 19.3 "Language Templates" ve `ram_style` Özniteliği

Kritik uyarı: Vivado'nun kodu BRAM/LUTRAM olarak **çıkarsayabilmesi**
(inference) için kod, aracın tanıdığı belirli bir kalıpta yazılmalı.
"Kafanıza göre dizi tanımlayıp içine veri atarsanız Vivado bunu
flip-flop olarak sentezler ve FPGA dolar taşar" — bu yüzden Vivado'nun
kendi Language Templates menüsündeki hazır şablonun kopyalanması
öneriliyor. `week10/ram.v` tam olarak bu resmi şablon:

```verilog
(* ram_style="auto" *)   // block, distributed, registers, auto
reg [RAM_WIDTH-1:0] BRAM [RAM_DEPTH-1:0];
```
`(* ram_style="auto" *)` bir **sentez özniteliği (attribute)** —
sentezleyiciye "bu diziyi BRAM, LUTRAM, düz yazmaç ya da otomatik
seç" seçeneklerinden birine göre yorumla" der. Bu satır olmasa da kod
çoğu zaman yine çalışır (iverilog'da tamamen ilgisiz, sadece bir
yorum gibi davranır) ama gerçek FPGA sentezinde hangi kaynağın
kullanılacağını kontrol etmenin resmi yolu bu.

## 19.4 Tek Port RAM: Kayıtlı Okuma Gecikmesi

```verilog
// ram.v — clogb2 fonksiyonu adres genişliğini otomatik hesaplıyor
always @(posedge clk) begin
    if (we_i == 1'b1) BRAM[addr_i] <= din_i;   // yazma
    ram_data <= BRAM[addr_i];                   // okuma (HER ZAMAN)
end
assign dout_o = ram_data;
```
Dikkat: okuma da `<=` ile **kayıtlı (registered)** — yani adresi
verdiğiniz anda değil, bir saat kenarı SONRA çıkışta görünür. Bunu
gerçekten test ettim:
```
Yeni adres verildi, henüz kenar geçmedi -> dout=x (eski/geçersiz)
Bir kenar sonra                          -> dout=doğru değer
```
Bu gecikme bir kusur değil — BRAM donanımının kendisi de fiziksel
olarak böyle çalışır (senkron okuma), kod bunu doğru yansıtıyor.

## 19.5 Somut Örnek: Bölgelere Ayrılmış Bellek

`week10/ram_ornek.v`, `ram.v`'yi saran ve 4096 adreslik alanı üç
bölgeye ayıran bir örnek — hafta10.pdf'teki bellek haritasıyla birebir
eşleşiyor:

| Adres aralığı | Bölge | Yazma | Okuma |
|---|---|---|---|
| 0x000–0x3FF | Private | ✗ | ✗ |
| 0x400–0x7FF | Read-only | ✗ | ✓ |
| 0x800–0xFFF | Write-only | ✓ | ✗ |

Üç bölgeyi de test ettim, hepsi haritayla birebir örtüşüyor:
```
0x100 (private):    yaz_hata=1  oku_hata=1
0x500 (read-only):  yaz_hata=1  oku_hata=0
0x900 (write-only): yaz_hata=0  oku_hata=1
```
Kod, komut sinyalinin **yükselen kenarını** (`yaz_komut_ff==0 &&
yaz_komut_i==1`) yakalayarak "yeni bir istek geldi" anını tek bir saat
darbesine indiriyor — sürekli yüksek kalan bir sinyalin defalarca
işlenmesini önleyen yaygın bir teknik.

## 19.6 ROM ve `$readmemh`

Sabit, önceden bilinen bir içerikle (ROM) başlamak için değerleri tek
tek yazmak yerine, dosyadan otomatik yükleme:
```verilog
initial begin
    $readmemh("rom_data.mem", memory);   // hex formatında
    // $readmemb ikili (binary) format için
end
```
`.mem`/`.txt` dosyasındaki her satır, hafızanın bir adresine karşılık
gelir. Bu dosya repoda yok, sözdizimi doğrudan Verilog standardının
parçası, ayrıca doğrulamaya gerek yok.

## 19.7 Geriye Dönüş: ADAS'ın Filtresi Neden BRAM Değil?

Ders, Bölüm 15'in ADAS Utilization raporuna dönüp `olcum_buffer[0:2]`
kayan ortalama filtresinin neden BRAM değil **flip-flop** olarak
sentezlendiğini tartışıyor. Mantığı kendimiz de çıkarabiliriz: BRAM
blokları büyük (18/36 Kbit) ve **sabit boyutlu** kaynaklar — 3-4
baytlık bir kaydırma yolu için bir BRAM bloğu ayırmak neredeyse
tamamen boş bir blok israf etmek demek. Daha önemlisi, ortalamayı
almak için üç değerin **aynı anda, paralel** toplanması gerekiyor —
flip-flop'lar bunu bedavaya verir, BRAM ise sınırlı port sayısı
yüzünden değerlere sırayla erişmeyi gerektirir. Küçük, her saat
periyodunda tamamen değişen, hepsine aynı anda erişilmesi gereken
veri → flip-flop; büyük, adres bazlı, seyrek erişilen veri → BRAM.
Aynı ayrımı Bölüm 5.2'nin LUT/yazmaç tercihinde de görmüştük.

---

*Bölüm 19 kaynağı: Ders 20 ve `week10/ram.v`, `ram_ornek.v` —
ikisi de bu kitap için yazılan testbench'lerle çalıştırıldı; kayıtlı
okuma gecikmesi ve üç bölgenin izin matrisi birebir doğrulandı.
Bölge sınırları (0x400, 0x800) hem kaynak koddan hem hafta10.pdf'teki
bellek haritası diyagramından çapraz kontrol edildi. Language
Templates'in içeriği, OpenRAM GDSII görüntüleri ve $readmemh için
kullanılan örnek dosya videoya özgü/GUI'ye özgü, doğrulanamadı. 19.7
kısmen çıkarım — video "neden" sorusunu tartışıyor ama tam gerekçeyi
kelime kelime vermiyor.*

---
