-- Ek E.1'deki iskeletin çağırdığı örnek tasarım: girişi bir çevrim geciktirir.
library ieee; use ieee.std_logic_1164.all;
entity tasarim is
  generic ( c_clkfreq : integer := 100_000_000 );
  port ( clk : in std_logic; giris_i : in std_logic_vector(7 downto 0); cikis_o : out std_logic_vector(7 downto 0) );
end entity;
architecture rtl of tasarim is begin
  process (clk) begin if rising_edge(clk) then cikis_o <= giris_i; end if; end process;
end architecture;
