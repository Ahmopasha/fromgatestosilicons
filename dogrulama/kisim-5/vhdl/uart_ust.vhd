-- Bölüm 109.7: Ders 17 ve 18'deki UART vericisi ve alıcısı tek çipte. Baud hızı kart örneğindeki gibi 115.200, saat 100 MHz.
library ieee;
use ieee.std_logic_1164.all;

entity uart_ust is
	generic (c_clkfreq : integer := 100_000_000; c_baudrate : integer := 115_200);
	port (
		clk            : in  std_logic;
		rst_i          : in  std_logic;                     -- yalnızca reset'li sürümde bağlıdır
		din_i          : in  std_logic_vector(7 downto 0);
		tx_start_i     : in  std_logic;
		tx_o           : out std_logic;
		tx_done_tick_o : out std_logic;
		rx_i           : in  std_logic;
		dout_o         : out std_logic_vector(7 downto 0);
		rx_done_tick_o : out std_logic
	);
end uart_ust;

architecture yapi of uart_ust is
begin
	VERICI : entity work.uart_tx generic map (c_clkfreq, c_baudrate, 1)
		port map (clk => clk, din_i => din_i, tx_start_i => tx_start_i, tx_o => tx_o, tx_done_tick_o => tx_done_tick_o);
	ALICI : entity work.uart_rx generic map (c_clkfreq, c_baudrate)
		port map (clk => clk, rx_i => rx_i, dout_o => dout_o, rx_done_tick_o => rx_done_tick_o);
end yapi;
