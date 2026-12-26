GOZLEMCI : process (A, E, sum) begin
    report "t=" & time'image(now) & " A=" & to_hstring(A) & " E=" & to_hstring(E) & " sum=" & to_hstring('0' & sum);
end process;
