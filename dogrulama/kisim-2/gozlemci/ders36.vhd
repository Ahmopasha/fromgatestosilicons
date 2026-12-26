-- tx_o'dan çıkan baytlar
GOZLEMCI : process
    variable b : std_logic_vector (7 downto 0);
begin
    wait until falling_edge(tx_o);
    wait for baud_115200*3/2;
    for i in 0 to 7 loop b(i) := tx_o; wait for baud_115200; end loop;
    report "tx bayti = " & to_hstring(b);
end process;
