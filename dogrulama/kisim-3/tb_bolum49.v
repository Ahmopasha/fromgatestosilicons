// Bölüm 49: week3 modülleri bütün girişlerle; RCA 4 bit bütün girişlerle; kapı gecikmeli hâli
`timescale 1ns/1ps
module tb_bolum49;
  integer i, hata = 0;
  reg [3:0] g; wire [3:0] n;                       // mux4: i3..i0
  reg [1:0] sel;
  reg x, y, z; wire f1, f2, w1, w2, m1, m2, m3, hs, hc, fs, fc, fhs, fhc, m4;
  bool_func      B1(.x_i(x), .y_i(y), .z_i(z), .f1_o(f1), .f2_o(f2));
  bool_func_wire B2(.x_i(x), .y_i(y), .z_i(z), .f1_o(w1), .f2_o(w2));
  mux_2_1           M1(.sel_i(x), .i1_i(y), .i0_i(z), .out_o(m1));
  mux_2_1_behav     M2(.sel_i(x), .i1_i(y), .i0_i(z), .out_o(m2));
  mux_2_1_behav_reg M3(.sel_i(x), .i1_i(y), .i0_i(z), .out_o(m3));
  half_adder     H (.a_i(x), .b_i(y), .s_o(hs), .cout_o(hc));
  full_adder     F (.a_i(x), .b_i(y), .cin_i(z), .s_o(fs), .cout_o(fc));
  full_adder_hier FH(.a_i(x), .b_i(y), .cin_i(z), .s_o(fhs), .cout_o(fhc));
  mux_4_1 M4(.i0_i(g[0]), .i1_i(g[1]), .i2_i(g[2]), .i3_i(g[3]), .sel0_i(sel[0]), .sel1_i(sel[1]), .out_o(m4));
  reg [3:0] a, b; reg c; wire [3:0] s; wire co;
  ripple_carry_adder R(.a_i(a), .b_i(b), .cin_i(c), .s_o(s), .cout_o(co));
  initial begin
    $display("x y z | F1 F2 (bool_func) | F1 F2 (bool_func_wire)");
    for (i = 0; i < 8; i = i + 1) begin
      {x, y, z} = i; #1 $display("%b %b %b |  %b  %b | %b %b", x, y, z, f1, f2, w1, w2);
      if (f1 !== (x | ~y & z) || f2 !== (~x & ~y & z | ~x & y & z | x & ~y) || {w1, w2} !== {f1, f2}) hata = hata + 1;
    end
    $display("sel i1 i0 | dataflow behav behav_reg");
    for (i = 0; i < 8; i = i + 1) begin
      {x, y, z} = i; #1 $display("%b %b %b | %b %b %b", x, y, z, m1, m2, m3);
      if (m1 !== (x ? y : z) || m2 !== m1 || m3 !== m1) hata = hata + 1;
    end
    for (i = 0; i < 64; i = i + 1) begin {sel, g} = i; #1 if (m4 !== g[sel]) hata = hata + 1; end
    $display("mux_4_1: secilen = i{sel1,sel0}, 64 giris, hata=%0d", hata);
    $display("A B Cin | HA(s,c) | FA(s,c) | FA_hier(s,c)");
    for (i = 0; i < 8; i = i + 1) begin
      {x, y, z} = i; #1 $display("%b %b %b | %b,%b | %b,%b | %b,%b", x, y, z, hs, hc, fs, fc, fhs, fhc);
      if ({fc, fs} !== x + y + z || {fhc, fhs} !== {fc, fs} || {hc, hs} !== x + y) hata = hata + 1;
    end
    for (i = 0; i < 512; i = i + 1) begin {c, a, b} = i; #1 if ({co, s} !== a + b + c) hata = hata + 1; end
    a = 4'b1001; b = 4'b0111; c = 0; #1 $display("4'b1001 + 4'b0111 = {cout=%b, s=%b}; RCA 512 giris", co, s);
    $display("ornek adi: %m, TOPLAM HATA = %0d", hata);
  end
endmodule

// Slayttaki kapı ve bağlantı gecikmeleri (49.6): her kapı kendi gecikmesi + çıkış bağlantısı; girişte 0,1 ns
module fa_gecikmeli(input a, b, c, output s, co);
  wire p, g, t;
  assign #0.6 p = a ^ b;    // XOR1 0,5 + net 0,1
  assign #0.6 s = p ^ c;    // XOR2
  assign #0.4 t = p & c;    // AND1 0,3 + net 0,1
  assign #0.4 g = a & b;    // AND2
  assign #0.4 co = t | g;   // OR
endmodule
module tb_gecikme;
  parameter N = 32;
  reg [N-1:0] a = 0, b = 0; reg c = 0; wire [N-1:0] ad, bd, s; wire cd, co; wire [N:0] cy;
  assign #0.1 ad = a; assign #0.1 bd = b; assign #0.1 cd = c;    // giriş bağlantıları
  assign cy[0] = cd; assign co = cy[N];
  genvar i; generate for (i = 0; i < N; i = i + 1) begin : g fa_gecikmeli F(ad[i], bd[i], cy[i], s[i], cy[i+1]); end endgenerate
  reg ta = 0, tb = 0, tc = 0; wire ad1, bd1, cd1, s1, co1;       // tek basamak
  assign #0.1 ad1 = ta; assign #0.1 bd1 = tb; assign #0.1 cd1 = tc;
  fa_gecikmeli T(ad1, bd1, cd1, s1, co1);
  integer k, j; real t0, son1s, son1c, son; real ens, enc, en;
  always @(s1) son1s = $realtime; always @(co1) son1c = $realtime;
  always @(s or co) son = $realtime;
  initial begin
    ens = 0; enc = 0; en = 0; #100;
    for (k = 0; k < 8; k = k + 1) for (j = 0; j < 8; j = j + 1) begin   // tek basamak: bütün geçişler
      {ta, tb, tc} = k; #50; {ta, tb, tc} = j; t0 = $realtime; son1s = t0; son1c = t0; #50;
      if (son1s - t0 > ens) ens = son1s - t0; if (son1c - t0 > enc) enc = son1c - t0;
    end
    $display("tek basamak: en gec S = %.1f ns, en gec Cout = %.1f ns", ens, enc);
    for (k = 0; k < 20000; k = k + 1) begin                              // 32 bit: rastgele geçişler
      a = $random; b = $random; c = $random; #100;
      a = $random; b = $random; c = $random; t0 = $realtime; son = t0; #100; if (son - t0 > en) en = son - t0;
    end
    $display("%0d bit RCA, 20000 rastgele gecis: en gec degisim = %.1f ns", N, en);
    a = {{(N-1){1'b1}}, 1'b0}; b = 0; c = 1; #100; a[0] = 1; t0 = $realtime; son = t0; #100;
    $display("%0d bit RCA, tam zincir gecisi: %.1f ns", N, son - t0); $finish;
  end
endmodule
