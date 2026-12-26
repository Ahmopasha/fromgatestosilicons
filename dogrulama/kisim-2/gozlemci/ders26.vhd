GOZLEMCI : process (sclk_o, cs_o)
    variable b : std_logic_vector (7 downto 0);
    variable n : integer := 0;
begin
    if falling_edge(cs_o) then report "CS 0  t=" & time'image(now); n := 0; end if;
    if rising_edge(cs_o) then report "CS 1  t=" & time'image(now); end if;
    if rising_edge(sclk_o) then
        b := b(6 downto 0) & mosi_o; n := n + 1;
        if n mod 8 = 0 then report "MOSI bayti " & integer'image(n/8) & " = " & to_hstring(b); end if;
    end if;
end process;
GOZLEMCI2 : process (ready_o) begin
    if ready_o = '1' then
        report "ready_o: ax=" & to_hstring(ax_o) & " ay=" & to_hstring(ay_o) & " az=" & to_hstring(az_o);
    end if;
end process;
