# Bölüm 73 — Kapanış: Bu Kısım Ne Kapsadı, Ne Kapsamadı

Kısım III; yirmi altı video, on dört ders notu PDF'si ve bir GitHub deposundan yola çıkan otuz iki bölümden (42–73) oluşuyor.
Bu son bölüm, o kısmın sınırlarını kaydediyor.

## 73.1 Bu kısmın izlediği yol

Kısım III'ün izlediği yol:

| Bölümler | Konu | Dayanak |
|----------|------|---------|
| 42–47 | Sistem, sayı sistemleri, başarım | Slayt + video |
| 48–52 | Geliştirme ortamı, Verilog, zaman analizi | Slayt + video + depodaki kod |
| 53–56 | Aritmetik devreler ve sayı gösterimleri | Slayt + video + depodaki kod |
| 57–62 | RISC-V ISA, assembly ve vize soruları | Slayt + video + depodaki kod |
| 63–67 | İşlemci mikromimarisi | Slayt + video + kitap için yazılan ve çalıştırılan Verilog + hesap; 67.7'de resmî `riscv-tests` |
| 68–71 | Bellek hiyerarşisi ve önbellek | Slayt + video + hesap; Bölüm 69.2'nin döngüleri ve 71.5'teki önbellek çalıştırıldı |
| 72–73 | Mikrodenetleyiciler, SoC ve kapanış | Slayt + video (Bölüm 72); Bölüm 73 bu kısmın özetidir |

Bölüm 48–62'de deponun `verilog/` ve `assembly/` (vize çözümleri `assembly/midterm/`) klasörlerindeki kod kullanıldı; Bölüm 63–71'in konuları için dersin deposunda kod yoktur.

## 73.2 Doğrulama özeti

Depodaki her Verilog ve assembly dosyasının durumu Yöntem ve Kaynaklar 0.7'deki tablodadır: `register.v` ve `lw_sw.asm` özgün hâlleriyle derlenmez, `fpu.v` depoda bulunmayan bir IP çekirdeğini çağırır; diğerleri derlenir.
Bölümlerde programlar ve modüller için verilen değerler çalıştırılarak alınmıştır: Verilog kodu Icarus Verilog 12.0 ve Yosys 0.33 ile, assembly programları GNU assembler (binutils 2.42) ve Ek G.2'deki yorumlayıcıyla, sayısal hesaplar da bir Python betiğiyle yeniden yapılmıştır. Sınamalar, bütün girişlerin denendiği ya da denkliğin kanıtlandığı belirtilmedikçe, denenen girişlerle sınırlıdır. Betikler ve çıktıları kitabın GitHub deposunda `dogrulama/kisim-3` ve `dogrulama/ciktilar/kisim-3` klasörlerindedir.

### Bulunan hatalar

Kaynak materyalde saptanan ve bu kısımda düzeltmesi verilen hatalar:

