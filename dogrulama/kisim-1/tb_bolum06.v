// Bölüm 6.2: ornek1/ornek2/ornek3, 8 giriş birleşimi. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum06;
reg x, y, z; wire f1, f2u, f2k; integer i; reg b; integer hata = 0;
ornek1 U1 (.x(x), .y(y), .z(z), .F1(f1));
ornek2 U2 (.x(x), .y(y), .z(z), .F2(f2u));
ornek3 U3 (.x(x), .y(y), .z(z), .F2(f2k));
initial begin
    $display(" x y z | F1(bekl) F1 | F2_uzun F2_kisa (esit mi?)");
    for (i = 0; i < 8; i = i + 1) begin
        {x, y, z} = i[2:0]; b = x | (~y & z); #1;
        if (f1 !== b || f2u !== f2k || f2u !== ((~x & z) | (x & ~y))) hata = hata + 1;
        $display(" %b %b %b |    %b      %b  |    %b       %b          %s", x, y, z, b, f1, f2u, f2k,
                 (f1 === b && f2u === f2k) ? "OK" : "HATA");
    end
    $display("hata = %0d", hata);
end
endmodule
