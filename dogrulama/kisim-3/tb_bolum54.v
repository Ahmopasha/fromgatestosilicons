// Bölüm 54: çarpıcılar
`timescale 1ns/1ps
module izle_mults; initial #1 forever begin $display("%0d x %0d = %0d  %h", tb_mults.a_i, tb_mults.b_i, tb_mults.mul_o, tb_mults.mul_o); #10; end endmodule
module izle_multu; initial #1 forever begin $display("%0d x %0d = %0d", tb_multu.a_i, tb_multu.b_i, tb_multu.mul_o); #10; end endmodule
module tb_bolum54;
  reg [31:0] a, b; reg [3:0] a4, b4; wire [63:0] u; wire signed [63:0] s; wire [7:0] u4;
  integer i, hu = 0, hs = 0, h4 = 0, alt = 0;
  multu U(.a_i(a), .b_i(b), .mul_o(u)); mults S(.a_i(a), .b_i(b), .mul_o(s)); multu #(4) U4(.a_i(a4), .b_i(b4), .mul_o(u4));
  initial begin
    for (i = 0; i < 20000; i = i + 1) begin a = $random; b = $random; #1;
      if (u !== {32'b0, a} * {32'b0, b}) hu = hu + 1;
      if (s !== {{32{a[31]}}, a} * {{32{b[31]}}, b}) hs = hs + 1;
      if (u[31:0] !== s[31:0]) alt = alt + 1; end
    for (i = 0; i < 256; i = i + 1) begin {a4, b4} = i; #1 if (u4 !== a4 * b4) h4 = h4 + 1; end
    a = 32'hFFFFFFFF; b = a; a4 = 14; b4 = 10; #1;
    $display("max x max = %0d (isaretli: %0d);  14 x 10 = %0d = %b", u, s, u4, u4);
    $display("20000 rastgele: isaretsiz hata=%0d isaretli hata=%0d alt 32 bit farki=%0d; 4x4 bit 256 giris hata=%0d", hu, hs, alt, h4);
  end
endmodule
