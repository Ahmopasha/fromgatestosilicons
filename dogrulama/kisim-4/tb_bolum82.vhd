-- Bölüm 82: şablondan gelen AXI4-Lite mantığı, yanıt kanalı bekletilirken ikinci işlemi nasıl karşılıyor?
-- Master, yanıtı almadan ikinci adresi verir (AXI buna izin verir). Her kabul edilen adrese bir yanıt gerekir.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.env.all;
entity tb_bolum82 is end;
architecture sim of tb_bolum82 is
  constant TCLK : time := 10 ns;
  signal clk, rstn : std_logic := '0';
  signal led_o : std_logic_vector(7 downto 0);
  signal awaddr, araddr : std_logic_vector(3 downto 0) := x"0";
  signal wdata, rdata : std_logic_vector(31 downto 0) := x"00000000";
  signal awvalid, wvalid, bready, arvalid, rready : std_logic := '0';
  signal awready, wready, bvalid, arready, rvalid : std_logic;
  signal bresp, rresp : std_logic_vector(1 downto 0);
  signal n_aw, n_w, n_b, n_ar, n_r : integer := 0;
  procedure yaz(s : string) is variable l : std.textio.line; begin std.textio.write(l, s); std.textio.writeline(std.textio.output, l); end;
begin
  clk <= not clk after TCLK/2;
  dut : entity work.mba_ledsw_v1_0 port map (x"5A", led_o, clk, rstn,
    awaddr, "000", awvalid, awready, wdata, x"F", wvalid, wready, bresp, bvalid, bready,
    araddr, "000", arvalid, arready, rdata, rresp, rvalid, rready);

  process (clk) begin
    if rising_edge(clk) and rstn = '1' then
      if awvalid and awready then n_aw <= n_aw + 1; end if;
      if wvalid  and wready  then n_w  <= n_w  + 1; end if;
      if bvalid  and bready  then n_b  <= n_b  + 1; end if;
      if arvalid and arready then n_ar <= n_ar + 1; yaz("  " & to_string(now) & "  AR kabul, adres 0x" & to_hstring(araddr)); end if;
      if rvalid  and rready  then n_r  <= n_r  + 1; yaz("  " & to_string(now) & "  R aktarimi, veri 0x" & to_hstring(rdata)); end if;
    end if;
  end process;

  process
    procedure oku_adres(a : std_logic_vector(3 downto 0)) is begin
      araddr <= a; arvalid <= '1'; wait until rising_edge(clk) and arready = '1'; arvalid <= '0'; end;
    procedure yaz_adres(a : std_logic_vector(3 downto 0); d : std_logic_vector(31 downto 0)) is begin
      awaddr <= a; wdata <= d; awvalid <= '1'; wvalid <= '1'; wait until rising_edge(clk) and awready = '1' and wready = '1'; awvalid <= '0'; wvalid <= '0'; end;
  begin
    wait for 5*TCLK; rstn <= '1'; wait until rising_edge(clk);
    yaz("--- iki yazma, BREADY 10 cevrim bekletiliyor");
    yaz_adres(x"4", x"000000AB");
    bready <= '1' after 10*TCLK;
    yaz_adres(x"8", x"000000CD");
    wait for 20*TCLK;
    yaz("  kabul edilen adres: " & integer'image(n_aw) & ", kabul edilen veri: " & integer'image(n_w) & ", yanit: " & integer'image(n_b));
    yaz("--- iki okuma (0x4, 0x8), RREADY 10 cevrim bekletiliyor");
    oku_adres(x"4"); rready <= '1' after 10*TCLK; oku_adres(x"8");
    wait for 20*TCLK;
    yaz("  kabul edilen adres: " & integer'image(n_ar) & ", yanit: " & integer'image(n_r));
    stop;
  end process;
end;
