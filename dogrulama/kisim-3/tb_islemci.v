// Aynı programları (p0.hex, p1.hex, …) seçilen işlemcide yürütür; çevrim sayısını, yazmaçları ve veri belleğini yazar.
`timescale 1ns/1ps
`ifndef ISLEMCI
`define ISLEMCI tek_cevrim
`endif
module tb_islemci;
  parameter ADET = 1, N = 1024, VERI = 256;      // VERI: veri bölgesinin ilk sözcüğü (bayt adresi 1024)
  reg clk = 0, rst = 1; wire bitti;
  `ISLEMCI U (clk, rst, bitti);
  always #5 clk = ~clk;
  integer p, i, c, f; reg [8*16:1] ad; reg [31:0] m [0:N-1];
  initial begin
    f = $fopen("sonuc.txt");
    for (p = 0; p < ADET; p = p + 1) begin
      $sformat(ad, "p%0d.hex", p); $readmemh(ad, m);
      for (i = 0; i < N; i = i + 1) begin
        U.vb[i] = m[i];
`ifndef TEK_BELLEK
        U.bb[i] = m[i];
`endif
      end
      for (i = 0; i < 32; i = i + 1) U.RF.x[i] = 0;
      rst = 1; @(posedge clk); @(negedge clk) rst = 0; c = 1;
      while (!bitti && c < 100000) begin @(negedge clk); c = c + 1; end
      $fwrite(f, "%0d", c);
      for (i = 0; i < 32; i = i + 1) $fwrite(f, " %h", U.RF.x[i]);
      for (i = VERI; i < N; i = i + 1) $fwrite(f, " %h", U.vb[i]);
      $fwrite(f, "\n");
    end
    $fclose(f); $finish;
  end
endmodule
