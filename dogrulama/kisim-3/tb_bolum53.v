// Bölüm 53: CLA32 = RCA = '+'; add_sub üç gövde; deponun testbench'leri ekrana yazmadığı için gözlemci
`timescale 1ns/1ps
module izle_toplayici;
  initial #1 forever begin
    $display("CLA %0d + %0d + %0d = {%b, %0d}   RCA = {%b, %0d}", $signed(tb_cla32.a_i), tb_cla32.b_i, tb_cla32.cin_i,
      tb_cla32.cout_o, tb_cla32.s_o, tb_ripple_carry_adder.cout_o, tb_ripple_carry_adder.s_o); #10; end
endmodule
module tb_bolum53;
  reg [31:0] a, b; reg c; wire [31:0] sc, sr; wire cc, cr; integer i, hata = 0;
  cla32 C(.a_i(a), .b_i(b), .cin_i(c), .cout_o(cc), .s_o(sc));
  ripple_carry_adder #(32) R(.a_i(a), .b_i(b), .cin_i(c), .cout_o(cr), .s_o(sr));
  initial begin
    for (i = 0; i < 200000; i = i + 1) begin a = $random; b = $random; c = $random; #1;
      if ({cc, sc} !== {1'b0, a} + b + c || {cr, sr} !== {cc, sc}) hata = hata + 1; end
    $display("CLA32, RCA ve + : 200000 rastgele giris, hata = %0d", hata);
  end
endmodule
module tb_addsub;                                    // -D ile gövde seçilir
  reg [31:0] a, b; reg op; wire [31:0] s; wire c; integer i, hs = 0, odunc_degil = 0, odunc = 0;
  add_sub D(.a_i(a), .b_i(b), .op_i(op), .s_o(s), .cout_o(c));
  initial begin
    for (i = 0; i < 50000; i = i + 1) begin a = $random; b = $random; op = $random; #1;
      if (s !== (op ? a - b : a + b)) hs = hs + 1;
      if (op) begin if (c === (a >= b)) odunc_degil = odunc_degil + 1; if (c === (a < b)) odunc = odunc + 1; end
      else if (c !== (({1'b0, a} + b) >> 32)) hs = hs + 1; end
    $display("toplam/fark hatasi=%0d; cikarmada cout: 'odunc yok' ile uyan=%0d, 'odunc var' ile uyan=%0d", hs, odunc_degil, odunc);
    a = 5; b = 3; op = 1; #1 $display("5-3: cout=%b", c); a = 3; b = 5; #1 $display("3-5: cout=%b", c);
  end
endmodule
