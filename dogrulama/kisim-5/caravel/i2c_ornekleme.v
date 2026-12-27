// Şablondaki user_proj_example örneklemesinin yerine konan parça (Bölüm 112.4).
// Pin seçimi kitabındır; hocanın sarmalayıcısı deposunda yoktur.
//   Wishbone : veri yolunun alt 8 biti, sözcük adresleri (0x3000_0000, _0004, …)
//   GPIO 8   : SCL      GPIO 9 : SDA      user_irq[0] : kesme
wire i2c_arst_n;

i2c_master_top i2c_master_top_i (
`ifdef USE_POWER_PINS
    .vccd1(vccd1),
    .vssd1(vssd1),
`endif
    .wb_clk_i    (wb_clk_i),
    .wb_rst_i    (wb_rst_i),
    .arst_i      (i2c_arst_n),
    .wb_adr_i    (wbs_adr_i[4:2]),
    .wb_dat_i    (wbs_dat_i[7:0]),
    .wb_dat_o    (wbs_dat_o[7:0]),
    .wb_we_i     (wbs_we_i),
    .wb_stb_i    (wbs_stb_i),
    .wb_cyc_i    (wbs_cyc_i),
    .wb_ack_o    (wbs_ack_o),
    .wb_inta_o   (user_irq[0]),
    .scl_pad_i   (io_in[8]),
    .scl_pad_o   (io_out[8]),
    .scl_padoen_o(io_oeb[8]),
    .sda_pad_i   (io_in[9]),
    .sda_pad_o   (io_out[9]),
    .sda_padoen_o(io_oeb[9]),
    .io_oeb      ()              // hocanın eklediği yedi sabit 0 çıkışı; burada gerekmiyor
);

// Bir net iki porta birden bağlanamaz (ör. kesmeyi ayrıca io_out[10]'a vermek):
// serimde iki pin kısa devre olur ve LVS "Pins ... are shorted" hatasıyla durur.

`ifdef STANDART_HUCRE
// 3. yöntem: sarmalayıcıda standart hücre bulunabilir. Boş çıkışlar sabitlenir,
// asenkron sıfırlama Wishbone sıfırlamasından türetilir.
assign i2c_arst_n       = ~wb_rst_i;
assign wbs_dat_o[31:8]  = 24'b0;
assign la_data_out      = 128'b0;
assign user_irq[2:1]    = 2'b0;
assign io_out[37:10]    = 28'b0;
assign io_out[7:0]      = 8'b0;
assign io_oeb[37:10]    = {28{1'b1}};  // 1: giriş
assign io_oeb[7:0]      = {8{1'b1}};
`else
// 1. yöntem: sarmalayıcıda yalnızca makro vardır, değil kapısı bile konamaz.
// Sıfırlama Logic Analyzer'ın 0. bitinden gelir; boş çıkışlar bağlanmaz.
assign i2c_arst_n = la_data_in[0];
`endif
