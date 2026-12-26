-- Bölüm 28.1'deki üç mux yazımı, ayrı ayrı sentezlenebilsin diye üç birime bölündü
library IEEE; use IEEE.STD_LOGIC_1164.ALL;
entity mux_kapi is port (a_i, b_i, s1_i : in std_logic; q1_o : out std_logic); end;
architecture a of mux_kapi is signal temp1, temp2 : std_logic; begin
temp1 <= not (a_i and s1_i);
temp2 <= not ((not s1_i) and b_i);
q1_o  <= not (temp1 and temp2);
end;
library IEEE; use IEEE.STD_LOGIC_1164.ALL;
entity mux_kosullu is port (c_i, d_i, s2_i : in std_logic; q2_o : out std_logic); end;
architecture a of mux_kosullu is begin
q2_o <= c_i when s2_i = '1' else d_i;
end;
library IEEE; use IEEE.STD_LOGIC_1164.ALL;
entity mux_process is port (e_i, f_i, s3_i : in std_logic; q3_o : out std_logic); end;
architecture a of mux_process is begin
process (s3_i, e_i, f_i) begin
    if (s3_i = '1') then q3_o <= e_i; else q3_o <= f_i; end if;
end process;
end;
