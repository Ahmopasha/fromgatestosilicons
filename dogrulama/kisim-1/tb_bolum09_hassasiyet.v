// Bölüm 9.3: eksik hassasiyet listesi. Modüller kitaptan çıkarılır. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum09_hassasiyet;
reg a, b; wire q1, q2;
buggy_and B (a, b, q1); fixed_and F (a, b, q2);
initial begin
    a = 0; b = 1; #5 a = 1; #1 $display("t=%0t a=%b b=%b -> buggy_and=%b fixed_and=%b", $realtime, a, b, q1, q2);
    #4 b = 0; #1 $display("t=%0t a=%b b=%b -> buggy_and=%b fixed_and=%b", $realtime, a, b, q1, q2);
    #4 a = 0; #1 $display("t=%0t a=%b b=%b -> buggy_and=%b fixed_and=%b", $realtime, a, b, q1, q2);
end
endmodule
