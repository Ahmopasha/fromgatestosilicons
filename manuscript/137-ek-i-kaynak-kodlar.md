# Ek I — Kaynak Kodlar

## B.1 Bölüm 77 — anahtar/LED (yeniden kurulmuş)

> Bu dosyalar depodan gelmiyor; Ders 3 videosunun tarifinden yeniden
> kuruldu ve doğrulandı. Ayrıntı için Bölüm 77.1'deki kaynak uyarısı.

**`ders3_top.vhd`** — senkron sürüm

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ders3_top is
    Port ( clk      : in  STD_LOGIC;
           switch_i : in  STD_LOGIC_VECTOR (7 downto 0);
           led_o    : out STD_LOGIC_VECTOR (7 downto 0));
end ders3_top;

architecture Behavioral of ders3_top is
begin
    process (clk)
    begin
        if rising_edge(clk) then
            led_o <= switch_i;
        end if;
    end process;
end Behavioral;
```

**`ders3_comb.vhd`** — karşılaştırma için kombinasyonel sürüm

```vhdl
architecture Behavioral of ders3_comb is
begin
    led_o <= switch_i;
end Behavioral;
```

**`tb_ders3.vhd`** — iki sürümü yan yana çalıştıran testbench

```vhdl
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_ders3 is
end tb_ders3;

architecture sim of tb_ders3 is
    signal clk      : STD_LOGIC := '0';
    signal switch_i : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal led_sync : STD_LOGIC_VECTOR(7 downto 0);
    signal led_comb : STD_LOGIC_VECTOR(7 downto 0);
    constant TCLK   : time := 10 ns;   -- 100 MHz, ZedBoard PL osilatörü
begin
    uut_sync : entity work.ders3_top  port map (clk, switch_i, led_sync);
    uut_comb : entity work.ders3_comb port map (clk, switch_i, led_comb);

    clk <= not clk after TCLK/2;

    process
    begin
        wait for 2 ns;
        for i in 0 to 5 loop
            case i is
                when 0 => switch_i <= "00000001";
                when 1 => switch_i <= "10101010";
                when 2 => switch_i <= "11111111";
                when 3 => switch_i <= "00001111";
                when 4 => switch_i <= "01010101";
                when others => switch_i <= "00000000";
            end case;
            wait for 3 ns;
            report time'image(now) & "  " & to_string(switch_i)
                  & "  " & to_string(led_sync) & "   " & to_string(led_comb);
            wait for TCLK - 3 ns;
        end loop;
        wait;
    end process;
end sim;
```

Çalıştırma:

```bash
ghdl -a --std=08 ders3_top.vhd ders3_comb.vhd tb_ders3.vhd
ghdl -e --std=08 tb_ders3
ghdl -r --std=08 tb_ders3 --stop-time=100ns
```

## B.2 Bölüm 79 — AXI GPIO sürücüsünün masaüstünde çalıştırılması

> Amaç, Xilinx'in **gerçek** sürücüsünün hangi adrese ne yazdığını
> görmek. `xgpio.c` ve başlıkları Xilinx'in kendi deposundan alındı;
> yalnızca altlarındaki donanım erişimi bir diziye yönlendirildi.

**`xil_io.h`** — donanım yerine geçen sahte yazmaç bloğu

```c
#define MOCK_BASE 0x41200000u
extern u32 mock_regs[64];
extern u32 mock_switches;   /* anahtarların fiziksel konumu */
extern u32 mock_leds;       /* LED'lere ulaşan değer */
extern int trace_on;

static inline void Xil_Out32(UINTPTR addr, u32 val) {
    u32 off = (u32)(addr - MOCK_BASE);
    mock_regs[off/4] = val;
    if (off == 0x08) mock_leds = val;          /* GPIO2_DATA -> LED */
    if (trace_on) printf("  YAZ  0x%08lX (ofset 0x%02X) <- 0x%02X\n",
                         (unsigned long)addr, off, val);
}
static inline u32 Xil_In32(UINTPTR addr) {
    u32 off = (u32)(addr - MOCK_BASE);
    u32 val = (off == 0x00) ? mock_switches : mock_regs[off/4];
    if (trace_on) printf("  OKU  0x%08lX (ofset 0x%02X) -> 0x%02X\n",
                         (unsigned long)addr, off, val);
    return val;
}
#define XGpio_Out32 Xil_Out32
#define XGpio_In32  Xil_In32
```

**`main.c`** — çekirdek kısım

```c
XGpio Gpio;
Gpio.BaseAddress = XPAR_AXI_GPIO_0_BASEADDR;   /* 0x41200000 */
Gpio.IsReady     = XIL_COMPONENT_IS_READY;
Gpio.IsDual      = TRUE;

XGpio_SetDataDirection(&Gpio, 1, 0xFF);   /* anahtarlar: giriş */
XGpio_SetDataDirection(&Gpio, 2, 0x00);   /* LED'ler:    çıkış */

