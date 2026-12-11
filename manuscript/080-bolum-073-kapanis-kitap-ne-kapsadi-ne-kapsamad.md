# Bölüm 73 — Kapanış: Kitap Ne Kapsadı, Ne Kapsamadı

Yirmi altı video, on dört ders notu PDF'si ve bir GitHub deposu, otuz
iki bölüme dönüştü. Bu son bölüm, ortaya çıkanın sınırlarını
kaydediyor.

## 73.1 Kitabın izlediği yol

Kitap kapıdan başlayıp işlemciye çıktı:

| Kısım | Konu | Doğrulama düzeyi |
|-------|------|------------------|
| **I** (1-6) | Sistem, sayılar, başarım | Slayt + hesap |
| **II** (7-11) | Verilog, birleşik ve ardışıl devreler, zaman analizi | **Kod çalıştırıldı** |
| **III** (12-15) | Aritmetik devreler, sayı gösterimleri | **Kod çalıştırıldı** |
| **IV** (16-21) | RISC-V ISA ve assembly | **Kod çalıştırıldı** |
| **V** (22-26) | İşlemci mikromimarisi | Slayt + video |
| **VI** (27-30) | Bellek sistemi ve önbellek | Slayt + hesap |
| **VII** (31-32) | SoC, eğilimler, kapanış | Slayt + video |

Bölüm 48–52, III ve IV'te deponun `verilog/` ve `assembly/` klasörleri
kullanıldı; her modül derlendi, her program çalıştırıldı. Bölüm 63–67 ve
VI'da depoda kod yok, dolayısıyla doğrulama slayt ve video
karşılaştırmasıyla ve bağımsız hesapla sınırlı kaldı.

## 73.2 Doğrulama özeti

Kitap boyunca çalıştırılanlar:

| Ne | Nasıl | Sonuç |
|----|-------|-------|
| `week3` (9 dosya) | Icarus Verilog, tam giriş taraması | ✔ hepsi |
| `week4` (7 dosya) | Icarus Verilog | ✔ altısı, ✖ `register.v` |
| `week5` (CLA, çarpıcılar) | 20 000 rastgele vektör | ✔ hepsi |
| `week6` (FIR filtreler) | MATLAB testbench + karşılaştırma | ✔ PASSED |
| `week6/fpu.v` | Yerine-koyma modeliyle | ◐ kısmi |
| `week8` (8 dosya) | RV32I yorumlayıcısı | ✔ yedisi, ✖ `lw_sw.asm` |
| `midterm` (2 dosya) | RV32I yorumlayıcısı | ✔ ikisi |
| Vize çözüm anahtarı | Bağımsız yeniden hesap | ✔ bütün sonuçlar |
| Slayt hesapları | Bağımsız yeniden hesap | ✔ tümü |

### Bulunan hatalar

Kaynak materyalde saptanan ve kitapta düzeltmesi verilen hatalar:

| Nerede | Hata | Bölüm |
|--------|------|-------|
| `week4/register.v` | Port `rstn`, kod `rst` — derlenmiyor | 50.4 |
| `week8/lw_sw.asm` | `sw x9,48,(x22)` fazladan virgül | 59.5 |
| `week8/procedure.asm` | Başlık yorumu kodun yaptığı işi yanlış tarif ediyor (45 yerine 50) | 61.4 |
| `week8/procedure.asm` | `s0` ilklenmemiş, `x0` olmalıydı | 61.4 |
| `lecture01` s.43, `lecture06` s.6 | "Double Precision : 32-bit" — 64 olmalı | 43.5 |
| `lecture06` s.4 | Dönüşüm tablosunda "Elde" sütunu | 55.1 |
| `lecture06` s.18 | Quad precision bias 16363 — 16383 olmalı | 56.2 |
| `lecture08` s.11 | `sw x9,48,(x22)` (depoya da geçmiş) | 59.5 |
| `lecture08` s.12 | `slri` — `srli` olmalı (depoda düzeltilmiş) | 59.5 |
| `lecture12` s.12 (Mealy) | Durum diyagramı ile kod uyuşmuyor | 51.3 |
| `lecture13` s.16 | Erişim izinin son iki etiketi ters | 70.3 |
| Vize çözüm anahtarı | Üç dizgi hatası (sonuçlar doğru) | 62.1, 62.4 |

On iki bulgunun tamamı bağımsız olarak — derleyici, assembler,
simülatör ya da yeniden hesapla — doğrulandı.

## 73.3 Kapsam dışı kalanlar

