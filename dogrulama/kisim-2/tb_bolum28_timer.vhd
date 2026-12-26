-- Bölüm 28.2: dört anahtar konumunda sayacın artış aralığı (c_clkfreq = 1000)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum28_timer is
end;

architecture sim of tb_bolum28_timer is
    signal clk : std_logic := '0';
    signal sw : std_logic_vector (1 downto 0) := "00";
    signal counter : std_logic_vector (7 downto 0);
begin
    clk <= not clk after 5 ns;
    DUT : entity work.top generic map (c_clkfreq => 1000) port map (clk => clk, sw => sw, counter => counter);
    process
        variable t0 : time;
    begin
        wait for 1 ns;
        for k in 0 to 3 loop
            sw <= std_logic_vector(to_unsigned(k, 2));
            wait on counter; t0 := now;
            wait on counter;
            report "sw=" & to_string(sw) & " -> sayac " & integer'image((now - t0) / 10 ns) & " cevrimde bir artti";
        end loop;
        sw <= "11";
        for i in 1 to 300 loop
            wait on counter;
            if counter = x"00" then report "255'ten sonraki deger 0"; std.env.finish; end if;
        end loop;
        report "HATA: sarma gorulmedi" severity failure;
    end process;
end;
