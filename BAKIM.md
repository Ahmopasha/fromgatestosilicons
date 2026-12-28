# Bakım ve yazım kuralları

Kitap üzerinde çalışırken uyulacak kilitli kararlar ve daha önce yapılmış denetimler. Eylül 2026'daki devir notundan aktarıldı.

## Kilitlenmiş kararlar — bunlar yeniden tartışılmasın

**Terim politikası: karma.** Kavramın yerleşik Türkçesi varsa Türkçe,
terim bir araç/aşama/dosya adıysa İngilizce.

- Türkçe: yazmaç, buyruk, boru hattı, ardışıl, kombinasyonel, tampon,
  kısıt, toplayıcı, kod çözücü, çoklayıcı, kesme, bellek, önbellek,
  sayaç, saat, gecikme, taşma, çekirdek, veriyolu, sentez, doğrulama
- İngilizce: netlist, floorplan, placement, routing, testbench, latch,
  flip-flop, setup/hold, throughput, slack, clock skew
- `komut` = terminal komutu, `buyruk` = işlemci buyruğu (ayrım bilinçli)
- `işaret` = mark / işaretli sayı. **Asla `sinyal` yapılmayacak** —
  186 kullanımın hiçbiri "signal" değil, ölçüldü
- Tümleyen yazımı: "2'ye tümleyen" ve "1'e tümleyen" ("ikiye tümleyen" değil); ilk geçişte
  (Bölüm 2) "ikiye tümleyen, two's complement" ile eşleştirilir.
- Kısaltma ekleri TDK kuralına göre, kısaltmanın Türkçe okunuşuna uyar. Harf harf okunanlarda son
  harfin Türkçe adı esas alınır: FPGA'nın, FPGA'ya, FPGA'da; PDK'nin, DDR'ye, CPI'nın, PL'ye.
  Kelime gibi okunanlar kelime okunuşuna göre çekilir: LUT'a, ALU'nun, ASIC'te, ARM'ın, LED'i,
  RAM'a, BRAM'ın, SoC'a, SoC'lar, FF'un (flip-flop), JTAG'ın. Roma rakamı sayının okunuşuna göre:
  Kısım V'te, RISC-V'te, RISC-V'in.
- Tam sözlük: Ek B

**Yapı.** Bölüm numaraları sürekli (1–112). Ders numaraları başlıklardan
kaldırıldı, Ek A'da tablo hâlinde. Kaynak kitapların iç "Kısım"
bölünmeleri yok; onlara yapılan atıflar bölüm aralığına çevrildi.

## Tamamlanan denetimler — tekrar yapılmasına gerek yok

- 2.026 çapraz referansın tamamı kendi kısım aralığında (otomatik denetimli)
- 386 Türkçe ekin tamamı doğru (Bölüm N'de/da/te/ta)
- 124 iç bağlantı çalışıyor, kırık yok
- PDF'te sıfır eksik karakter
- Ek C: 37 kayıt; video özetlerindeki hatalar ve kitabın kendi eski hataları çıkarıldı
  (25 Aralık 2026; yirmi bir dersin transkriptiyle yeniden, 28 Aralık 2026)
- Olgusal düzeltmeler: Kilby 1958, DRAM tazeleme, RV32I sürüm ayrımı,
  C veri tipleri, MicroBlaze, FPGA sabit donanım

## Yol boyunca öğrenilen tuzaklar

- Zincirleme regex: `####→###→##→#` sırayla çalışınca hepsini `#` yapar
- Çift offset: aralık kuralı sonra tekil kural aynı sayıyı iki kez kaydırır
- Tanım parantezleri: `Yazmaç (register)` → İngilizce yarısı da çevrilir
- "Bölüm" sütunu her zaman bölüm demek değil — bölme tablosunda *quotient*
- Tablo satırları arasına giren boş satır markdown tablosunu böler
- Türkçe ek, son okunan sayıya göre: `Bölüm 59.5'te` → "beş" → `'te`

## PDF derleme notları

- Biçimlendirme `araclar/pdf/baslik.tex` ve `araclar/pdf/duzen.lua` dosyalarında; `araclar/birlestir.py --pdf` ikisini de kullanır.
- Leanpub düzeninde bölüm "# ", alt bölüm "## " ile yazılır; betik birleştirirken bunları bir düzey indirir. İndirmezse
  her alt bölüm yeni sayfada açılır ve PDF 2.000 sayfayı geçer. Beklenen uzunluk yaklaşık 660 sayfadır.
- Kapak sayfasındaki alt başlık ve "ders serilerinden, kendisinin izniyle derlenmiştir" satırı `birlestir.py` içindeki
  `KUNYE`'den gelir; bu satır hocaya verilen söz gereği PDF'te kalmalıdır.
- Leanpub kaynağında emoji metne çevrilmiştir (📺→**Video:**, 🖥→**Ekran:**, 📁→**Dosya:**); yeni metinde de bu biçim kullanılır.
- pandoc hatası bir boru hattında yutulabilir: çıkış kodunu ayrıca kontrol et, yoksa eski PDF yerinde kalır.
- Resimler `manuscript/resim/` altındadır ve bölümde `![açıklama](resim/ad.png)` diye çağrılır. Boyut Markdown'da yazılmaz;
  `duzen.lua` yatay resmi metin genişliğine, dik olanı üçte ikisine sığdırır. Çip resimlerini `dogrulama/kisim-5/resim/resimler.sh` üretir.
