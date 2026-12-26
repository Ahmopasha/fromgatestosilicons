// Bölüm 14: depodaki tb_fsm_otopilot.v'yi değiştirmeden izler (ikinci üst modül). Bu kitap için yazıldı.
`timescale 1ns/1ps
module izle_otopilot;
always @(posedge tb_fsm_otopilot.clk) begin
    #1 $display("t=%0t rst_n=%b bilgi=%b hedef=%0d gnss=%0d alt=%0d | durum=%b sayac=%0d ort=%0d motor=%b yesil=%b kirmizi=%b",
        $realtime, tb_fsm_otopilot.rst_n, tb_fsm_otopilot.yukseklik_bilgisi_i, tb_fsm_otopilot.hedef_yukseklik_i,
        tb_fsm_otopilot.gnss_i, tb_fsm_otopilot.altimetre_i, tb_fsm_otopilot.DUT.state, tb_fsm_otopilot.DUT.hata_sayaci,
        tb_fsm_otopilot.DUT.sensor_ortalama, tb_fsm_otopilot.motor_o, tb_fsm_otopilot.yesil_led_o, tb_fsm_otopilot.kirmizi_led_o);
end
endmodule
