library IEEE; use IEEE.STD_LOGIC_1164.ALL;
entity latch is port (en, d : in std_logic; q : out std_logic); end;
architecture a of latch is begin
process (en, d) begin if en = '1' then q <= d; end if; end process;
end;
