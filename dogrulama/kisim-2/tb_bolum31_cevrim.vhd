-- Bölüm 31.3 alıştırması: uart_tx -> uart_rx, 256 bayt; ayrıca alıcı baud farkına karşı denenir
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum31_cevrim is
    generic (stopbit : integer := 1);
end;

architecture sim of tb_bolum31_cevrim is
    signal clk, basla, hat, bitti, geldi : std_logic := '0';
    signal din, dout : std_logic_vector (7 downto 0) := x"00";
    signal hizli_hat, geldi2 : std_logic := '1';
    signal dout2 : std_logic_vector (7 downto 0);
begin
    clk <= not clk after 5 ns;
    TX : entity work.uart_tx generic map (100_000_000, 1_000_000, stopbit) port map (clk, din, basla, hat, bitti);
    RX : entity work.uart_rx generic map (100_000_000, 1_000_000) port map (clk, hat, dout, geldi);
    RX2 : entity work.uart_rx generic map (100_000_000, 1_000_000) port map (clk, hizli_hat, dout2, geldi2);
    process
        variable hata : integer := 0;
        variable v : std_logic_vector (7 downto 0);
        variable t : time;
    begin
        wait for 100 ns;
        for k in 0 to 255 loop
            wait until falling_edge(clk); din <= std_logic_vector(to_unsigned(k, 8)); basla <= '1';
            wait until falling_edge(clk); basla <= '0'; din <= x"00";   -- veri gönderim sırasında değişir
            wait until rising_edge(geldi); wait for 1 ns;
            if dout /= std_logic_vector(to_unsigned(k, 8)) then hata := hata + 1; end if;
            if bitti = '0' then wait until bitti = '1'; end if;
        end loop;
        report "c_stopbit=" & integer'image(stopbit) & ": 256 bayt gonderildi, hata = " & integer'image(hata);
        -- gönderenin bit süresi yüzde birkaç farklıyken 256 bayt
        for yuzde in -7 to 7 loop
            hata := 0; t := 1 us + yuzde * 10 ns;
            for k in 0 to 255 loop
                v := std_logic_vector(to_unsigned(k, 8));
                hizli_hat <= '0'; wait for t;
                for i in 0 to 7 loop hizli_hat <= v(i); wait for t; end loop;
                hizli_hat <= '1'; wait for 3 us;
                if dout2 /= v then hata := hata + 1; end if;
            end loop;
            report "bit suresi farki %" & integer'image(yuzde) & ": yanlis alinan bayt " & integer'image(hata) & "/256";
        end loop;
        std.env.finish;
    end process;
end;