Kitabın kapsamadığı, ama okurun bilmesi gereken konular:

**Dersin kendisinde olmayanlar.** Yöntem ve Kaynaklar bölümünde belgelendiği gibi,
syllabus dönem içinde iki kez değişti ve **superscalar, out-of-order
execution ve multi-core** konularının bulunduğu hafta programdan
düştü. Branch prediction kurtuldu (Bölüm 67.4), diğerleri işlenmedi.

**Dersin kapsam dışı bıraktıkları.** İşletim sistemi, kesme
(interrupt), ayrıcalık seviyeleri ve sanal bellek. Bölüm 63.5'te
hocanın koyduğu sınır: tasarım tamamen bare-metal.

**Depoda karşılığı olmayanlar.** İşlemci tasarımının (Bölüm 63–67) ve
bellek sisteminin (Bölüm 68–71) Verilog gerçeklenmesi. Bu bölümlerdeki
hiçbir iddia bu ortamda derlenip çalıştırılamadı.

**Doğrulanamayanlar.** Vivado sentez ve zamanlama raporları
(Bölüm 53.3, 54.3, 56.4), MATLAB kaynak tahminleri (Bölüm 55.4) ve
`fp_addsub` IP çekirdeğinin iç davranışı (Bölüm 56.5). Bunlar
slayttan alındı ve öyle işaretlendi.

**Videoda olup özetlerde eksik kalanlar.** Ders 10'un çarpıcı
bölümü ve Ders 16'nın prosedür bölümü, video özetlerinde
ayrıntılandırılmamıştı; ilgili bölümler (13 ve 20) büyük ölçüde
slaytlardan ve depodaki koddan kuruldu.

**%30 ağırlıklı proje.** Bölüm 42.1'de belirtildiği gibi dersin
değerlendirmesinin en büyük kalemi proje, ama ne slaytlarda ne
depoda tanımı var.

## 73.4 Kitabın kendi ekledikleri

Slaytlarda ve videolarda bulunmayan, bu kitapta üretilen başlıca
katkılar:

- Deponun bütün Verilog ve assembly kodunun derlenip çalıştırılması ve
  yukarıdaki hata listesi
- `add_sub.v`'nin üç konfigürasyonunda `cout` sözleşmesinin ters
  olduğunun saptanması (Bölüm 53.4)
- DA filtresinin doğrudan-form filtreyle bit-bit aynı çıktı verdiğinin
  gösterilmesi (Bölüm 55.4)
- Dört bitlik taşma için 256 giriş çiftinin tam taranması ve
  elde/taşma çapraz tablosu (Bölüm 44.3)
- Slayttaki bütün sözde-buyruk açılımlarının gerçek assembler'la
  üretilmesi (Bölüm 60.3)
- 3. hafta ödevinin çözülmesi ve `rv32i`/`rv32imc` disassembly
  karşılaştırması (Yöntem ve Kaynaklar bölümü)
- Tek çevrimli, çok çevrimli ve boru hatlı mimarilerin aynı gecikme
  değerleriyle karşılaştırılması (Bölüm 65.5, 66.2, 66.6)
- Ek G'daki iki yardımcı kod: `fp_addsub_model.v` ve `rv32i.py`

## 73.5 Son söz

Kitabın izlediği çizgi tek bir cümlede toplanabilir: **her katman bir
alttakinin kısıtlarıyla şekillenir.**

32 yazmaç olduğu için adres alanları 5 bit oldu (Bölüm 63.5).
Buyruklar sabit uzunlukta olduğu için PC her zaman 4 arttı
(Bölüm 63.4). Alanlar sabit konumda olduğu için buyruk çözücü
basitleşti (Bölüm 58.4). Bellek yavaş olduğu için önbellek gerekti
(Bölüm 68.1). Programlar yerel davrandığı için önbellek işe yaradı
(Bölüm 69.1).

Ve tersi de doğru: derleyici döngüyü nasıl yazdığına göre önbellek
isabet oranı yüzlerce kat değişti (Bölüm 69.2); buyruk sırasını
değiştirmek boru hattı bekleme sayısını sıfırladı (Bölüm 67.3).

Bölüm 42.2'deki katman yığını, kitabın hem başlığı hem sonucu.

---

**Bölüm 73 kaynak notu**

- Bu bölüm tamamen **bu kitabın kendi özetidir**; slaytlarda veya
  videolarda karşılığı yoktur.
- Hata listesindeki bütün maddeler ilgili bölümlerde ayrıntılı
  belgelenmiştir ve her biri bağımsız olarak doğrulanmıştır.
