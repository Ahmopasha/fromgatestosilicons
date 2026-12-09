# Bölüm 8 — Dataflow Modelleme: Mux, Kod Çözücü ve `assign`

## 8.1 Dataflow Nedir?

Verilog'un ikinci modelleme seviyesi: devreyi kapı kapı bağlamak yerine
**sürekli atama** (`assign hedef = ifade;`) ile, cebirsel/mantıksal bir
ifade olarak tarif etmek. Bölüm 6.1'in vurgusu burada daha da kritik:
alt alta yazılan her `assign` satırı **aynı anda, paralel** çalışır —
"önce şu satır, sonra bu satır" diye C/Python mantığıyla okumak yanlış
sonuca (ve sınavda sıfıra) götürür.

Repodaki her `_assign` dosyası, bir önceki gate-level halini yorum
satırı olarak üstte bırakıp altına `assign` halini ekliyor — yani
kod, kendi "önce/sonra"sını belgeliyor:
```verilog
// xor G1 (s_o,a_i,b_i);
// and G2 (cout_o,a_i,b_i);
assign s_o    = a_i ^ b_i;
assign cout_o = a_i & b_i;
```

## 8.2 2:1 ve 4:1 Çoklayıcı (Multiplexer)

**2:1 mux**, iki yazımı da doğruladım — `mux_2_1.v` (kapı seviyesi:
`not`+`and`+`and`+`or`) ile `mux_2_1_assign.v` (`assign out_o =
(sel_i==1'b0) ? i0_i : i1_i;`) 8 girdinin tamamında birebir aynı çıkışı
veriyor.

**4:1 mux**, iç içe (nested) ternary ile 2 bitlik bir seçiciden
kuruluyor:
```verilog
assign out_o = (sel0_i == 1'b0) ?
               (sel1_i == 1'b0) ? i0_i : i2_i :
               (sel1_i == 1'b0) ? i1_i : i3_i;
```
İlk bakışta hangi `sel` kombinasyonunun hangi girişi seçtiği net değil
(dış şart `sel0`, iç şart `sel1` — MSB/LSB sırası ters gibi duruyor).
Dört durumu da tek tek sürüp kontrol ettim:

| sel1 | sel0 | Seçilen |
|---|---|---|
| 0 | 0 | i0 |
| 0 | 1 | i2 |
| 1 | 0 | i1 |
| 1 | 1 | i3 |

Sonuç aslında tam beklendiği gibi: seçilen indeks `= 2×sel1 + sel0`,
yani standart `{sel1,sel0}` ikili sayısı. İç içe yazımın sırası
kafa karıştırıyor ama çıkan mantık standart — doğrulamadan "tuhaf"
diye not düşecektim, iyi ki denedim.

