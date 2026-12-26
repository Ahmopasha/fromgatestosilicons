-- Bölüm 91: ders17'deki axis_coprocessor IP'si değiştirilmeden sınanır.
-- "@YORDAMLAR@" satırının yerine calistir.sh, Ek I.5'te basılı lite_yaz ve surumle yordamlarını koyar.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use ieee.math_real.all; use std.env.all;
entity tb_bolum91 is end;
architecture sim of tb_bolum91 is
  constant TCLK : time := 10 ns; constant N : integer := 1000;
  signal clk, rstn : std_logic := '0';
  signal awaddr : std_logic_vector(3 downto 0) := x"0"; signal wdata, rdata : std_logic_vector(31 downto 0) := x"00000000";
  signal awvalid, wvalid, bready : std_logic := '0'; signal awready, wready, bvalid, arready, rvalid : std_logic;
  signal bresp, rresp : std_logic_vector(1 downto 0);
  signal s_tdata, m_tdata : std_logic_vector(63 downto 0) := (others => '0');
  signal s_tvalid, s_tlast : std_logic := '0'; signal s_tready, m_tvalid, m_tlast : std_logic; signal m_tready : std_logic := '1';
  signal bitti : boolean := false; signal akis : integer := 0;       -- 0: sınama yok, 1: alıcı hep hazır, 2: alıcı duraklıyor
  signal kabul, gelen, eksik, yinelenen, geri_cekilen : integer := 0;
  function h(v : std_logic_vector) return string is begin return "0x" & to_hstring(v); end;
  procedure yaz(s : string) is variable l : std.textio.line; begin std.textio.write(l, s); std.textio.writeline(std.textio.output, l); end;
begin
  clk <= not clk after TCLK/2;
  dut : entity work.axis_coprocessor_v1_0 port map (
    clk, rstn, awaddr, "000", awvalid, awready, wdata, x"F", wvalid, wready, bresp, bvalid, bready,
    x"0", "000", '0', arready, rdata, rresp, rvalid, '0',
    clk, rstn, s_tready, s_tdata, s_tlast, s_tvalid, clk, rstn, m_tvalid, m_tdata, m_tlast, m_tready);

  alici : process (clk)                       -- akış sınaması: 1, 2, 3 ... beklenir (toplama, alt işlenen 0)
    variable son : integer := 0; variable d : integer; variable onceki_v, onceki_r : std_logic := '0'; variable a : integer := 0;
    variable s1 : positive := 91; variable s2 : positive := 17; variable r : real;
  begin
    if rising_edge(clk) then
      if akis /= a then a := akis; son := 0; onceki_v := '0'; gelen <= 0; eksik <= 0; yinelenen <= 0; geri_cekilen <= 0; kabul <= 0;
      elsif akis > 0 then
        if s_tvalid = '1' and s_tready = '1' then kabul <= kabul + 1; end if;
        if m_tvalid = '1' and m_tready = '1' then
          d := to_integer(unsigned(m_tdata(31 downto 0))); gelen <= gelen + 1;
          if d <= son then yinelenen <= yinelenen + 1; else eksik <= eksik + (d - son - 1); son := d; end if;
        end if;
        if onceki_v = '1' and onceki_r = '0' and m_tvalid = '0' then geri_cekilen <= geri_cekilen + 1; end if;
        onceki_v := m_tvalid; onceki_r := m_tready;
      end if;
      if akis = 2 then uniform(s1, s2, r); if r < 0.3 then m_tready <= '0'; else m_tready <= '1'; end if; else m_tready <= '1'; end if;
    end if;
  end process;

  process
    -- @YORDAMLAR@
    variable s1 : positive := 5; variable s2 : positive := 7; variable r : real; variable a, b, hata : integer := 0; variable u : unsigned(63 downto 0);
    procedure sina(ad : string; op, a, b : integer; bek : std_logic_vector(63 downto 0)) is begin
      lite_yaz(0, std_logic_vector(to_unsigned(op, 32))); surumle(a, b);
      if m_tdata = bek then yaz("  op=" & integer'image(op) & "  " & ad & " -> " & h(m_tdata) & "   [OK]");
      else yaz("  op=" & integer'image(op) & "  " & ad & " -> " & h(m_tdata) & "   beklenen " & h(bek) & "   [HATA]"); end if; end;
    impure function rnd return integer is begin uniform(s1, s2, r); return integer(round((r-0.5)*4294967294.0)); end;
  begin
    wait for 5*TCLK; rstn <= '1'; wait for 2*TCLK;
    yaz("=== Bolum 91.5 ve 91.6'daki degerler ===");
    sina("7 + 5", 0, 7, 5, x"000000000000000C");              sina("100 + (-30)", 0, 100, -30, x"0000000000000046");
    sina("7 - 5", 1, 7, 5, x"0000000000000002");              sina("5 - 7", 1, 5, 7, x"FFFFFFFFFFFFFFFE");
    sina("7 * 5", 2, 7, 5, x"0000000000000023");              sina("65536 * 65536", 2, 65536, 65536, x"0000000100000000");
    sina("7, 5 (varsayilan dal)", 3, 7, 5, x"000000000000000C"); sina("(-2) * 3", 2, -2, 3, x"00000002FFFFFFFA");
    sina("0x7FFFFFFF + 1", 0, 2147483647, 1, x"FFFFFFFF80000000");
    for op in 0 to 2 loop
      lite_yaz(0, std_logic_vector(to_unsigned(op, 32))); hata := 0;
      for k in 1 to 2000 loop a := rnd; b := rnd; surumle(a, b);
        case op is when 0 => u := unsigned(resize(to_signed(a,32) + to_signed(b,32), 64)); when 1 => u := unsigned(resize(to_signed(a,32) - to_signed(b,32), 64));
          when others => u := unsigned(to_signed(a,32)) * unsigned(to_signed(b,32)); end case;
        if unsigned(m_tdata) /= u then hata := hata + 1; end if; end loop;
      yaz("  rastgele 2000 cift, op=" & integer'image(op) & ": fark " & integer'image(hata));
    end loop;
    yaz("=== Akis denetimi: 1..1000 gonderiliyor (kaynak AXI4-Stream kuralina uyuyor) ===");
    lite_yaz(0, x"00000000");
    for t in 1 to 2 loop
      akis <= t; wait for 3*TCLK; wait until rising_edge(clk);
      for k in 1 to N loop
        s_tdata <= std_logic_vector(to_unsigned(k, 32)) & x"00000000"; s_tvalid <= '1'; wait until rising_edge(clk) and s_tready = '1';
      end loop;
      s_tvalid <= '0'; wait for 10*TCLK;
      if t = 1 then yaz("  alici hep hazir:"); else yaz("  alici cevrimlerin %30'unda hazir degil:"); end if;
      yaz("    kabul edilen giris " & integer'image(kabul) & ", cikista aktarilan " & integer'image(gelen) & "; kaybolan " & integer'image(N - (gelen - yinelenen)) & ", yinelenen " & integer'image(yinelenen) & ", el sikismadan geri cekilen tvalid " & integer'image(geri_cekilen));
    end loop;
    stop;
  end process;
end;
