// Bölüm 11.6: "101" algılayıcısı, Mealy 3 durum ve Moore 4 durum. Bu kitap için yazıldı.
`timescale 1ns/1ps
module dizi_mealy(input clk, input rst_n, input x, output y);
localparam BOS = 2'd0, G1 = 2'd1, G10 = 2'd2; reg [1:0] s;
always @(posedge clk, negedge rst_n) if (!rst_n) s <= BOS; else case (s)
    BOS: s <= x ? G1 : BOS; G1: s <= x ? G1 : G10; G10: s <= x ? G1 : BOS; default: s <= BOS; endcase
assign y = (s == G10) & x;
endmodule
module dizi_moore(input clk, input rst_n, input x, output y);
localparam BOS = 2'd0, G1 = 2'd1, G10 = 2'd2, G101 = 2'd3; reg [1:0] s;
always @(posedge clk, negedge rst_n) if (!rst_n) s <= BOS; else case (s)
    BOS: s <= x ? G1 : BOS; G1: s <= x ? G1 : G10; G10: s <= x ? G101 : BOS; G101: s <= x ? G1 : G10; endcase
assign y = (s == G101);
endmodule
module tb_bolum11_dizi;
reg clk = 0, rst_n = 0, x = 0; wire ye, yo; reg [2:0] son = 0; reg onceki = 0; integer k, var = 0, me = 0, mo = 0, hata = 0;
dizi_mealy E(clk, rst_n, x, ye); dizi_moore O(clk, rst_n, x, yo);
initial begin
    #1 rst_n = 1;
    for (k = 0; k < 1001; k = k + 1) begin
        x = (k == 1000) ? 1'b0 : $random; son = {son[1:0], x}; #4;   // kenardan hemen once ornekle
        if (son == 3'b101) var = var + 1; me = me + ye; mo = mo + yo;
        if (ye !== (son == 3'b101)) hata = hata + 1;                  // Mealy ayni cevrimde
        if (yo !== onceki) hata = hata + 1;                           // Moore bir cevrim sonra
        onceki = ye; clk = 1; #1 clk = 0;
    end
    $display("1.000 rastgele bitte 101 sayisi %0d; Mealy (3 durum) %0d, Moore (4 durum, bir cevrim gec) %0d; hata %0d", var, me, mo, hata);
end
endmodule
