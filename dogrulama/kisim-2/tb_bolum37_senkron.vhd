-- Bölüm 37.1: ders32/top.vhd ve üç katlı senkronizatörün gecikmesi
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum37_senkron is
end;

architecture sim of tb_bolum37_senkron is
    signal clk, d, q : std_logic := '0';
    signal rx : std_logic := '1';
    signal led : std_logic_vector (15 downto 0);
begin
    clk <= not clk after 5 ns;
    S : entity work.synchonizer generic map (3) port map (clk, d, q);
    T : entity work.top port map (clk, rx, '0', led);
    process
        variable n : integer := 0;
    begin
        wait until falling_edge(clk); d <= '1';
        while q /= '1' loop wait until falling_edge(clk); n := n + 1; end loop;
        report "c_ff_number=3: giris " & integer'image(n) & " saat kenari sonra cikista";
        for k in 1 to 5 loop
            rx <= '0'; wait for 500 ns;
            for i in 0 to 7 loop rx <= std_logic(to_unsigned(k, 8)(i)); wait for 500 ns; end loop;
            rx <= '1'; wait for 2 us;
        end loop;
        report "5 bayt sonra leds_o = " & integer'image(to_integer(unsigned(led)));
        std.env.finish;
    end process;
end;
