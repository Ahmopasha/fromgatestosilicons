-- Bölüm 26.3: çoklu sürücü ve aynı süreçte iki atama
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_bolum26_surucu is
end;

architecture sim of tb_bolum26_surucu is
    signal a, b : std_logic := '0';
    signal cift, tek : std_logic;
begin
    cift <= a;              -- iki ayrı eşzamanlı atama: çoklu sürücü
    cift <= b;
    process (all) begin     -- aynı süreçte iki atama: son atama geçerli
        tek <= a;
        tek <= b;
    end process;
    process begin
        for k in 0 to 3 loop
            a <= '1' when k / 2 = 1 else '0'; b <= '1' when k mod 2 = 1 else '0';
            wait for 1 ns;
            report "a=" & std_logic'image(a) & " b=" & std_logic'image(b) & " -> iki surucu " & std_logic'image(cift) & ", ayni surecte iki atama " & std_logic'image(tek);
        end loop;
        std.env.finish;
    end process;
end;
