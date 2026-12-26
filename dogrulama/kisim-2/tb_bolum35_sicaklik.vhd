-- Bölüm 35.4: ders28/top.vhd; sensör modeli FF 80 (-1 derece), 1A 38 ve E6 40 döndürür, UART baytları çözülür
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum35_sicaklik is
end;

architecture sim of tb_bolum35_sicaklik is
    constant P : time := 250 ns;                -- 4 MHz; 250 ms = 1.000.000 çevrim
    constant BIT_S : time := 34 * P;            -- 4 MHz / 115200 = 34
    signal clk : std_logic := '0';
    signal sda, scl : std_logic;
    signal tx : std_logic;
    signal led : std_logic_vector (15 downto 0);
    type t_veri is array (natural range <>) of std_logic_vector (15 downto 0);
    constant veri : t_veri := (x"FF80", x"1A38", x"E640");
begin
    clk <= not clk after P/2;
    DUT : entity work.top generic map (CLKFREQ => 4_000_000) port map (clk, '1', sda, scl, tx, led);
    scl <= 'H';                                 -- pull-up dirençleri
    sda <= 'H';
    -- ADT7420 modeli: adresi denetler, yazma işleminde ACK verir, okumada iki bayt gönderir
    SENSOR : process
        variable adr : std_logic_vector (7 downto 0);
        variable w : std_logic_vector (15 downto 0);
        variable n : integer := 0;
    begin
        sda <= 'Z';
        wait until falling_edge(sda) and to_X01(scl) = '1';                 -- start
        for i in 7 downto 0 loop wait until to_X01(scl) = '1'; adr(i) := to_X01(sda); wait until scl = '0'; end loop;
        assert adr(7 downto 1) = "1001011" report "HATA: adres " & to_hstring(adr) severity error;
        wait for 100 ns; sda <= '0'; wait until to_X01(scl) = '1'; wait until scl = '0'; wait for 100 ns; sda <= 'Z';
        if adr(0) = '1' then
            w := veri(n mod 3); n := n + 1;
            for b in 1 downto 0 loop
                for i in 7 downto 0 loop
                    sda <= '0' when w(b*8+i) = '0' else 'Z';
                    wait until to_X01(scl) = '1'; wait until scl = '0'; wait for 100 ns;
                end loop;
                sda <= 'Z'; wait until to_X01(scl) = '1';
                report "master 9. bit = " & std_logic'image(to_X01(sda));
                if b = 1 then wait until scl = '0'; wait for 100 ns; end if;
            end loop;
        end if;
        wait until to_X01(scl) = '1' and to_X01(sda) = '1' and sda'event;   -- stop
    end process;
    UART : process
        variable b1, b2 : std_logic_vector (7 downto 0);
        procedure al (b : out std_logic_vector (7 downto 0)) is
        begin
            wait until falling_edge(tx); wait for BIT_S * 3 / 2;
            for i in 0 to 7 loop b(i) := tx; wait for BIT_S; end loop;
        end;
    begin
        al(b1); al(b2);
        report "UART: " & to_hstring(b1) & " " & to_hstring(b2) & " -> " & integer'image(to_integer(signed(std_logic_vector'(b1 & b2)))) & "/16 derece";
    end process;
    process begin wait for 800 ms; std.env.finish; end process;
end;
