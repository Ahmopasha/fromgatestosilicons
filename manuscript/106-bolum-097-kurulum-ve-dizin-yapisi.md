# Bölüm 97 — Kurulum ve dizin yapısı

Ders 1'de hoca kurulumu Caravel şablonu üzerinden, kayıt sırasında yapıyor ○:
GitHub'da `caravel_user_project` şablonundan yeni bir depo açıyor, `make
setup` ile OpenLane'i ve PDK'yi kuruyor, sonra şablonla gelen örnek projeyi
derliyor. Yolda Docker yetkisi ve eksik Python paketleri yüzünden çıkan
hataları tek tek çözüyor; kurulumun bile başlı başına bir iş olduğunu, bunun
için saatler harcamak gerekebileceğini söylüyor. Ders 3 ("Teknofest Çip
Tasarım Yarışması için Openlane Kurulumu ve İncelemesi") ise OpenLane
deposunun kendisini kuruyor ve dizinlerini tanıtıyor. Bu bölüm ikinci yolu
izliyor; Caravel şablonu Bölüm 112'dedir. Depo
alıntıları, Ders 3'ün yayın günüyle (14 Temmuz 2022) aynı tarihli
`2022.07.14_01.36.48` etiketindendir; Makefile hedefleri, PDK
değişkenleri ve `TEST_DESIGN` satırı `2022.06.11_01.51.35` etiketinde de
aynıdır.

> **Başlıktaki isim değişikliği** ○
> Ders 3'ten itibaren bazı videolar "YONGA (ÇİP) TASARIMI" adıyla
> yayınlanıyor. Hoca bunu TOBB ETÜ'den Oğuz Ergin'in tavsiyesine
> bağlıyor: "çip" yerine Türkçesi olan "yonga". Kitapta seri adı
> playlist'teki haliyle "Çip Tasarımı" olarak kalıyor, ama video
> ararken bu iki başlığın da kullanıldığını bilmek gerekiyor.

## 97.1 Deponun dizinleri ✔

Ders 3'te hoca üç dizini tanıtıyor: `designs/`, `pdks/`, `configuration/`.
`pdks/` için, PDK'nin buraya kurulum sırasında yüklendiğini söylüyor;
gerçekten de üçünden yalnızca ikisi depoda hazır bulunur.

`2022.07.14_01.36.48` etiketine geçildikten sonra deponun kök dizinindeki
başlıca dosya ve dizinler:

```
Makefile  flow.tcl  env.py  run_designs.py
configuration/  designs/  scripts/  dependencies/  docker/  docs/
tests/  regression_results/  .github/
```

| Dizin | Depoda var mı | İçeriği |
|---|---|---|
| `designs/` | ✔ evet | Tasarımlar. Hazır örnekler (`spm`, `picorv32a`…) burada durur; kullanıcı tasarımları da buraya konur. |
| `configuration/` | ✔ evet | OpenLane'in **varsayılan** değerleri. Bölüm 97.2'de. |
| `scripts/` | ✔ evet | Akışı yürüten Tcl/Python script'leri. Sonraki bölümlerde sık sık alıntılanır. |
| `dependencies/` | ✔ evet | Araç ve PDK commit sabitleri (Bölüm 94.2). |
| `pdks/` | ✘ **hayır** | Klonda yoktur. `make pdk` tarafından oluşturulur. |

`pdks/` dizini `Makefile`'da şöyle tanımlı:

```makefile
export PDK_ROOT ?= ./pdks
```

Yani varsayılan konum depo içinde `./pdks`, ama **`PDK_ROOT` ortam
değişkeniyle başka yere alınabilir.** PDK birkaç gigabayt yer tutar.
Aynı PDK commit'ini bekleyen OpenLane kopyaları ortak bir `PDK_ROOT`
kullanabilir; bu, disk ve zaman kazandırır. Farklı OpenLane sürümleri
farklı PDK commit'leri bekleyebileceği için (Bölüm 97.4) ortak dizin
yalnızca aynı commit'leri kullanan kopyalar için güvenlidir.

Makefile yolu için GNU Make, Python 3.6+ (pip ve virtualenv ile),
Git 2.35+ ve çalışır durumda Docker 19.03.12+ önceden kurulu olmalıdır;
README, Ubuntu ve macOS için kurulum komutları verir.
Kurulum sırası özet olarak:
`git clone https://github.com/The-OpenROAD-Project/OpenLane` →
`cd OpenLane` → `git checkout 2022.07.14_01.36.48` → `make` (yani
`make get-openlane` + `make pdk`) → `make test`. Ayrıntısı Bölüm 97.3–97.5'te.
Dizin yapısı ve varsayılanlar sürüme bağlıdır; güncel dalda PDK kurulumu
ve varsayılan konumlar farklı olabilir. Bu sıra, etiketin Makefile'ından
ve kurulum belgesinden derlenmiştir. Kitap için bu komutların kendisi
çalıştırılmadı, çünkü kullanılan bulut makinesinde Docker yoktur; komutların
indirdiği Docker imajı ve PDK elle indirilip aynı araçlar çalıştırıldı
(Bölüm 97.6). İkisi de Aralık 2026'da hâlâ indirilebiliyordu ✔.

