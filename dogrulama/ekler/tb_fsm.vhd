-- Ek D.3 durum makinesi (VHDL): önce kitaptaki dizi, sonra 1000 adımlık sözde rastgele dizi (tb_fsm.v ile aynı).
library ieee; use ieee.std_logic_1164.all; use std.textio.all; use std.env.all;
entity tb_fsm is end entity;
architecture sim of tb_fsm is
  constant dizi : std_logic_vector(0 to 11) := "011011101100";
  signal clk, x, y : std_logic := '0'; signal rst : std_logic := '1';
begin
  dut : entity work.fsm port map (clk => clk, rst => rst, x => x, y => y);
  clk <= not clk after 5 ns;
  process
    variable l : line; variable r : integer := 1;
  begin
    wait until falling_edge(clk); rst <= '0';
    for i in 0 to 1011 loop
      if i < 12 then x <= dizi(i);
      else r := (r * 1103 + 12345) mod 65536; if (r / 256) mod 2 = 1 then x <= '1'; else x <= '0'; end if; end if;
      wait until rising_edge(clk); wait for 1 ns;
      write(l, "adim " & integer'image(i) & " x="); write(l, x); write(l, string'(" y=")); write(l, y); writeline(output, l);
      wait until falling_edge(clk);
    end loop;
    finish;
  end process;
end architecture;
