// Bölüm 7: kitaptaki toplayıcılar, bütün girişler. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum07;
reg [4:0] v; integer i, hata = 0;
wire hs, hc, fs, fc, gs, gc, cout; wire [1:0] s;
half_adder      H (.a_i(v[0]), .b_i(v[1]), .s_o(hs), .cout_o(hc));
full_adder      F (.a_i(v[0]), .b_i(v[1]), .cin_i(v[2]), .s_o(fs), .cout_o(fc));
full_adder_hier G (.a_i(v[0]), .b_i(v[1]), .cin_i(v[2]), .s_o(gs), .cout_o(gc));
binary_adder_2bit B (.a_i(v[1:0]), .b_i(v[3:2]), .cin_i(v[4]), .s_o(s), .cout_o(cout));
initial begin
    for (i = 0; i < 32; i = i + 1) begin
        v = i[4:0]; #1;
        if ({hc, hs} !== v[0] + v[1]) hata = hata + 1;
        if ({fc, fs} !== v[0] + v[1] + v[2]) hata = hata + 1;
        if ({gc, gs} !== {fc, fs}) hata = hata + 1;
        if ({cout, s} !== v[1:0] + v[3:2] + v[4]) hata = hata + 1;
    end
    $display("half_adder, full_adder, full_adder_hier, binary_adder_2bit: 32 birlesim, hata = %0d", hata);
end
endmodule
