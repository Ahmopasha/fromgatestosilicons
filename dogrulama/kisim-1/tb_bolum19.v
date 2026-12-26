// Bölüm 19: ram.v kayıtlı okuma, ram_ornek.v bölge denetimi. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum19;
reg clk = 0, we = 0, rst_n = 0; reg [1:0] ad = 0; reg [7:0] di = 0; wire [7:0] q; integer i, hata = 0;
ram R (.clk(clk), .we_i(we), .addr_i(ad), .din_i(di), .dout_o(q));
reg yk = 0, ok = 0; reg [7:0] yv = 0; reg [11:0] ya = 0, oa = 0; wire [7:0] ov; wire yh, oh;
ram_ornek O (.clk(clk), .rst_n(rst_n), .yaz_komut_i(yk), .yaz_veri_i(yv), .yaz_adres_i(ya), .oku_komut_i(ok), .oku_veri_o(ov), .oku_adres_i(oa), .yaz_hata_o(yh), .oku_hata_o(oh));
always #5 clk = ~clk;
reg y, o;
task dene(input [11:0] a); begin
    @(negedge clk) ya = a; oa = a; yk = 1; @(posedge clk) #1 y = yh; @(negedge clk) yk = 0; @(negedge clk);
    ok = 1; @(posedge clk) #1 o = oh; @(negedge clk) ok = 0; @(negedge clk); end endtask
initial begin
    #1 $display("baslangic: dout_o=%0d", q);
    @(negedge clk) we = 1; ad = 0; di = 11; @(negedge clk) ad = 1; di = 22; @(negedge clk) we = 0; ad = 0; @(negedge clk) $display("adres 0 okundu: dout_o=%0d", q);
    ad = 1; #1 $display("adres 1 verildi, kenar gelmedi: dout_o=%0d", q); @(posedge clk) #1 $display("bir kenar sonra: dout_o=%0d", q);
    @(negedge clk) we = 1; di = 99; @(posedge clk) #1 $display("ayni kenarda ayni adrese 99 yazildi: dout_o=%0d (read-first)", q); @(negedge clk) we = 0; @(posedge clk) #1 $display("sonraki kenar: dout_o=%0d", q);
    @(negedge clk) rst_n = 1;
    dene(12'h100); $display("0x100: yaz_hata=%b oku_hata=%b", y, o); dene(12'h500); $display("0x500: yaz_hata=%b oku_hata=%b", y, o); dene(12'h900); $display("0x900: yaz_hata=%b oku_hata=%b", y, o);
    for (i = 0; i < 4096; i = i + 1) begin dene(i); if (y !== (i < 12'h800) || o !== !(i >= 12'h400 && i <= 12'h7FF)) hata = hata + 1; end
    $display("4096 adresin tamami: hata = %0d", hata);
    // darbe genisligi ve oncelik
    @(negedge clk) ya = 0; yk = 1; oa = 0; ok = 1; @(posedge clk) #1 $write("ayni cevrimde yaz+oku istegi: yaz_hata=%b oku_hata=%b; ", yh, oh); @(posedge clk) #1 $display("bir cevrim sonra (komutlar hala 1): yaz_hata=%b oku_hata=%b", yh, oh);
    $finish;
end
endmodule
