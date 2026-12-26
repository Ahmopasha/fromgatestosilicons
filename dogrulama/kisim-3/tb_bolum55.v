// Bölüm 55.4: filter_da ile filter_fixed örnek örnek karşılaştırılır (DA örnek başına 16 çevrim)
`timescale 1ns/1ps
module tb_bolum55;
  parameter ORNEK = 5000;
  reg clk = 0, clkf = 0, ce = 1, rst = 1; reg signed [15:0] x = 0;
  wire signed [31:0] yf, yd; integer i, k, hata = 0, bak = 0; reg signed [31:0] g [0:7];
  always #5 clk = ~clk;
  filter_da    D(.clk(clk), .clk_enable(ce), .reset(rst), .filter_in(x), .filter_out(yd));
  filter_fixed F(.clk(clkf), .clk_enable(1'b1), .reset(rst), .filter_in(x), .filter_out(yf));
  integer gec, en, say [0:7];
  initial begin
    for (i = 0; i < 8; i = i + 1) begin say[i] = 0; g[i] = 0; end
    #42 rst = 0;
    for (i = 0; i < ORNEK; i = i + 1) begin
      case (i / 500) 0: x = (i == 5) ? 16'h7FFF : 0; 1: x = 16'h7FFF; 2: x = 16'h8000; 3: x = (i % 2) ? 16'h7FFF : 16'h8000; default: x = $random; endcase
      clkf = 1; #1 clkf = 0;                         // paralel filtre: örnek başına bir kenar
      for (k = 7; k > 0; k = k - 1) g[k] = g[k-1]; g[0] = yf;
      repeat (16) @(posedge clk); #1;
      if (i > 20) begin bak = bak + 1; for (k = 0; k < 8; k = k + 1) if (yd === g[k]) say[k] = say[k] + 1; end
    end
    for (k = 0; k < 8; k = k + 1) $display("gecikme %0d ornek: %0d / %0d esit", k, say[k], bak);
    $finish;
  end
endmodule
