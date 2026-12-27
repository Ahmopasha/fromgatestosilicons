// i2c_master_top için testbench: RTL, sentez netlist'i ve yerleşim sonrası
// netlist aynı testbench ile sınanır (Bölüm 103, 108).
//   -DNETLIST        netlist'in güç pinleri bağlanır
//   -DSDF="dosya"    gecikmeler SDF dosyasından okunur
//   -Ptb_i2c.PERIYOT=<ps>   saat periyodu
//   +sayac           (çalıştırırken) en uzun yolu tetikleyen ek uyaran
`timescale 1ns/1ps
`default_nettype none
module tb_i2c;
    parameter integer PERIYOT = 10000;          // ps
    localparam real T = PERIYOT / 1000.0;

    integer hata = 0;
    reg clk = 0, rst = 1, arst_n = 0;
    reg [2:0] adr = 0; reg [7:0] yaz = 0; reg we = 0, stb = 0, cyc = 0;
    wire [7:0] oku; wire ack, inta, scl_o, scl_oen, sda_o, sda_oen;

    // Açık kollektörlü hatlar: kimse 0'a çekmezse pull-up 1 yapar
    tri1 scl, sda;
    reg  kole_sda = 1;
    assign scl = scl_oen ? 1'bz : scl_o;
    assign sda = sda_oen ? 1'bz : sda_o;
    assign sda = kole_sda ? 1'bz : 1'b0;

`ifdef NETLIST
    wire vdd = 1'b1, vss = 1'b0;
`endif
    i2c_master_top dut (
`ifdef NETLIST
        .vccd1(vdd), .vssd1(vss),
`endif
        .wb_clk_i(clk), .wb_rst_i(rst), .arst_i(arst_n),
        .wb_adr_i(adr), .wb_dat_i(yaz), .wb_dat_o(oku),
        .wb_we_i(we), .wb_stb_i(stb), .wb_cyc_i(cyc), .wb_ack_o(ack), .wb_inta_o(inta),
        .scl_pad_i(scl), .scl_pad_o(scl_o), .scl_padoen_o(scl_oen),
        .sda_pad_i(sda), .sda_pad_o(sda_o), .sda_padoen_o(sda_oen));

`ifdef SDF
    initial $sdf_annotate(`SDF, dut);
