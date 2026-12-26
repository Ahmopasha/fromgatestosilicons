-- Bölüm 80-82: ders6'daki mba_ledsw IP'si değiştirilmeden sınanır.
-- "@YORDAMLAR@" satırının yerine calistir.sh, Ek I.3'te basılı axi_yaz ve axi_oku yordamlarını koyar.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_bolum80 is end;
architecture sim of tb_bolum80 is
  constant TCLK : time := 10 ns;
  signal clk : std_logic := '0'; signal rstn : std_logic := '0';
  signal sw_i, led_o : std_logic_vector(7 downto 0) := x"5A";
  signal awaddr, araddr : std_logic_vector(3 downto 0) := x"0";
  signal wdata, rdata : std_logic_vector(31 downto 0) := x"00000000";
  signal wstrb : std_logic_vector(3 downto 0) := x"F";
  signal awvalid, wvalid, bready, arvalid, rready : std_logic := '0';
  signal awready, wready, bvalid, arready, rvalid : std_logic;
  signal bresp, rresp : std_logic_vector(1 downto 0);
  signal iz : boolean := false; signal cev : integer := 0;
  function ok(c : boolean) return string is begin if c then return "[OK]"; else return "[HATA]"; end if; end;
  function h(v : std_logic_vector) return string is begin return "0x" & to_hstring(v); end;
  procedure yaz(s : string) is variable l : std.textio.line; begin std.textio.write(l, s); std.textio.writeline(std.textio.output, l); end;
begin
  clk <= not clk after TCLK/2;
  dut : entity work.mba_ledsw_v1_0 port map (sw_i, led_o, clk, rstn,
    awaddr, "000", awvalid, awready, wdata, wstrb, wvalid, wready, bresp, bvalid, bready,
    araddr, "000", arvalid, arready, rdata, rresp, rvalid, rready);

  izle : process (clk) begin               -- her yükselen kenarda örneklenen el sıkışma sinyalleri
    if rising_edge(clk) and iz then
      yaz("  " & integer'image(cev) & " | AW " & std_logic'image(awvalid)(2) & std_logic'image(awready)(2) & " | W " & std_logic'image(wvalid)(2) & std_logic'image(wready)(2)
        & " | B " & std_logic'image(bvalid)(2) & std_logic'image(bready)(2) & " | AR " & std_logic'image(arvalid)(2) & std_logic'image(arready)(2)
        & " | R " & std_logic'image(rvalid)(2) & std_logic'image(rready)(2) & " | led " & h(led_o));
      cev <= cev + 1;
    end if;
  end process;

  process
    -- @YORDAMLAR@
    variable v : std_logic_vector(31 downto 0);
    procedure Out32(o : integer; d : std_logic_vector(31 downto 0)) is begin
      axi_yaz(o, d); yaz("  Xil_Out32(BASE+0x0" & to_hstring(to_unsigned(o,4)) & ", " & h(d) & ")   BRESP=" & to_string(bresp)); wait until falling_edge(clk); end;
    procedure In32(o : integer) is begin
      axi_oku(o, v); yaz("  Xil_In32 (BASE+0x0" & to_hstring(to_unsigned(o,4)) & ")  -> " & h(v) & "   RRESP=" & to_string(rresp)); wait until falling_edge(clk); end;
  begin
    wait for 5*TCLK; rstn <= '1'; wait for 2*TCLK;
    yaz("=== TEST 1: ofset 0x04'e yazmak LED'leri suruyor mu? ===");
    Out32(4, x"000000AB"); yaz("  led_o = " & h(led_o) & "   beklenen 0xAB   " & ok(led_o = x"AB"));
    Out32(4, x"0000003C"); yaz("  led_o = " & h(led_o) & "   beklenen 0x3C   " & ok(led_o = x"3C"));
    yaz("=== TEST 2: ofset 0x00'dan okumak anahtarlari veriyor mu? ===");
    sw_i <= x"5A"; In32(0); yaz("  beklenen 0x0000005A   " & ok(v = x"0000005A"));
    sw_i <= x"F1"; In32(0); yaz("  beklenen 0x000000F1   " & ok(v = x"000000F1"));
    yaz("=== TEST 3: ofset 0x00'a yazmak ise yariyor mu? (yaramamali) ===");
    Out32(0, x"FFFFFFFF"); In32(0); yaz("  beklenen 0x000000F1   " & ok(v = x"000000F1"));
    yaz("=== TEST 4: ofset 0x00'a yazmak LED'leri degistirmez ===");
    Out32(0, x"00000099"); yaz("  ofset 0x00'a 0x99 yazildi; led_o = " & h(led_o) & "   " & ok(led_o = x"3C"));
    yaz("=== TEST 5: Xil_Out8 (bayt yazma, WSTRB=0001) ===");
    Out32(4, x"FFFFFFFF"); axi_yaz(4, x"DEADBE5A", "0001"); wait until falling_edge(clk);
    yaz("  AXI yazma: WDATA=0xDEADBE5A, WSTRB=0001; led_o = " & h(led_o) & "   " & ok(led_o = x"5A"));
    In32(4); yaz("  ust baytlar korundu mu? " & ok(v = x"FFFFFF5A"));
    yaz("=== 82.3: tek yazma, sonra tek okuma (her satir bir yukselen kenar; valid-ready) ===");
    Out32(4, x"00000000"); wait for 3*TCLK; iz <= true;
    axi_yaz(4, x"000000AB"); wait until rising_edge(clk); wait until rising_edge(clk); axi_oku(0, v); wait until rising_edge(clk); iz <= false;
    yaz("=== reset sonrasi kullanilmayan yazmaclar ===");
    Out32(8, x"12345678"); In32(8); Out32(12, x"9ABCDEF0"); In32(12);
    stop;
  end process;
end;
