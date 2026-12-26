-- Bölüm 37.7: hızlıdan yavaşa (133,33 -> 100 MHz) bayrak aralığı kısaldıkça kaybolan bayraklar
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_bolum37_kayip is
    generic (N : integer := 3);
end;

architecture sim of tb_bolum37_kayip is
    signal clka, clkb, fa, fb : std_logic := '0';
    signal alinan : integer := 0;
begin
    clka <= not clka after 3.75 ns;
    clkb <= not clkb after 5 ns;
    DUT : entity work.cdc_flag generic map (N) port map (clka, fa, clkb, fb);
    process (clkb) begin
        if rising_edge(clkb) and fb = '1' then alinan <= alinan + 1; end if;
    end process;
    process
        variable once : integer;
    begin
        wait for 100 ns;
        for aralik in 1 to 5 loop
            once := alinan;
            for k in 1 to 1000 loop
                wait until falling_edge(clka); fa <= '1';
                if aralik > 1 then
                    wait until falling_edge(clka); fa <= '0';
                    for i in 1 to aralik - 2 loop wait until falling_edge(clka); end loop;
                end if;
            end loop;
            wait until falling_edge(clka); fa <= '0';
            wait for 200 ns;
            report "her " & integer'image(aralik) & " clka cevriminde bir (" & time'image(aralik * 7.5 ns) & "): 1000 bayraktan " & integer'image(alinan - once) & " alindi";
        end loop;
        std.env.finish;
    end process;
end;
