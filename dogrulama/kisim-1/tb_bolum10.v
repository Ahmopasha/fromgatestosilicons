// Bölüm 10: d_latch, d_ff, d_ff_rst (depo) ve senkron reset çeşidi. Bu kitap için yazıldı.
`timescale 1ns/1ps
module dff_sync(input clk, input rst_n, input d_i, output reg q_o);
always @(posedge clk) begin if (rst_n == 1'b0) q_o <= 1'b0; else q_o <= d_i; end
endmodule
module nor_latch(input R, input S, output Q, output Qn);
nor #1 (Q, R, Qn); nor #1 (Qn, S, Q);
endmodule
module tb_bolum10;
reg clk = 0, d = 0; wire ql, qf; reg ck2 = 0, d2 = 1, rst_n = 1; wire qa, qs; reg R, S; wire Q, Qn;
d_latch L (.clk(clk), .d_i(d), .q_o(ql)); d_ff F (.clk(ck2), .d_i(d), .q_o(qf));
d_ff_rst A (.clk(ck2), .rst_n(rst_n), .d_i(d2), .q_o(qa)); dff_sync Y (.clk(ck2), .rst_n(rst_n), .d_i(d2), .q_o(qs));
nor_latch N (R, S, Q, Qn);
task yl; $display("latch t=%0t clk=%b d=%b | q=%b", $realtime, clk, d, ql); endtask
task yf; $display("dff   t=%0t clk=%b d=%b | q=%b", $realtime, ck2, d, qf); endtask
initial begin
    #5 yl; d = 1; #2 yl; clk = 1; #2 yl; d = 0; #2 yl; clk = 0; d = 1; #2 yl;
    d = 0; #1 yf; d = 1; #1 yf; ck2 = 1; #1 yf; ck2 = 0; #1 d = 0; #1 yf;
    // reset karsilastirmasi
    d2 = 1; ck2 = 1; #1 $display("1) kenar sonrasi               q_async=%b q_sync=%b", qa, qs);
    ck2 = 0; #1 rst_n = 0; #1 $display("2) reset dustu, kenar yok      q_async=%b q_sync=%b", qa, qs);
    ck2 = 1; #1 $display("3) reset dusukken ilk kenar    q_async=%b q_sync=%b", qa, qs);
    // SR latch
    R=1; S=0; #5 $display("SR R=1 S=0 Q=%b Qn=%b", Q, Qn); R=0; #5 $display("SR R=0 S=0 Q=%b Qn=%b (tutma)", Q, Qn);
    S=1; #5 $display("SR R=0 S=1 Q=%b Qn=%b", Q, Qn); S=0; #5 $display("SR R=0 S=0 Q=%b Qn=%b (tutma)", Q, Qn);
    R=1; S=1; #5 $display("SR R=1 S=1 Q=%b Qn=%b", Q, Qn);
end
endmodule
