// Bölüm 14.4: kaydırmayla ortalama ve >>> / bölme farkı. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum14_ortalama;
`include "ortalama_kitap.vh"   // kitaptaki üç satır
reg [15:0] r1, r2; assign s1 = r1; assign s2 = r2;
reg [7:0] a = 200, b = 100; wire [7:0] m8 = (a + b) >> 1; wire [7:0] t8 = a + b;
reg signed [7:0] n = -3; wire signed [7:0] k = n >>> 1; wire signed [7:0] bol = n / 2;
initial begin
    r1=10; r2=20; #1 $display("%0d %0d -> %0d", s1, s2, mean_val); r2=11; #1 $display("%0d %0d -> %0d", s1, s2, mean_val);
    r1=100; r2=100; #1 $display("%0d %0d -> %0d", s1, s2, mean_val);
    $display("8 bitte 200+100: toplam=%0d ortalama=%0d", t8, m8);
    $display("-3 >>> 1 = %0d   -3 / 2 = %0d", k, bol);
end
endmodule
