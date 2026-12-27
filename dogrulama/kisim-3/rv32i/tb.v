// +prog=<hex> +azami=<çevrim>; program ecall ile biter. gp (x3) = 1 ise riscv-tests geçmiştir, a0 (x10) dönüş değeridir.
`timescale 1ns/1ps
module tb;
  parameter SATIR = 64, YOL = 1, KELIME = 4, POLITIKA = 2, GECIKME = 100;
  reg clk = 0, rst = 1; always #5 clk = ~clk; wire bitti, emekli; reg [1023:0] prog; integer cevrim = 0, buyruk = 0, azami = 2000000;
  sistem #(.SATIR(SATIR), .YOL(YOL), .KELIME(KELIME), .POLITIKA(POLITIKA), .GECIKME(GECIKME)) S (clk, rst, bitti, emekli);
  initial begin : yukle integer yok; reg [31:0] m [0:16383];
    if (!$value$plusargs("prog=%s", prog)) $finish(0); yok = $value$plusargs("azami=%d", azami);
    for (yok = 0; yok < 16384; yok = yok + 1) m[yok] = 0;
    $readmemh(prog, m); for (yok = 0; yok < 16384; yok = yok + 1) S.B.m[yok/KELIME][32*(yok%KELIME) +: 32] = m[yok]; repeat (3) @(posedge clk); #1 rst = 0;
  end
  always @(posedge clk) if (!rst) begin
    cevrim <= cevrim + 1; if (emekli) buyruk <= buyruk + 1;
    if (bitti) begin
      if ($test$plusargs("kisa")) $display("%s", S.C.x[3] == 1 ? "gecti" : "KALDI");
      else $display("a0=%0d buyruk=%0d cevrim=%0d CPI=%0.2f | buyruk onbellegi %0d iska | veri onbellegi %0d erisim %0d iska %0d geri yazma",
        $signed(S.C.x[10]), buyruk, cevrim, 1.0 * cevrim / buyruk, S.IO.iskalama, S.DO.erisim, S.DO.iskalama, S.DO.geri_yazma);
      $finish(0);
    end
    if (cevrim > azami) begin $display("SURE DOLDU pc=%h", S.iadr); $finish(0); end
  end
endmodule
