// Bölüm 15: fsm_adas.v öncelik mantığı ve filtre. Bu kitap için yazıldı.
`timescale 1ns/1ps
module tb_bolum15;
reg clk = 0, rst_n = 0, tick = 0, mod = 1; reg [1:0] kir = 0, yaya = 0; reg [7:0] lid = 100, kam = 100, tm = 30, hiz = 60, hg = 90;
wire gaz, fren, k, y, tk; integer i, hata = 0;
fsm_adas D (.clk(clk), .rst_n(rst_n), .timer_tick_i(tick), .mod_i(mod), .kirmizi_isik_i(kir), .yaya_gecidi_i(yaya),
  .mesafe_olcum_lidar_i(lid), .mesafe_olcum_kamera_i(kam), .mesafe_giris_i(tm), .hiz_olcum_i(hiz), .hiz_giris_i(hg),
  .gaz_o(gaz), .fren_o(fren), .kirmizi_isik_o(k), .yaya_gecidi_o(y), .takip_mesafe_o(tk));
always #5 clk = ~clk;
task vur; begin @(negedge clk) tick = 1; @(negedge clk) tick = 0; end endtask
task ms; begin repeat (20) @(negedge clk); vur; end endtask
initial begin
    #12 rst_n = 1; ms; $display("durum=%b (01: TRANSITION)", D.state); ms; $display("durum=%b (11: OTONOM)", D.state);
    ms; $display("[Senaryo 1] yol acik                      -> gaz=%b fren=%b", gaz, fren);
    kir = 2'b11; ms; $display("[Senaryo 2] ayni girisler + KIRMIZI ISIK  -> gaz=%b fren=%b", gaz, fren);
    kir = 0; yaya = 2'b11; ms; $display("[Senaryo 3] kirmizi yok, YAYA, hiz=60     -> gaz=%b fren=%b", gaz, fren);
    hiz = 20; ms; $display("[ek] YAYA, hiz=20                         -> gaz=%b fren=%b", gaz, fren);
    lid = 10; kam = 10; ms; $display("[ek] takip mesafesi ihlali + YAYA, hiz=20 -> gaz=%b fren=%b (yaya blogu freni kapatti)", gaz, fren);
    yaya = 0; ms; $display("[ek] takip mesafesi ihlali, yaya yok      -> gaz=%b fren=%b", gaz, fren);
    // 15.3: tasma siniri ve kirpma
    lid = 255; kam = 255; repeat (40) @(negedge clk); $display("lidar=kamera=255 sabit: olcum_ortalama en cok %0d", D.olcum_ortalama);
    for (i = 0; i < 65536; i = i + 1) begin {lid, kam} = i[15:0]; #1;
        if (D.yeni_mesafe_olcum !== ((lid > kam ? lid - kam : kam - lid) < 20 ? ({1'b0,lid} + kam) >> 1 : lid) || D.yeni_mesafe_olcum > 255) hata = hata + 1; end
    $display("sensor fuzyonu: 65536 (lidar,kamera) birlesimi, hata = %0d", hata);
    // 15.4: tampon timer_tick_i'den bagimsiz kayiyor mu
    @(negedge clk) lid = 100; kam = 100; tick = 0; repeat (60) @(negedge clk); lid = 200; kam = 200;
    $write("adim yaniti (tick=0 iken): "); for (i = 0; i < 14; i = i + 1) begin @(posedge clk); #1 $write("%0d ", D.olcum_ortalama); end $display("");
    mod = 0; ms; $display("mod_i=0: durum=%b (00: ASSISTANCE, 11->00)", D.state);
    $finish;
end
endmodule
