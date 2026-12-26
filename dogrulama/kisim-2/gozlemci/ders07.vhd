-- her uyarıcıdan 10 ns sonra 9 bitlik toplam, kitaptaki assert ifadesiyle denetlenir
GOZLEMCI : process
    variable c, sayi, hata : integer := 0;
begin
    wait for 10 ns;
    loop
        if BTNL = '1' then c := 1; else c := 0; end if;
        assert conv_integer(LED) = conv_integer(SW(7 downto 0)) + conv_integer(SW(15 downto 8)) + c
            report "HATA: toplama yanlis" severity error;
        if conv_integer(LED) /= conv_integer(SW(7 downto 0)) + conv_integer(SW(15 downto 8)) + c then hata := hata + 1; end if;
        sayi := sayi + 1;
        if SW = x"9274" and BTNL = '1' then
            report "SW=9274 BTNL=1 -> LED=" & integer'image(conv_integer(LED));
        end if;
        if sayi = 514 then report integer'image(sayi) & " girdi denetlendi, hata = " & integer'image(hata); end if;
        wait for 20 ns;
    end loop;
end process;
