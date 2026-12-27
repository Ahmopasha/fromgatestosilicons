# Bölüm 111 — Caravel kurulumu ve proje yapısı

Bölüm 110 (Ders 14) Caravel'in ne olduğunu anlattı; bu bölüm (Ders 15)
kurulumun hangi adımlardan oluştuğunu ve proje yapısını açıklıyor. Bu
bölümün asıl değeri, standalone OpenLane ile Caravel yapısı arasındaki
farkı netleştirmesi. Bu bölümdeki Makefile içerikleri ve varsayılan
değerler `caravel_user_project` deposunun main dalına aittir (bu dalda,
`make setup` sırasında klonlanacak Caravel sürümünü belirleyen `MPW_TAG`
değeri 2024.09.12-1).

## 111.1 Depo şablondan türetiliyor ○ ✔

Videoda `efabless/caravel_user_project` deposunun GitHub'daki "Use this
template" düğmesiyle kopyalanıp kendi hesabına `caravel_test` adıyla
alındığı gösteriliyor.

Bu depo gerçekten bir şablon deposu (template repository); çatallamak
(fork) yerine şablondan türetmek, commit geçmişini taşımadan temiz bir
başlangıç veriyor.

## 111.2 Dizin yapısı: standalone ile Caravel farkı ✔

Bölüm 100.1'de standalone OpenLane yapısı kurulmuştu:

```
OpenLane/designs/<tasarım>/
├── config.tcl
└── src/*.v
```

Caravel yapısı kaynak kodu ve yapılandırmayı **ayrı üst dizinlerde** tutuyor:

```
caravel_user_project/
├── Makefile
├── openlane/                      ← akış yapılandırmaları
│   ├── Makefile
│   ├── user_proj_example/         ← kullanıcı tasarımının config'i
│   └── user_project_wrapper/      ← sarmalayıcının config'i
├── verilog/
│   └── rtl/                       ← RTL kaynakları
│       ├── user_proj_example.v
│       ├── user_project_wrapper.v
│       ├── user_defines.v
│       ├── defines.v
│       └── uprj_netlists.v
├── sdc/  def/  gds/  lef/  lib/  mag/  spef/  signoff/  lvs/  spi/
```

Fark önemli çünkü örnek projede **iki ayrı sertleştirme (hardening) işi** var:

| Blok | Yapılandırma | Ne üretir |
|---|---|---|
| `user_proj_example` | `openlane/user_proj_example/` | Kullanıcı tasarımının makrosu |
| `user_project_wrapper` | `openlane/user_project_wrapper/` | O makroyu 10 mm²'lik alana yerleştiren sarmalayıcı |

Yani örnek projede akış iki kez çalışıyor: önce kullanıcı tasarımı bir
makro olarak sertleştiriliyor, sonra bu makro sarmalayıcının içine
yerleştiriliyor. Bölüm 105.9'daki "hard macro" kavramı burada pratiğe
dönüşüyor — kullanıcı tasarımı, çipin içinde bir hard makro haline
geliyor.

> **Kolay karıştırılan ad** ✔
> Klasörün adı `openlane/user_proj_example/`; "project" değil "proj".
> `make` hedefleri klasör adlarından türetildiği için (`Makefile`'daki
> `blocks` değişkeni: `blocks=$(shell cd openlane && find * -maxdepth 0 -type d)`)
> yanlış yazılan ad çalışmaz (hedef `make user_proj_example` biçiminde
> çağrılır; bkz. Ek K).

## 111.3 Örnek tasarım gerçekten bir sayaç ✔

Videoda incelenen hazır projenin sayaç olduğu söyleniyor; doğrulandı.
Deponun main dalında, `verilog/rtl/user_proj_example.v` içinde:

```verilog
module counter #(
    parameter BITS = 16
)(
    ...
    output reg [BITS-1:0] count
);
    always @(posedge clk) begin
        if (reset) begin
            count <= 1'b0;
            ...
        end else begin
            ...
            if (~|la_write) begin
                count <= count + 1'b1;
            end
            ...
        end
    end
endmodule
```

`la_write` sinyali aynı dosyada `~la_oenb[63:64-BITS] & ~{BITS{valid}}`
olarak tanımlanır: bir biti, ilgili `la_oenb` biti 0 ise ve Wishbone
erişimi yoksa (`valid` = 0) 1 olur. `~|la_write` bütün bitler 0 iken
doğrudur; yani sayaç, Logic Analyzer üzerinden yazma etkin değilken artar.

Dosyanın kendi açıklaması da bunu söylüyor: bir tamsayı sayacı üretip
çıktı olarak veriyor.

