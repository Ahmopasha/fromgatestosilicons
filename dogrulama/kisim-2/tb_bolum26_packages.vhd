-- Bölüm 26.2: packages.vhd (Synopsys paketleri) ve kitaptaki numeric_std karşılığı, 65.536 giriş çifti
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_bolum26_packages is
end;

architecture sim of tb_bolum26_packages is
    signal a, b, s0 : std_logic_vector (7 downto 0) := (others => '0');
    signal s_dut, s_std : std_logic;
begin
    DUT : entity work.packages port map (s0_i => a, s1_i => b, s_o => s_dut);
    -- kitaptaki numeric_std yazımı
    s0 <= std_logic_vector(unsigned(a) + unsigned(b));
    process (s0) begin
        if unsigned(s0) > 20 then s_std <= '1'; else s_std <= '0'; end if;
    end process;
    process
        variable hata : integer := 0;
        variable bek : std_logic;
    begin
        for i in 0 to 255 loop
            for j in 0 to 255 loop
                a <= std_logic_vector(to_unsigned(i, 8)); b <= std_logic_vector(to_unsigned(j, 8));
                wait for 1 ns;
                bek := '1' when ((i + j) mod 256) > 20 else '0';
                if s_dut /= bek or s_std /= bek then hata := hata + 1; end if;
                if i = 255 and j = 1 then report "255 + 1 -> s_o = " & std_logic'image(s_dut); end if;
            end loop;
        end loop;
        report "packages.vhd ve numeric_std yazimi: 65536 giris cifti, hata = " & integer'image(hata);
        std.env.finish;
    end process;
end;
