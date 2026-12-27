// Ek D.2 sayacı (Verilog). tb_counter.vhd ile aynı girişleri sürer, aynı satırları yazar.
`timescale 1ns/1ps
module tb_counter;
  reg clk = 0, rst = 0, en = 1; wire [3:0] q; wire tc; integer i;
  counter #(.N(4)) dut (.clk(clk), .rst(rst), .en(en), .q(q), .tc(tc));
  always #5 clk = ~clk;
  initial begin
    for (i = 0; i < 40; i = i + 1) begin
      en = !(i >= 18 && i < 22); rst = (i == 25);
      @(posedge clk) #1 $display("cev %0d q=%b tc=%b", i, q, tc);
      @(negedge clk);
    end
    $finish(0);
  end
endmodule