## 97.2 `configuration/` — varsayılanların yaşadığı yer ✔

Bu dizine sonraki bölümlerde sık sık başvurulur. Tasarım
yapılandırmasında verilmeyen genel akış değişkenlerinin varsayılanları
buradadır. PDK'ye ve standart hücre kütüphanesine özgü değerler PDK'nin
kendi yapılandırma dosyalarından gelir; `DESIGN_NAME` gibi bazı
değişkenlerin ise varsayılanı yoktur.

Etiket `2022.07.14_01.36.48`:

| Dosya | Varsayılan atama sayısı |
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

Toplam 171 varsayılan atama, 170 ayrı değişken; sayı sürüme göre
değişir. Hocanın deposundaki `config.tcl` (Yöntem ve Kaynaklar bölümü)
47 ayrı değişken atar; bunların 24'ü bu etiketin varsayılan listesinde
yer alır. Kalanlar (`DESIGN_NAME`, `VERILOG_FILES`, `CLOCK_PORT`,
`DIE_AREA` gibi) bu listede bulunmaz. Dosya depoya 2 Ocak 2024'te
eklenmiştir ve sonraki OpenLane sürümleriyle kullanılmak üzere
yazılmıştır; karşılaştırma bu nedenle yalnızca yaklaşık bir fikir verir:
bir tasarım dosyası genel varsayılanların küçük bir bölümünü değiştirir.

Okuma sırası `configuration/load_order.txt` dosyasında sabit:

```
general.tcl  checkers.tcl  synthesis.tcl  floorplan.tcl  cts.tcl
placement.tcl  routing.tcl  extraction.tcl  lvs.tcl
```

PDK'nin ve standart hücre kütüphanesinin yapılandırması ayrı bir kaynak
olarak yüklenir. Tasarımın kendi yapılandırma dosyası (`config.tcl` ya da
`config.json`) hem genel varsayılanların hem bu değerlerin üzerine yazar.
Bir parametrenin nihai değeri için bakılacak yer, akışın ürettiği
birleşik dosyadır: `designs/<tasarım>/runs/<tag>/config.tcl` (Bölüm 98.5).

## 97.3 Makefile hedefleri ✔

`Makefile`, etiket `2022.07.14_01.36.48`:

| Hedef | Ne yapar |
|---|---|
| `make` / `make all` | `get-openlane` + `pdk` |
| `make pull-openlane` | Hazır Docker imajını çeker |
| `make get-openlane` | Hazır imajı çekmeyi dener; çekilemezse imajı yerelde derler |
| `make pdk` | Volare ile sabitlenmiş sürümdeki PDK'yi indirip etkinleştirir (Bölüm 97.4) |
| `make mount` | Docker konteynerine interaktif girer |
| `make test` | Küçük bir tasarım üzerinde uçtan uca akış çalıştırır |
| `make quick_run` | Aynı örnek tasarımı `-tag` vermeden çalıştırır; çalışma dizini tarih-saat damgasıyla adlandırılır (Bölüm 97.5) |
| `make clean_runs` | `designs/*/runs`, `tests/*/runs` ve `_build/it_tc_logs` dizinlerini siler |
| `make veryclean` | `git clean -fdX` çalıştırır: `.gitignore`'da listelenen izlenmeyen her şeyi, depo içindeki `./pdks` dahil, siler |

