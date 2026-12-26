-- Bölüm 83: uart_axifull IP'sine, hocanın testbench'inde bulunmayan işlemler: uzunluğu 1'den büyük
-- burst yazma ve okuma (FIXED, INCR, WRAP), bayt maskesi, rastgele beklemeler; ardından UART denetimi.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use ieee.math_real.all; use std.env.all;
entity tb_bolum83 is end;
architecture sim of tb_bolum83 is
  constant TCLK : time := 10 ns;
  constant BIT_SURESI : time := 100 ns;                  -- 10 Mbaud: simülasyon kısalsın diye
  subtype sozcuk is std_logic_vector(31 downto 0);
  type bellek is array (0 to 255) of sozcuk;
  signal clk, rstn : std_logic := '0'; signal tx : std_logic;
  signal l_awaddr : std_logic_vector(3 downto 0) := x"0"; signal l_wdata, l_rdata : sozcuk := x"00000000";
  signal l_awvalid, l_wvalid, l_bready : std_logic := '0'; signal l_awready, l_wready, l_bvalid, l_arready, l_rvalid : std_logic;
  signal l_bresp, l_rresp, bresp, rresp : std_logic_vector(1 downto 0);
  signal awaddr, araddr : std_logic_vector(9 downto 0) := (others => '0');
  signal awlen, arlen : std_logic_vector(7 downto 0) := x"00"; signal awburst, arburst : std_logic_vector(1 downto 0) := "01";
  signal wdata, rdata : sozcuk := x"00000000"; signal wstrb : std_logic_vector(3 downto 0) := x"F";
  signal awvalid, wvalid, wlast, bready, arvalid, rready : std_logic := '0';
  signal awready, wready, bvalid, arready, rvalid, rlast : std_logic;
  signal bayt : integer := 0; signal son_bayt : std_logic_vector(7 downto 0) := x"00";
  signal beklenen_uyum : integer := 0; signal m_s : bellek;
  procedure yaz(s : string) is variable l : std.textio.line; begin std.textio.write(l, s); std.textio.writeline(std.textio.output, l); end;
