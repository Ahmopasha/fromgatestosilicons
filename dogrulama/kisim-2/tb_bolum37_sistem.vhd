-- Bölüm 37.7: ders38/top.vhd (100 MHz sys1, 133,33 MHz sys2), 200 toplama
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum37_sistem is
    generic (N : integer := 3);
end;

architecture sim of tb_bolum37_sistem is
    signal clka, clkb, en, rdy : std_logic := '0';
    signal a, b, s : std_logic_vector (7 downto 0) := x"00";
begin
    clka <= not clka after 5 ns;
    clkb <= not clkb after 3.75 ns;
    DUT : entity work.top generic map (N) port map (clka, clkb, en, a, b, rdy, s);
    process
        variable hata : integer := 0;
    begin
        wait for 100 ns;
        for k in 0 to 199 loop
            wait until falling_edge(clka);
            a <= std_logic_vector(to_unsigned(k * 7 mod 256, 8)); b <= std_logic_vector(to_unsigned(k * 13 mod 256, 8)); en <= '1';
            wait until falling_edge(clka); en <= '0';
            wait until rdy = '1' for 1 us;
            assert rdy = '1' report "HATA: yanit yok" severity failure;
            wait for 1 ns;
            if to_integer(unsigned(s)) /= (k * 7 mod 256 + k * 13 mod 256) mod 256 then hata := hata + 1; end if;
            wait for 40 ns;
        end loop;
        report "N=" & integer'image(N) & ": 200 toplama, hata = " & integer'image(hata);
        std.env.finish;
    end process;
end;
