# Bölüm 36 — Zamanlama

İki slayt dersi, kod yok. Serinin en yoğun teorik kısmı ve mülakatlarda en çok sorulan konu — Ders 33'teki soru bankasının ilk kategorisi doğrudan bu.

Sentez yapamadığın için Vivado'nun timing raporunu hiç görmeyeceksin. Teoriyi yine de öğren: bu iki ders, yazdığın kodun neden bir hız sınırı olduğunu açıklıyor.

## 36.1 Setup ve hold time

**Video:** https://www.youtube.com/watch?v=dEtN1D4SLJY
**Ekran:** Sadece slayt

### İki pencere

Bir flip-flop'un girişindeki verinin, saatin yükselen kenarında güvenle içeri alınabilmesi için sinyalin kararlı kalması gereken iki pencere vardır:

- **Setup time (t_setup)** — saat vurmadan *önce*
- **Hold time (t_hold)** — saat vurduktan *sonra*

Veri bu pencerelerin içinde değişirse flip-flop **metastability**'ye düşer: çıkış ne 0 ne 1, ikisinin arasında bir voltajda takılır ve ne zaman hangi tarafa düşeceği belirsizdir. Bu, sistemin rastgele bozulması demektir.

### Maksimum frekans

Bir flip-flop'tan çıkan verinin, kombinasyonel mantıktan geçip bir sonraki flip-flop'a ulaşması gerekir. Bunun için:

```
T ≥ t_clk_to_q + t_next_max + t_setup
```

- `t_clk_to_q` — saat vurduktan sonra verinin çıkışa ulaşma süresi
- `t_next_max` — arada geçtiği mantık kapılarının en yavaş yolu
- `t_setup` — hedef flip-flop'un istediği kararlılık payı

Bu eşitsizlik **maksimum frekansını belirler**: `F_max = 1 / T_min`. Vivado'nun sentez sonrası verdiği "Max Frequency" tam olarak bu hesabın sonucu.

Pratik sonuç: iki flip-flop arasına ne kadar çok mantık koyarsan `t_next_max` büyür ve devren yavaşlar. Ders 6'daki ripple carry toplayıcının neden N büyüdükçe yavaşladığını hatırla — elde zinciri tam olarak bu `t_next_max` terimi. Ders 34'teki boru hattı çözümü de bu terimi parçalara bölmekten ibaret.

### Hold time

```
t_clk_to_q + t_next_min ≥ t_hold
```

Veri **çok hızlı** ulaşırsa hold penceresini bozar. Ama hocanın önemli bir notu var: modern çiplerde üretici firmalar flip-flop'ları `t_clk_to_q > t_hold` olacak şekilde tasarlıyor. Yani sırt sırta bağlı iki flip-flop arasında hold ihlali normalde beklenmez.

**Uğraşacağın sorun setup ihlalidir.**

### Kitap tavsiyesi

Hoca bu konular için Pong P. Chu'nun *RTL Hardware Design Using VHDL* (özellikle 8. ve 16. bölümler) ve *FPGA Prototyping by VHDL Examples* kitaplarını öneriyor.

## 36.2 Clock skew

**Video:** https://www.youtube.com/watch?v=hjqzGDJhOfQ
**Ekran:** Sadece slayt

### Varsayımın çöküşü

Ders 30 boyunca saatin bütün flip-flop'lara *aynı anda* ulaştığı varsayıldı. Gerçekte ulaşmıyor. Çip içindeki kablo uzunlukları farklı olduğu için saat kimine önce kimine sonra varıyor. Bu farka **clock skew** deniyor.

Skew, Ders 30'daki iki eşitsizliği doğrudan değiştiriyor — pozitif skew setup için pay yaratırken hold'u sıkıştırıyor, negatif skew tersini yapıyor.

### Bilmen gereken tek cümle

**Setup ihlalini saati yavaşlatarak kurtarabilirsin. Hold ihlalini kurtaramazsın.**

Sebebi eşitsizliklere bakınca ortada: setup eşitsizliğinde `T` var, yani periyodu büyütmek işe yarar. Hold eşitsizliğinde `T` yok — tamamen yol gecikmeleri ve flip-flop özellikleriyle belirlenir. Frekansı düşürmek hiçbir şey değiştirmez. Devre o haliyle kullanılamaz, yeniden yerleştirilmesi gerekir.

Hocanın "hold time hatası çok kötü bir şeydir" demesinin sebebi bu.

### Clock distribution network

Saat sinyali veri sinyalleri gibi gelişigüzel yönlendirilemez. FPGA'lerde saat için ayrılmış özel dağıtım ağları ve tamponlar vardır; amaçları skew'i mümkün olduğunca eşitlemek. Bu yüzden bir saat sinyalini normal mantıktan geçirmek (örneğin `and` ile kapatmak) kötü pratiktir — clock gating konusu Ders 33'ün soru bankasında da var.

---
