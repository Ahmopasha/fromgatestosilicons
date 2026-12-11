# Bölüm 111 — Caravel kurulumu ve proje yapısı

Ders 14 Caravel'in ne olduğunu anlattı; Ders 15 onu bilgisayara indirip
kuruyor. Bu bölümün asıl değeri, standalone OpenLane ile Caravel
yapısı arasındaki farkı netleştirmesi.

## 111.1 Depo şablondan türetiliyor ○ ✔

Videoda `efabless/caravel_user_project` deposunun GitHub'daki "Use this
template" düğmesiyle kopyalanıp kendi hesabına `caravel_test` adıyla
alındığı gösteriliyor.

Bu depo gerçekten bir şablon deposu (template repository) — çatallamak
(fork) yerine şablondan türetmek geçmişi taşımadan temiz bir başlangıç
veriyor ve tape-out başvurusunda kendi deponuz olarak kabul ediliyor.

## 111.2 Dizin yapısı: standalone ile Caravel farkı ✔

Kitabın Bölüm 100.1'inde standalone OpenLane yapısını kurmuştuk:

```
OpenLane/designs/<tasarım>/
├── config.tcl
└── src/*.v
```

Caravel yapısı **kaynak kodu yapılandırmadan ayırıyor**:

```
caravel_user_project/
├── Makefile
├── openlane/                      ← akış yapılandırmaları
│   ├── Makefile
│   ├── user_proj_example/         ← kullanıcı tasarımının config'i
│   └── user_project_wrapper/      ← sarmalayıcının config'i
├── verilog/
│   └── rtl/                       ← BÜTÜN Verilog kaynakları
│       ├── user_proj_example.v
│       ├── user_project_wrapper.v
│       ├── user_defines.v
│       ├── defines.v
│       └── uprj_netlists.v
├── sdc/  def/  gds/  lef/  lib/  mag/  spef/  signoff/  lvs/  spi/
```

Fark önemli çünkü **iki ayrı sertleştirme (hardening) işi** var:

| Blok | Yapılandırma | Ne üretir |
|---|---|---|
| `user_proj_example` | `openlane/user_proj_example/` | Kullanıcı tasarımının makrosu |
| `user_project_wrapper` | `openlane/user_project_wrapper/` | O makroyu 10 mm²'lik alana yerleştiren sarmalayıcı |

Yani Caravel'de akış iki kez çalışıyor: önce kendi tasarımınız bir makro
olarak sertleştiriliyor, sonra o makro sarmalayıcının içine
yerleştiriliyor. Bölüm 105.9'daki "hard macro" kavramı burada pratiğe
dönüşüyor — kendi tasarımınız kendi çipiniz için hard makro haline
geliyor.

> **Düzeltme** ✔
> Gemini özeti klasörü `openlane/user_project_example/` diye veriyor.
> Gerçek ad `openlane/user_proj_example/` — "project" değil "proj".
> Küçük ama `make` hedefi doğrudan klasör adından türetildiği için
> (`Makefile` satır 123: `blocks=$(shell cd openlane && find * -maxdepth 0 -type d)`)
> yanlış yazım komutu çalıştırmaz.

## 111.3 Örnek tasarım gerçekten bir sayaç ✔

Videoda incelenen hazır projenin sayaç olduğu söyleniyor; doğrulandı.
`verilog/rtl/user_proj_example.v` içinde:

```verilog
module counter #(
    parameter BITS = 32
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
            count <= count + 1'b1;
```

Dosyanın kendi açıklaması da bunu söylüyor: bir tamsayı sayacı üretip
çıktı olarak veriyor.

Bağlantı biçimi Bölüm 110.3'teki arayüz tablosunu somutlaştırıyor:

```verilog
assign io_out = count;
assign la_data_out = {{(128-BITS){1'b0}}, count};
// la probes [63:32] count register'ı kontrol ediyor
// la probes [65:64] count clk & reset'i kontrol ediyor
```

Yani 32 bitlik sayaç hem 38 GPIO'ya hem de 128 Logic Analyzer probunun
alt 32 bitine bağlanıyor; probların bir kısmı da sayacı dışarıdan
sürmek için kullanılıyor. Bölüm 110.3'te "128 prob"u doğrulamıştım,
burada nasıl kullanıldığı görülüyor ✔.

## 111.4 `make setup` dokuz adım ✔

Videoda `make setup` tek komut olarak gösteriliyor. `Makefile` satır 120:

```makefile
setup: check_dependencies install check-env install_mcw openlane \
       pdk-with-volare setup-timing-scripts setup-cocotb precheck
```

Dokuz hedef zincirleniyor:

| Hedef | Ne yapıyor |
|---|---|
| `check_dependencies` | Sistem araçlarını kontrol eder |
| `install` | Caravel deposunu klonlar |
| `check-env` | Ortam değişkenlerini doğrular |
| `install_mcw` | Management core wrapper'ı kurar |
| `openlane` | OpenLane'i kurar |
| `pdk-with-volare` | PDK'yi **volare** ile kurar |
| `setup-timing-scripts` | Zamanlama script'lerini kurar |
| `setup-cocotb` | Cocotb doğrulama ortamını kurar |
| `precheck` | Tape-out ön kontrol aracını kurar |

