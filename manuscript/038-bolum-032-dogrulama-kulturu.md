# Bölüm 32 — Doğrulama Kültürü

Bu bölümdeki iki ders, tasarımın karta gömülmesi üzerine kuruludur. İlki sentez uyarılarının neden okunması gerektiğini, ikincisi testbench yazmadan karta geçmenin bedelini gösterir.

## 32.1 Warning okumak

**Video:** https://www.youtube.com/watch?v=W4fsgwZI3Io

Kaynak derste (Ders 19) UART alıcısı karta gömülür. Sentez sırasında verilen bir uyarı okunduğunda process'e `rising_edge(clk)` yazılmadığı fark edilir. Ders numaraları *VHDL ile FPGA Programlama Dersleri* serisine aittir; ders–bölüm eşlemesi Ek A.2'dedir.

### Neden önemli

Hatanın biçimi aşağıdaki örnekte görülür:

```vhdl
-- YANLIŞ
process (clk) begin
    led_o <= data;
end process;

-- DOĞRU
process (clk) begin
    if (rising_edge(clk)) then
        led_o <= data;
    end if;
end process;
```

İlk (`-- YANLIŞ`) process ardışıl değildir: içinde `rising_edge(clk)` koşulu yoktur. Duyarlılık listesinde yalnızca `clk` vardır ama içeride `data` okunur — yani **eksik duyarlılık listesine sahip kombinasyonel bir process**. Bu, Bölüm 28.1'de ele alınan durumdur. İkinci (`-- DOĞRU`) process'te atama `rising_edge(clk)` koşuluna bağlıdır; bu yüzden duyarlılık listesinde yalnızca `clk` bulunması yeterlidir.

Bu örnekte sentez aracı duyarlılık listesini dikkate almaz ve bu process'ten flip-flop değil kombinasyonel mantık üretir: koşulsuz `led_o <= data;` ataması bir bağlantıya (tele) dönüşür, `led_o` doğrudan `data`'yı izler ve latch çıkmaz. Simülatör ise process'i yalnızca `clk` değiştiğinde çalıştırır; bu yüzden simülasyon ile donanım farklı davranır. Bu hata simülasyon dalga formunda görünmeyebilir; sentez uyarısı bu yüzden önemlidir. Latch ise ayrı bir durumdur: kombinasyonel bir process'te bir sinyale bazı yürütme yollarında hiç değer atanmadığında (örneğin `else` dalı olmayan bir `if`te, öncesinde varsayılan atama da yoksa) çıkarılır; saat kenarına bağlı bir process'te atanmayan sinyal değerini flip-flop'ta korur, latch oluşmaz.

Aracın verdiği mesaj Error değil Warning'dir. Yani akış durmaz: sentez tamamlanır, bitstream üretilir, kart programlanır; ama devre tasarlanandan farklı davranabilir.

**Sentez uyarıları okunmalıdır.** Özellikle latch çıkarımı, eksik duyarlılık listesi ve kullanılmayan sinyal uyarıları dikkat ister; bu uyarıların mesaj metni araca ve sürüme göre değişir. GHDL'de `ghdl -a` ile yapılan analiz adımının uyarıları da okunmalıdır, ancak latch çıkarımı ve eksik duyarlılık listesi gibi sorunlar sentez adımında (bir sentez aracında ya da GHDL'nin sentez akışında) ortaya çıkar; bunların bildirilip bildirilmediği ve uyarı mı hata mı sayıldığı araca ve sürüme göre değişir. GHDL 4.1.0'da denendi: `ghdl --synth`, `else` dalı olmayan `if`'te `latch infered for net "q" (use --latches)` hatası verdi; yukarıdaki yanlış process'i ise hiçbir uyarı vermeden düz bir bağlantıya çevirdi. Eksik duyarlılık listesi hatasını simülasyon gizleyebilir.

## 32.2 Testbench yazmamanın bedeli

**Video:** https://www.youtube.com/watch?v=ECLJU3-0SzU

Bu ders (Ders 21), testbench yazmadan karta geçmenin sonucunu doğrudan gösterir.

Derste Block RAM ile UART birleştirilerek bilgisayardan FPGA'nın belleğine veri yazan ve bellekten okunan veriyi UART üzerinden bilgisayara geri gönderen bir sistem tasarlanır. Kod yazılır, birleştirilen sistem için **testbench yazılmaz**, devre doğrudan karta gömülür. Bilgisayardaki Hercules seri port terminal programından UART üzerinden veri gönderilir. Karttan cevap gelmez; devre çalışmaz.

Dersin sonunda varılan sonuç şudur: özellikle yeni öğrenenlerin testbench yazması gerekir; testbench olmadan şans denemek bazen işe yarasa da simülasyon olmadan hata bulmak zordur.

Hatanın düzeltilmesi Ders 22'de anlatılır (Bölüm 33).

### Derslerin çıkarımı

Bu iki ders, devreyi karta gömmeden önce yapılması gereken iki ayrı denetimi gösterir: sentez uyarılarını okumak (32.1) ve tasarımı testbench ile simüle etmek (32.2).

Karta gömülen bir devrenin çalışmadığını görmek, hatanın nerede olduğunu söylemez: tasarımdaki bir mantık hatasında hangi çevrimde hangi sinyalin yanlış olduğu çoğu zaman en kolay simülasyon dalga formunda görülür (donanım hata ayıklama araçları da kart üzerindeki sinyallerin gözlenmesine olanak tanır). 32.2'de anlatılan derste (Ders 21) kart üzerindeki gözlem yalnızca devrenin çalışmadığını gösterir; hatanın kaynağını göstermez.

Serinin deposunda `VHDL_ile_FPGA_PROGRAMLAMA/` altındaki şu klasörlerde hazır testbench bulunur: ders7, 12, 15, 17, 18, 20, 24, 25, 26, 27, 34, 36, 37, 38 ve 45.

*Bu bölüm, VHDL ile FPGA Programlama Dersleri serisinin Ders 19 ve 21'ine dayanır. Bu iki dersin kodları github.com/mbaykenar/apis_anatolia deposunda ayrı klasör olarak yer almaz.*
