# Kapıdan Silikona

<img src="resim/kapak.jpg" alt="Kapıdan Silikona kapağı" width="260" align="right">

*Mantıksal devre tasarımından çip üretimine, beş derslik bir yol*

Mehmet Burak Aykenar'ın YouTube'da yayımladığı beş ders serisinden derlenmiş Türkçe
başvuru kitabının kaynak deposu. Kitap burada **her bölüm ayrı bir Markdown dosyası**
olacak biçimde, Leanpub'ın kullandığı düzende tutulur; PDF bu dosyalardan derlenir.

**Kitabı okumak için:** PDF, Leanpub'da ücretsizdir: <https://leanpub.com/fromgatestosilicons>.
Her sürümün PDF'i ayrıca bu deponun [Releases](https://github.com/Ahmopasha/fromgatestosilicons/releases)
sayfasında bulunur.

112 bölüm, 12 ek, yaklaşık 640 sayfa.

<br clear="right">

---

## İzin ve kullanım

> Bu çalışma Mehmet Burak Aykenar'ın ders serilerinden, **kendisinin açık izniyle**
> derlenmiştir. Kitap ücretsizdir ve hiçbir gelir elde edilmemektedir.

İki ayrı katman vardır:

- **Altta yatan ders içeriği** (anlatım, slaytlar, depo kodu ve ders materyalleri)
  Mehmet Burak Aykenar'a aittir. Bu kitapta yalnızca verilen izin çerçevesinde kullanılır;
  izin bu kitaba verilmiştir, üçüncü kişilere aynı materyali kullanma hakkı doğurmaz.
- **Derlemenin kendisi** (bölüm düzeni, yazılan açıklamalar, doğrulama kayıtları,
  bu kitap için hazırlanan tablolar ve ekler)
  [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/deed.tr) ile
  paylaşılır. `araclar/` altındaki derleme araçları, `dogrulama/` altındaki betikler ve
  testbench'ler ile kitapta "bu kitap için
  yazıldı" diye işaretlenen kodlar (Ek G ve Ek I) MIT lisanslıdır. Kaynaktan doğrudan alınan
  malzeme bu lisansların dışındadır. Ayrıntılar `LICENSE` dosyasında.

Kaynak gösterirken hem bu kitabı hem de asıl kaynağı, yani hocanın ders serilerini anmak
gerekir.

Derleyen: Ahmet Kandemir Pehlivanlı

---

## Kaynak

Kitabın teknik içeriğinin tamamı Mehmet Burak Aykenar'ın emeğine dayanır. Beş seri,
toplam 132 video:

