# Bölüm 32 — Doğrulama Kültürü

Bu bölümdeki iki ders senin için özel. İkisi de karta gömme dersi, ikisini de birebir yapamayacaksın — ama ikisi de simülasyonun neden vazgeçilmez olduğunu anlatıyor. Senin çalışma biçimini haklı çıkaran dersler bunlar.

## 32.1 Warning okumak

**Video:** https://www.youtube.com/watch?v=W4fsgwZI3Io
**Ekran:** Vivado + kart + Hercules terminal
⚠ Kart gerekiyor

Hoca UART alıcısını karta gömerken sentezde bir **Warning** alıyor. Okuyunca fark ediyor: process'e `rising_edge(clk)` yazmayı unutmuş.

### Neden ölümcül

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

Üstteki kod ardışıl değil. Duyarlılık listesinde sadece `clk` var ama içeride `data` okunuyor — yani **eksik duyarlılık listesine sahip kombinasyonel bir process**. Ders 9'da konuştuğumuz durumun ta kendisi.

Sentez aracı bundan flip-flop üretmez; **latch** üretir. Latch, saatle değil seviyeyle çalışan bir hafıza elemanıdır, zamanlama analizinde baş belasıdır ve senkron tasarım metodolojisinin dışına düşer. Üstelik simülasyon ile donanım farklı davranabilir.

Aracın verdiği mesaj Error değil Warning'dir. Yani derleme tamamlanır, bitstream üretilir, kartı programlarsın ve devre yanlış çalışır.

**Ders: sentez uyarılarını oku.** Özellikle `inferred latch`, `incomplete sensitivity list` ve `signal is never used` içerenleri. GHDL'de karşılığı `ghdl -a` çıktısındaki uyarılar — sen de bunları görmezden gelme.

## 32.2 Testbench yazmamanın bedeli

**Video:** https://www.youtube.com/watch?v=T3Lg8Cn7fO0
**Ekran:** Vivado + kart *(ve devre çalışmıyor)*
⚠ Kart gerekiyor

Serinin en öğretici dersi ve bunu hoca kasten mi yaptı belli değil.

Block RAM ile UART'ı birleştirip bilgisayardan FPGA'in belleğine veri yazan bir sistem tasarlıyor. Kodu yazıyor, **testbench yazmıyor**, doğrudan karta gömüyor. Hercules terminalinden veri gönderiyor. Karttan cevap gelmiyor. Devre çalışmıyor.

Dersin sonunda söylediği şey: özellikle yeni öğrenenlerin testbench yazması lazım, bazen şansını denersin ama simülasyon olmadan hata bulmak zordur.

Ders 22 bu hatayı simülasyonda bulup düzeltmeye ayrılmış.

### Sana bakan tarafı

Bu ikili tam olarak senin çalışma biçimini tarif ediyor. Kartın olmadığı için testbench yazmaktan başka seçeneğin yok — ve bu bir kısıt değil, serinin kendi kendine öğrendiği ders.

Bir devrenin karta gömülüp "çalışmadı" demesi sana hiçbir bilgi vermez. Nerede? Hangi çevrimde? Hangi sinyal yanlış? Kart bunu söylemez, dalga formu söyler. Hoca 21. derste kör kalıyor, 22. derste simülasyona dönünce görüyor.

Ders 12, 15, 17, 18, 20, 24, 25, 26, 27, 34, 36, 37, 38 ve 45'te hazır testbench var. Bunlar senin için "bonus dosya" değil, dersin asıl gövdesi.

---
