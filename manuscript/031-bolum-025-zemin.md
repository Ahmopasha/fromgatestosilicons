# Bölüm 25 — Zemin

Bu üç derste tek satır kod yok. Yine de atlanacak dersler değil: birincisi kodun neye dönüştüğünü, üçüncüsü kodun neye bağlandığını anlatıyor.

## 25.1 FPGA nedir

**Video:** https://www.youtube.com/watch?v=PstK7sQ3Tdk
**Ekran:** Ekranda sadece slayt

### İşlemci ile fark

Bir işlemcinin içinde ALU, yazmaç dosyası, bellek arayüzü fiziksel olarak sabittir. Bu sabit donanım bir *instruction set* (buyruk kümesi) anlar. C yazarsın, derleyici buyruklara çevirir, donanım o buyrukları **sırayla** işler.

FPGA'de mantığın kendisi sabit değildir. İçinde binlerce programlanabilir mantık bloğu ve aralarında programlanabilir bağlantılar (interconnect) vardır. FPGA'i "programladığında" komut yüklemiyorsun — **blokları ve aralarındaki kabloları şekillendirip kendi donanımını kuruyorsun.**

Bu ayrım kitabın geri kalanının temeli. VHDL'de `begin` ile `end` arasındaki satırların neden sıralı komut olmadığını, neden hepsinin aynı anda çalıştığını bu yüzden söylüyorum: sen program yazmıyorsun, devre tarif ediyorsun.

### Üç yapı taşı

| Yapı | Ne işe yarar | VHDL'de karşılığı |
|---|---|---|
| **LUT** (Look-Up Table) | Kombinasyonel mantık | `q <= a and b;`, `when/else`, kombinasyonel `process` |
| **Flip-Flop** | Veri tutma | `rising_edge(clk)` altındaki her atama |
| **Slice** | LUT + FF paketi | — (fiziksel birim) |

Xilinx 7 serisinde bir slice'ta **4 LUT ve 8 flip-flop** bulunur.

LUT'un adı üstünde: bir doğruluk tablosu. `q <= a and b;` yazdığında ortada AND kapısı yok, girişlere karşılık çıkışları tutan küçük bir tablo dolduruluyor. Bu yüzden Ders 9'daki mux'ın üç ayrı yazımı da aynı LUT'a iniyor — sentez aracı ifadeyi değil, sonuç tablosunu görüyor.

Ders 10'daki `signal timer : integer range 0 to 200_000_000` ise 28 flip-flop demek. `range` yazmayı unutup 32 bit yaptırdığında 4 flip-flop'u boşa harcıyorsun. Kural artık soyut değil.

### FPGA'in üç avantajı

**Alanda programlanabilirlik.** Ürün sahadayken bile içindeki donanım baştan şekillendirilebilir — uzaydaki bir uydunun devresini uzaktan güncelleyebilirsin. ASIC'te bu mümkün değil, çip basıldıktan sonra o çiptir.

**Tam paralellik.** İşlemci görevleri sırayla yapar. FPGA'de kurduğun her devre aynı anda çalışır. Sinyal işleme, video, kriptografi gibi alanlarda üstünlüğü buradan gelir.

**Cycle-by-cycle determinizm.** Bir işlemin hangi nanosaniyede başlayıp biteceğini saat çevrimi düzeyinde kesin olarak bilirsin. İşletim sistemi araya girmez, kesme gecikmesi olmaz. Gerçek zamanlı kritik sistemlerde FPGA'i vazgeçilmez kılan özellik bu.

---

## 25.2 Sektör ve kariyer

**Video:** https://www.youtube.com/watch?v=3kpfeeaU1zk
**Ekran:** Ekranda sadece slayt

Teknik içeriği yok, ama tek bir veri noktası kayda değer: hocaya göre **Türkiye'deki FPGA işlerinin %90-95'i savunma sanayisinde.** Dünyada tablo daha dengeli — telekom, veri merkezleri ve otomotiv ciddi paya sahip. Yurt dışında ABD, İngiltere, Hollanda ve Almanya öne çıkıyor; Asya pazarında yerel insan kaynağı bol olduğu için dışarıdan iş bulmak zor.

Pratik bir uyarısı da var: ilanlar her zaman "FPGA Tasarımcısı" demez. "Elektronik Devre Tasarımcısı" başlıklı bir ilanın yetkinlik listesinde VHDL/FPGA çıkabilir.

*(Ders Aralık 2020 tarihli. Sektör verileri eskimiş olabilir.)*

---

## 25.3 Kartı tanımak ve doküman okumak

**Video:** https://www.youtube.com/watch?v=90mfBvlKiEU
**Ekran:** Ekranda Reference Manual ve şematik PDF'i

Kartın yok, o yüzden bu ders sana donanım tanıtımı olarak değil, **doküman okuma dersi** olarak lazım. Hoca kartı elinde tutmuyor zaten; Digilent'in Reference Manual ve Schematic dosyalarını ekranda açıp bir tasarımcının bunları nasıl okuduğunu gösteriyor.

### Kodu ilgilendiren üç şey

**100 MHz kristal osilatör.** Ders 10'daki `c_clkfreq := 100_000_000` sabitinin kaynağı bu. Saat periyodu 10 ns.

**Configuration modları.** FPGA'ler SRAM tabanlıdır, elektrik kesilince içindeki tasarımı unutur. Karta kod atmanın dört yolu var: JTAG (USB üzerinden, geçici — geliştirmede bu kullanılır), SPI Flash (kalıcı, kart her açıldığında oradan yüklenir), USB bellek, MicroSD. Ders 29 bu konuyu işliyor.

**7-segment multiplexing.** Karttaki 8 haneli göstergenin hepsini aynı anda süremezsin — elektriksel olarak veri yolunu paylaşıyorlar. Çözüm: her haneyi sırayla, milisaniyelik aralıklarla yakmak. Göz hepsini sürekli yanıyor sanır. Ders 13 ve 14'ün mimarisi tamamen bu kısıtın üstüne kurulu.

### Hocanın kariyer tavsiyesi

"FPGA kodluyorum" diyen birinin en az bir kez elektronik kart tasarlayıp (Altium, Proteus vb.) ürettirmiş olmasını şiddetle tavsiye ediyor. Gerekçesi somut: profesyonel hayatta elinde hazır Digilent kartı olmayacak, firmanın özel ürettiği kart olacak. Kodu yazarken çipin hangi bacağının nereye, hangi dirençle, hangi voltaj seviyesinde bağlandığını şematikten okuman gerekecek.

---
