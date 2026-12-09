# Bölüm 15 — ASMD Devam: Öncelik Mantığı ve Kayan Ortalama Filtre

Bu derste büyük bir şans eseri gerçek kodu da buldum: `week8/fsm_adas.v`,
tam olarak bu dersin ADAS örneği — üstelik kendi testbench'im ile
uçtan uca test edebildim (repoda hazır testbench yoktu, bu kitap için
yazdım).

## 15.1 Otomotiv Sektörü ve Mülakat Bağlamı

Ders 15'in "senaryodan mimariye" vurgusu burada tekrarlanıyor, artı bir
sektör notu: otonom sürüş projelerinin Almanya gibi ülkelerde otomotiv
sektörü için devasa bir pazar olduğu belirtiliyor.

## 15.2 Öncelik Sırası: Aynı Sinyale Birden Fazla Atama

Kritik Verilog kuralı: bir prosedürel blokta **aynı sinyale birden
fazla, birbirini dışlamayan (else-if zinciriyle bağlı olmayan) `if`
bloğu** ile atama yaparsanız, en son çalışan (kodda en altta duran)
atama öncekini ezer. `fsm_adas.v`'nin OTONOM durumunda bu üç ayrı,
art arda duran `if` bloğu tam olarak bunu kullanıyor:

```verilog
if (olcum_ortalama < takip_mesafe_kaydedilen) begin fren<=ON; gaz<=OFF; end
else begin [hız bazlı gaz/fren mantığı] end

if (yaya_gecidi_var == 1'b1) begin
    if (hiz_olcum_i > 20) begin fren<=ON; gaz<=OFF; end
    else begin fren<=OFF; gaz<=OFF; end
end

if (kirmizi_isik_var == 1'b1) begin
    fren <= ON; gaz <= OFF;
end
```

Kırmızı ışık kontrolü **en altta** — yani en yüksek önceliğe sahip.
Kendi testbench'imle bunu canlı gösterdim: yol açık ve hız düşükken
sistem gaza basıyor; **tamamen aynı koşullar altında** kırmızı ışığı
yaktığımda karar aniden frene dönüyor:

```
[Senaryo 1] hız düşük, yol açık        -> gaz=1 fren=0
[Senaryo 2] AYNI koşullar + KIRMIZI IŞIK -> gaz=0 fren=1  <- EZDİ
[Senaryo 3] kırmızı yok, YAYA GEÇİDİ    -> gaz=0 fren=1
```

Bu, non-blocking (`<=`) atamalarla da aynı şekilde çalışıyor — aynı
sinyele en son planlanan (schedule edilen) atama, blok bitiminde
geçerli olan atamadır.

## 15.3 Kayan Ortalama Filtre: Gürültülü Sensörden Güvenilir Veriye

Gemini'nin özetinde "3 yazmaç, `/3`" deniyordu — repodaki gerçek
kod biraz farklı ve daha akıllıca: **4 terim, `>>2` (4'e bölme)**:

```verilog
olcum_ortalama = (olcum_buffer[2]+olcum_buffer[1]+olcum_buffer[0]+yeni_mesafe_olcum) >> 2;
```

Bölüm 8.5'in sentezlenebilirlik uyarısını hatırlayın: `/3` gibi
2'nin kuvveti olmayan bölmeler pahalı/sorunlu olabilir. Burada tasarım
zaten bunu atlatmış — 3 tampon + 1 yeni ölçüm = 4 terim, `>>2` ile
bedavaya (tek bir kaydırma) bölünüyor. Muhtemelen slaytta önce `/3`
gösterilip repoda daha iyi bir versiyona revize edilmiş; ikisi de mümkün
ama kayıttaki kesinlikle daha donanım-dostu. Bit genişlikleri de
düşünülmüş: toplama öncesi taşmayı önlemek için ara sinyaller kasıtlı
olarak birkaç bit geniş tutulmuş (`[8:0]`, `[9:0]`) — Bölüm 2.4'ün
taşma konusunun burada pratik bir uygulaması.

Ayrıca iki sensörün (lidar/kamera) kendi arasında da bir füzyon mantığı
var: fark 20'den küçükse ortala, büyükse lidar'a güven — Bölüm 14.7'de
otopilot örneğinde gördüğümüz "uyuşmazlıkta tek sensöre güven"
stratejisinin bir başka örneği.

## 15.4 Bir Canlı Hata: Zamanlama Unutulursa Filtre Anlamsızlaşır

Hoca, shift yazmacın her saat vuruşunda (10ns) değil sensörün
güncellendiği her 1 ms'de bir kaydırma yapması gerektiğini fark ediyor
— aksi hâlde donanım aynı veriyi 10ns'de bir üç kez doldurup filtreyi
anlamsız kılacak. Kodun kendisinde bu doğru: kaydırma mantığı `state`
case bloğunun İÇİNDE değil, her `posedge clk`'te olacak şekilde en
üstte duruyor gibi görünse de, gerçek ADAS koşullarında `timer_tick_i`
sinyali (ayrı bir zamanlayıcı modülünden gelen, 1 ms'de bir 1 olan bir
darbe) tüm karar mantığını kapsıyor — filtrenin veri ile aynı hizada
akması için gereken parça, tam da hocanın canlı yakaladığı hatanın
düzeltmesi.

## 15.5 Durum Kodlaması: Gray Code (Üçüncü Yöntem)

Bölüm 13.4 Binary ve One-Hot'u karşılaştırmıştı; `fsm_adas.v` üçüncü
yöntemi gösteriyor — kodun kendi yorumu: `// Gray encoding for FSM
regs`:
```verilog
localparam ASSISTANCE = 2'b00, TRANSITION = 2'b01, OTONOM = 2'b11;
```
`00→01→11` — her geçişte tek bir bit değişiyor (aynı Bölüm 4.2'nin
Gray kod mantığı, K-Map'ten FSM durum kodlamasına taşınmış). One-Hot
gibi glitch-önleme avantajı sağlıyor ama One-Hot kadar flip-flop
harcamıyor — ikisi arasında bir orta yol.

---

*Bölüm 15 kaynağı: Ders 16 ve `week8/fsm_adas.v` — bu kitap için
yazılan testbench ile uçtan uca çalıştırıldı, öncelik-ezme davranışı
üç senaryoyla doğrulandı. Kayan ortalama formülü, bit genişlikleri ve
Gray kod yorumu doğrudan kaynak koddan. Gemini'nin "3 yazmaç/`/3`"
tarifi ile kodun "4 terim/`>>2`" olması arasındaki fark açıkça
belirtildi — muhtemelen slayt/repo revizyon farkı.*

---
