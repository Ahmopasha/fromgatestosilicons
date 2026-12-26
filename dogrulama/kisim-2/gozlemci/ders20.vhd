GOZLEMCI : process (addra, douta) begin
    if now > 130 ns then
        report "t=" & time'image(now) & " addra=" & to_hstring('0' & addra) & " douta=" & to_hstring(douta);
    end if;
end process;