u32 test[3] = {0x07, 0xAA, 0xF0};
for (int t = 0; t < 3; t++) {
    mock_switches = test[t];
    u32 deger = XGpio_DiscreteRead(&Gpio, 1);
    XGpio_DiscreteWrite(&Gpio, 2, deger);
}
```

Derleme ve çalıştırma:

```bash
gcc -std=c11 -Wall -I. -o ders5 main.c xgpio.c
./ders5
```

## B.3 Bölüm 80 — custom AXI4-Lite IP'nin doğrulanması

> Doğrulanan kaynak **depodan geliyor** (`ders6/mba_ledsw_v1_0.vhd`,
> `ders6/mba_ledsw_v1_0_S00_AXI.vhd`), değiştirilmedi. Testbench bu
> ortamda yazıldı.

Testbench'in çekirdeği, `Xil_Out32` / `Xil_In32`'nin AXI4-Lite
karşılığını üreten iki yordam:

```vhdl
-- Xil_Out32(BASE + ofset, deger) esdegeri
procedure axi_yaz(ofset : in integer; deger : in std_logic_vector(31 downto 0)) is
begin
    wait until rising_edge(clk);
    awaddr  <= std_logic_vector(to_unsigned(ofset, 4));
    awvalid <= '1';
    wdata   <= deger;
    wvalid  <= '1';
    bready  <= '1';
    wait until rising_edge(clk) and awready = '1' and wready = '1';
    awvalid <= '0';
    wvalid  <= '0';
    wait until rising_edge(clk) and bvalid = '1';
    bready  <= '0';
end procedure;

-- Xil_In32(BASE + ofset) esdegeri
procedure axi_oku(ofset : in integer; sonuc : out std_logic_vector(31 downto 0)) is
begin
    wait until rising_edge(clk);
    araddr  <= std_logic_vector(to_unsigned(ofset, 4));
    arvalid <= '1';
    rready  <= '1';
    wait until rising_edge(clk) and arready = '1';
    arvalid <= '0';
    wait until rising_edge(clk) and rvalid = '1';
    sonuc  := rdata;
    rready <= '0';
