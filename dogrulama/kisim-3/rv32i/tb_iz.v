// Bölüm 70.3'teki dokuz erişimlik iz ve 71.4'teki adres, onbellek.v üzerinde. Blok adresleri 1 word'lük bloklarla verilir.
`timescale 1ns/1ps
module tb_iz;
  reg clk = 0, rst = 1, oku = 0; always #5 clk = ~clk; reg [31:0] adr = 0; reg [4:0] iz [0:8]; integer i, once, isabet = 0;
  wire hazir, m_oku; wire [31:0] v, isk; reg m_hazir = 0; always @(posedge clk) m_hazir <= m_oku & ~m_hazir;
  onbellek #(.SATIR(8), .YOL(1), .KELIME(1)) A (clk, rst, hazir, oku, 1'b0, 1'b0, adr, 32'b0, 4'b0, v, hazir, m_oku, , , , , 32'h0, m_hazir, , isk, );
  reg oku2 = 0; reg [31:0] adr2 = 1200; wire h2, m2; reg mh2 = 0; always @(posedge clk) mh2 <= m2 & ~mh2;
  onbellek #(.SATIR(64), .YOL(1), .KELIME(4)) B (clk, rst, h2, oku2, 1'b0, 1'b0, adr2, 32'b0, 4'b0, , h2, m2, , , , , 128'h0, mh2, , , );
  initial begin
    iz[0] = 5'b10110; iz[1] = 5'b11010; iz[2] = 5'b10110; iz[3] = 5'b11010; iz[4] = 5'b10000; iz[5] = 5'b00011; iz[6] = 5'b10000; iz[7] = 5'b10010; iz[8] = 5'b10000;
    repeat (3) @(posedge clk); #1 rst = 0;
    for (i = 0; i < 9; i = i + 1) begin
      once = isk; adr = iz[i] << 2; oku = 1; @(posedge clk); while (!hazir) @(posedge clk); #1 oku = 0; @(posedge clk); #1;
      $display("%0d  %b  index %b  tag %b  %s", i + 1, iz[i], iz[i][2:0], iz[i][4:3], isk == once ? "hit" : "miss"); if (isk == once) isabet = isabet + 1;
    end
    $display("hit %0d, miss %0d", isabet, isk);
    oku2 = 1; @(posedge clk); while (!h2) @(posedge clk); #1;
    for (i = 0; i < 64; i = i + 1) if (B.gecerli[i]) $display("71.4: 1200 adresi %0d numaralı blokta (tag %0d)", i, B.tag[i]);
    $finish(0);
  end
endmodule
