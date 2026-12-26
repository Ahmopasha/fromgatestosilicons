GOZLEMCI : process (clk) begin
    if rising_edge(clk) and rx_done_tick_o = '1' then
        report "alinan bayt = " & to_hstring(dout_o) & "  t=" & time'image(now);
    end if;
end process;
