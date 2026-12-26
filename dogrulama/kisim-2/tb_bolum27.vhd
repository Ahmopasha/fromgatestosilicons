-- Bölüm 27.1: nbit_adder, N = 8, bütün girişler
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum27 is
end;

architecture sim of tb_bolum27 is
    signal a, b, s : std_logic_vector (7 downto 0) := (others => '0');
    signal ci, co : std_logic := '0';
begin
    DUT : entity work.nbit_adder generic map (N => 8)
        port map (a_i => a, b_i => b, carry_i => ci, sum_o => s, carry_o => co);
    process
        variable hata : integer := 0;
        variable c : integer;
    begin
        for k in 0 to 1 loop
            ci <= '1' when k = 1 else '0';
            for i in 0 to 255 loop
                for j in 0 to 255 loop
                    a <= std_logic_vector(to_unsigned(i, 8)); b <= std_logic_vector(to_unsigned(j, 8));
                    wait for 1 ns;
                    if to_integer(unsigned(co & s)) /= i + j + k then hata := hata + 1; end if;
                end loop;
            end loop;
        end loop;
        report "nbit_adder N=8: 131072 giris, hata = " & integer'image(hata);
        std.env.finish;
    end process;
end;
