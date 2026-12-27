-- Ek E'deki kalıpların birlikte sınanması. @...@ satırlarının yerine kitaptaki kod blokları konur.
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.textio.all; use std.env.all;
entity kaliplar is end entity;
architecture sim of kaliplar is
  constant c_clkperiod : time := 10 ns; constant c_limit : integer := 5;
  signal clk, clk2 : std_logic := '0'; signal giris, cikis : std_logic_vector(7 downto 0) := x"00";
  signal tick, simdiki, onceki, hazir_o : std_logic := '0'; signal sayac, darbe, kenar : integer := 0;
  signal SDA, SCL : std_logic := 'H'; signal master_scl : std_logic := 'Z';
begin
  DUT : entity work.tasarim port map (clk => clk, giris_i => giris, cikis_o => cikis);
  @E2A@
  P_CLKGEN2 : process begin
    clk2 <= '0';  wait for c_clkperiod/2;
    clk2 <= '1';  wait for c_clkperiod/2;
  end process;
  @E8@
  process (clk) begin
    if (rising_edge(clk)) then
      onceki <= simdiki;
      if (simdiki = '1' and onceki = '0') then kenar <= kenar + 1; end if;
      if tick = '1' then darbe <= darbe + 1; end if;
    end if;
  end process;
  SCL <= 'H'; SCL <= master_scl; SDA <= 'H';
  process begin                                            -- E.7: kenarı kaçıran bekleme
    hazir_o <= '1'; wait for 1 ns;
    wait until rising_edge(hazir_o) for 500 ns;
    if hazir_o'last_event >= 500 ns then report "E.7: bekleme, once yukselmis sinyali yakalamadi (500 ns sonra zaman asimi)"; end if;
    wait;
  end process;
  process begin                                            -- E.11: zayıf yüksek
    wait for 20 ns; master_scl <= '0'; wait for 20 ns; master_scl <= 'Z';
    wait until SCL = '1' for 100 ns; report "E.11: SCL = " & std_logic'image(SCL) & "; '1' kosulu " & boolean'image(SCL = '1') & ", 'H' kosulu " & boolean'image(SCL = 'H') & ", to_x01 kosulu " & boolean'image(to_x01(SCL) = '1');
    wait;
  end process;
  process begin
    wait until falling_edge(clk); giris <= x"A3"; wait until falling_edge(clk);
    report "E.4: bir cevrim sonra cikis = " & to_hstring(cikis);
    simdiki <= '1'; for i in 1 to 7 loop wait until falling_edge(clk); end loop; simdiki <= '0'; wait until falling_edge(clk); wait until falling_edge(clk); simdiki <= '1';
    wait until falling_edge(clk); wait until falling_edge(clk);
    report "E.9: iki yukselis icin sayilan kenar = " & integer'image(kenar);
    wait for 1000 ns - now; report "E.8: 1000 ns icinde (100 cevrim, sinir 5) darbe = " & integer'image(darbe);
    assert false report "E.6: error duzeyi simulasyonu durdurmaz" severity error;
    report "E.5: finish ile hatasiz bitis"; finish;
  end process;
end architecture;
