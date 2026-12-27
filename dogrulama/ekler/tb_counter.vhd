-- Ek D.2 sayacı (VHDL). tb_counter.v ile aynı girişleri sürer, aynı satırları yazar.
library ieee; use ieee.std_logic_1164.all; use std.textio.all; use std.env.all;
entity tb_counter is end entity;
architecture sim of tb_counter is
  signal clk, rst, tc : std_logic := '0'; signal en : std_logic := '1'; signal q : std_logic_vector(3 downto 0);
begin
  dut : entity work.counter generic map (N => 4) port map (clk => clk, rst => rst, en => en, q => q, tc => tc);
  clk <= not clk after 5 ns;
  process
    variable l : line;
  begin
    for i in 0 to 39 loop
      if i >= 18 and i < 22 then en <= '0'; else en <= '1'; end if;   -- 18-21: sayma izni kapalı
      if i = 25 then rst <= '1'; else rst <= '0'; end if;             -- 25: senkron sıfırlama
      wait until rising_edge(clk); wait for 1 ns;
      write(l, "cev " & integer'image(i) & " q="); write(l, q); write(l, string'(" tc=")); write(l, tc); writeline(output, l);
      wait until falling_edge(clk);
    end loop;
    finish;
  end process;
end architecture;
