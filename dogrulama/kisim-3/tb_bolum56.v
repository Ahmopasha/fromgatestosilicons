`timescale 1ns/1ps
module izle_fpu; always @(posedge tb_fpu.ready_o) #1 $display("t=%0t ready_o=1 out_o=%h", $time, tb_fpu.out_o); 
  initial $timeformat(-9, 0, " ns", 0); endmodule
