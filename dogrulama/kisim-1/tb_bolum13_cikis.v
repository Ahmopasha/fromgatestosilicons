// Bölüm 13.4: 13.6'daki trafik lambası, durum kodu = {la, lb} (çıkış kodlaması). Depodaki fsm_ornek4 ile karşılaştırılır. Bu kitap için yazıldı.
`timescale 1ns/1ps
module lamba_cikis_kodlu(input clk, input rst_n, input ta_i, input tb_i, output [1:0] la_o, output [1:0] lb_o);
localparam S0 = 4'b00_10, S1 = 4'b01_10, S2 = 4'b10_00, S3 = 4'b10_01; reg [3:0] state;
always @(posedge clk, negedge rst_n) if (!rst_n) state <= S0; else case (state)
    S0: state <= ta_i ? S0 : S1; S1: state <= S2; S2: state <= tb_i ? S2 : S3; S3: state <= S0; default: state <= S0; endcase
assign {la_o, lb_o} = state;
endmodule
module tb_bolum13_cikis;
reg clk = 0, rst_n = 0, ta = 1, tb = 1; wire [1:0] la, lb, ra, rb; integer k, hata = 0;
lamba_cikis_kodlu C(clk, rst_n, ta, tb, la, lb); fsm_ornek4 R(.clk(clk), .rst_n(rst_n), .ta_i(ta), .tb_i(tb), .la_o(ra), .lb_o(rb));
initial begin
    #1 rst_n = 1;
    for (k = 0; k < 2000; k = k + 1) begin
        {ta, tb} = $random; #4 clk = 1; #1 if ({la, lb} !== {ra, rb}) hata = hata + 1; #4 clk = 0;
    end
    $display("2.000 cevrim: cikis kodlu lamba ile depodaki fsm_ornek4 arasinda fark = %0d", hata);
end
endmodule
