library IEEE; use IEEE.STD_LOGIC_1164.ALL;
entity eksik is port (clk, data : in std_logic; led_o : out std_logic); end;
architecture a of eksik is begin
process (clk) begin led_o <= data; end process;
end;
