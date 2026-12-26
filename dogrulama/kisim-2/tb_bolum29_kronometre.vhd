-- Bölüm 29.3-29.4 ve 30.2: ders14 ve ders46 üst modülleri, c_clkfreq = 100_000 ile ölçeklenmiş
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum29_kronometre is
end;

architecture sim of tb_bolum29_kronometre is
    signal clk, bas, sil : std_logic := '0';
    signal seg, an : std_logic_vector (7 downto 0);
    type t_hane is array (0 to 5) of integer;
    signal hane : t_hane := (others => -1);
    function coz (s : std_logic_vector (7 downto 0)) return integer is
    begin
        case s(7 downto 1) is
            when "0000001" => return 0;  when "1001111" => return 1;  when "0010010" => return 2;
            when "0000110" => return 3;  when "1001100" => return 4;  when "0100100" => return 5;
            when "0100000" => return 6;  when "0001111" => return 7;  when "0000000" => return 8;
            when "0000100" => return 9;  when others => return -1;
        end case;
    end;
begin
    clk <= not clk after 5 us;
    DUT : entity work.top generic map (c_clkfreq => 100_000)
        port map (clk => clk, start_i => bas, reset_i => sil, seven_seg_o => seg, anodes_o => an);
    -- ekranı okuyan gözlemci: etkin anodun hanesi çözülür
    process begin
        wait on an; wait for 100 us;
        for i in 0 to 5 loop
            if an(i) = '0' then hane(i) <= coz(seg); end if;
        end loop;
        assert an(7 downto 6) = "11" report "HATA: kullanilmayan anot etkin" severity error;
    end process;
    process
        procedure yaz (m : string) is
        begin
            report m & ": " & integer'image(hane(5)) & integer'image(hane(4)) & "." & integer'image(hane(3)) & integer'image(hane(2)) & "." & integer'image(hane(1)) & integer'image(hane(0));
        end;
    begin
        wait for 20 ms; yaz("baslangic (dakika.saniye.salise)");
        bas <= '1'; wait for 20 ms; bas <= '0';
        wait for 62 sec + 340 ms; bas <= '1'; wait for 20 ms; bas <= '0';
        wait for 20 ms; yaz("62,36 s calisip durduruldu");
        wait for 1 sec; yaz("1 s beklendi");
        sil <= '1'; wait for 20 ms; sil <= '0'; wait for 20 ms; yaz("reset");
        std.env.finish;
    end process;
end;
