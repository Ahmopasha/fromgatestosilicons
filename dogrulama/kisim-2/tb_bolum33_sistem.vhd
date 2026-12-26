-- Bölüm 33.2: ders22/top.vhd'nin yazma-okuma zinciri (komutlar UART'tan bit bit sürülür)
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum33_sistem is
end;

architecture sim of tb_bolum33_sistem is
    constant T : time := 100 ns;            -- 10 Mbaud
    signal clk : std_logic := '0';
    signal rx, tx, geldi : std_logic := '1';
    signal bayt : std_logic_vector (7 downto 0);
    signal yanit : string (1 to 8) := "--------";
    signal sil : boolean := false;
begin
    clk <= not clk after 5 ns;
    DUT : entity work.top generic map (c_baudrate => 10_000_000) port map (clk => clk, rx_i => rx, tx_o => tx);
    COZ : entity work.uart_rx generic map (100_000_000, 10_000_000) port map (clk, tx, bayt, geldi);
    process (clk) begin
        if rising_edge(clk) then
            if sil then yanit <= "--------";
            elsif geldi = '1' then yanit <= yanit(3 to 8) & to_hstring(bayt); end if;
        end if;
    end process;
    process
        procedure komut (k : std_logic_vector (31 downto 0)) is
        begin
            for b in 3 downto 0 loop
                rx <= '0'; wait for T;
                for i in 0 to 7 loop rx <= k(b*8+i); wait for T; end loop;
                rx <= '1'; wait for 2*T;
            end loop;
        end;
        procedure oku (k : std_logic_vector (31 downto 0); bek : string) is
        begin
            sil <= true; wait for 20 ns; sil <= false; komut(k); wait for 60*T;
            report "komut " & to_hstring(k) & " -> yanit " & yanit & "  (beklenen " & bek & ")";
        end;
    begin
        wait for 1 us;
        komut(x"0A001122"); oku(x"0B000000", "0B001122");
        komut(x"0A013344"); oku(x"0B010000", "0B013344");
        oku(x"0B000000", "0B001122");
        oku(x"0B000000", "0B001122");
        oku(x"0B010000", "0B013344");
        std.env.finish;
    end process;
end;
