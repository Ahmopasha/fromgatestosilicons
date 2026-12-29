// Bölüm 10.4: iki latch'ten kurulan flip-flop (kitaptaki blok), depodaki d_ff ile karşılaştırma ve latch zinciri. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum10_usta;
reg clk = 0, d = 0; wire l1, l2, f1, f2, r1; integer k, hata = 0; reg say = 0;
d_latch L1 (.clk(clk), .d_i(d),  .q_o(l1)); d_latch L2 (.clk(clk), .d_i(l1), .q_o(l2));
d_ff_2latch F1 (.clk(clk), .d_i(d), .q_o(f1)); d_ff_2latch F2 (.clk(clk), .d_i(f1), .q_o(f2));
d_ff R1 (.clk(clk), .d_i(d), .q_o(r1));
always @(f1) if (say && $realtime != kenar) begin hata = hata + 1; $display("t=%0t kenar disinda degisti", $realtime); end
realtime kenar = 0; always @(posedge clk) kenar = $realtime;
task darbe; begin #5 clk = 1; #5; end endtask
initial begin
    darbe; clk = 0; darbe; clk = 0;                       // d=0 ile iki darbe: zincirler 0
    #2 d = 1; #2 $display("darbeden once        | latch %b %b | flip-flop %b %b", l1, l2, f1, f2);
    darbe; $display("1. darbe yuksekken   | latch %b %b | flip-flop %b %b", l1, l2, f1, f2); clk = 0;
    darbe; $display("2. darbe yuksekken   | latch %b %b | flip-flop %b %b", l1, l2, f1, f2); clk = 0;
    // rastgele: d her iki seviyede de degisir
    #3 say = 1;
    for (k = 0; k < 2000; k = k + 1) begin
        #1 d = $random; #1 d = $random; #1 clk = 1; #1; if (f1 !== r1) hata = hata + 1;
        d = $random; #1 d = $random; #1 if (f1 !== r1) hata = hata + 1; clk = 0; #1; if (f1 !== r1) hata = hata + 1;
    end
    $display("2.000 cevrim, d her iki seviyede de degisiyor: d_ff'ten farkli ya da kenar disi degisim = %0d", hata);
end
endmodule