Bağlantı biçimi Bölüm 110.3'teki arayüz tablosunu somutlaştırıyor;
aşağıdaki atamalar `counter`'ı örnekleyen `user_proj_example` modülündedir
(yorumlar açıklama amaçlı eklendi, dosyadan birebir alınmadı; dosyadaki
`[63:32]` yorumu eski sürümden kalmadır, kod `[63:64-BITS]` kullanır;
BITS = 16 iken bu `[63:48]`'dir):

```verilog
assign io_out = count;
assign la_data_out = {{(128-BITS){1'b0}}, count};
// la_data_in[63:48]: count yazmacına yazılacak değer (la_oenb[63:48] bitleri 0 iken)
// saat: la_oenb[64] = 0 ise la_data_in[64], değilse wb_clk_i
// reset: la_oenb[65] = 0 ise la_data_in[65], değilse wb_rst_i
```

Yani 16 bitlik sayaç, 38 GPIO'nun 16'sına ve 128 Logic Analyzer probunun
alt 16 bitine bağlanıyor. Sayaç ayrıca Wishbone veriyoluna bağlı; değeri
bu yoldan da okunup yazılabiliyor. Probların 16'sı (`la_data_in[63:48]`),
ilgili `la_oenb` bitleri 0 iken ve Wishbone erişimi yokken sayaca değer
yazmak için kullanılıyor; ayrıca iki prob (`la_data_in[64]` ve
`la_data_in[65]`), ilgili `la_oenb` biti 0 yapıldığında, sırasıyla sayacın
saatini ve reset'ini sürüyor. Aksi hâlde saat `wb_clk_i`, reset
`wb_rst_i` oluyor. Deponun eski sürümlerinde sayaç 32 bitlikti. Bölüm
110.3'te doğrulanan 128 probun bir bölümünün örnek tasarımda nasıl
kullanıldığı burada görülüyor ✔.

## 111.4 `make setup` dokuz adım ✔

Şablondan türetilen depo önce `git clone` ile bilgisayara alınır; `make setup`
deponun kök dizininde çalıştırılır. Komut Docker'ın kurulu ve çalışır olmasını,
ayrıca Python 3.8 ya da üstü ile pip'i gerektirir ve birkaç gigabaytlık indirme
yapar. Videoda `make setup` tek komut olarak gösteriliyor. `Makefile`'daki `setup` hedefi:

```makefile
setup: check_dependencies install check-env install_mcw openlane \
       pdk-with-volare setup-timing-scripts setup-cocotb precheck
```

Dokuz hedef zincirleniyor:

| Hedef | Ne yapıyor |
|---|---|
| `check_dependencies` | `dependencies/` dizinini yoksa oluşturur |
| `install` | Caravel deposunu klonlar (varsayılan: `caravel-lite`, bkz. 111.5) |
| `check-env` | `PDK_ROOT` değişkeninin tanımlı olduğunu denetler (hedef, klonlanan Caravel deposunun Makefile'ındadır) |
| `install_mcw` | Management core wrapper'ı kurar |
| `openlane` | OpenLane'i kurar |
| `pdk-with-volare` | PDK'yi **volare** (Bölüm 97.4) ile kurar |
| `setup-timing-scripts` | Zamanlama script'lerini kurar |
| `setup-cocotb` | Cocotb doğrulama ortamını kurar |
| `precheck` | Tape-out ön kontrol aracını kurar |

Hocanın "`make setup` sırasında bağımlılık hatası almak neredeyse
kesin" uyarısı videoda geçiyor ○; olası nedeni şu: tek komut dokuz hedefi
art arda çalıştırıyor; bunların çoğu ayrı bir indirme ya da kurulum yaptığı için
hata çıkabilecek nokta sayısı artıyor.

## 111.5 Sürüm ve yol sabitleri ✔

`Makefile`'daki varsayılanlar, Bölüm 97.1'deki standalone kurulumla
karşılaştırmalı:

| Değişken | Caravel | Standalone OpenLane (2022.07.14_01.36.48) |
|---|---|---|
| `PDK` | `sky130A` | `sky130A` |
| `PDK_ROOT` | `$(PWD)/dependencies/pdks` | `./pdks` |
| `OPENLANE_ROOT` | `$(PWD)/dependencies/openlane_src` | (deponun kendisi) |
| PDK kurulum hedefi | `make pdk-with-volare` | `make pdk` (bu da volare ile kurar) |
| `OPEN_PDKS_COMMIT` | `78b7bc32ddb4` (kısaltılmış) | (OpenLane sürümüyle belirlenir, bkz. Bölüm 97.4) |
| `OPENLANE_TAG` | `2023.07.19-1` | (etiket seçimi kullanıcıya ait) |
| `MPW_TAG` | `2024.09.12-1` | — |
| `CARAVEL_LITE` | **1** | — |

Caravel sütunundaki sürüm değerleri `PDK=sky130A` seçiliyken geçerlidir.

İki nokta dikkat çekici:

- **`CARAVEL_LITE` varsayılan olarak 1.** Yani `make setup`, tam
  `efabless/caravel` yerine `efabless/caravel-lite` deposunu klonluyor.
  Lite sürüm büyük GDS dosyalarını içermiyor; disk ve süre kazandırıyor
  ama Caravel'in tam layout'una bakmak için `CARAVEL_LITE=0`
  gerekiyor.
- **PDK sürümü Makefile'da `OPEN_PDKS_COMMIT` ile sabit.** volare bu
  commit'i kuruyor; OpenLane sürümü de aynı dosyada `OPENLANE_TAG` ile
  ayrıca sabitleniyor. Bölüm 97.4'te standalone OpenLane'de PDK'nin
  "OpenLane sürümünün bir fonksiyonu" olduğu belirtilmişti; Caravel'de
  iki sürüm ayrı değişkenlerle sabitleniyor.

`export PDK?=sky130A` satırındaki `?=`, yalnızca değişken önceden tanımlı
değilse atama yapar. Ortamda başka bir `PDK` değeri yoksa videodaki
`export PDK=sky130A` komutunu elle vermek gerekmiyor; açıkça yazmak da
zarar vermiyor.

## 111.6 sky130A ile sky130B farkı ✔

`open_pdks` deposunun `sky130/README` dosyasındaki açıklamanın çevirisi:

> open_pdks 1.0.269 sürümünden itibaren ReRAM desteğini yansıtan bir
> süreç varyantı bulunuyor: `sky130B`.

Aynı ayrım `open_pdks` deposunun kendi yapılandırma seçeneklerinde de
görünüyor:

```
--with-sky130-variants=all|A|B
```

ve kütüphane listesinde `sky130_fd_pr_reram` (Bölüm 95.3'teki on
kütüphaneden biri) yalnızca B varyantında etkin.

Yani temel fark **ReRAM desteği.** Standart sayısal tasarım için
`sky130A` yeterli; ReRAM aygıtları kullanılacaksa `sky130B` gerekiyor.

Videonun çekildiği dönemdeki üretim takvimi ○: sky130A için yılda dört
shuttle (Nisan, Haziran, Eylül, Kasım), sky130B için iki (Nisan, Eylül)
vardı. Bu takvim artık geçerli değil: Bölüm 110.6'da anlatıldığı gibi
efabless kapandı.

## 111.7 Çip adedi: dersler arası tutarsızlık ○

Derslerde chipIgnite için aynı ücret, farklı çip adetleriyle anılıyor
(bkz. Bölüm 110.5):

| Ders | Maliyet | Çip adedi |
|---|---|---|
| Ders 14 (Bölüm 110) | 9.750 USD | ~50 |
| Ders 15 (Bölüm 111) | 9.750 USD | **100** |
| Ders 16 (Bölüm 112) | 9.750 USD | **100** |

Ders 14'ten sonra adet iki katına çıkıyor; Ders 16'daki 100 sayısı dersin
transkriptinden doğrulandı. Hangisinin doğru olduğu
belirlenemedi; efabless kapandığı için resmî sayfadan da teyit
edilemiyor. Bu nedenle iki sayı da derslerde geçtiği biçimiyle, ○
işaretiyle aktarılmıştır.

Bu rakamlar efabless dönemine aittir ve tarihsel kayıt olarak
verilmiştir. ChipFoundry (bkz. Bölüm 110.6) Aralık 2026 itibarıyla
sitesinde 100 QFN örnek bildiriyor; bu, derslerdeki sayılardan hangisinin
doğru olduğunu göstermez.

## 111.8 SSH anahtarı ○

Videodaki komutlar standart GitHub yordamı:

```bash
ssh-keygen -t ed25519 -C "eposta@adresiniz"
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519
```

Ardından `~/.ssh/id_ed25519.pub` dosyasındaki açık anahtar GitHub
hesabının SSH anahtarları ayarına eklenir; bağlantı
`ssh -T git@github.com` ile denenebilir.

Videoda HTTPS yerine SSH öneriliyor. `make setup` içindeki depolar
herkese açıktır; Makefile onları HTTPS adresleriyle, kimlik doğrulama
istemeden klonlar ve SSH anahtarı bu adımı etkilemez ✔. Anahtar, kişinin
kendi deposuna `git push` yaparken kolaylık sağlar; bunun için deponun
uzak adresi SSH biçiminde olmalıdır
(`git@github.com:<kullanıcı>/caravel_test.git`).

## 111.9 Bu bölümün sınırları ◐

`make setup` hedefinin kendisi çalıştırılmadı, çünkü Docker ister. Aynı
sürümler (OpenLane, PDK, şablon ve ön kontrol aracı) kitap için Docker'sız
indirildi ve sarmalayıcı onlarla üretildi (Bölüm 112.8). Bu bölümdeki ✔ işaretli bilgiler
`caravel_user_project`, `caravel`, `open_pdks` ve `OpenLane` depolarının
kaynak dosyalarına, ○ işaretli olanlar ders videolarına dayanıyor;
111.7'deki ChipFoundry bilgisi ise şirketin sitesinden alınmıştır. Bu yüzden
`make setup`'ın kurulum log'u ve `dependencies/` altındaki nihai dizin
yapısı yer almıyor. efabless kapandıktan sonra da `make setup`'ın
klonladığı depolar Aralık 2026 itibarıyla GitHub'da erişilebilir
durumdaydı; indirme adımlarının tamamı denenmedi.
