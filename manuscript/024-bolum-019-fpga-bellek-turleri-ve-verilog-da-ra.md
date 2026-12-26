# Bölüm 19 — FPGA Bellek Türleri ve Verilog'da RAM/ROM

Bölüm 18.7'nin önizlediği üç FPGA-içi bellek türü (flip-flop, LUTRAM, Block RAM) burada Verilog koduyla ve gerçek depo dosyalarıyla somutlaştırılıyor.

## 19.1 Neden BRAM? Flip-Flop İsrafı

Çok miktarda veri (görüntü işleme, FIFO tampon gibi) flip-flop'larla
saklanırsa hem devasa kaynak israfı hem de yönlendirme (routing) çilesi
oluşur. Xilinx bu yüzden silikonun içine özel, hazır SRAM blokları
(18 Kbit ya da 36 Kbit'lik BRAM'lar) gömüyor — BRAM'lar, aynı
büyüklükteki belleği flip-flop'lar ve çoklayıcılarla kurmaya kıyasla
çok daha az alan ve güç harcar; büyük belleklerde genellikle daha
yüksek saat frekanslarına ulaşır.

## 19.2 LUTRAM (Distributed RAM): Küçük Bellekler İçin

Bölüm 5.2'nin "LUT aslında bir RAM'dır" fikri burada pratik bir tasarım seçeneğine dönüşüyor: Vivado 6 girişli LUT'ları birleştirip "Distributed RAM" oluşturabilir. Büyük ve derin belleklerde asıl
tercih BRAM'dır; küçük, sığ bir bellek gerektiğinde, asenkron (aynı
çevrimde) okuma istendiğinde ya da BRAM'lar yetmediğinde LUTRAM
kullanılır.

## 19.3 "Language Templates" ve `ram_style` Özniteliği

Kritik uyarı: Vivado'nun kodu BRAM/LUTRAM olarak **çıkarsayabilmesi**
(inference) için kod, aracın tanıdığı belirli bir kalıpta yazılmalı.
Kod aracın tanıdığı kalıplardan birine uymazsa (örneğin dizinin tüm
elemanlarına aynı anda erişilirse ya da dizi resetlenirse) Vivado
diziyi yazmaçlarla gerçekleyebilir; büyük dizilerde bu, kaynak
tüketimini ve yönlendirme yükünü hızla artırır. Bu yüzden Vivado'nun
kendi Language Templates menüsündeki hazır şablonun kopyalanması
öneriliyor. `week10/ram.v` de Vivado şablonlarındaki yapıyı izler:

```verilog
(* ram_style="auto" *)   // block, distributed, registers, auto
reg [RAM_WIDTH-1:0] BRAM [RAM_DEPTH-1:0];
```
`ram_style` bir **sentez özniteliğidir (attribute)**; sentezleyiciye
diziyi BRAM (`block`), LUTRAM (`distributed`) ya da düz yazmaç
(`registers`) olarak gerçeklemesini söyler; `auto` ise seçimi araca
bırakır ve örnekte bu değer kullanılmıştır. Bu satır olmadan da
benzetim sonucu değişmez (benzetimde, örneğin iverilog'da, bu
öznitelik sözdizimi olarak tanınır ama davranışı etkilemez). Gerçek
FPGA sentezinde ise hangi kaynağın kullanılacağını yönlendirmenin
yollarından biri bu özniteliktir; belirli bir kaynak istemek için
`auto` yerine `block` ya da `distributed` yazılır.

## 19.4 Tek Port RAM: Kayıtlı Okuma Gecikmesi

```verilog
// ram.v — clogb2 fonksiyonu adres genişliğini otomatik hesaplıyor
reg [RAM_WIDTH-1:0] ram_data = {RAM_WIDTH{1'b0}};
always @(posedge clk) begin
    if (we_i == 1'b1) BRAM[addr_i] <= din_i;   // yazma
    ram_data <= BRAM[addr_i];                   // okuma (her saat kenarında, we_i'den bağımsız)
end
assign dout_o = ram_data;
```
Dikkat: okuma da `always @(posedge clk)` bloğunun içinde yapıldığı
için **kayıtlıdır (registered)**; değer, adres uygulandığı anda değil,
bir sonraki yükselen saat kenarında çıkışa yansır. Aynı kenarda aynı
adrese yazılıyorsa çıkışa o kenarda yazılan değer değil, önceki içerik
gelir (read-first davranışı). Simülasyonda 0 ve 1 adreslerine 11 ve 22 yazılıp okunduğunda:
```
0 adresi okundu                              -> dout_o = 11
Adres 1 oldu, saat kenarı henüz gelmedi      -> dout_o = 11   (önceki okumanın değeri)
Bir kenar sonra                              -> dout_o = 22
Aynı kenarda 1 adresine 99 yazılırken        -> dout_o = 22   (önceki içerik)
Sonraki kenar                                -> dout_o = 99
```
Bu gecikme bir kusur değil — BRAM donanımının kendisi de fiziksel
olarak böyle çalışır (senkron okuma), kod bunu doğru yansıtıyor.

