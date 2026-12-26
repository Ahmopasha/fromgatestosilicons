// Bölüm 8 ve 9: depodaki mux, toplayıcı, kod çözücü türleri; kitaptaki örnekler. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum08_09;
reg [5:0] v; integer i, hata = 0;
wire m1, m2, m3; wire h1, h2, h3, c1, c2, c3; wire q1, q2; wire [3:0] d1, d2; wire fa_s, fa_c; wire [1:0] bs; wire bc;
mux_2_1        M1 (.i0_i(v[0]), .i1_i(v[1]), .sel_i(v[2]), .out_o(m1));
mux_2_1_assign M2 (.i0_i(v[0]), .i1_i(v[1]), .sel_i(v[2]), .out_o(m2));
mux_2_1_behav  M3 (.i0_i(v[0]), .i1_i(v[1]), .sel_i(v[2]), .out_o(m3));
half_adder        H1 (.a_i(v[0]), .b_i(v[1]), .s_o(h1), .cout_o(c1));
half_adder_assign H2 (.a_i(v[0]), .b_i(v[1]), .s_o(h2), .cout_o(c2));
half_adder_behav  H3 (.a_i(v[0]), .b_i(v[1]), .s_o(h3), .cout_o(c3));
mux_4_1        Q1 (.i0_i(v[0]), .i1_i(v[1]), .i2_i(v[2]), .i3_i(v[3]), .sel0_i(v[4]), .sel1_i(v[5]), .out_o(q1));
mux_4_1_assign Q2 (.i0_i(v[0]), .i1_i(v[1]), .i2_i(v[2]), .i3_i(v[3]), .sel0_i(v[4]), .sel1_i(v[5]), .out_o(q2));
decoder_2_4       D1 (.a_i(v[1:0]), .d_o(d1));
decoder_2_4_behav D2 (.a_i(v[1:0]), .d_o(d2));
full_adder_assign F (.a_i(v[0]), .b_i(v[1]), .cin_i(v[2]), .s_o(fa_s), .cout_o(fa_c));
binary_adder_2bit_assign B (.a_i(v[1:0]), .b_i(v[3:2]), .cin_i(v[4]), .s_o(bs), .cout_o(bc));
reg [7:0] k0, k1, k2, k3; reg [1:0] sel; wire [7:0] o8, ot;
mux_4_1_8bit_assign M8 (.i0_i(k0), .i1_i(k1), .i2_i(k2), .i3_i(k3), .sel_i(sel), .out_o(o8));
mux8_vektor         MT (.i0_i(k0), .i1_i(k1), .i2_i(k2), .i3_i(k3), .sel_i(sel), .out_o(ot)); // kitaptaki yorum satırı yazımı
reg [7:0] x0, x1; reg op; wire [7:0] r; add_sub_8bit AS (.in0_i(x0), .in1_i(x1), .op_i(op), .result_o(r));
wire [1:0] py; priority_encoder_4_2 PE (.d_i(v[3:0]), .y_o(py));
integer s = 1;
initial begin
    for (i = 0; i < 64; i = i + 1) begin
        v = i[5:0]; #1;
        if (m1 !== (v[2] ? v[1] : v[0]) || m2 !== m1 || m3 !== m1) hata = hata + 1;
        if ({c1,h1} !== v[0]+v[1] || {c2,h2} !== {c1,h1} || {c3,h3} !== {c1,h1}) hata = hata + 1;
        if (q1 !== v[{1'b0, v[5:4]}] || q2 !== q1) hata = hata + 1;
        if (d1 !== (4'b0001 << v[1:0]) || d2 !== d1) hata = hata + 1;
        if ({fa_c,fa_s} !== v[0]+v[1]+v[2]) hata = hata + 1;
        if ({bc,bs} !== v[1:0]+v[3:2]+v[4]) hata = hata + 1;
        if (py !== (v[3] ? 2'd3 : v[2] ? 2'd2 : v[1] ? 2'd1 : 2'd0)) hata = hata + 1;
    end
    $display("mux 2:1 (3 yazim), yarim toplayici (3 yazim), mux 4:1 (2 yazim), kod cozucu (2 yazim), full/2-bit assign, oncelik kodlayici: 64 birlesim, hata = %0d", hata);
    hata = 0;
    for (i = 0; i < 1000; i = i + 1) begin
        {k0,k1,k2,k3} = $random(s); sel = $random(s); #1;
        if (o8 !== (sel==0?k0:sel==1?k1:sel==2?k2:k3) || ot !== o8) hata = hata + 1;
    end
    $display("mux_4_1_8bit_assign ile vektor karsilastirmali yazim: 1000 rastgele giris, hata = %0d", hata);
    hata = 0;
    for (i = 0; i < 131072; i = i + 1) begin
        {op, x0, x1} = i[16:0]; #1;
        if (r !== (op ? ((x0 - x1) & 8'hFF) : ((x0 + x1) & 8'hFF))) hata = hata + 1;
    end
    $display("add_sub_8bit (kitaptaki kod): 131072 birlesimin tamami, hata = %0d", hata);
    x0=50; x1=30; op=0; #1 $display("50 + 30 -> %0d", r); op=1; #1 $display("50 - 30 -> %0d", r); x0=10; x1=20; #1 $display("10 - 20 -> %0d (%b)", r, r);
end
endmodule
