-- yükleme darbesinden sonra ilk değere kaç kaydırmada dönüldüğü sayılır
GOZLEMCI : process
    variable ilk : std_logic_vector (c_datawidth-1 downto 0);
    variable n   : integer := 0;
begin
    wait until falling_edge(load_i);
    wait until falling_edge(clk);
    ilk := number_o;
    loop
        wait until falling_edge(clk);
        n := n + 1;
        assert conv_integer(number_o) /= 0 report "HATA: 0 degeri" severity error;
        if number_o = ilk then
            report "polinom=" & to_string(poly_i) & " ilk deger=" & to_string(ilk) & " -> " & integer'image(n) & " kaydirmada tekrar";
            exit;
        end if;
    end loop;
    wait;
end process;
