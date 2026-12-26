GOZLEMCI : process (clka, clkb, now_bitis)
    variable gonderilen, alinan : integer := 0;
    variable onceki : time := 0 ns;
    variable enaz : time := 1 sec;
begin
    if rising_edge(clka) and flaga_i = '1' then
        gonderilen := gonderilen + 1;
        if gonderilen > 1 and now - onceki < enaz then enaz := now - onceki; end if;
        onceki := now;
    end if;
    if rising_edge(clkb) and flagb_o = '1' then alinan := alinan + 1; end if;
    if now_bitis'event then
        report "gonderilen bayrak = " & integer'image(gonderilen) & ", alinan = " & integer'image(alinan) & ", en kisa aralik = " & time'image(enaz);
    end if;
end process;
now_bitis <= '1' after BITIS;
