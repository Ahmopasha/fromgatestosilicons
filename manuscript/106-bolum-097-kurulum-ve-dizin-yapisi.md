# Bölüm 97 — Kurulum ve dizin yapısı

Ders 1'de kurulum adımları ekranda tek tek yazılmıyor; hocanın gösterdiği
şey önceden başlatılmış bir akışın sonu ve ürettiği dosyalar. Ders 3
("Teknofest Çip Tasarım Yarışması için Openlane Kurulumu ve İncelemesi")
depo dizinlerini tanıtıyor. Bu bölüm ikisini birleştiriyor.

> **Başlıktaki isim değişikliği** ○
> Ders 3'ten itibaren bazı videolar "YONGA (ÇİP) TASARIMI" adıyla
> yayınlanıyor. Hoca bunu TOBB ETÜ'den Oğuz Ergin'in tavsiyesine
> bağlıyor: "çip" yerine Türkçesi olan "yonga". Kitapta seri adı
> playlist'teki haliyle "Çip Tasarımı" olarak kalıyor, ama video
> ararken bu iki başlığın da kullanıldığını bilmek gerekiyor.

## 97.1 Deponun dizinleri ✔

Ders 3'te hoca üç dizini tanıtıyor: `designs/`, `pdks/`, `configuration/`.
Burada kitaba yazılması gereken bir ayrım var, çünkü **üçünden yalnızca
ikisi depoda var.**

`git clone` sonrası üst dizin (etiket `2022.07.14_01.36.48`, videonun
yayın tarihiyle aynı gün):

```
Makefile  flow.tcl  env.py  run_designs.py
configuration/  designs/  scripts/  dependencies/  docker/  docs/
tests/  regression_results/  .github/
```

| Dizin | Depoda var mı | İçeriği |
|---|---|---|
| `designs/` | ✔ evet | Tasarımlar. Hazır örnekler (`spm`, `picorv32`…) ve kendi tasarımlarınız buraya. |
| `configuration/` | ✔ evet | OpenLane'in **varsayılan** değerleri. Bölüm 97.2'de. |
| `scripts/` | ✔ evet | Akışı yürüten Tcl/Python script'leri. Kitap boyunca alıntılanan yer. |
| `dependencies/` | ✔ evet | Araç ve PDK commit sabitleri (Bölüm 94.2). |
| `pdks/` | ✘ **hayır** | Klonda yoktur. `make pdk` tarafından oluşturulur. |

`pdks/` dizini `Makefile`'da şöyle tanımlı:

```makefile
export PDK_ROOT ?= ./pdks
```

Yani varsayılan konum depo içinde `./pdks`, ama **`PDK_ROOT` ortam
değişkeniyle başka yere alınabilir.** Bunun pratik değeri var: PDK
birkaç gigabayt ve OpenLane sürümünden bağımsız olarak paylaşılabilir.
Birden fazla OpenLane kopyasıyla çalışıyorsanız `PDK_ROOT`'u ortak bir
dizine göstermek disk ve zaman kazandırır.

Kurulum sırası özet olarak: `git clone` → `make` (yani
`make get-openlane` + `make pdk`) → `make test`. Detayı Bölüm 97.3–97.4'te.

## 97.2 `configuration/` — varsayılanların yaşadığı yer ✔

Bu dizin kitabın geri kalanının en çok başvuracağı yer. `config.tcl`'de
yazmadığınız her değişkenin değeri buradan geliyor.

| Dosya | Tanımladığı değişken sayısı |
|---|---|
| `general.tcl` | 46 |
| `floorplan.tcl` | 33 |
| `placement.tcl` | 26 |
| `routing.tcl` | 22 |
| `synthesis.tcl` | 19 |
| `checkers.tcl` | 9 |
| `cts.tcl` | 9 |
| `extraction.tcl` | 4 |
| `lvs.tcl` | 3 |

Toplam 171 varsayılan değişken. Hocanın deposundaki `config.tcl`
(Yöntem ve Kaynaklar bölümü) bunlardan yalnızca ~35'ini geçersiz kılıyor; geri kalan 136'sı
sessizce varsayılanla çalışıyor.

Okuma sırası `configuration/load_order.txt` dosyasında sabit:

```
general.tcl  checkers.tcl  synthesis.tcl  floorplan.tcl  cts.tcl
placement.tcl  routing.tcl  extraction.tcl  lvs.tcl
```

Sonra tasarımın kendi `config.tcl`'i okunur ve üzerine yazar. Bir
parametrenin nihai değerinden emin olmak isterseniz gidilecek yer yine
`runs/<tag>/config.tcl` (Bölüm 98.5).

