-- hattı bağımsız olarak çözer: start, stop ve her dokuz bitlik grup
GOZLEMCI : process (SCL, SDA)
    variable b : std_logic_vector (8 downto 0);
    variable n : integer := 0;
begin
    if SDA'event and to_X01(SCL) = '1' and not SCL'event then
        if to_X01(SDA) = '0' then report "START t=" & time'image(now); n := 0;
        else report "STOP  t=" & time'image(now); end if;
    end if;
    if SCL'event and to_X01(SCL) = '1' and SCL'last_value = '0' then
        b := b(7 downto 0) & to_X01(SDA); n := n + 1;
        if n = 9 then
            n := 0;
            report "hat: bayt=" & to_hstring(b(8 downto 1)) & " 9. bit=" & std_logic'image(b(0));
        end if;
    end if;
end process;
GOZLEMCI2 : process (INTERRUPT) begin
    if INTERRUPT = '1' then report "TEMP = " & to_string(TEMP) & "  t=" & time'image(now); end if;
end process;