| Kısım | Bölümler | Ders serisi | Video |
|---|---|---|---|
| I. Mantıksal Devre Tasarımı | 1–23 | [Mantıksal Devre Tasarımı (Logic Design)](https://www.youtube.com/playlist?list=PLZyLAHn50933YtB32ECJujIskuFJiz8AJ) | 24 |
| II. VHDL ile FPGA Programlama | 24–41 | [VHDL ile FPGA Programlama Dersleri](https://www.youtube.com/playlist?list=PLZyLAHn509339oyv3vi-3Gdyb8bfPx7Ro) | 49 |
| III. Bilgisayar Mimarisi | 42–73 | [Bilgisayar Mimarisi Dersleri (Computer Architecture)](https://www.youtube.com/playlist?list=PLZyLAHn50931ZjG19NqUXalOuiY_KxhYZ) | 26 |
| IV. ZYNQ SoC ile Donanım/Yazılım Tasarımı | 74–92 | [ZYNQ SoC HW/SW Tasarımı](https://www.youtube.com/playlist?list=PLZyLAHn50930Hq2XaipM45g9_f9Un948b) | 17 |
| V. Çip Tasarımı | 93–112 | [Çip Tasarımı Dersleri](https://www.youtube.com/playlist?list=PLZyLAHn50933bLMsXUxmsQMSdaIjEMRcB) | 16 |

Derslerin kod depoları hocanın GitHub sayfasındadır: <https://github.com/mbaykenar>.
Hangi bölümün hangi videodan beslendiği kitabın **Ek A**'sında tablo hâlinde verilir.

---

## Kitap nasıl düzenlenmiş

Bölümler video sırasına göre değil **konu eksenine göre** dizildi. Beş seri, bir mantık
kapısından başlayıp kendi tasarımını silikona göndermeye kadar giden tek bir yol olacak
biçimde beş kısma yerleştirildi. Kısımlar arasındaki bağlar (Kısım I'deki statik
zamanlama analizinin Kısım V'te OpenSTA çıktısı olarak dönmesi gibi) metin içinde açıkça
kuruldu.

**Doğrulama.** Depolar klonlandı, kaynak dosyalar okundu ve beş kısımdaki kodların büyük
bölümü açık kaynak araçlarla çalıştırıldı (Icarus Verilog, GHDL, Yosys, nextpnr, QEMU,
OpenLane). Betikler ve alınan çıktılar `dogrulama/` klasöründedir. Vivado ve kart gerektiren
adımlar çalıştırılmadı; neyin neden yapılamadığı kitabın "Bu kitabın bilinen boşlukları"
sayfasında yazılıdır. Kısım III, IV ve V'te bilgilerin hangi düzeyde doğrulandığı `✔`, `◐` ve
`○` işaretleriyle gösterilir; anlamları kitabın "Yöntem ve Kaynaklar" bölümünde.

**Yapay zekâ kullanımı.** Metnin yazımı ve kaynaklarla karşılaştırılması Claude ile birlikte
yürütüldü. Videoların içeriği, Google Gemini'nin çıkardığı özetler üzerinden işlendi; yirmi bir
dersin YouTube transkripti de kitapla karşılaştırıldı. Bütün
bölümler ve ekler birden çok yapay zekâ modeline inceletildi; önerilerin çoğunda hangisinin
uygulanacağına Claude karar verdi. Kitabın geneline ilişkin kararlar ve yayımlama kararı
çalışmanın sahibine aittir. Bu sürüm itibarıyla kitabı baştan sona bir uzman denetlemedi.
Ayrıntısı önsözde.

**Bulunan hatalar.** Kaynak materyalde bulunan 37 hata ve tutarsızlık gizlenmedi,
kaynağı ve doğrusuyla birlikte **Ek C**'de listelendi.

**Terimler.** Kavramın yerleşik Türkçesi varsa Türkçe (yazmaç, buyruk, boru hattı),
terim bir araç, aşama ya da dosya adıysa İngilizce (netlist, placement, testbench)
kullanıldı. Tam sözlük **Ek B**'de.

---

## Depo düzeni

```
manuscript/                          kitabın kaynağı, Leanpub düzeninde
  Book.txt                           bölüm sırası: hangi dosyanın kitaba hangi sırayla girdiği
  Sample.txt                         Leanpub'daki ücretsiz örnek bölümler
  001-kapidan-silikona.md            başlık sayfası
  002-onsoz.md                       önsöz (izin ve lisans burada da kayıtlı)
  005-kisim-kisim-i-...md            kısım başlığı
  006-bolum-001-...md                Bölüm 1
  ...
  129-ek-a-...md … 140-ek-l-...md    ekler
  resim/                             bölümlerdeki resimler
resim/kapak.jpg, kapak.png          kapak (2550×3300)
araclar/birlestir.py                 bölümleri tek dosyada birleştirir, isteğe bağlı PDF
araclar/pdf/baslik.tex               PDF biçimlendirmesi
araclar/pdf/duzen.lua                PDF yerleşimi: kısım sayfaları, tablo sütun ve resim genişlikleri
dogrulama/                           kitaptaki kodları çalıştıran betikler ve alınan çıktılar
BAKIM.md                             kilitli kararlar (terim politikası, yapı), yapılmış denetimler
YOL_HARITASI.md                      bilinen hatalar ve sıradaki işler
LEANPUB.md                           Leanpub sayfasının künyesi (başlık, açıklama, etiketler)
```

**Dosya adındaki ilk sayı sırayı belirler**, ardından gelen metin yalnızca okuyana
yöneliktir. Kitaba hangi dosyaların girdiğini `Book.txt` belirler.

Kısım başlıkları Leanpub'ın kısım sözdizimiyle (`-# KISIM I — ...`) yazılmıştır;
GitHub bu satırı düz metin olarak gösterir.

---

## Derleme

Depo kökünden:

```
python3 araclar/birlestir.py         bölümleri cikti/KAPIDAN_SILIKONA.md dosyasında birleştirir
python3 araclar/birlestir.py --pdf   ayrıca cikti/KAPIDAN_SILIKONA.pdf üretir
```

Gerekenler: Python 3.8 veya üstü (Windows'ta `python3` yerine `py` yazın). PDF için
ayrıca [pandoc](https://pandoc.org) ve bir TeX dağıtımı (TeX Live ya da MiKTeX;
`xelatex` kullanılır).

Leanpub kitabı doğrudan `manuscript/` klasöründen üretir; bu depo Leanpub'ın GitHub
eşitlemesine bağlanabilecek biçimdedir.

---

## Hata bildirimi

Yanlış, eksik ya da güncelliğini yitirmiş bulduğunuz yerler için bir **issue**
açabilirsiniz. Bölüm numarasını ya da ilgili dosyanın yolunu belirtmeniz yeterli.

Kaynak ders materyalindeki bir hatayı bildiriyorsanız önce **Ek C**'ye bakın; orada zaten
kayıtlı olabilir.