`endif

    always #(T/2) clk = ~clk;
    initial begin #(8000*T) hata = hata + 1; $display("HATA: süre doldu"); bitir; end

    // ---- I2C köle belleği (adres 0x50), 16 bayt ----
    reg [7:0] bellek [0:15]; reg [7:0] kay; reg [3:0] isaretci; integer bit_no; reg secili, okuma, ilk, adres_geldi = 0;
    initial begin bit_no = -1; secili = 0; okuma = 0; ilk = 0; end
    always @(negedge sda) if (scl === 1'b1) begin bit_no = 0; secili = 0; okuma = 0; ilk = 1; kole_sda = 1; end  // START
    always @(posedge sda) if (scl === 1'b1) begin bit_no = -1; secili = 0; kole_sda = 1; end                    // STOP
    always @(posedge scl) if (bit_no >= 0 && bit_no < 8 && !okuma) kay = {kay[6:0], sda === 1'b1};
    always @(posedge scl) if (bit_no == 8 && okuma && sda !== 1'b0) okuma = 0;                                  // NACK
    always @(negedge scl) if (bit_no >= 0) begin
        #(4*T);
        bit_no = bit_no + 1;
        if (ilk && bit_no == 1) begin bit_no = 0; ilk = 0; end            // iniş START'a aittir, sayılmaz
        else if (bit_no == 8) begin
            kole_sda = 1;
            if (!okuma) begin
                if (!secili) begin
                    if (kay[7:1] == 7'h50) begin secili = 1; kole_sda = 0; adres_geldi = 1; end
                end else begin
                    kole_sda = 0;
                    if (adres_geldi) begin isaretci = kay[3:0]; adres_geldi = 0; end
                    else begin bellek[isaretci] = kay; isaretci = isaretci + 1; end
                end
            end
        end else if (bit_no == 9) begin
            bit_no = 0; kole_sda = 1;
            if (secili && adres_geldi && kay[0]) begin okuma = 1; adres_geldi = 0; end
            if (okuma) kole_sda = bellek[isaretci][7];
        end else if (okuma) kole_sda = bellek[isaretci][7 - bit_no];
        if (okuma && bit_no == 8) isaretci = isaretci + 1;
    end

    // ---- Wishbone görevleri: işaretler saat kenarından 0,2 periyot sonra değişir ----
    integer bekle; reg [7:0] d;
    task wb(input y, input [2:0] a, input [7:0] v, output [7:0] o);
        begin
            @(posedge clk) #(0.2*T) adr = a; yaz = v; we = y; stb = 1; cyc = 1;
            bekle = 0; @(posedge clk);
            while (ack !== 1'b1 && bekle < 20) begin bekle = bekle + 1; @(posedge clk); end
            if (ack !== 1'b1) begin hata = hata + 1; $display("HATA: onay (ack) gelmedi, t=%0t", $time); bitir; end
            o = oku; #(0.2*T) stb = 0; cyc = 0; we = 0;
        end
    endtask
    task komut(input [7:0] k);   // komut ver, TIP bitince dön
        begin
            wb(1, 4, k, d); bekle = 0; d = 8'h02;
            while (d[1] !== 1'b0 && bekle < 100000) begin @(posedge clk); wb(0, 4, 0, d); end
            if (^d === 1'bx) begin hata = hata + 1; $display("HATA: durum yazmacı belirsiz (%b)", d); bitir; end
        end
    endtask
    task gonder(input [7:0] v, input [7:0] k); begin wb(1, 3, v, d); komut(k);
        if (d[7] !== 1'b0) begin hata = hata + 1; $display("HATA: köle %h baytını onaylamadı", v); end end endtask
    task bekleneni(input [7:0] gelen, input [7:0] beklenen); begin
        if (gelen !== beklenen) hata = hata + 1;
        $display("  okunan %h, beklenen %h%s", gelen, beklenen, gelen === beklenen ? "" : "  <-- HATA"); end endtask
    task bitir; begin $display("%0d hata, periyot %.2f ns", hata, T); $finish; end endtask

    initial begin
`ifdef VCD
        $dumpfile(`VCD); $dumpvars(1, tb_i2c);
`endif
        #(5.3*T) arst_n = 1; #(3*T) @(posedge clk) #(0.2*T) rst = 0;
        wb(1, 0, 8'd3, d); wb(1, 1, 8'd0, d);        // prescaler = 3
        wb(0, 0, 0, d); $display("prescaler:"); bekleneni(d, 8'd3);
        if ($test$plusargs("sayac")) begin           // süzgeç sayacını 0x2001'den saydır: en uzun ödünç zinciri
            wb(1, 1, 8'h80, d); wb(1, 0, 8'h04, d); wb(1, 2, 8'h80, d);
            repeat (12) @(posedge clk);
            wb(1, 2, 8'h00, d); wb(1, 0, 8'd3, d); wb(1, 1, 8'd0, d);
        end
        wb(1, 2, 8'h80, d);                          // çekirdeği aç
        gonder(8'hA0, 8'h90); gonder(8'h05, 8'h10);  // START + adres, bellek adresi
        gonder(8'h3C, 8'h10); gonder(8'hA7, 8'h50);  // iki bayt, STOP
        $display("köle belleğine yazılan:"); bekleneni(bellek[5], 8'h3C); bekleneni(bellek[6], 8'hA7);
        gonder(8'hA0, 8'h90); gonder(8'h05, 8'h10); gonder(8'hA1, 8'h90);
        komut(8'h20); wb(0, 3, 0, d); $display("köleden okunan:"); bekleneni(d, 8'h3C);
        komut(8'h68); wb(0, 3, 0, d); bekleneni(d, 8'hA7);
        gonder_yok(8'h42);
        bitir;
    end
    task gonder_yok(input [7:0] v); begin wb(1, 3, v, d); komut(8'hD0);
        $display("olmayan köle: RxACK = %b, beklenen 1%s", d[7], d[7] === 1'b1 ? "" : "  <-- HATA");
        if (d[7] !== 1'b1) hata = hata + 1; end endtask
endmodule
`default_nettype wire