## 19.5 Somut Örnek: Bölgelere Ayrılmış Bellek

`verilog/week10/ram_ornek.v`, `ram.v`'yi saran ve 4.096 adreslik alanı
dersteki bellek haritasına göre üç bölgeye ayıran bir örnek:

| Adres aralığı | Bölge | Yazma | Okuma |
|---|---|---|---|
| 0x000–0x3FF | Private | ✗ | ✗ |
| 0x400–0x7FF | Read-only | ✗ | ✓ |
| 0x800–0xFFF | Write-only | ✓ | ✗ |

4.096 adresin tamamına ayrı ayrı yazma ve okuma isteği gönderilen simülasyonda hata çıkışları haritayla örtüştü. Üç bölgeden birer örnek:
```
0x100 (private):    yaz_hata=1  oku_hata=1
0x500 (read-only):  yaz_hata=1  oku_hata=0
0x900 (write-only): yaz_hata=0  oku_hata=1
```
Hata çıkışları tek çevrimlik darbedir; yazma ve okuma isteği aynı çevrimde gelirse yazma isteği önceliklidir.
Kod, komut sinyalinin **yükselen kenarını** (`yaz_komut_ff==0 && yaz_komut_i==1`; burada `yaz_komut_ff`, `yaz_komut_i` sinyalinin bir önceki saat çevrimindeki değerini tutan yazmaçtır) yakalayarak "yeni bir istek geldi" anını tek saat çevrimlik bir darbeye indiriyor — sürekli yüksek kalan bir sinyalin defalarca işlenmesini önleyen yaygın bir teknik.

## 19.6 ROM ve `$readmemh`

Sabit, önceden bilinen bir içerikle (ROM) başlamak için değerleri tek
tek yazmak yerine, dosyadan otomatik yükleme:
```verilog
initial begin
    $readmemh("rom_data.mem", memory);   // hex formatında
    // $readmemb ikili (binary) format için
end
```
`.mem`/`.txt` dosyasında boşlukla (satır sonu dahil) ayrılmış her
değer sırayla bir sonraki adrese yüklenir; okunurluk için genellikle
her satıra tek değer yazılır, bu durumda satırlar ardışık adreslerle
eşleşir. Bellek yalnızca okunuyor, üzerine yazan mantık bulunmuyorsa
ROM gibi davranır. FPGA sentez araçları `initial` içindeki
`$readmemh` çağrısını belleğin başlangıç içeriği olarak destekler.
`rom_data.mem` burada örnek bir dosya adıdır; `$readmemh` ve
`$readmemb` Verilog standardının (IEEE 1364) sistem görevleridir.

## 19.7 Geriye Dönüş: ADAS'ın Filtresi Neden BRAM Değil?

Ders, Bölüm 15'in ADAS Utilization raporuna dönüp `olcum_buffer[0:2]` kayan ortalama filtresinin BRAM değil **flip-flop** olarak sentezlendiğine dikkat çekiyor. Ders gerekçeyi ayrıntılı vermiyor; gerekçe şöyle çıkarılabilir: BRAM blokları büyük (18/36 Kbit) ve **sabit boyutlu** kaynaklar — üç elemanlık bir kaydırma yolu için bir BRAM bloğu ayırmak neredeyse tamamen boş bir blok israf etmek demek.
Daha önemlisi, bu tasarımda ortalama için üç değer **aynı çevrimde, paralel** toplanıyor — flip-flop'lar üç değeri aynı çevrimde doğrudan sunar; tek bir BRAM bloğu ise port sayısı (bir ya da iki) kadar adrese aynı çevrimde erişim verir, üç değerin birlikte okunması birden çok çevrim gerektirir.
Küçük, her saat kenarında kaydırılan ve tüm elemanlarına aynı anda erişilmesi gereken veri → flip-flop; büyük, adresle erişilen ve çevrim başına en fazla port sayısı kadar (bir ya da iki) elemanı okunan/yazılan veri → BRAM; küçük, sığ ve adresle erişilen ya da aynı çevrimde okunması gereken bellek için 19.2'deki LUTRAM seçeneği geçerlidir.

*Kaynak: Mantıksal Devre Tasarımı, Ders 20; örnek kod: github.com/mbaykenar/digital-logic-design, verilog/week10/ (ram.v, ram_ornek.v, tb_ram_ornek.v).*
