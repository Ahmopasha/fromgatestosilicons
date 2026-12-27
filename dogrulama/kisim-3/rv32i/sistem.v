// Çekirdek + buyruk ve veri önbelleği + ana bellek.
// GECIKME: ana belleğin bir blok isteğini cevaplama süresi (çevrim).
module bellek #(parameter KELIME = 4, SOZCUK = 16384, GECIKME = 100) (
  input clk, rst, input i_oku, input [31:0] i_adr, output [32*KELIME-1:0] i_veri, output i_hazir,
  input d_oku, d_yaz, input [31:0] d_adr, input [32*KELIME-1:0] d_veri_i, input [4*KELIME-1:0] d_sec, output [32*KELIME-1:0] d_veri, output d_hazir);
  localparam O = $clog2(4 * KELIME);
  reg [32*KELIME-1:0] m [0:SOZCUK/KELIME-1], okunan; reg [15:0] say; reg kim, mesgul; integer k;     // kim: 1 veri tarafı (önceliklidir)
  wire d_istek = d_oku | d_yaz, basla = !mesgul & (d_istek | i_oku); wire [31:0] adr = (d_istek ? d_adr : i_adr) >> O;
  wire bitti = mesgul && say == 1;
  assign i_hazir = bitti & ~kim, d_hazir = bitti & kim, i_veri = okunan, d_veri = okunan;
  always @(posedge clk) if (basla) begin
    for (k = 0; k < 4 * KELIME; k = k + 1) if (d_yaz & d_sec[k]) m[adr][8*k +: 8] <= d_veri_i[8*k +: 8];
    okunan <= m[adr];
  end
  always @(posedge clk) if (rst) mesgul <= 0;
    else if (basla) begin mesgul <= 1; kim <= d_istek; say <= GECIKME; end
    else if (bitti) mesgul <= 0; else say <= say - 1;
endmodule

module sistem #(parameter SATIR = 64, YOL = 1, KELIME = 4, POLITIKA = 2, TAMPON = 4, GECIKME = 100, SOZCUK = 16384) (input clk, rst, output bitti, emekli);
  wire [31:0] iadr, iveri, dadr, dveri_o, dveri_i; wire ihazir, dhazir, doku, dyaz, temizle, ilerle; wire [3:0] dsec;
  wire i_oku, i_yaz, d_oku, d_yaz, i_h, d_h; wire [31:0] i_adr, d_adr; wire [32*KELIME-1:0] i_v, d_v, d_y; wire [4*KELIME-1:0] d_s;
  cekirdek C (clk, rst, iadr, iveri, ihazir, doku, dyaz, dadr, dveri_o, dsec, dveri_i, dhazir, temizle, ilerle, emekli, bitti);
  // fence.i sürerken buyruk önbelleği getirme yapmaz; veri tarafı yazmayı bitirince kendi satırlarını geçersiz kılar
  wire itemiz; wire d_bitti;
  onbellek #(SATIR, YOL, KELIME, 2, TAMPON) IO (clk, rst, ilerle, ~bitti & ~temizle, 1'b0, temizle & d_bitti, iadr, 32'b0, 4'b0,
    iveri, itemiz, i_oku, i_yaz, i_adr, , , i_v, i_h, , , );
  onbellek #(SATIR, YOL, KELIME, POLITIKA, TAMPON) DO (clk, rst, ilerle, doku, dyaz, temizle, dadr, dveri_o, dsec,
    dveri_i, d_bitti, d_oku, d_yaz, d_adr, d_y, d_s, d_v, d_h, , , );
  assign ihazir = temizle ? itemiz & d_bitti : itemiz, dhazir = d_bitti;
  bellek #(KELIME, SOZCUK, GECIKME) B (clk, rst, i_oku, i_adr, i_v, i_h, d_oku, d_yaz, d_adr, d_y, d_s, d_v, d_h);
endmodule
