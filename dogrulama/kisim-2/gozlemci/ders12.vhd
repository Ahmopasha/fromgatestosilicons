GOZLEMCI : process (signal_i, signal_o)
    variable g : integer := 0;
begin
    if signal_i'event then g := g + 1; end if;
    if signal_o'event then
        report "signal_o -> " & std_logic'image(signal_o) & "  t=" & time'image(now) & "  (o ana kadar signal_i " & integer'image(g) & " kez degisti)";
    end if;
end process;