Hocanın "`make setup` sırasında bağımlılık hatası almak neredeyse
kesin" uyarısının sebebi görünüyor: tek komut dokuz ayrı kurulum
yürütüyor ve her biri ayrı bir hata kaynağı.

## 111.5 Sürüm ve yol sabitleri ✔

`Makefile`'daki varsayılanlar, Bölüm 97.1'deki standalone kurulumla
karşılaştırmalı:

| Değişken | Caravel | Standalone OpenLane |
|---|---|---|
| `PDK` | `sky130A` | — |
| `PDK_ROOT` | `$(PWD)/dependencies/pdks` | `./pdks` |
| `OPENLANE_ROOT` | `$(PWD)/dependencies/openlane_src` | (deponun kendisi) |
| PDK kurulum aracı | **volare** | `make pdk` |
| `OPENLANE_TAG` | `2023.07.19-1` | (etiket seçimi kullanıcıya ait) |
| `MPW_TAG` | `2024.09.12-1` | — |
| `CARAVEL_LITE` | **1** | — |

İki nokta dikkat çekici:

- **`CARAVEL_LITE` varsayılan olarak 1.** Yani `make setup`, tam
  `efabless/caravel` yerine `efabless/caravel-lite` deposunu klonluyor.
  Lite sürüm büyük GDS dosyalarını içermiyor; disk ve süre kazandırıyor
  ama Caravel'in tam layout'una bakmak isterseniz `CARAVEL_LITE=0`
  gerekiyor.
- **PDK sürümü OpenLane etiketine değil, `volare`ye bağlı.** Bölüm 97.4'te standalone OpenLane'de PDK'nin "OpenLane sürümünün bir
  fonksiyonu" olduğunu yazmıştım; Caravel'de bu bağ volare üzerinden
  kuruluyor ve PDK sürümü ayrıca sabitlenebiliyor.

`export PDK?=sky130A` satırı, videodaki `export PDK=sky130A` komutunun
zaten varsayılan olduğunu gösteriyor — elle vermek gerekmiyor, ama
açıkça yazmak zarar da vermiyor.

## 111.6 sky130A ile sky130B farkı ✔

Videodaki uyarı doğrulandı. `open_pdks` deposunun `sky130/README`
dosyası:

> open_pdks 1.0.269 sürümünden itibaren ReRAM desteğini yansıtan bir
> süreç varyantı bulunuyor: `sky130B`.

Yapılandırma tarafında da görünüyor:

```
--with-sky130-variants=all|A|B
```

ve kütüphane listesinde `sky130_fd_pr_reram` (Bölüm 95.3'teki on
kütüphaneden biri) yalnızca B varyantında etkin.

Yani fark tek bir şey: **ReRAM (kalıcı bellek) aygıtları.** Standart
sayısal tasarım yapıyorsanız `sky130A` yeterli; kalıcı bellek
kullanacaksanız `sky130B` zorunlu.

Videodaki üretim takvimi bilgisi ○: sky130A için yılda dört shuttle
(Nisan, Haziran, Eylül, Kasım), sky130B için iki (Nisan, Eylül).
Dört shuttle bilgisi SkyWater'ın kendi sayfasındaki takvimle örtüşüyor
◐. Ancak **bu takvim artık geçerli değil** — Bölüm 110.6'da anlattığım
gibi efabless kapandı ve ChipFoundry'nin takvimi seyrekleşti.

## 111.7 Çip adedi: dersler arası tutarsızlık ○

| Ders | Maliyet | Çip adedi |
|---|---|---|
| Ders 14 | 9.750 USD | ~50 |
| Ders 15 | 9.750 USD | **100** |

İki ders arasında adet iki katına çıkıyor. Hangisinin doğru olduğunu
belirleyemedim; efabless kapandığı için resmî sayfadan da teyit
edilemiyor. Kitap bu rakamı ○ olarak ve aralık halinde veriyor.

Zaten Bölüm 110.6'daki güncelleme ışığında bu sayının bugün pratik bir
değeri yok; tarihsel bir kayıt olarak duruyor.

## 111.8 SSH anahtarı ○

Videodaki komutlar standart GitHub yordamı:

```bash
ssh-keygen -t ed25519 -C "eposta@adresiniz"
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519
```

Hocanın HTTPS yerine SSH tavsiyesinin pratik bir gerekçesi var:
`make setup` içindeki `install` ve `install_mcw` hedefleri birden çok
depo klonluyor; HTTPS ile her birinde kimlik doğrulama sorunu
çıkabiliyor.

## 111.9 Bu bölümde neyi üretemedim ◐

`make setup` Docker, volare ve birkaç gigabaytlık indirme gerektiriyor;
bu ortamda çalıştıramadım. Doğrulamalar `caravel_user_project` ve
`caravel` depolarının kaynak dosyaları üzerinden yapıldı.

Üretilemeyen: kurulum log'u, `dependencies/` altındaki nihai dizin
yapısı ve KLayout'ta `user_project_wrapper` görüntüsü.
