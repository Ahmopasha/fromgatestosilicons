// Bölüm 12-13: sayaçlar, durum tablosu, iki bloklu/üç bloklu FSM, one-hot. Bu kitap için yazıldı.
`timescale 1ns/1ps
module fsm_onehot (input clk, input rst_n, input x, output y); // 13.4'teki one-hot çeşit
reg [3:0] s;
always @(posedge clk, negedge rst_n)
    if (!rst_n) s <= 4'b0001;
    else case (1'b1)
        s[0]: s <= x ? 4'b0010 : 4'b0001;
        s[1]: s <= x ? 4'b1000 : 4'b0001;
        s[2]: s <= x ? 4'b0100 : 4'b0001;
        s[3]: s <= x ? 4'b0100 : 4'b0001;
        default: s <= 4'b0001;
    endcase
assign y = ~s[0];
endmodule
module kaydir_nb(input clk, input d, output reg q1, output reg q2); always @(posedge clk) begin q1 <= d; q2 <= q1; end endmodule
module kaydir_b (input clk, input d, output reg q1, output reg q2); always @(posedge clk) begin q1 = d;  q2 = q1;  end endmodule
module tb_bolum12_13;
reg clk = 0, rst_n = 0, x = 0; wire y, yo; wire [1:0] c2; wire [3:0] c4; integer i, hata = 0, s = 7;
fsm_moore_3block F (.clk(clk), .rst_n(rst_n), .x(x), .y(y)); fsm_onehot O (.clk(clk), .rst_n(rst_n), .x(x), .y(yo));
counter_2bit C2 (.clk(clk), .rst_n(rst_n), .count_o(c2)); counter_param #(.N(4)) C4 (.clk(clk), .rst_n(rst_n), .count_o(c4));
reg A, B, nA, nB, xp; reg ta = 1, tb = 1; wire [1:0] la, lb;
fsm_ornek4 T (.clk(clk), .rst_n(rst_n), .ta_i(ta), .tb_i(tb), .la_o(la), .lb_o(lb));
wire n1, n2, b1, b2; kaydir_nb KN (clk, x, n1, n2); kaydir_b KB (clk, x, b1, b2);
always #5 clk = ~clk;
reg [0:7] zincir = 8'b11011110;
initial begin
    #12 rst_n = 1; A = 0; B = 0;
    $write("counter_2bit:"); for (i = 0; i < 9; i = i + 1) begin $write(" %b", c2); @(posedge clk); #1; end $display("");
    // 12.2 tablosu: 4 durum x 2 giris
    for (i = 0; i < 2000; i = i + 1) begin
        x = $random(s); #1; nA = x & (A | B); nB = ~A & x; xp = x;
        @(posedge clk); #1;
        A = F.state[1]; B = F.state[0];
        if (i > 0 && (A !== nA || B !== nB || y !== (A | B) || yo !== y)) hata = hata + 1;
        if (i > 0 && y !== xp) hata = hata + 1; // 12.2: y, x'in bir cevrim gecikmis hali
    end
    $display("Bolum 12.2 denklemleri, uc bloklu FSM, one-hot FSM: 2000 cevrim, hata = %0d", hata);
    rst_n = 0; #3 $display("asenkron reset: counter_2bit=%b (kenar beklenmeden)", c2); rst_n = 1;
    @(negedge clk) rst_n = 0; #1 rst_n = 1; x = 1; #1 $write("zincir: %b", F.state);
    x = 1; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y); x = 1; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y);
    x = 0; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y); x = 1; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y);
    x = 1; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y); x = 1; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y);
    x = 1; @(posedge clk); #1 $write("->%b(y=%b)", F.state, y); x = 0; @(posedge clk); #1 $display("->%b(y=%b)", F.state, y);
    @(negedge clk) rst_n = 0; #1 rst_n = 1; ta = 1; tb = 1; $write("fsm_ornek4 (la,lb): ");
    repeat (3) begin @(posedge clk); #1 $write("%b,%b ", la, lb); end ta = 0;
    repeat (4) begin @(posedge clk); #1 $write("%b,%b ", la, lb); end tb = 0; ta = 1;
    repeat (4) begin @(posedge clk); #1 $write("%b,%b ", la, lb); end $display("");
    @(negedge clk) x = 0; repeat (3) @(posedge clk); @(negedge clk) x = 1; @(posedge clk); #1 $display("12.7: bir kenar sonra <= : q1=%b q2=%b   = : q1=%b q2=%b", n1, n2, b1, b2);
    @(posedge clk); #1 $display("12.7: iki kenar sonra <= : q1=%b q2=%b", n1, n2);
    @(negedge clk) rst_n = 0; #1 rst_n = 1; hata = 0;
    for (i = 0; i < 40; i = i + 1) begin if (c4 !== i % 16) hata = hata + 1; @(posedge clk); #1; end
    $display("counter_param N=4: 40 cevrim, 16'da sarma, hata = %0d", hata);
    $finish;
end
endmodule
