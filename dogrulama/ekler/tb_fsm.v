// Ek D.3 durum makinesi (Verilog). tb_fsm.vhd ile aynı girişler, aynı satırlar.
`timescale 1ns/1ps
module tb_fsm;
  reg [0:11] dizi = 12'b011011101100; reg clk = 0, rst = 1, x = 0; wire y; integer i, r = 1;
  fsm dut (.clk(clk), .rst(rst), .x(x), .y(y));
  always #5 clk = ~clk;
  initial begin
    @(negedge clk) rst = 0;
    for (i = 0; i < 1012; i = i + 1) begin
      if (i < 12) x = dizi[i]; else begin r = (r * 1103 + 12345) % 65536; x = (r / 256) % 2; end
      @(posedge clk) #1 $display("adim %0d x=%b y=%b", i, x, y);
      @(negedge clk);
    end
    $finish(0);
  end
endmodule
