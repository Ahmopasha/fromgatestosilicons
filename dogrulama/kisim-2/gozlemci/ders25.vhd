GOZLEMCI : process (data_ready_o) begin
    if data_ready_o = '1' then report "miso_data_o = " & to_hstring(miso_data_o) & "  t=" & time'image(now); end if;
end process;
-- Mode 0: MOSI yükselen kenarda örneklenir
GOZLEMCI2 : process (sclk_o)
    variable b : std_logic_vector (7 downto 0);
    variable n : integer := 0;
begin
    if rising_edge(sclk_o) then
        b := b(6 downto 0) & mosi_o; n := n + 1;
        if n mod 8 = 0 then report "MOSI bayti " & to_hstring(b); end if;
    end if;
end process;
