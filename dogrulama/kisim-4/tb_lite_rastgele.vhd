-- Bölüm 82.8: AXI4-Lite bağımlısı, rastgele beklemelerle. Master yanıtı beklemeden yeni adres verebilir.
-- Denetlenen kurallar: kabul edilen her adrese bir yanıt; yanıt alınana kadar valid ve veri değişmez; okunan veri doğru.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use ieee.math_real.all; use std.env.all;
entity tb_lite_rastgele is generic (N : integer := 5000); end;
architecture sim of tb_lite_rastgele is
  constant TCLK : time := 10 ns;
  type bellek is array (0 to 3) of std_logic_vector(7 downto 0);
  signal clk, rstn : std_logic := '0'; signal led_o : std_logic_vector(7 downto 0);
  signal awaddr, araddr : std_logic_vector(3 downto 0) := x"0"; signal wdata, rdata : std_logic_vector(31 downto 0) := x"00000000";
  signal awvalid, wvalid, bready, arvalid, rready : std_logic := '0'; signal awready, wready, bvalid, arready, rvalid : std_logic;
  signal bresp, rresp : std_logic_vector(1 downto 0);
  signal n_aw, n_b, n_ar, n_r, yanlis, degisen : integer := 0; signal yazildi : boolean := false;
  procedure yaz(s : string) is variable l : std.textio.line; begin std.textio.write(l, s); std.textio.writeline(std.textio.output, l); end;
  function yazmac(k : natural) return natural is begin return 16#50# + k; end;     -- okunması beklenen değer: 0x5A, 0x51, 0x52, 0x53
begin
  clk <= not clk after TCLK/2;
  dut : entity work.mba_ledsw_v1_0 port map (x"5A", led_o, clk, rstn,
    awaddr, "000", awvalid, awready, wdata, x"F", wvalid, wready, bresp, bvalid, bready,
    araddr, "000", arvalid, arready, rdata, rresp, rvalid, rready);

  denetci : process (clk)
    type kuyruk is array (0 to 63) of natural; variable k : kuyruk; variable yaz_i, oku_i, bek : natural := 0;
    variable o_rv, o_rr, o_bv, o_br : std_logic := '0'; variable o_rd : std_logic_vector(31 downto 0);
    variable s1 : positive := 11; variable s2 : positive := 23; variable r : real;
  begin
    if rising_edge(clk) and rstn = '1' then
      if o_rv = '1' and o_rr = '0' and (rvalid = '0' or rdata /= o_rd) then degisen <= degisen + 1; end if;
      if o_bv = '1' and o_br = '0' and bvalid = '0' then degisen <= degisen + 1; end if;
      o_rv := rvalid; o_rr := rready; o_rd := rdata; o_bv := bvalid; o_br := bready;
      if awvalid and awready then n_aw <= n_aw + 1; end if; if bvalid and bready then n_b <= n_b + 1; end if;
      if rvalid and rready then
        n_r <= n_r + 1; bek := k(oku_i mod 64); oku_i := oku_i + 1; if bek = 0 then bek := 16#5A#; else bek := yazmac(bek); end if;
        if to_integer(unsigned(rdata)) /= bek then yanlis <= yanlis + 1; end if;
      end if;
      if arvalid and arready then n_ar <= n_ar + 1; k(yaz_i mod 64) := to_integer(unsigned(araddr(3 downto 2))); yaz_i := yaz_i + 1; end if;
      uniform(s1, s2, r); rready <= '1' when r < 0.5 else '0'; uniform(s1, s2, r); bready <= '1' when r < 0.5 else '0';
    end if;
  end process;

  yazan : process variable s1 : positive := 3; variable s2 : positive := 5; variable r : real; variable a : natural; begin
    wait for 5*TCLK; rstn <= '1'; wait until rising_edge(clk);
    for i in 1 to N loop
      a := 1 + (i-1) mod 3; awaddr <= std_logic_vector(to_unsigned(4*a, 4)); wdata <= std_logic_vector(to_unsigned(yazmac(a), 32));
      awvalid <= '1'; wvalid <= '1'; wait until rising_edge(clk) and awready = '1' and wready = '1'; awvalid <= '0'; wvalid <= '0';
      uniform(s1, s2, r); for b in 1 to integer(floor(3.0*r)) loop wait until rising_edge(clk); end loop;
      if i = 6 then for b in 1 to 20 loop wait until rising_edge(clk); end loop; yazildi <= true; end if;
    end loop; wait;
  end process;

  okuyan : process variable s1 : positive := 7; variable s2 : positive := 9; variable r : real; begin
    wait until yazildi; wait until rising_edge(clk);
    for i in 1 to N loop
      uniform(s1, s2, r); araddr <= std_logic_vector(to_unsigned(4*integer(floor(4.0*r)), 4)); arvalid <= '1';
      wait until rising_edge(clk) and arready = '1'; arvalid <= '0';
      uniform(s1, s2, r); for b in 1 to integer(floor(3.0*r)) loop wait until rising_edge(clk); end loop;
    end loop;
    wait for 100*TCLK;
    yaz("  yazma: kabul edilen adres " & integer'image(n_aw) & ", yanit " & integer'image(n_b));
    yaz("  okuma: kabul edilen adres " & integer'image(n_ar) & ", yanit " & integer'image(n_r) & ", yanlis veri " & integer'image(yanlis));
    yaz("  yanit alinmadan degisen valid ya da veri: " & integer'image(degisen)); stop;
  end process;
end;
