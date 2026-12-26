// Bölüm 20-21: pipeline.v, pipeline_solved.v, pipeline_shared.v karşılaştırması. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum20_21;
reg clk = 0, rst_n = 0; reg [7:0] a=0,b=0,c=0,d=0,c1=0,c2=0; wire [9:0] e0,f0,e1,f1,e2,f2; integer i, s = 3;
pipeline        P0 (clk,rst_n,a,b,c,d,c1,c2,e0,f0);
pipeline_solved P1 (clk,rst_n,a,b,c,d,c1,c2,e1,f1);
pipeline_shared P2 (clk,rst_n,a,b,c,d,c1,c2,e2,f2);
always #5 clk = ~clk;
integer nE1=0, nF1=0, nE2=0, nF2=0, nSF=0, h=0, gr=0, enb=0; reg [9:0] xe, xf; reg p, q, z, t;
task ver(input [7:0] A,B,C,D); begin @(negedge clk) a=A;b=B;c=C;d=D; repeat (4) @(posedge clk); #1; end endtask
initial begin
    a=10;b=3;c=20;d=5;c1=100;c2=50; #12 rst_n = 1;
    for (i = 1; i <= 4; i = i + 1) begin @(posedge clk); #1 $display("kenar%0d pipeline e=%0d f=%0d | solved e=%0d f=%0d | shared e=%0d f=%0d", i, e0,f0,e1,f1,e2,f2); end
    $display("solved f_pipe3=%0d f_pipe4=%0d", P1.f_pipe3, P1.f_pipe4);
    ver(3,10,20,5); $display("a=3 b=10 c=20 d=5: ozgun e=%0d, solved e=%0d (e_pipe3=%0d)", e0, e1, P1.e_pipe3);
    ver(3,10,5,5);  $display("a=3 b=10 c=5 d=5 : ozgun f=%0d, solved f=%0d, shared f=%0d", f0, f1, f2);
    ver(10,3,5,5);  $display("a=10 b=3 c=5 d=5 : ozgun f=%0d, solved f=%0d", f0, f1);
    for (i = 0; i < 65536; i = i + 1) begin {c1,c2} = i[15:0]; @(posedge clk); #1; if (P0.gr) gr = gr + 1; if (P0.ctrl_result > enb) enb = P0.ctrl_result; if (P0.ctrl_result == 355) gr = gr + 1; end
    $display("65536 (ctrl1,ctrl2): gr ya da 355 dali %0d kez, en buyuk ctrl_result=%0d", gr, enb);
    c1=100;c2=50;
    for (i = 0; i < 200000; i = i + 1) begin
        a=$random(s);b=$random(s);c=$random(s);d=$random(s); if (i % 5 == 0) b = a; if (i % 7 == 0) d = c;
        repeat (3) @(posedge clk); #1;
        xe = (a-b)+(c-d); xf = (b-a)+(d-c); if (e0 !== xe || f0 !== xf) h = h + 1;
        p = a < b; q = c < d;                      // e sapmasi beklentisi: yalnizca biri negatif
        if ((e1 !== xe) !== (p ^ q) || (e1 !== xe && (e1 ^ xe) !== 10'd512)) h = h + 1;
        if (e2 !== e1) h = h + 1;
        z = a > b; t = c > d;                      // solved f sapmasi: yalnizca biri a>b / c>d
        if ((f1 !== xf) !== (z ^ t) || (f1 !== xf && (f1 ^ xf) !== 10'd512)) h = h + 1;
        if ((f2 !== f1) !== ((a==b) ^ (c==d))) h = h + 1; // shared ile solved farki
        if ((f2 !== xf) !== (p ^ q)) h = h + 1;    // shared f, e ile ayni kosulda sapar
        if (e1 !== xe) nE1 = nE1 + 1; if (f1 !== xf) nF1 = nF1 + 1; if (f2 !== xf) nF2 = nF2 + 1; if (f1 !== f2) nSF = nSF + 1;
    end
    $display("200000 giris: solved e %0d, solved f %0d, shared f %0d giriste ozgunden 512 farkli; solved/shared f farki %0d; metindeki kosullara uymayan = %0d", nE1, nF1, nF2, nSF, h);
    $finish;
end
endmodule
