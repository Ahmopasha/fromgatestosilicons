// Bölüm 50.3 ve 51: reset karşılaştırması (kitaptaki senaryo), sayaç, kaydırmalı yazmaç, Moore/Mealy
`timescale 1ns/1ps
module tb_bolum50_reset;
  reg clk = 0, rst = 0, qs = 0, qa = 0; wire d = 1;
  initial begin #10 clk = 1; forever #10 clk = ~clk; end           // yükselen kenarlar 10, 30, 50 ns
  always @(posedge clk) if (rst) qs <= 0; else qs <= d;
  always @(posedge clk, posedge rst) if (rst) qa <= 0; else qa <= d;
  task yaz; $display("%0t ns clk=%b rst=%b | senkron=%b asenkron=%b", $time, clk, rst, qs, qa); endtask
  initial begin $timeformat(-9, 0, "", 0);
    #15 yaz; #10 rst = 1; #1 yaz; #3 yaz; #6 yaz; #5 rst = 0; #25 yaz; $finish; end
endmodule
module tb_bolum51;
  reg clk = 0, rstn = 0, en = 0, x = 0, load = 0, sen = 0, sin = 0; reg [7:0] lv = 1;
  wire [3:0] cnt; wire so, ym, yl, q; integer i; reg [7:0] dizi; reg [1:0] sm, sl;
  always #5 clk = ~clk;
  counter C(clk, rstn, en, cnt);
  shreg   S(.clk(clk), .rstn(rstn), .datain_i(sin), .en_i(sen), .load_i(load), .loadval_i(lv), .dataout_o(so));
  fsm_moore M(clk, rstn, x, ym); fsm_mealy L(clk, rstn, x, yl);
  dff D(clk, rstn, x, q);
  task kenar; begin @(posedge clk); #1; end endtask
  initial begin
    kenar; $display("sayac reset: %0d", cnt); rstn = 1; en = 1;
    for (i = 0; i < 18; i = i + 1) begin kenar; $write("%0d ", cnt); end
    en = 0; kenar; $write("| en_i=0: %0d ", cnt); kenar; $display("%0d", cnt);
    load = 1; kenar; load = 0; sen = 1;
    for (i = 0; i < 9; i = i + 1) begin $display("shreg %0d: %b dataout=%b", i, S.r_reg, so); kenar; end
    sin = 1; kenar; $display("seri giris 1: %b", S.r_reg); sin = 0; kenar; $display("seri giris 0: %b", S.r_reg);
    load = 1; sen = 1; lv = 8'hA5; kenar; $display("load ve en birlikte: %h", S.r_reg); load = 0; sen = 0;
    rstn = 0; kenar; rstn = 1; x = 0; kenar;                          // S0 -> S2
    dizi = 8'b01101100;                                              // satır 0..7: 0 1 1 0 1 1 0 0
    for (i = 0; i < 8; i = i + 1) begin
      x = dizi[7 - i]; sm = M.state; sl = L.state; kenar;
      $display("%0d x=%b | Moore S%0d->S%0d y=%b | Mealy S%0d->S%0d y=%b", i, x, sm, M.state, ym, sl, L.state, yl);
    end
    x = 1; kenar; kenar; kenar; $display("S2'de x=1 ile kalis: y_moore=%b y_mealy=%b", ym, yl); $finish;
  end
endmodule
