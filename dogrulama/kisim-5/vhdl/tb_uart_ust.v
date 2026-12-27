// uart_ust'un kendini denetleyen testbench'i. Verici alıcıya bağlıdır; baytlar gönderilir ve geri okunur.
// RTL, sentez netlist'i ve yerleşim sonrası netlist aynı testbench'le sınanır:
//   -DNETLIST        besleme uçları olan netlist      -DSDF="dosya"  gecikmeler SDF dosyasından
//   -PBAYT=n         gönderilecek bayt sayısı         -PBEKLE=n      reset'ten sonra ilk bayta kadar geçen çevrim
`timescale 1ns/1ps
module tb_uart_ust;
  parameter BAYT = 24, BEKLE = 20;
  reg clk = 0, rst = 1, basla = 0;
  reg [7:0] din = 0;
  wire hat, verildi, alindi;
  wire [7:0] dout;
  integer i, dogru = 0, gelen = 0, zaman;
  wire hat_i = (hat === 1'b0) ? 1'b0 : 1'b1;      // bilinmeyen (x) hat boşta sayılır
  always #5 clk = ~clk;

  uart_ust dut (.clk(clk), .rst_i(rst), .din_i(din), .tx_start_i(basla), .tx_o(hat), .tx_done_tick_o(verildi),
                .rx_i(hat_i), .dout_o(dout), .rx_done_tick_o(alindi)
`ifdef NETLIST
                , .VPWR(1'b1), .VGND(1'b0)
`endif
  );
`ifdef SDF
  initial $sdf_annotate(`SDF, dut);
`endif

  function [7:0] bayt(input integer k); bayt = (k * 8'h1D) ^ 8'h5A; endfunction
  always @(posedge clk) if (!rst && alindi === 1'b1) gelen = gelen + 1;

  initial begin
    repeat (20) @(posedge clk);
    #2 rst = 0;
    repeat (BEKLE) @(posedge clk);
    for (i = 0; i < BAYT; i = i + 1) begin
      #2 din = bayt(i); basla = 1;
      @(posedge clk); #2 basla = 0;
      zaman = 0;
      while (alindi !== 1'b1 && zaman < 12000) begin @(posedge clk); #2 zaman = zaman + 1; end
      if (alindi === 1'b1 && dout === bayt(i)) dogru = dogru + 1;
      repeat (1000) @(posedge clk);                // stop biti bitsin
    end
    $display("gonderilen %0d, dogru alinan %0d, toplam alinan %0d", BAYT, dogru, gelen);
    $finish(0);
  end
endmodule