**8-bit genişlikte alternatif kodlama:** `mux_4_1_8bit_assign.v`
aynı iç içe ternary'i 8-bit veri yollarına uyguluyor, ve içinde
(slaytta da ayrıca "Alternatif Kod" olarak Vivado'da elaborate edilmiş)
yorum satırı hâlinde ikinci bir yazım daha var — tek tek bit kontrolü
yerine tüm vektörü `sel_i==2'b00` gibi karşılaştıran, okunması daha
kolay ama işlevsel olarak eşdeğer bir alternatif.

## 8.3 Concatenation Operatörü: Toplayıcıları Tek Satıra İndirmek

`{a,b}` **concatenation (birleştirme)** operatörü, birden fazla sinyali
tek bir bit dizisi gibi yan yana dizer. Toplama işleminde N-bit + N-bit
doğal olarak (N+1)-bit'lik bir sonuç (taşan carry dahil) üretir — bunu
carry ve sum'a ayırmanın en temiz yolu, atamanın SOL tarafında
concatenation kullanmak:

```verilog
// full_adder_assign.v — Bölüm 7.2'nin 5 kapılık halinin yerine:
assign {cout_o, s_o} = a_i + b_i + cin_i;
```

Bölüm 7.2'deki `full_adder.v` (5 kapı, gate-level) ile bunu karşılaştırdım
— 8 girdinin hepsinde `s_o` ve `cout_o` birebir eşleşiyor. Aynı fikir
`binary_adder_2bit_assign.v`'de vektörlere genişliyor: Bölüm 7.4'te iki
`full_adder_hier` örneklemesi ve ripple-carry bağlantısı gerektiren
2-bit toplayıcı, burada tek satıra iniyor:
```verilog
assign {cout_o, s_o} = a_i + b_i + cin_i;   // a_i, b_i artık [1:0]
```
Aynı işlevi çok daha az kodla — dataflow'un yapısal (structural) tasarıma
kıyasla asıl kazancı bu.

## 8.4 Kod Çözücü (Decoder)

n girişli bir kod çözücü, `2^n` çıkış üretir (genelleşmiş hâli: n giriş,
`m ≤ 2^n` çıkış) — her çıkış bir minterm'e karşılık gelir, aynı anda en
fazla bir çıkış aktif olur (one-hot).

| a1 | a0 | d3 | d2 | d1 | d0 |
|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 1 |
| 0 | 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 0 | 1 | 0 | 0 |
| 1 | 1 | 1 | 0 | 0 | 0 |

```verilog
assign d_o = (a_i == 2'b00) ? 4'b0001 :
             (a_i == 2'b01) ? 4'b0010 :
             (a_i == 2'b10) ? 4'b0100 :
                               4'b1000;
```
Repodaki `tb_decoder_2_4.v` ile derleyip çalıştırdım, hatasız.

## 8.5 Sentezlenebilirlik: Hangi Operatör Donanıma Döker?

**Hocanın notu, önemli bir uyarı:** Verilog'daki her aritmetik operatörü
yazmak mümkün ama her biri gerçek donanıma dökülmüyor. Toplama/çıkarma
(`+`/`-`) için FPGA'de doğrudan donanımsal destek var (bkz. Bölüm 8.3).
Ama mod alma (`%`), üs alma (`**`) ve bölme (`/`) çoğu zaman ya hiç
sentezlenemiyor (not synthesizable) ya da devasa, yavaş bir kapı/gecikme
israfına yol açıyor. Pratik sonuç: bu operatörleri görürseniz durup
"Vivado bunu gerçekten silikona dökebilir mi?" diye sorun — bu tablo
slaytta görsel olarak vardı, tam metni doğrulayamadım ama genel prensip
(donanım hızlı üretici desteğine göre değişir, `/` ve `%` özellikle
pahalıdır) FPGA/ASIC tasarımında standart, iyi bilinen bir kısıt.

**RTL şeması yanıltabilir:** ternary zincirini Vivado'nun RTL
şematiğinde incelediğinizde art arda dizilmiş ayrı mux'lar gibi
görünür — sanki gecikme adım adım birikiyormuş izlenimi verir. Ama bu
sadece kodun *mantıksal* dökümü; **sentez** aşamasında araç bunu tek bir
LUT6 hücresine (6 girişe kadar) gömebilir, gerçek gecikme RTL şemasının
gösterdiği kadar değil, çoğunlukla tek bir LUT kadardır (bkz. Bölüm 5.4).
RTL şeması "ne anlatıldığını", sentez raporu "gerçekte ne inşa
edildiğini" gösterir — ikisini karıştırmamak lazım.

---

*Bölüm 8 kaynağı: Ders 9, `hafta04.pdf` (kod çözücü doğruluk tablosu ve
"n giriş 2^n çıkış" tanımı, "Alternatif Kod" karşılaştırması slayttan
doğrulandı) ve `week4/mux_2_1(.v/_assign.v)`, `mux_4_1_assign.v`,
`mux_4_1_8bit_assign.v`, `decoder_2_4.v`, `full_adder_assign.v`,
`binary_adder_2bit_assign.v`. Tüm eşdeğerlik iddiaları (gate vs assign)
Icarus Verilog ile yazılan testbench'lerle sıfır hatayla doğrulandı;
mux_4_1_assign'ın sel-girdi eşlemesi de aynı şekilde tek tek test edildi.
Mux'ın etimolojik/tarihsel kökeni ve operatör-sentezlenebilirlik tablosu
tamamen videoya özgü. `add_sub_8bit.v` ve `_behav` uzantılı dosyalar
week4'te zaten mevcut ama hafta04.pdf'te "Behavioral Modeling" başlığı
altında, yani Ders 10'a ait — bilerek bu bölüme dahil edilmedi.*

---
