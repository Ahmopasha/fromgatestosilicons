# Bölüm 21 — Boru Hattı Uygulaması: Timing Hatasını Çözmek

Geçen bölümün bıraktığı yerden devam — kilit dosyaları artık açtım.
İki aşamalı bir çözüm hikâyesi çıktı: önce timing'i düzelten
(`pipeline_solved.v`), sonra kaynak israfını da düzelten
(`pipeline_shared.v`) iki ayrı dosya.

## 21.1 Kesim Noktası: Veriyi ve Kontrolü Birlikte Geciktirmek

En ölümcül boru hattına ayırma hatası: veri yoluna bir flip-flop koyup 1 saat
geciktirdiğinizde, o veriyle "buluşacak" kontrol sinyallerini de aynı
miktarda geciktirmezseniz, 2. saatteki veri 1. saatin kontrol
kararıyla çarpışır — sonuç çöp çıkar. `pipeline_solved.v`'de bu
kuralın tam uygulanışı görülüyor: `ctrl_result_pipe <= ctrl_result;`
satırı, `gr`/`sm` kararını da veri kadar (1 kenar) geciktiriyor —
`gr`/`sm` artık anlık `ctrl_result`'a değil, gecikmeli
`ctrl_result_pipe`'a bakıyor.

## 21.2 İlk Çözüm: `pipeline_solved.v`

Kesim noktası devrenin ortasından geçiyor — altı temel işlem
(`a^b`, `c^d`, `a-b`, `c-d`, `a+b`, `c+d`, ve ayrıca f için
`-a+b`, `-c+d`) bir ara boru hattı katmanında (`e_pipe1..6`,
`f_pipe1..6`) kayda alınıyor, nihai `e`/`f` bu kayıtlı ara
sonuçlardan bir kenar sonra hesaplanıyor:

```verilog
// 1. yarı (asıl girdilerden 1 kenar sonra kaydedilir):
e_pipe3 <= (a - b);   e_pipe4 <= (c - d);
f_pipe3 <= (-a + b);  f_pipe4 <= (-c + d);   // <- f icin AYRI hesap
...
// 2. yarı (pipe kayıtlarından bir kenar daha sonra):
if (sm) begin
    e <= e_pipe3 + e_pipe4;
    f <= f_pipe3 + f_pipe4;
end
```

## 21.3 Doğrulama: Aynı Sonuç, Bir Kenar Daha Geç

Bölüm 20.5'teki test vektörünü (`a=10,b=3,c=20,d=5,ctrl1=100,ctrl2=50`)
aynen tekrarladım:

```
kenar1  e=0  f=0
kenar2  e=0  f=0
kenar3  e=22 f=-22   <- doğru değer (pipelinesiz halde 2. kenarda geliyordu)
kenar4  e=22 f=-22
```

Sonuç birebir aynı (`e=22, f=-22`) ama artık **3 kenar** sonra geliyor
— boru hattı olmadan halinde 2 kenardı. Bölüm 20.2'nin "boru hattına ayırma latency'yi
azaltmaz, artırabilir" uyarısı burada rakamla doğrulandı: bir kenarlık
ekstra gecikme, tam olarak eklenen boru hattı katmanı kadar.

## 21.4 İkinci Geçiş: Kaynak Paylaşımı (`pipeline_shared.v`)

Timing düzelince hoca kaynak (LUT/FF) kullanımının arttığını fark
ediyor — sebebi `f_pipe3=(-a+b)` ile `e_pipe3=(a-b)`'nin aslında aynı
çıkarma işleminin sadece işareti ters iki kopyası olması. Vivado'nun
bunu kendiliğinden fark edip paylaştırmasına güvenmek yerine, elle
düzeltiyor — `f_pipe3..6` kayıtlarını tamamen kaldırıp, `f`'i doğrudan
`e_pipe3..6`'dan **negatifini alarak** türetiyor:

```verilog
// f_pipe3, f_pipe4, f_pipe5, f_pipe6 KALDIRILDI
if (sm) begin
    e <= e_pipe3 + e_pipe4;
    f <= -e_pipe3 - e_pipe4;   // <- ayrı kayit yok, e_pipe3'un negatifi
end
```
Saydım: `pipeline_solved.v`'de 13 ayrı boru hattı kaydı (register) var,
`pipeline_shared.v`'de 9 — dörtte bir azalma, üstelik iki ayrı
çıkarıcı devresi yerine tek çıkarıcı + bir negatif alma (çok daha ucuz)
kullanılıyor. İkisini de aynı test vektörüyle çalıştırdım: sonuç yine
`e=22, f=-22`, yine 3. kenarda — fonksiyon korunmuş, kaynak düşürülmüş.

## 21.5 Çok Aşamalı Boru Hattı: Frekans için Latency Takası

Tek kesim 200 MHz için yetmiyorsa (ya da 500 MHz gibi çok daha
yüksek bir hedef varsa), devre 3 ya da 4 aşamaya bölünebilir — frekans
kazancı devasa olabilir, ama her ek aşama çıkışa bir saat periyodu
daha gecikme ekler. Bölüm 20.1'in çamaşırhane benzetmesindeki "istasyon
sayısını artırmak" fikrinin genel hâli bu; ne kadar bölerseniz throughput
o kadar artar, latency de o kadar birikir — mühendislik burada bir
denge noktası bulmakla ilgili.

---

*Bölüm 21 kaynağı: Ders 22 ve `week11/pipeline_solved.v`,
`pipeline_shared.v` — ikisi de bu kitap için yazılan testbench'lerle
çalıştırıldı, sonuç eşitliği ve 3-kenarlık gecikme doğrulandı.
Boru hattı kaydı sayısındaki 13→9 azalma doğrudan kaynak koddan sayıldı;
gerçek LUT/FF sentez raporu doğrulanamadı (sentez aracı yok). Gemini'nin
"4 çarpma" tarifi burada da (Ders 21'dekiyle tutarlı şekilde) gerçek
kodla örtüşmüyor — kod add/sub/xor/and/or kullanıyor, çarpma yok; iki
ders boyunca tutarlı bir fark olduğu için muhtemelen slaytta ayrı,
daha ağır bir örnek de vardı. Çok aşamalı boru hattına ayırma notu videoya
özgü.*

---
