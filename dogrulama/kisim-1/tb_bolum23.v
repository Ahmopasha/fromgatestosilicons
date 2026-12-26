// Bölüm 23: final sınavı çözümleri (depo). Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum23;
reg [4:0] x, y; wire [8:0] m; integer i, hata = 0; soru1 S1 (.number1_i(x), .number2_i(y), .mult_o(m));
reg clk = 0, rst = 0; reg [7:0] vel = 0; wire r; wire [9:0] p; wire [15:0] ds; always #5 clk = ~clk;
soru2 #(.c_clkfreq(10)) S2 (.clk(clk), .rst(rst), .start_pos_i(10'd20), .dest_pos_i(10'd90), .start_vel_i(8'd5), .vel_i(vel), .reached_o(r), .pos_o(p), .dest_reach_second_o(ds));
reg si = 0, rst3 = 1; wire so; soru3 #(.c_clkfreq(20000)) S3 (.clk(clk), .rst(rst3), .signal_i(si), .signal_o(so));
reg [7:0] v [1:6]; integer yuk = -1, n, k, ters = 0; reg [15:0] tr;
always @(posedge clk) if (!rst && r && yuk < 0) yuk = $time;
initial begin
    for (i = 0; i < 1024; i = i + 1) begin {x, y} = i[9:0]; #1 if (m !== {x[4]^y[4], {4'b0,x[3:0]} * {4'b0,y[3:0]}}) hata = hata + 1; end
    $display("soru1: 1024 durum, hata = %0d", hata); x=5'b10110; y=5'b00110; #1 $display("10110 x 00110 = %b", m); x=5'b00110; #1 $display("00110 x 00110 = %b", m); x=0; y=5'b10101; #1 $display("(+0) x (-5) = %b (negatif sifir)", m);
    v[1]=20; v[2]=30; v[3]=22; v[4]=7; v[5]=13; v[6]=0;
    @(negedge clk) rst = 1; #1 $display("soru2 t=0 pos_o=%0d", p); @(negedge clk) rst = 0; vel = v[1];
    for (i = 1; i <= 6; i = i + 1) begin
        @(posedge S2.timertick); @(posedge clk); #1 $write("t=%0d pos_o=%0d reached(o an)=%b ", i, p, r); @(posedge clk); #1 $display("| bir cevrim sonra reached=%b saniye=%0d", r, ds); if (i < 6) vel = v[i+1];
    end
    // soru3: 1 ms = 20 cevrim
    @(negedge clk) rst3 = 0; for (n = 0; n < 5; n = n + 1) begin si = 1; repeat (3) @(negedge clk); si = 0; repeat (2) @(negedge clk); if (so) ters = ters + 1; end
    $display("soru3: sicrama sirasinda cikis %0d kez 1", ters);
    si = 1; k = 0; while (!so && k < 1000) begin @(posedge clk); #1 k = k + 1; end $display("soru3: giris 1'de kalinca cikis %0d saat kenari sonra 1 (1 ms = 20 cevrim)", k);
    @(negedge clk) si = 0; k = 0; while (so && k < 1000) begin @(posedge clk); #1 k = k + 1; end $display("soru3: giris 0'da kalinca cikis %0d saat kenari sonra 0", k);
    $finish;
end
endmodule
