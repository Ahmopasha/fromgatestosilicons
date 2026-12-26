-- Bölüm 28.1: aynı mux'ın üç yazımı ve eksik duyarlılık listesi
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_bolum28_mux is
end;

architecture sim of tb_bolum28_mux is
    signal a, b, s : std_logic := '0';
    signal q1, q2, q3, eksik, tam : std_logic;
begin
    DUT : entity work.mux2x1 port map (a_i => a, b_i => b, s1_i => s, c_i => a, d_i => b, s2_i => s,
                                       e_i => a, f_i => b, s3_i => s, q1_o => q1, q2_o => q2, q3_o => q3);
    process (s, a) begin            -- b listede yok
        if s = '1' then eksik <= a; else eksik <= b; end if;
    end process;
    process (all) begin
        if s = '1' then tam <= a; else tam <= b; end if;
    end process;
    process
        variable hata : integer := 0;
        variable bek : std_logic;
    begin
        for k in 0 to 7 loop
            s <= '1' when k / 4 = 1 else '0'; a <= '1' when (k / 2) mod 2 = 1 else '0'; b <= '1' when k mod 2 = 1 else '0';
            wait for 1 ns;
            bek := a when s = '1' else b;
            if q1 /= bek or q2 /= bek or q3 /= bek or tam /= bek then hata := hata + 1; end if;
        end loop;
        report "uc yazim: 8 giris, hata = " & integer'image(hata);
        s <= '0'; a <= '0'; b <= '0'; wait for 1 ns;
        b <= '1'; wait for 1 ns;
        report "s=0 iken b 0->1: process(all) " & std_logic'image(tam) & ", listede b yok " & std_logic'image(eksik);
        std.env.finish;
    end process;
end;
