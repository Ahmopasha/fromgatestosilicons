# Ek I — Kaynak Kodlar

Bu ek, Kısım IV'teki sonuçları sınamak isteyen okur için testbench ve
yardımcı kodları verir. Bazıları tam dosyadır, bazıları yalnızca dosyanın
çekirdeğidir; çekirdek olarak verilenler yerinde belirtilir. Bölümlerde
verilen çıktılar bu kodlar çalıştırılarak alınmıştır. Testbench'lerin
tamamı, çalıştırma betiği ve çıktılar kitabın deposunda,
`dogrulama/kisim-4` ve `dogrulama/ciktilar/kisim-4` klasörlerindedir.

## I.1 Bölüm 77 — anahtar/LED (yeniden kurulmuş)

> Bu dosyalar depodan gelmez; Ders 3 videosundaki tarife göre
> yeniden kurulmuştur (Bölüm 77.1'deki kaynak uyarısı).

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
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity ders3_comb is
    Port ( clk      : in  STD_LOGIC;                       -- kullanılmıyor
           switch_i : in  STD_LOGIC_VECTOR (7 downto 0);
           led_o    : out STD_LOGIC_VECTOR (7 downto 0));
end ders3_comb;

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
            -- rapor tam yukselen kenarda basilir; led_sync kenardan onceki degeri gosterir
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

## I.2 Bölüm 79 — AXI GPIO sürücüsünün masaüstünde çalıştırılması

> Amaç, Xilinx'in **kendi** sürücüsünün hangi adrese ne yazdığını
> görmektir. `xgpio.c`, `xgpio.h` ve `xgpio_l.h` Xilinx'in deposundan
> alınır (Ek H.4); sürücünün istediği öbür başlıkların yerine aşağıdaki
> dört küçük taklit dosya konur.

**`xil_types.h`** — türler ve sabitler

```c
#ifndef XIL_TYPES_H
#define XIL_TYPES_H
#include <stdint.h>
typedef uint8_t   u8;
typedef uint16_t  u16;
typedef uint32_t  u32;
typedef int32_t   s32;
typedef uintptr_t UINTPTR;
#define TRUE  1
#define FALSE 0
#define XIL_COMPONENT_IS_READY 0x11111111U
#endif
```

**`xil_assert.h`** — sürücünün denetim makroları

```c
#ifndef XIL_ASSERT_H
#define XIL_ASSERT_H
#include <assert.h>
#define Xil_AssertVoid(e)    assert(e)
#define Xil_AssertNonvoid(e) assert(e)
#endif
```

**`xstatus.h`** — durum kodları

```c
#ifndef XSTATUS_H
#define XSTATUS_H
#define XST_SUCCESS 0L
#define XST_FAILURE 1L
#endif
```

**`xil_io.h`** — donanım yerine geçen sahte yazmaç bloğu

```c
#ifndef XIL_IO_H
#define XIL_IO_H
#include <stdio.h>
#include "xil_types.h"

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
#endif
```

**`main.c`** — tam dosya; sahte yazmaçlar burada tanımlanır

```c
#include <stdio.h>
#include "xgpio.h"
#define XPAR_AXI_GPIO_0_BASEADDR 0x41200000u   /* gerçek projede xparameters.h */

u32 mock_regs[64];
u32 mock_switches, mock_leds;
int trace_on = 1;

int main(void) {
    XGpio Gpio = {0};
    Gpio.BaseAddress = XPAR_AXI_GPIO_0_BASEADDR;
    Gpio.IsReady     = XIL_COMPONENT_IS_READY;
    Gpio.IsDual      = TRUE;

    XGpio_SetDataDirection(&Gpio, 1, 0xFF);   /* anahtarlar: giriş */
    XGpio_SetDataDirection(&Gpio, 2, 0x00);   /* LED'ler:    çıkış */

    u32 test[3] = {0x07, 0xAA, 0xF0};
    for (int t = 0; t < 3; t++) {
        mock_switches = test[t];
        u32 deger = XGpio_DiscreteRead(&Gpio, 1);
        XGpio_DiscreteWrite(&Gpio, 2, deger);
        printf("anahtar 0x%02X -> LED 0x%02X\n", mock_switches, mock_leds);
    }
    return 0;
}
```

Derleme ve çalıştırma:

```bash
gcc -std=c11 -Wall -I. -o ders5 main.c xgpio.c
./ders5
```

`XGpio_Initialize` burada çağrılmaz: o işlev aygıtı, BSP'nin ürettiği
yapılandırma tablosunda arar ve masaüstünde böyle bir tablo yoktur. Bu
yüzden yapının alanları (`BaseAddress`, `IsReady`, `IsDual`) elle
doldurulur. Sınanan şey başlatma değil, yazmaç erişimidir. Çıkan erişim
sırası Bölüm 79.3'tedir.

## I.3 Bölüm 80 — özel AXI4-Lite IP'nin sınanması

> Sınanan kaynak depodaki `ders6/mba_ledsw_v1_0.vhd` ve
> `ders6/mba_ledsw_v1_0_S00_AXI.vhd` dosyalarıdır, değiştirilmeden
> kullanılır. Testbench bu kitap için yazılmıştır.

Testbench'in çekirdeği, `Xil_Out32` ve `Xil_In32`'nin AXI4-Lite
karşılığını üreten iki yordamdır. Yordamlar, uyaranı üreten process'in
bildirim bölgesine yazılır:

```vhdl
-- Xil_Out32(BASE + ofset, deger) esdegeri
-- Sinanan kolenin AWREADY ve WREADY'yi ayni cevrimde verdigini varsayar; genel amacli bir AXI4-Lite ustasi degildir
procedure axi_yaz(ofset : in integer;
                  deger : in std_logic_vector(31 downto 0);
                  strb  : in std_logic_vector(3 downto 0) := "1111") is
begin
    wait until rising_edge(clk);
    awaddr  <= std_logic_vector(to_unsigned(ofset, 4));
    awvalid <= '1';
    wdata   <= deger;
    wstrb   <= strb;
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

Son satır Bölüm 81.3'teki bayt yazma testidir; `strb` parametresi
verilmediğinde dört baytın tamamı yazılır.

Çalıştırma:

```bash
ghdl -a --std=08 mba_ledsw_v1_0_S00_AXI.vhd mba_ledsw_v1_0.vhd tb_bolum80.vhd
ghdl -e --std=08 tb_bolum80
ghdl -r --std=08 tb_bolum80 --stop-time=5us
```

> **Not.** VHDL-2008'de bir ifadenin içinde koşula göre iki değerden
> birini seçen bir yapı (koşullu ifade) yoktur; sonuç satırına `[OK]` ya da
> `[HATA]` eklemek için küçük bir yardımcı fonksiyon kullanılır:
>
> ```vhdl
> function ok(c : boolean) return string is
> begin
>     if c then return "[OK]"; else return "[HATA]"; end if;
> end function;
> ```

## I.4 Bölüm 83 — AXI4-Full IP'nin GHDL'de çalıştırılması

> Tasarım `zynq-soc-hw-sw-design/ders9/` klasöründe, testbench hocanın
> öbür deposundadır (`apis_anatolia/website/axifull_uvvm/tb_axifull.vhd`).
> Tasarımda aşağıdaki iki satırlık başlangıç değeri düzeltmesi yapılır;
> bunun dışında dosyalar olduğu gibi kullanılır.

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

Gerekçesi Bölüm 83.6'dadır.

**Gereken UVVM BFM paketleri** (hepsi `uvvm_util` kütüphanesine, Ek
H.2'deki yöntemle):

```bash
U=UVVM   # klonlanmis UVVM dizini
for p in bitvis_vip_axilite/src/axilite_bfm_pkg.vhd \
         bitvis_vip_axi/src/axi_bfm_pkg.vhd \
         bitvis_vip_uart/src/uart_bfm_pkg.vhd; do
  ghdl -a --std=08 -frelaxed --work=uvvm_util \
       --workdir=libs/uvvm_util -Plibs/uvvm_util "$U/$p"
done
```

> UART BFM'si `bitvis_uart/` klasöründe değil **`bitvis_vip_uart/`**
> klasöründedir; UVVM ağacında iki klasör de vardır.

**Derleme ve çalıştırma:**

Komutlar, tasarım dosyaları ile `tb_axifull.vhd` dosyasının aynı çalışma
dizinine kopyalandığını varsayar.

```bash
OPTS="--std=08 -frelaxed"
mkdir -p libs/w9
for f in uart_tx.vhd uart_axifull_v1_0_S00_AXI.vhd \
         uart_axifull_v1_0_S01_AXI.vhd uart_axifull_v1_0.vhd \
         tb_axifull.vhd ; do
  ghdl -a $OPTS --workdir=libs/w9 -Plibs/uvvm_util "$f"
done
ghdl -e $OPTS --workdir=libs/w9 -Plibs/uvvm_util tb_axifull
ghdl -r $OPTS --workdir=libs/w9 -Plibs/uvvm_util tb_axifull --stop-time=30ms
```

Süre sınırı yeterince büyük seçilmelidir: testbench'in beklediği 264
baytın her biri yaklaşık 95,5 µs sürer (Bölüm 83.7); simülasyon 25,3
ms'de biter.

## I.5 Bölüm 91 — AXI-Stream yardımcı işlemcinin sınanması

> Sınanan kaynak depodaki `ders17/axis_coprocessor_v1_0.vhd` ve
> `ders17/axis_coprocessor_v1_0_S00_AXI.vhd` dosyalarıdır, değiştirilmeden
> kullanılır. Testbench bu kitap için yazılmıştır.

**Gereken seçenekler.** Kaynak `std_logic_arith`, `std_logic_unsigned` ve
`numeric_std` paketlerini birlikte açar (Bölüm 91.7):

```bash
OPTS="--std=08 -fsynopsys"
ghdl -a $OPTS axis_coprocessor_v1_0_S00_AXI.vhd axis_coprocessor_v1_0.vhd tb_bolum91.vhd
ghdl -e $OPTS tb_bolum91
ghdl -r $OPTS tb_bolum91 --stop-time=5ms
```

`-fsynopsys` verilmezse `use of synopsys package ... needs the -fsynopsys
option` hatası alınır. Daha eski standartlarda ayrıca `-fexplicit`
gerekir; yoksa `operator "=" is overloaded` hatası alınır. `--std=08`
ile bu seçeneğe gerek yoktur (Ek F.2).

**Testbench'in çekirdeği** — AXI-Lite'tan işlem seçip stream'den operand
sürmek:

```vhdl
-- I.3'teki axi_yaz ile ayni varsayim
procedure lite_yaz(ofs : integer; v : std_logic_vector(31 downto 0)) is
begin
    wait until rising_edge(clk);
    awaddr <= std_logic_vector(to_unsigned(ofs,4));
    awvalid <= '1'; wdata <= v; wvalid <= '1'; bready <= '1';  -- wstrb hep "1111"
    wait until rising_edge(clk) and awready='1' and wready='1';
    awvalid <= '0'; wvalid <= '0';
    wait until rising_edge(clk) and bvalid='1';
    bready <= '0';
end procedure;

-- s_tready, tasarimin s00_axis_tready cikisina baglidir; m_tready '1' tutulmalidir
procedure surumle(a, b : integer) is
begin
    wait until rising_edge(clk);
    s_tdata(63 downto 32) <= std_logic_vector(to_signed(a,32));
    s_tdata(31 downto 0)  <= std_logic_vector(to_signed(b,32));
    s_tvalid <= '1';
    wait until rising_edge(clk) and s_tready = '1';
    s_tvalid <= '0';
    wait for 3*TCLK;
end procedure;
```

Kullanımı:

```vhdl
lite_yaz(0, x"00000000");   -- operation = 00 -> toplama
surumle(7, 5);              -- m_tdata = 12 olmali

lite_yaz(0, x"00000002");   -- operation = 10 -> carpma
surumle(-2, 3);             -- isaretsiz: 0x00000002FFFFFFFA (Bölüm 91.6)
```

Depodaki `tb_bolum91.vhd` bunlara ek olarak rastgele operandları ve
Bölüm 91.3'teki duraklayan alıcı denemesini de içerir.

> **Port listesi.** Depodaki varlıkta `s00_axis_tstrb` ve
> `m00_axis_tstrb` portları yoktur; Vivado sihirbazının ürettiği
> şablonlarda bulunurlar. Testbench yazılırken port listesi kaynaktan
> alınmalıdır.
