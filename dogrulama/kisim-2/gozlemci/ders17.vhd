-- start kenarından sonra her 100 ns'lik aralığın ortası örneklenir
GOZLEMCI : process
    variable b : std_logic_vector (0 to 10);
    variable s : string (1 to 11);
begin
    wait until falling_edge(tx_o);
    report "start biti t=" & time'image(now);
    wait for 50 ns;
    for i in 0 to 10 loop
        s(i+1) := std_logic'image(tx_o)(2);
        wait for 100 ns;
    end loop;
    report "hat (start, d0..d7, stop, stop) = " & s;
end process;
GOZLEMCI2 : process (tx_done_tick_o) begin
    if tx_done_tick_o = '1' then report "tx_done_tick_o t=" & time'image(now); end if;
end process;
