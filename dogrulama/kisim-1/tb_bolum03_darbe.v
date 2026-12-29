// Bölüm 3.4: konsensüs terimi ve kısa darbe. Her kapı 1 ns gecikmeli. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum03_darbe;
reg x, y, z; wire xn, a, b, c, f, g;
not #1 (xn, x); and #1 (a, x, y); and #1 (b, xn, z); and #1 (c, y, z);
or #1 (f, a, b);      // F = xy + x'z
or #1 (g, a, b, c);   // F = xy + x'z + yz
integer nf = 0, ng = 0;
always @(f) if ($realtime > 10) begin nf = nf + 1; $display("t=%0t F degisti: %b", $realtime, f); end
always @(g) if ($realtime > 10) begin ng = ng + 1; $display("t=%0t G degisti: %b", $realtime, g); end
initial begin
    $timeformat(-9, 0, " ns", 0);
    x = 1; y = 1; z = 1; #20 $display("t=%0t x 1'den 0'a iner (y=z=1)  F=%b G=%b", $realtime, f, g);
    x = 0; #20 $display("t=%0t x 0'dan 1'e cikar            F=%b G=%b", $realtime, f, g);
    x = 1; #20 $display("degisim sayisi: konsensus terimsiz %0d, terimle %0d", nf, ng);
end
endmodule