begin
  clk <= not clk after TCLK/2;
  dut : entity work.uart_axifull_v1_0 generic map (c_baudrate => 10_000_000) port map (tx,
    clk, rstn, l_awaddr, "000", l_awvalid, l_awready, l_wdata, x"F", l_wvalid, l_wready, l_bresp, l_bvalid, l_bready,
    x"0", "000", '0', l_arready, l_rdata, l_rresp, l_rvalid, '0',
    clk, rstn, "0", awaddr, awlen, "010", awburst, '0', x"0", "000", x"0", x"0", "0", awvalid, awready,
    wdata, wstrb, wlast, "0", wvalid, wready, open, bresp, open, bvalid, bready,
    "0", araddr, arlen, "010", arburst, '0', x"0", "000", x"0", x"0", "0", arvalid, arready,
    open, rdata, rresp, rlast, open, rvalid, rready);

  alici : process variable d : std_logic_vector(7 downto 0); begin       -- seri hattı dinleyen bağımsız alıcı
    wait until falling_edge(tx); wait for BIT_SURESI/2;
    for i in 0 to 7 loop wait for BIT_SURESI; d(i) := tx; end loop;
    if d = m_s((bayt/4) mod 256)(8*(bayt mod 4)+7 downto 8*(bayt mod 4)) then beklenen_uyum <= beklenen_uyum + 1; end if;
    bayt <= bayt + 1; son_bayt <= d; wait for BIT_SURESI;
  end process;

  process
    variable s1 : positive := 83; variable s2 : positive := 2026; variable r : real;
    variable m : bellek := (others => x"00000000");
    variable hata, n_yaz, n_oku, n_vurus, tur : integer := 0;
    impure function rnd(n : integer) return integer is begin uniform(s1, s2, r); return integer(floor(r*real(n))); end;
    impure function rnd32 return sozcuk is begin return std_logic_vector(to_unsigned(rnd(65536),16)) & std_logic_vector(to_unsigned(rnd(65536),16)); end;
    function sonraki(a, a0, uz, tip : integer) return integer is variable alt : integer; begin   -- sözcük adresi (AXI belirtimi A3.4)
      case tip is when 0 => return a; when 1 => return (a+1) mod 256;
        when others => alt := (a0/uz)*uz; if a+1 = alt+uz then return alt; else return a+1; end if; end case; end;
    procedure burst_yaz(a0, uz, tip : integer; bekle : boolean; maske : boolean) is variable a : integer := a0; begin
      awaddr <= std_logic_vector(to_unsigned(a0*4,10)); awlen <= std_logic_vector(to_unsigned(uz-1,8)); awburst <= std_logic_vector(to_unsigned(tip,2));
      awvalid <= '1'; wait until rising_edge(clk) and awready = '1'; awvalid <= '0';
      for i in 0 to uz-1 loop
        if bekle then for k in 1 to rnd(3) loop wait until rising_edge(clk); end loop; end if;
        wdata <= rnd32; wstrb <= x"F"; if maske then wstrb <= std_logic_vector(to_unsigned(rnd(16),4)); end if;
        wvalid <= '1'; wlast <= '1' when i = uz-1 else '0';
        wait until rising_edge(clk) and wready = '1';
        for b in 0 to 3 loop if wstrb(b) = '1' then m(a)(8*b+7 downto 8*b) := wdata(8*b+7 downto 8*b); end if; end loop;
        wvalid <= '0'; wlast <= '0'; a := sonraki(a, a0, uz, tip); n_vurus := n_vurus + 1;
      end loop;
      if bekle then for k in 1 to rnd(4) loop wait until rising_edge(clk); end loop; end if;
      bready <= '1'; wait until rising_edge(clk) and bvalid = '1'; bready <= '0'; n_yaz := n_yaz + 1;
    end;
    procedure burst_oku(a0, uz, tip : integer; bekle : boolean) is variable a : integer := a0; begin
      araddr <= std_logic_vector(to_unsigned(a0*4,10)); arlen <= std_logic_vector(to_unsigned(uz-1,8)); arburst <= std_logic_vector(to_unsigned(tip,2));
      arvalid <= '1'; wait until rising_edge(clk) and arready = '1'; arvalid <= '0';
      for i in 0 to uz-1 loop
        if bekle then for k in 1 to rnd(3) loop wait until rising_edge(clk); end loop; end if;
        rready <= '1'; wait until rising_edge(clk) and rvalid = '1' for 1 us;
        if rvalid /= '1' or rdata /= m(a) then
          hata := hata + 1;
          if hata <= 3 then yaz("    fark: tip=" & integer'image(tip) & " uzunluk=" & integer'image(uz) & " vurus=" & integer'image(i+1) & " adres=0x" & to_hstring(to_unsigned(a*4,12)) & " okunan=" & to_hstring(rdata) & " beklenen=" & to_hstring(m(a))); end if;
        end if;
        if (rlast = '1') /= (i = uz-1) then hata := hata + 1; if hata <= 3 then yaz("    rlast yeri yanlis: tip=" & integer'image(tip) & " uzunluk=" & integer'image(uz) & " vurus=" & integer'image(i+1)); end if; end if;
        rready <= '0'; a := sonraki(a, a0, uz, tip); n_vurus := n_vurus + 1;
      end loop; n_oku := n_oku + 1;
    end;
    procedure lite(a : std_logic_vector(3 downto 0); d : sozcuk) is begin
      wait until rising_edge(clk); l_awaddr <= a; l_wdata <= d; l_awvalid <= '1'; l_wvalid <= '1'; l_bready <= '1';
      wait until rising_edge(clk) and l_awready = '1' and l_wready = '1'; l_awvalid <= '0'; l_wvalid <= '0';
      wait until rising_edge(clk) and l_bvalid = '1'; l_bready <= '0'; end;
    procedure gonder(ad : string; uz : integer; sure : time) is variable once : integer; begin
      once := bayt; lite(x"0", std_logic_vector(to_unsigned(uz,32))); lite(x"4", x"000000BA"); wait for sure;
      yaz("  " & ad & ": gelen bayt " & integer'image(bayt-once)); end;
    variable tip, uz : integer; variable once : integer; variable t0 : time;
  begin
    wait for 5*TCLK; rstn <= '1'; wait until rising_edge(clk);
    for i in 0 to 15 loop burst_yaz(i*16, 16, 1, false, false); end loop;
    for b in 0 to 1 loop
      hata := 0; n_yaz := 0; n_oku := 0; n_vurus := 0;
      for k in 1 to 600 loop
        tip := rnd(3); if tip = 2 then uz := 2**(1+rnd(4)); else uz := 1+rnd(16); end if;
        if rnd(2) = 0 then burst_yaz(rnd(256), uz, tip, b = 1, true); else burst_oku(rnd(256), uz, tip, b = 1); end if;
        wait until rising_edge(clk);
      end loop;
      yaz("rastgele burst'ler, bekleme " & boolean'image(b = 1) & ": " & integer'image(n_yaz) & " yazma, " & integer'image(n_oku) & " okuma, " & integer'image(n_vurus) & " vurus, fark " & integer'image(hata));
    end loop;
    awaddr <= (others => '0'); t0 := now; burst_yaz(0, 16, 1, false, false); yaz("16 vurusluk burst yazma: " & to_string((now - t0)/TCLK) & " cevrim");
    t0 := now; burst_oku(0, 16, 1, false); yaz("16 vurusluk burst okuma: " & to_string((now - t0)/TCLK) & " cevrim");
    m_s <= m;
    yaz("--- UART (10 Mbaud)");
    gonder("uzunluk 20", 20, 40 us); yaz("    bellekle ayni: " & integer'image(beklenen_uyum));
    once := bayt; lite(x"4", x"000000BA"); wait for 10 us; yaz("  0xBA sifirlanmadan yeniden yazildi: gelen bayt " & integer'image(bayt-once));
    lite(x"4", x"00000000"); gonder("sifirlanip yeniden, uzunluk 4", 4, 10 us);
    lite(x"4", x"00000000"); gonder("uzunluk 0", 0, 1300 us);
    stop;
  end process;
end;