Akışı çalıştıran hedefler (`test`, `quick_run`) komutlarını
`$(ENV_COMMAND)` ile çalıştırır. Bu değişken, verilen komutu OpenLane
Docker konteyneri içinde çalıştıran `docker run` komutunu tutar ve
`DOCKER_OPTIONS` değişkenini içerir. `make mount` da aynı imajdan
etkileşimli bir konteyner açar. Docker'sız yerel kurulum ise ayrı bir belgede
(`docs/source/local_installs.md`; `python3 ./env.py local-install`)
anlatılan bir seçenektir.

Makefile'da Linux'ta GUI'nin çalışması için gereken ayarlar da hazır
geliyor. `DISPLAY` ortam değişkeni konteynere aktarılır, `/tmp/.X11-unix`
dizini de bağlanır. Bu ayarlar, ana makinede bir X sunucusu çalışıyor ve
konteynere erişim izni veriliyorsa KLayout'un (Bölüm 109) ve OpenROAD
GUI'sinin (Bölüm 105) konteyner içinden açılmasına olanak tanır.

## 97.4 PDK kurulumu ✔

`Makefile`, PDK kaynaklarının (SkyWater PDK ve open_pdks) sabitlenmiş
commit'lerini `dependencies/tool.py` yardımcı betiğiyle
`dependencies/tool_metadata.yml` dosyasından okuyan iki değişken
tanımlar; `make pdk` bunları doğrudan kullanmaz.

`Makefile`, etiket `2022.07.14_01.36.48`:

```makefile
SKYWATER_COMMIT ?= $(shell $(PYTHON_BIN) ./dependencies/tool.py sky130 -f commit)
OPEN_PDKS_COMMIT ?= $(shell $(PYTHON_BIN) ./dependencies/tool.py open_pdks -f commit)
```

`make pdk`, önceden derlenmiş PDK sürümlerini indirip etkinleştiren Volare
aracıyla `dependencies/tool_metadata.yml` dosyasındaki open_pdks
commit'ine karşılık gelen hazır PDK'yi indirir; yukarıdaki iki değişken ise PDK'yi
kaynaktan derleyen hedeflerde kullanılır. Yani PDK sürümünü **varsayılan
olarak OpenLane sürümü belirler**. OpenLane güncellendiğinde PDK de
değişebilir. Aynı tasarım farklı zamanlarda farklı sayısal sonuç
veriyorsa OpenLane sürümü, ona bağlı araç sürümleri ve PDK commit'i
karşılaştırılmalıdır.

## 97.5 `make test` gerçekte ne yapar ✔

`Makefile`, etiket `2022.07.14_01.36.48`:

```makefile
test:
	cd $(OPENLANE_DIR) && \
		$(ENV_COMMAND) sh -c "./flow.tcl -design $(TEST_DESIGN) -tag openlane_test -overwrite"
	@[ -f $(OPENLANE_DIR)/designs/$(TEST_DESIGN)/runs/openlane_test/results/signoff/$(TEST_DESIGN).gds ] && \
		echo "Basic test passed" || \
		echo "Basic test failed"
```

Üç şey açığa çıkıyor:

