// Bölüm 18.3: kasa kontrolcüsü (kitaptaki kod). Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum18;
reg clk = 0, rst_n = 0, dv = 0; reg [3:0] s = 0; wire a, h; integer i, n, hata = 0, acilan = 0;
kasa_kontrolcusu K (.clk(clk), .rst_n(rst_n), .digit_valid_i(dv), .sifre_i(s), .acik_o(a), .hata_o(h));
always #5 clk = ~clk;
task gir(input [3:0] d); begin @(negedge clk) s = d; dv = 1; @(negedge clk) dv = 0; end endtask
task sifirla; begin @(negedge clk) rst_n = 0; @(negedge clk) rst_n = 1; end endtask
initial begin
    sifirla; $display("Senaryo 1: 3-5-7");
    gir(3); $display("3 girildi -> acik=%b hata=%b", a, h); gir(5); $display("5 girildi -> acik=%b hata=%b", a, h); gir(7); $display("7 girildi -> acik=%b hata=%b", a, h);
    sifirla; $display("Senaryo 2: 3-9-5");
    gir(3); $display("3 girildi -> acik=%b hata=%b", a, h); gir(9); $display("9 girildi -> acik=%b hata=%b", a, h); gir(5); $display("5 girildi -> acik=%b hata=%b", a, h);
    for (i = 0; i < 1000; i = i + 1) begin sifirla; gir(i / 100); gir((i / 10) % 10); gir(i % 10);
        if (a !== (i == 357)) hata = hata + 1; if (a) acilan = acilan + 1; end
    $display("000-999 butun sifreler: acilan = %0d, hata = %0d", acilan, hata); $finish;
end
endmodule