## 97.3 Makefile hedefleri ✔

`Makefile`, etiket `2022.06.11_01.51.35`:

| Hedef | Ne yapar |
|---|---|
| `make` / `make all` | `get-openlane` + `pdk` |
| `make pull-openlane` | Hazır Docker imajını çeker |
| `make get-openlane` | İmajı çeker ve sürüm uyumunu kontrol eder |
| `make pdk` | Sabitlenmiş commit'lerden PDK'yı kurar |
| `make mount` | Docker konteynerine interaktif girer |
| `make test` | Küçük bir tasarım üzerinde uçtan uca akış çalıştırır |
| `make quick_run` | Aynı tasarımı etiketsiz çalıştırır |
| `make clean_runs` / `veryclean` | Çalışma çıktılarını siler |

Kurulumun Docker üzerinden yapıldığı buradan kesin: `Makefile` içindeki
tüm çalıştırma hedefleri `$(ENV_COMMAND)` üzerinden geçiyor ve
`DOCKER_OPTIONS` değişkenini kullanıyor. Yerel (Docker'sız) kurulum bu
sürümde desteklenen yol değil.

Makefile'da ayrıca Linux'ta GUI'nin çalışması için gereken ayarlar da hazır
geliyor — `DISPLAY` ve `/tmp/.X11-unix` konteynere bağlanıyor. Bu, Ders
13'te KLayout'un ve ara derslerde OpenROAD GUI'sinin konteyner içinden
açılabilmesini sağlayan şey.

## 97.4 PDK kurulumu ✔

```makefile
SKYWATER_COMMIT ?= $(shell $(PYTHON_BIN) ./dependencies/tool.py sky130 -f commit)
OPEN_PDKS_COMMIT ?= $(shell $(PYTHON_BIN) ./dependencies/tool.py open_pdks -f commit)
```

`make pdk` bu iki commit'i `tool_metadata.yml`'den okuyup kurar. Yani PDK
sürümü kullanıcı seçimi değil, **OpenLane sürümünün bir fonksiyonu**.
OpenLane'i güncellediğinizde PDK de değişebilir. İlerideki derslerde aynı
tasarımın farklı zamanlarda farklı sayısal sonuç vermesi durumunda ilk
bakılacak yer burası.

## 97.5 `make test` gerçekte ne yapar ✔

```makefile
test:
	cd $(OPENLANE_DIR) && \
		$(ENV_COMMAND) sh -c "./flow.tcl -design $(TEST_DESIGN) -tag openlane_test -overwrite"
	@[ -f $(OPENLANE_DIR)/designs/$(TEST_DESIGN)/runs/openlane_test/results/signoff/$(TEST_DESIGN).gds ] && \
		echo "Basic test passed" || \
		echo "Basic test failed"
```

Üç şey açığa çıkıyor:

1. **Test tasarımı `spm`.** `Makefile` içinde `TEST_DESIGN ?= spm`.
   `spm` = serial-parallel multiplier, OpenLane'in kendi örnek
   tasarımlarından biri. Yapılandırması küçük ve sade:

   ```json
   {
     "DESIGN_NAME"    : "spm",
     "VERILOG_FILES"  : "./designs/spm/src/spm.v",
     "CLOCK_PERIOD"   : 10.000,
     "CLOCK_PORT"     : "clk",
     "CLOCK_NET"      : "clk",
     "SYNTH_MAX_FANOUT" : 6,
     "FP_CORE_UTIL"   : 65,
     "PL_TARGET_DENSITY" : 0.70
   }
   ```
   (`designs/spm/config.json`)

2. **Çalışma etiketi `openlane_test`.** `-tag` parametresi çalışma
   dizininin adını belirler; verilmezse tarih-saat damgası kullanılır.

3. **Başarı ölçütü tek bir dosyanın varlığı:**
   `runs/openlane_test/results/signoff/spm.gds`. Bu yolun tam olarak bu
   olması Bölüm 98.4'teki tutarsızlığı çözen kanıt.

> **Ders 1'deki "örnek proje" büyük ihtimalle `spm`** ◐
> Video başlığı "Örnek Proje Derlenmesi" diyor ve Gemini özeti tasarımın
> adının okunamadığını belirtiyor. OpenLane'in kurulum sonrası önerdiği
> tek doğrulama adımı `make test` ve o da `spm` çalıştırıyor. Kesin
> demiyorum, ama videoda `runs/` altında `openlane_test` adlı bir klasör
> görülüyorsa tasarım `spm`'dir. Videoyu tekrar açma imkânın olursa bu
> tek satırlık teyit kitaptaki bir ○'yu ✔'e çevirir.

---