1. **Varsayılan test tasarımı `spm`.** Aynı etikette `Makefile` içinde
   `TEST_DESIGN ?= spm`. `?=` ataması yalnızca varsayılanı belirler;
   `make test TEST_DESIGN=<ad>` ile başka bir tasarım verilebilir.
   `spm` = serial-parallel multiplier, OpenLane'in
   kendi örnek tasarımlarından biri. Aynı etiketteki yapılandırması küçük
   ve sade (`designs/spm/config.json`; öteki hücre kitaplıklarının blokları
   çıkarılarak kısaltıldı):

   ```json
   {
       "DESIGN_NAME": "spm",
       "VERILOG_FILES": "dir::src/*.v",
       "CLOCK_PERIOD": 10,
       "CLOCK_PORT": "clk",
       "CLOCK_NET": "ref::$CLOCK_PORT",
       "FP_PDN_AUTO_ADJUST": 0,
       "FP_PDN_VOFFSET": 7,
       "FP_PDN_HOFFSET": 7,
       "FP_PIN_ORDER_CFG": "dir::pin_order.cfg",
       "pdk::sky130A": {
           "scl::sky130_fd_sc_hd": {
               "CLOCK_PERIOD": 10,
               "SYNTH_MAX_FANOUT": 5,
               "FP_CORE_UTIL": 45
           }
       }
   }
   ```
   `dir::` tasarım klasörünü, `ref::` başka bir değişkenin değerini gösterir;
   `pdk::` ve `scl::` blokları yalnızca o PDK ve hücre kitaplığı seçiliyken
   geçerlidir. `CLOCK_PERIOD` nanosaniye cinsindendir, yani saat periyodu
   10 ns'dir.

2. **Çalışma etiketi `openlane_test`.** `-tag` parametresi çalışma
   dizininin adını belirler; verilmezse tarih-saat damgası kullanılır.
   `-overwrite` ise aynı etiketli önceki bir çalışma varsa onun üzerine
   yazar: eski `config.tcl` silinir ve çalışma baştan başlar (Bölüm 98.5);
   eski günlükler dizinde kalabilir.

3. **Son denetim tek bir dosyanın varlığıdır:**
   `designs/spm/runs/openlane_test/results/signoff/spm.gds`. Akış hatasız
   biterse bu dosyaya bakılıp "Basic test passed" ya da "Basic test failed" yazılır;
   "failed" durumunda `make` yine sıfır çıkış koduyla biter. Akış hata
   koduyla sonlanırsa `make` bu denetime geçmeden durur. Makefile son GDS
   dosyasını bu sürümde `results/signoff/` altında arar; sonuç dizinleri
   Bölüm 98.4'te ele alınıyor.

> **Ders 1'deki "örnek proje" `spm` değil** ○
> Videonun başlığındaki "Örnek Proje", Caravel şablonuyla gelen
> `user_proj_example` tasarımıdır; hoca onu basit bir sayaç diye tanıtıyor.
> `make test`'in çalıştırdığı `spm` ise Ders 3'te geçiyor: test başarılı
> biterse OpenLane'in düzgün kurulduğu anlaşılır.

## 97.6 Kitap için çalıştırılan akışlar ✔

Bu kısımda "kitap için çalıştırıldı" denen her yerde bu bölümdeki kurulum
kullanılmıştır. Kitabın ilk sürümlerinde OpenLane'in kendisi değil, yalnızca
Yosys ve Verilator çalıştırılmıştı; yerleştirme, saat ağacı, yönlendirme ve
sign-off sayıları videodan aktarılıyordu. Aralık 2026'da akışın tamamı
çalıştırıldı ve sayılar buna göre düzeltildi.

**Yöntem.** Çalışma, Docker kurulu olmayan bir bulut makinesinde yapıldı
(4 çekirdek, 15 GB bellek). OpenLane'in Docker imajları Docker Hub'dan
(`efabless/openlane`) indirilip bir klasöre açıldı ve araçlar bu klasörün
içinden (`chroot` ile) çalıştırıldı. PDK, `make pdk`'nin de kullandığı hazır
Volare paketlerinden geldi. Yani araçlar, sürümler ve PDK, `make` ile
kurulanın aynısıdır; yalnızca onları çalıştıran kabuk Docker değildir.

