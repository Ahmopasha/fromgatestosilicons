// Ek D.5'teki "aynı görünüp aynı olmayan" noktalar, Verilog yüzü
`timescale 1ns/1ps
module farklar;
  reg [1:0] a = 2'b01, b = 2'b10; reg clk; integer kenar = 0; reg ilk;
  reg [7:0] asagi = 8'hC1; reg [0:7] yukari; reg [3:0] dar; reg [7:0] genis;
  always @(posedge clk) begin kenar = kenar + 1; $display("  posedge, clk=%b, t=%0t", clk, $time); end
  initial begin
    $display("a & b = %b, {a,b} = %b", a & b, {a, b});
    $display("ilk degeri olmayan reg = %b", ilk);
    yukari = asagi; $display("C1 [7:0] -> [0:7]: deger %h, asagi[0]=%b, yukari[0]=%b", yukari, asagi[0], yukari[0]);
    dar = 8'hA5; genis = 4'hF; $display("8 bit A5 -> 4 bit: %h, 4 bit F -> 8 bit: %h", dar, genis);
    #10 clk = 1; #10 clk = 0; #10 clk = 1'bx; #10 clk = 1; #10 clk = 0; #10 clk = 1'bz; #10 clk = 1;
    #1 $display("posedge sayisi = %0d", kenar);
  end
endmodule
