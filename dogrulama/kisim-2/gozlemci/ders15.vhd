-- her ayarın dördüncü 1 ms'lik periyodunda pwm_o'nun 1 kaldığı saat çevrimleri sayılır
GOZLEMCI : process
    variable y : integer;
begin
    for d in 1 to 7 loop
        wait for 3 ms;
        y := 0;
        for i in 1 to c_clkfreq/c_pwmfreq loop
            wait until rising_edge(clk);
            if pwm_o = '1' then y := y + 1; end if;
        end loop;
        report "duty=" & integer'image(CONV_INTEGER(duty_cycle_i)) & " -> 1'de " & integer'image(y) & "/" & integer'image(c_clkfreq/c_pwmfreq) & " cevrim";
        wait for 1 ms;
    end loop;
    wait;
end process;