end procedure;
```

Sınamalar:

```vhdl
axi_yaz(16#04#, x"000000AB");             -- LED'lere yaz
axi_oku(16#00#, v);                       -- anahtarlari oku
axi_yaz(16#00#, x"FFFFFFFF");             -- salt okunur yazmaca yaz (etkisiz olmali)
axi_yaz(16#04#, x"DEADBE5A", "0001");     -- Xil_Out8 esdegeri: yalnizca alt bayt
```

Bayt yazma sınaması için `axi_yaz` yordamına bir `strb` parametresi
eklendi (varsayılan `"1111"`); Bölüm 81.3'teki beşinci test bunu
kullanıyor.

Çalıştırma:

```bash
ghdl -a --std=08 mba_ledsw_v1_0_S00_AXI.vhd mba_ledsw_v1_0.vhd tb_mba_ledsw.vhd
ghdl -e --std=08 tb_mba_ledsw
ghdl -r --std=08 tb_mba_ledsw --stop-time=5us
```

> **GHDL notu.** VHDL-2008'in koşullu ifadesi
> (`(if c then "a" else "b")`) GHDL 4.1.0 tarafından bu bağlamda kabul
> edilmiyor. Yerine küçük bir yardımcı fonksiyon kullanmak gerekiyor:
>
> ```vhdl
> function ok(c : boolean) return string is
> begin
>     if c then return "[OK]"; else return "[HATA]"; end if;
> end function;
> ```

> `XGpio_Initialize` burada çağrılmıyor. O fonksiyon `xgpio_sinit.c`
> içinden `xparameters` tablosunu tarar; masaüstünde o tablo olmadığı
> için eşdeğeri elle kuruldu (`BaseAddress`, `IsReady`, `IsDual`).
> Doğrulanan şey başlatma değil, **yazmaç erişim davranışıdır**.

## B.4 Bölüm 83 — AXI4-Full IP'nin GHDL altında çalıştırılması

> Tasarım depodan (`zynq-soc-hw-sw-design/ders9/`), testbench hocanın
> diğer deposundan (`apis_anatolia/website/axifull_uvvm/tb_axifull.vhd`).
> İkisi de içerik olarak değiştirilmedi; yalnızca aşağıdaki iki satırlık
> başlangıç değeri düzeltmesi uygulandı.

**Gerekli düzeltme** — `uart_axifull_v1_0_S01_AXI.vhd`, 199. ve 203.
satırlar:

```vhdl
-- Depodaki hali (GHDL'de sifirinci anda sinir ihlali):
signal aw_wrap_size : integer;
signal ar_wrap_size : integer;

-- Duzeltilmis hali:
signal aw_wrap_size : integer := 0;
signal ar_wrap_size : integer := 0;
```

Gerekçe: başlangıç değeri verilmemiş bir `integer` sinyal `integer'left`
(−2.147.483.648) ile başlar. 286. satırdaki eşzamanlı atama sıfırıncı
anda değerlendirildiğinde `to_unsigned(-2147483648, 10)` çağrısı sınır
ihlaline yol açar.

**Gereken UVVM BFM paketleri** (hepsi `uvvm_util` kütüphanesine, Ek H'daki
yöntemle):

```bash
U=UVVM   # klonlanmis UVVM dizini
for p in bitvis_vip_axilite/src/axilite_bfm_pkg.vhd \
         bitvis_vip_axi/src/axi_bfm_pkg.vhd \
         bitvis_vip_uart/src/uart_bfm_pkg.vhd ; do
  ghdl -a --std=08 -frelaxed --work=uvvm_util \
       --workdir=libs/uvvm_util -Plibs/uvvm_util "$U/$p"
done
```

> **Tuzak:** UART BFM'si `bitvis_uart/` klasöründe değil
> **`bitvis_vip_uart/`** klasöründedir. UVVM ağacında ikisi de var ve
> birincisinde bu dosya bulunmuyor.

**Derleme ve çalıştırma:**

```bash
OPTS="--std=08 -frelaxed"
for f in uart_tx.vhd uart_axifull_v1_0_S00_AXI.vhd \
         uart_axifull_v1_0_S01_AXI.vhd uart_axifull_v1_0.vhd \
         tb_axifull.vhd ; do
  ghdl -a $OPTS --workdir=libs/w9 -Plibs/uvvm_util "$f"
done
ghdl -r $OPTS --workdir=libs/w9 -Plibs/uvvm_util tb_axifull --stop-time=30ms
```

`--stop-time` cömert olmalı: 256 baytın 115200 baud'da gönderilmesi
yaklaşık 25 ms simülasyon zamanı alıyor (koşum `@25311572501ps`'de
bitiyor).

## B.5 Bölüm 91 — AXI-Stream yardımcı işlemcinin doğrulanması

> Doğrulanan kaynak depodan (`ders17/axis_coprocessor_v1_0.vhd`,
> `ders17/axis_coprocessor_v1_0_S00_AXI.vhd`), değiştirilmedi.
> Testbench bu ortamda yazıldı.

**Zorunlu bayraklar.** Kaynak `std_logic_arith` + `std_logic_unsigned` +
`numeric_std` üçlüsünü birlikte kullandığı için (Bölüm 91.7):

```bash
OPTS="--std=08 -fsynopsys -fexplicit -frelaxed"
ghdl -a $OPTS axis_coprocessor_v1_0_S00_AXI.vhd axis_coprocessor_v1_0.vhd tb_coproc.vhd
ghdl -e $OPTS tb_coproc
ghdl -r $OPTS tb_coproc --stop-time=3us
```

`-fsynopsys` olmadan: *"use of synopsys package needs the -fsynopsys
option"*. Sadece `-fsynopsys` ile: *"operator = is overloaded"*.
İkisi birlikte gerekiyor.

**Testbench'in çekirdeği** — AXI-Lite'tan işlem seçip stream'den operand
sürmek:

```vhdl
procedure lite_yaz(ofs : integer; v : std_logic_vector(31 downto 0)) is
begin
    wait until rising_edge(clk);
    awaddr <= std_logic_vector(to_unsigned(ofs,4));
    awvalid <= '1'; wdata <= v; wvalid <= '1'; bready <= '1';
    wait until rising_edge(clk) and awready='1' and wready='1';
    awvalid <= '0'; wvalid <= '0';
    wait until rising_edge(clk) and bvalid='1';
    bready <= '0';
end procedure;

procedure surumle(a, b : integer) is
begin
    wait until rising_edge(clk);
    s_tdata(63 downto 32) <= std_logic_vector(to_signed(a,32));
    s_tdata(31 downto 0)  <= std_logic_vector(to_signed(b,32));
    s_tvalid <= '1';
    wait until rising_edge(clk);
    s_tvalid <= '0';
    wait for 3*TCLK;
end procedure;
```

Kullanımı:

```vhdl
lite_yaz(0, x"00000000");   -- operation = 00 -> toplama
surumle(7, 5);              -- m_tdata = 12 olmali

lite_yaz(0, x"00000002");   -- operation = 10 -> carpma
surumle(-2, 3);             -- isaretsiz: 0x00000002FFFFFFFA (bkz. 18.6)
```

> **Port map notu.** Depodaki varlıkta `s00_axis_tstrb` ve
> `m00_axis_tstrb` portları **yok**; sihirbazın ürettiği bazı
> sürümlerde bulunurlar. Testbench yazarken port listesini kaynaktan
> doğrulamak gerekiyor.

---

**Kitap tamamlandı.** Serinin 17 dersinin tamamı işlendi; Bölüm 1–19,
Ek H ve Ek I yazıldı.

Depodaki kodun tamamı derlendi; hocanın AXI-Lite ve AXI4-Full UVVM
testbench'leri çalıştırıldı, custom IP'ler için ayrıca bu ortamda üç
testbench yazıldı. Kaynaklarda bulunan sekiz uyuşmazlık ve üç kod
sorunu Bölüm 92'de toplu olarak listelendi.
