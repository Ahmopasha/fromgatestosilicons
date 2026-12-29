// Bölüm 3.6: anahtar düzeyinde CMOS kapılar ve yalnız NAND ile kurulan kapılar. Bu kitap için yazıldı.
`timescale 1ns/1ps
module cmos_inv(input a, output y);          // 2 transistör
supply1 vdd; supply0 gnd;
pmos (y, vdd, a); nmos (y, gnd, a);
endmodule
module cmos_nand(input a, input b, output y); // 4 transistör
supply1 vdd; supply0 gnd; wire n;
pmos (y, vdd, a); pmos (y, vdd, b);           // paralel: biri 0 ise çıkış 1'e çekilir
nmos (y, n, a);   nmos (n, gnd, b);           // seri: ikisi de 1 ise çıkış 0'a çekilir
endmodule
module cmos_nor(input a, input b, output y);  // 4 transistör
supply1 vdd; supply0 gnd; wire p;
pmos (p, vdd, a); pmos (y, p, b);
nmos (y, gnd, a); nmos (y, gnd, b);
endmodule
module cmos_and(input a, input b, output y);  // 6 transistör: NAND + evirici
wire n; cmos_nand N(a, b, n); cmos_inv I(n, y);
endmodule
module yalniz_nand(input a, input b, output degil, output ve, output veya, output xveya);
wire t, ad, bd, x1, x2;
cmos_nand n1(a, a, degil);
cmos_nand n2(a, b, t); cmos_nand n3(t, t, ve);
cmos_nand n4(a, a, ad); cmos_nand n5(b, b, bd); cmos_nand n6(ad, bd, veya);
cmos_nand n7(a, t, x1); cmos_nand n8(b, t, x2); cmos_nand n9(x1, x2, xveya);
endmodule
module tb_bolum03_kapi;
reg a, b; wire i, na, no, an, d, v, o, x; integer k, hata = 0;
cmos_inv I(a, i); cmos_nand N(a, b, na); cmos_nor O(a, b, no); cmos_and A(a, b, an);
yalniz_nand Y(a, b, d, v, o, x);
initial begin
    $display("a b | NOT NAND NOR AND | yalniz NAND ile: NOT AND OR XOR");
    for (k = 0; k < 4; k = k + 1) begin
        {a, b} = k; #1;
        $display("%b %b |  %b    %b   %b   %b  |                    %b   %b   %b   %b", a, b, i, na, no, an, d, v, o, x);
        if (i !== ~a || na !== ~(a & b) || no !== ~(a | b) || an !== (a & b)) hata = hata + 1;
        if (d !== ~a || v !== (a & b) || o !== (a | b) || x !== (a ^ b)) hata = hata + 1;
    end
    $display("hata sayisi = %0d", hata);
end
endmodule
