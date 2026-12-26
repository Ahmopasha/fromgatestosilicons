-- Bölüm 29.2: ders12/top.vhd; debounce'lu ve debounce'suz sayaç aynı sıçramalı girişle sürülür
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum29_kenar is
end;

architecture sim of tb_bolum29_kenar is
    signal clk, sicrama, btn : std_logic := '0';
    signal led : std_logic_vector (15 downto 0);
begin
    clk <= not clk after 5 us;          -- 100 kHz; c_timerlim = 100 tik = 1 ms
    DUT : entity work.top generic map (c_clkfreq => 100_000, c_debtime => 1000)
        port map (clk => clk, sw_i(0) => sicrama, sw_i(1) => sicrama, button_i => btn, led_o => led);
    process begin
        wait for 3 ms;
        for bas in 1 to 5 loop
            for i in 1 to 2 loop        -- iki kısa sıçrama, sonra 5 ms kararlı 1
                sicrama <= '1'; wait for 100 us;
                sicrama <= '0'; wait for 100 us;
            end loop;
            sicrama <= '1'; wait for 5 ms;
            sicrama <= '0'; wait for 5 ms;
        end loop;
        report "5 basis: debounce'lu sayac = " & integer'image(to_integer(unsigned(led(7 downto 0)))) & ", debounce'suz = " & integer'image(to_integer(unsigned(led(15 downto 8))));
        btn <= '1'; wait for 50 us;
        report "button_i=1 sonrasi led_o = " & to_hstring(led);
        std.env.finish;
    end process;
end;
