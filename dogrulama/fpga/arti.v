// Bölüm 53.3: aynı portlarla, yalnızca "+" operatörü kullanan 32 bitlik toplayıcı
module arti (input [31:0] a_i, b_i, input cin_i, output cout_o, output [31:0] s_o);
  assign {cout_o, s_o} = a_i + b_i + cin_i;
endmodule