| OpenLane | Yosys | open_pdks | Neden seçildi |
|---|---|---|---|
| `2022.07.14_01.36.48` | 0.12+45 | `41c0908` | Ders 3'ün yayın günü; Bölüm 97 ve 99'daki alıntılar |
| `2023.09.21` | 0.30+48 | `dd7771c` | Linter'ın bulunduğu sürüm; Bölüm 101–108'deki alıntılar |
| `2024.01.12` | 0.34 | `cd1748b` | Bölüm 108–109'daki alıntılar |

**Sınama tasarımı.** `make test`'in çalıştırdığı komut (`flow.tcl -design spm
-tag openlane_test -overwrite` ile aynı tasarım ve ayarlar) ilk iki sürümde
denendi ✔: `2022.07.14_01.36.48` 62 saniyede, `2023.09.21` 81 saniyede
`Flow complete.` iletisiyle bitti; ikisinde de `results/signoff/spm.gds`
oluştu, DRC ihlali 0, LVS temizdi.

**I2C tasarımı.** Hocanın `mbaykenar/openlane-designs` deposundaki
`i2c_master_top` tasarımı ve `config.tcl` dosyası kullanıldı. Kitapta iki ana
çalıştırmaya adıyla değinilir:

- **A çalıştırması:** hocanın dosyası olduğu gibi (`FP_SIZING absolute`,
  300 × 300 µm die).
- **B çalıştırması:** aynı dosya, yalnızca `FP_SIZING` değeri `relative`
  (yani `FP_CORE_UTIL` 45'ten hesaplanan die).

İkisinde de `QUIT_ON_LINTER_ERRORS` 0 yapıldı; aksi halde `2023.09.21`
sürümü hocanın dosyasıyla linter adımında duruyor (Bölüm 101.7).

| `2023.09.21` | A çalıştırması | B çalıştırması |
|---|---|---|
| Sentez: hücre / alan | 739 / 9.298 µm² | 739 / 9.298 µm² |
| Die | 300 × 300 µm | 154,78 × 165,50 µm |
| Çekirdek | 288,88 × 277,44 µm | 143,52 × 141,44 µm |
| Strap aralığı (`FP_PDN_VPITCH`) | 153,6 µm | 35,875 µm |
| CTS: flip-flop / eklenen tampon | 154 / 17 | 154 / 17 |
| Yönlendirme ihlalleri (tur tur) | 843 → 349 → 307 → 23 → 0 | 755 → 382 → 305 → 102 → 27 → 17 → 4 → 0 |
| Toplam kablo / via | 27.600 µm / 6.666 | 24.884 µm / 6.723 |
| En kötü setup payı (yavaş köşe, max) | 4,82 ns | 4,71 ns |
| En kötü hold payı (hızlı köşe) | 0,28 ns | 0,28 ns |
| DRC / XOR / LVS | 0 / 0 / temiz | 0 / 0 / temiz |
| Anten kuralını aşan pin | 2 | 0 |
| Süre | 3 dk 36 sn | 4 dk 11 sn |

`2024.01.12` ile aynı iki ayar da GDSII'ye kadar gitti. Öteki denemeler (die
boyutunu küçültmek, doluluğu artırmak, sentez stratejilerini taramak,
`counter` ve `picorv32`) ilgili bölümlerde anlatılır.

**Yinelenebilirlik.** Betikler kitabın deposunda `dogrulama/kisim-5/`, alınan
çıktılar `dogrulama/ciktilar/kisim-5/` altındadır. B çalıştırması ikinci kez
yapıldığında (yalnızca IR düşümü raporu açılarak) tablodaki sayıların hepsi
aynı çıktı.

**Yapılmayanlar.** `make` hedeflerinin kendisi (Docker gerektirir)
çalıştırılmadı; Caravel'e yerleştirme, onların çağırdığı araçlarla yapıldı
(Bölüm 112.8). Hiçbir tasarım üretime gönderilmedi ve hiçbir yonga
ölçülmedi. Bu kısımdaki sayılar araçların
raporlarıdır, silikon ölçümü değildir.
