# Bölüm 38 — Clock Domain Crossing

## 38.1 CDC kısıtları

**Video:** https://www.youtube.com/watch?v=PuddicUhxRo
**Dosya:** kod `ders38`'de
**Ekran:** Vivado GUI + XDC + timing raporu
⚠ Bu dersin konusu doğrudan sentez — kodu simüle edebilirsin, dersin kendisini yapamazsın

### Durum

Ders 38'de farklı hızlarda çalışan iki saat alanı (100 MHz ve 133 MHz) arasında veri aktarılıyor. Devre doğru tasarlanmış ama Vivado bu iki saati senkron sanıp aralarındaki yolları analiz ediyor ve **timing violation** veriyor. Bu ders o hatayı Vivado'ya doğru bilgiyi vererek ortadan kaldırıyor.

İki yöntem gösteriliyor:

**`set_false_path`** — "Bu yollardaki analizi tamamen yok say." Hata kalkar. Hocanın çekincesi: yolu tümüyle görünmez kıldığı için ileride oluşabilecek gecikmeleri de saklar.

**`set_max_delay -datapath_only`** — Tercih edileni. "Bu yolları normal hesaplama, benim verdiğim maksimum gecikmeye göre analiz et." Parametre olarak genelde **hedef saatin periyodu** girilir: 133 MHz'e giderken 7.5 ns, 100 MHz'e giderken 10 ns. `-datapath_only` seçeneği "sadece veri yolunu bak, saat gecikmelerini yoksay" demek.

### Dersin en önemli cümlesi

Kısıt girmek, **devrenin doğru çalışacağını garanti etmez.** Sadece aracın şikâyet etmesini durdurur ve ona nasıl analiz yapacağını söyler.

CDC devresinin gerçekten veri kaybetmeden çalıştığını anlamak ayrı bir iş — verification. Bunun için Siemens, Aldec veya Cadence'in özel araçları kullanılır.

Bu ayrım senin açından ilginç: **kısıt tarafını hiç yapamıyorsun ama verification tarafının basit hali elinde.** `ders37/tb_cdc_flag.vhd` ve `ders38/tb_cdc_flag.vhd` hazır testbench'ler. CDC devresinin veri kaybedip kaybetmediğini simülasyonda görebilirsin — dersin araçla ilgili yarısını kaçırıp, mantıkla ilgili yarısını yapabilirsin.

### Senkronizatör

Bu bölümün asıl kodu Ders 32'de (`ders32/synchronizer.vhd`) ve GHDL'de sorunsuz derleniyor. Küçük ama çok kullanılan bir modül:

```vhdl
signal sync_ff : std_logic_vector (c_ff_number-1 downto 0) := (others => '0');
attribute ASYNC_REG : string;
attribute ASYNC_REG of sync_ff : signal is "TRUE";

begin

process (clk) begin
if (rising_edge(clk)) then
    sync_ff <= sync_ff(sync_ff'left-1 downto 0) & data_i;
end if;
end process;

data_o <= sync_ff(sync_ff'left);
```

Peş peşe üç flip-flop. Asenkron gelen sinyal birinciye girdiğinde metastability'ye düşebilir, ama bir çevrim sonra genelde toparlar; ikinci ve üçüncü flip-flop bu kararsızlığın dışarı sızma olasılığını üstel olarak düşürür. Ders 30'daki metastability probleminin standart çözümü bu.

`attribute ASYNC_REG` satırı sentez aracına "bu flip-flop'lar senkronizatör, bunları birbirinden ayırma, yan yana yerleştir" diyor. GHDL bunu yok sayar (sentez yapmadığı için zararsız), Vivado ciddiye alır.

`sync_ff'left` yazımına dikkat: vektörün en soldaki indisini veriyor. `c_ff_number` değişse de kod bozulmuyor. Ders 6'daki `(others => '0')` ile aynı felsefe — genişlikten bağımsız yaz.

---
