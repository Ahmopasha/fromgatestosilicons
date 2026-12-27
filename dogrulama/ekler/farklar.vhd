-- Ek D.5'teki noktalar, VHDL yüzü (farklar.v ile aynı saat dizisi)
library ieee; use ieee.std_logic_1164.all; use ieee.numeric_std.all; use std.textio.all;
entity farklar is end entity;
architecture sim of farklar is
  signal clk, ilk : std_logic; signal tam : integer;
  signal asagi : std_logic_vector(7 downto 0) := x"C1"; signal yukari : std_logic_vector(0 to 7);
  signal s, t : std_logic := '0';
begin
  yukari <= asagi;
  process (clk) variable n : integer := 0; begin
    if rising_edge(clk) then n := n + 1; report "rising_edge, sayi=" & integer'image(n); end if;
  end process;
  process (all) begin                       -- kombinasyonel process'te sinyal ataması hemen etkili olmaz
    s <= clk; if s /= clk then report "s henuz eski degerinde: " & std_logic'image(s); end if;
  end process;
  process begin
    report "ilk degeri olmayan std_logic=" & std_logic'image(ilk) & ", integer=" & integer'image(tam);
    report "01 & 10 = " & to_string(std_logic_vector'("01") & std_logic_vector'("10"));
    wait for 1 ns;
    report "C1 downto -> to: deger " & to_hstring(yukari) & ", asagi(0)=" & std_logic'image(asagi(0)) & ", yukari(0)=" & std_logic'image(yukari(0));
    report "unsigned 4 bit F + 8 bit 01 = " & to_hstring(unsigned'(x"F") + unsigned'(x"01")) & "; 4 bit F + 4 bit 1 = " & to_hstring(unsigned'(x"F") + unsigned'(x"1"));
    wait for 9 ns;
    clk <= '1'; wait for 10 ns; clk <= '0'; wait for 10 ns; clk <= 'X'; wait for 10 ns; clk <= '1'; wait for 10 ns;
    clk <= '0'; wait for 10 ns; clk <= 'Z'; wait for 10 ns; clk <= '1'; wait for 10 ns; clk <= 'L'; wait for 10 ns; clk <= 'H'; wait for 10 ns;
    wait;
  end process;
end architecture;
