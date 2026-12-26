-- Bölüm 29.4: bcd_incrementor (0-59 ve 0-99), bcd_to_sevenseg ve ders46 fonksiyonu
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.pck_bcd_2_7segment.bcd_2_7segment;

entity tb_bolum29_bcd is
end;

architecture sim of tb_bolum29_bcd is
    signal clk, inc, rst : std_logic := '0';
    signal b5, o5, b9, o9, bcd : std_logic_vector (3 downto 0) := x"0";
    signal seg : std_logic_vector (7 downto 0);
begin
    clk <= not clk after 5 ns;
    D5 : entity work.bcd_incrementor generic map (9, 5) port map (clk, inc, rst, b5, o5);
    D9 : entity work.bcd_incrementor generic map (9, 9) port map (clk, inc, rst, b9, o9);
    S : entity work.bcd_to_sevenseg port map (bcd, seg);
    process
        variable hata : integer := 0;
        impure function deger (o, b : std_logic_vector) return integer is
        begin return to_integer(unsigned(o)) * 10 + to_integer(unsigned(b)); end;
    begin
        rst <= '1'; wait until falling_edge(clk);
        rst <= '0'; inc <= '1';
        for k in 1 to 250 loop
            wait until falling_edge(clk);
            if deger(o5, b5) /= k mod 60 or deger(o9, b9) /= k mod 100 then hata := hata + 1; end if;
            if k = 59 or k = 60 then report "c_onlarlim=5, " & integer'image(k) & ". darbe: " & to_hstring(o5) & to_hstring(b5); end if;
            if k = 99 or k = 100 then report "c_onlarlim=9, " & integer'image(k) & ". darbe: " & to_hstring(o9) & to_hstring(b9); end if;
        end loop;
        report "250 artis, hata = " & integer'image(hata);
        rst <= '1'; wait until falling_edge(clk);
        report "increment ve reset ayni anda: " & to_hstring(o5) & to_hstring(b5);
        hata := 0;
        for k in 0 to 15 loop
            bcd <= std_logic_vector(to_unsigned(k, 4)); wait for 1 ns;
            if seg /= bcd_2_7segment(bcd) then hata := hata + 1; end if;
        end loop;
        report "bcd_to_sevenseg = paketteki fonksiyon: 16 giris, fark = " & integer'image(hata);
        std.env.finish;
    end process;
end;