| Nerede | Hata | Bölüm |
|--------|------|-------|
| `week4/register.v` | Port `rstn`, kod `rst` — derlenmiyor | 50.4 |
| `lecture08` s.11 ve `week8/lw_sw.asm` | `sw x9,48,(x22)` fazladan virgül (slayttan depoya geçmiş) | 59.5 |
| `week8/procedure.asm` | Başlık yorumu programın 5'ten 10'a kadar sayıları topladığını söylüyor (45); kod 5'i on kez toplayıp 50 veriyor | 61.4 |
| `week8/procedure.asm` | `s0` ilk değer verilmeden kullanılıyor; yerine sabit sıfır olan `x0` yazılmalıydı (yukarıdaki 50 sonucu `s0`'ın başlangıçta 0 olmasına bağlıdır) | 61.4 |
| `lecture01` s.43, `lecture06` s.6 | "Double Precision : 32-bit" — 64 olmalı | 43.5 |
| `lecture06` s.18 | Quad precision bias 16.363 — 16.383 olmalı | 56.2 |
| `lecture08` s.12 | `slri` — `srli` olmalı (depoda düzeltilmiş) | 59.5 |
| `lecture04` s.12 (Mealy) | Durum diyagramı ile kod uyuşmuyor | 51.3 |
| `lecture11` s.12 | Dallanma hedefi `PC + immediate` diye verilmiş; PC bu sırada 4 artırılmış olduğundan hedef 4 bayt kayar | 65.3 |
| `lecture12` s.23 | Statik tahminde "not taken" genel olarak daha isabetli denmiş; koşullu dallanmaların genelinde "taken" daha isabetli | 67.4 |
| `lecture13` s.16 | Bellek erişim dizisinin son iki erişiminde hit/miss etiketleri yer değiştirmiş | 70.3 |
| `lecture06` s.9 ve 11 | Filtre hedefleri 1 dB dalgalanma ve 60 dB bastırma; üretilen filtre 1,73 dB ve 55 dB veriyor | 55.4 |
| Vize çözüm anahtarı | Bir dizgi hatası ve erken kesilmiş bir ara değer (sonuçlar doğru) | 62.4 |

Bulguların gerekçeleri ilgili bölümlerdedir.

## 73.3 Kapsam dışı kalanlar

Bu kısmın kapsamadığı konular ve anlatımın sınırları:

**Dönem içinde programdan düşenler.** Yöntem ve Kaynaklar bölümünde belgelendiği gibi, ders programı (syllabus) dönem içinde iki kez değişti ve **superscalar (çevrim başına birden çok buyruk başlatma), out-of-order execution (sıra dışı yürütme) ve multi-core (çok çekirdek)** konularının bulunduğu hafta programdan düştü.
Aynı haftanın konularından branch prediction ayrıca işlendi (Bölüm 67.4); superscalar, out-of-order execution ve multi-core işlenmedi.

**Dersin kapsam dışı bıraktıkları.** İşletim sistemi, kesme (interrupt), ayrıcalık seviyeleri ve sanal belleğin gerçeklenmesi.
Ders bunlara girmez; tasarlanan işlemci işletim sistemi olmadan (bare-metal) çalışır (Bölüm 63.7).

**Kitabın sonraki kısımlarında olanlar.** G/Ç birimleri, AXI ve işlemciyle programlanabilir mantığın birlikte kullanımı Kısım IV'te, çip üretimi Kısım V'te ele alınır.

**Depoda karşılığı olmayanlar.** İşlemci tasarımının (Bölüm 63–67) ve
bellek sisteminin (Bölüm 68–71) Verilog gerçeklenmesi.
İkisi de kitap için yazıldı ve simülasyonda sınandı: üç işlemci yedi buyrukla
(Bölüm 63–67), boru hatlı işlemcinin genişletilmiş hâli tam RV32I ile (Bölüm
67.7), önbellek on ayrı ayarla (Bölüm 71.5).
Kartta çalıştırılmadılar.

**Doğrulanamayanlar.** Vivado sentez ve zamanlama raporları
(Bölüm 53.3, 54.3, 56.4; ilk ikisi açık kaynak akışla ayrıca ölçüldü), filtrelerin kaynak tablosu (Bölüm 55.4) ve
`fp_addsub` IP çekirdeğinin iç davranışı (Bölüm 56.5). Raporlar ve tahminler slayttan alındı ve öyle işaretlendi; Yosys ile yapılan denemeler farklı bir araca ait olduğundan bu raporların yerini tutmaz. `fp_addsub` IP çekirdeği depoda bulunmadığı için iç davranışı sınanamadı; Ek G'deki `fp_addsub_model.v` onun yerine yazılmış bir modeldir, çekirdeğin kendisi değildir.

**%30 ağırlıklı proje.** Bölüm 42.1'de belirtildiği gibi dersin
değerlendirmesinin en büyük kalemi proje, ama ne slaytlarda ne
depoda tanımı var.

## 73.4 Bu kısmın kendi ekledikleri

Slaytlarda ve videolarda bulunmayan, bu kısım için hazırlanan başlıca katkılar:

- Deponun Verilog ve assembly kodunun dosya dosya incelenmesi (Yöntem ve Kaynaklar 0.7) ve yukarıdaki hata listesi
- `add_sub.v`'de çıkarma sırasında `cout`'un anlamının gerçeklenmeye göre değiştiğinin saptanması: `cout = 1`, elle kurulan iki gövdede (`cla32` ve ripple-carry) "ödünç yok", davranışsal gövdede "ödünç var" demektir (Bölüm 53.4)
- DA filtresinin doğrudan-form filtreyle aynı çıktıyı vermesinin neden beklendiğinin açıklanması ve denenen girişlerle karşılaştırılması (Bölüm 55.4)
- Dört bitlik taşma için 256 giriş çiftinin tam taranması ve
  elde/taşma çapraz tablosu (Bölüm 44.3)
- Slayttaki sözde-buyrukların RV32I'daki açılımlarının tek tek verilmesi ve makine koduyla denetlenmesi (Bölüm 60.3)
- `cla32` ve `ripple_carry_adder` modüllerinin `+` işlemiyle denkliğinin bütün girişler için kanıtlanması (Bölüm 53.2)
- DA ve doğrudan-form filtrenin tasarım hedeflerini tutturup tutturmadığının hesaplanması (Bölüm 55.4)
- Üç işlemcinin (tek çevrimli, çok çevrimli, boru hatlı) Verilog'a çevrilip rastgele programlarla sınanması (Bölüm 63–67)
- Tam RV32I işlemci ve ayarlanabilir önbellek; `riscv-tests` ile sınanmaları ve on önbellek ayarında CPI ölçümü (Bölüm 67.7 ve 71.5)
- 3. hafta ödevinin çözülmesi ve `rv32i`/`rv32imc` disassembly
  karşılaştırması (Yöntem ve Kaynaklar 0.6)
- Tek çevrimli, çok çevrimli ve boru hatlı mimarilerin, her birinde kullanılan gecikme değerleri belirtilerek karşılaştırılması (Bölüm 65.5, 66.2, 66.6, 67.6)
- Ek G'deki iki yardımcı kod: `fp_addsub_model.v` ve `rv32i.py`

## 73.5 Son söz

Bu kısmın izlediği çizgi tek bir cümlede toplanabilir: **komşu katmanlar birbirini şekillendirir.**

ISA kararları donanımı biçimlendirdi: 32 yazmaç olduğu için buyruktaki yazmaç numarası alanları (rs1, rs2, rd) ve yazmaç dosyasının adres girişleri 5 bit oldu (Bölüm 63.5).
Temel RV32I buyrukları 32 bit sabit uzunlukta olduğu için, dallanma ve atlamalar dışında PC her buyrukta 4 arttı (Bölüm 63.4).
Opcode ve yazmaç alanları (rs1, rs2, rd), bulundukları biçimlerde hep aynı bit konumunda olduğu için buyruk çözücü basitleşti (Bölüm 58.4).

Belleğin kısıtı da mikromimariye yansıdı: bellek yavaş olduğu için önbellek gerekti (Bölüm 68.1).

Yazılımın düzeni de donanımın davranışını değiştirdi.
Programlar çoğunlukla yerellik (locality) gösterdiği için önbellek işe yaradı (Bölüm 69.1).
Programcının döngüleri hangi sırayla yazdığı, aynı hesabın süresini kat kat değiştirebiliyor: Bölüm 69.2'de MIT 6.172 dersinden aktarılan ölçümde fark 6,5, kitap için yapılan ölçümde 2,4 kattır.
Bölüm 67.3'teki örnekte buyruk sırasını değiştirmek boru hattı bekleme sayısını sıfıra indirdi.

Kitabın başlığı da bu kısmın vardığı sonuç da Bölüm 42.2'deki katman yığınına dayanır.

*Bu bölüm, Bilgisayar Mimarisi Dersleri (Computer Architecture) serisine dayanan Kısım III'ün 42–72. bölümlerinin özetidir; derslerde doğrudan karşılığı yoktur.*
