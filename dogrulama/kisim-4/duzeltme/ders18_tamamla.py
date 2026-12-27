"""ders18'deki yarım kalmış UVVM testbench'ini tamamlar (Bölüm 91.9): ders18_tamamla.py <giriş> <çıkış>

Hocanın dosyası burada çoğaltılmaz; klondan okunur ve aşağıdaki değişiklikler uygulanır.
"""
import pathlib, sys

m = pathlib.Path(sys.argv[1]).read_bytes().decode("latin-1").replace("\r\n", "\n")


def degis(eski, yeni, kez=1):
    global m
    if m.count(eski) != kez:
        sys.exit(f"{eski!r} {m.count(eski)} kez bulundu, {kez} kez bekleniyordu")
    m = m.replace(eski, yeni)


# 1. Varlığın adı
degis("entity work.coprocessor_axistream_v1_0", "entity work.axis_coprocessor_v1_0")

# 2. Bildirilmemiş sabitler
degis("constant c_axifull_id_width         : integer := 1;",
      "constant C_S00_AXIS_TDATA_WIDTH     : integer := c_axistream_data_width;\n"
      "constant C_M00_AXIS_TDATA_WIDTH     : integer := c_axistream_data_width;\n"
      "constant c_axifull_data_width       : integer := 32;\n"
      "constant c_axifull_addr_width       : integer := 4;\n"
      "constant c_axifull_id_width         : integer := 1;")

# 3. AXI4-Lite portları: yazma ve okuma yok, işlem kodu sıfırlamadan sonraki değerinde (toplama) kalır
degis("port map(\n    s00_axis_aclk	    => s00_axis_aclk,",
      "port map(\n    s00_axi_aclk => s00_axis_aclk, s00_axi_aresetn => s00_axis_aresetn,\n"
      "    s00_axi_awaddr => x\"0\", s00_axi_awprot => \"000\", s00_axi_awvalid => '0', s00_axi_wdata => x\"00000000\",\n"
      "    s00_axi_wstrb => x\"0\", s00_axi_wvalid => '0', s00_axi_bready => '1', s00_axi_araddr => x\"0\",\n"
      "    s00_axi_arprot => \"000\", s00_axi_arvalid => '0', s00_axi_rready => '1',\n"
      "    s00_axis_aclk	    => s00_axis_aclk,")

# 4. BFM arayüzleri: s_axis'i testbench sürer (master), m_axis'i DUT sürer; taslakta yönler tersti. Yan sinyallerin
#    genişliği de init fonksiyonunun döndürdüğüyle aynı olmalı. DUT'ta bulunmayan yan sinyallere sabit verilir.
degis("tdata(C_S00_AXIS_TDATA_WIDTH-1 downto 0), tkeep(0 downto 0),", "tdata(C_S00_AXIS_TDATA_WIDTH-1 downto 0), tkeep(7 downto 0),")
degis("tuser(0 downto 0), tstrb(0 downto 0),", "tuser(0 downto 0), tstrb(7 downto 0),")
for ad in ("user", "id", "dest"):
    degis(f"        0,                          -- {ad}_width", f"        1,                          -- {ad}_width", 2)
b, s = m.index("    m_axis      <= init_axistream_if_signals("), m.index("    s_axis      <= init_axistream_if_signals(")
m_ilk, m = m[b:s], m[:b] + m[s:]
m_ilk = m_ilk.replace("true, ", "false,")
degis("false,                      -- is_master", "true,                       -- is_master")
degis("clock_generator(s00_axis_aclk,", "m_axis.tkeep <= (others => '1'); m_axis.tstrb <= (others => '1');\n"
      "m_axis.tuser <= (others => '0'); m_axis.tid <= (others => '0'); m_axis.tdest <= (others => '0');\n\nclock_generator(s00_axis_aclk,")

# 5. Değişken ataması := ile yapılır; süre c_clkfreq (tamsayı) değil c_clkperiod ile çarpılır
degis("v_exp_data_array    <=", "v_exp_data_array    :=")
degis("v_data_array    <=", "v_data_array    :=")
degis("wait for c_clkfreq*20;", "wait for c_clkperiod*20;")

# 6. Beklenen dizide ilk sözcük (0x00000000 + 0x00BACD00) eksik
degis("std_logic_vector(9*c_axistream_data_width-1 downto 0)", "std_logic_vector(10*c_axistream_data_width-1 downto 0)")
degis('v_exp_data_array    :=  x"0000000000000002" &', 'v_exp_data_array    :=  x"0000000000BACD00" &\n                            x"0000000000000002" &')

# 7. Bayt sırası: tek uzun vektör verilince BFM en soldaki baytı 0. şeritten gönderir ve 64 bitlik sözcüklerin baytları
#    ters çevrilir. Diziler 64 bitlik sözcüklerden kurulur, her sözcüğün en sağdaki baytı 0. şeride konur.
degis("std_logic_vector(10*c_axistream_data_width-1 downto 0)", "t_slv_array(0 to 9)(c_axistream_data_width-1 downto 0)", 2)
degis("data_array   : in    std_logic_vector;", "data_array   : in    t_slv_array;")
degis("exp_data_array : in    std_logic_vector;", "exp_data_array : in    t_slv_array;")
for ad in ("v_exp_data_array    :=  ", "v_data_array    :=  "):
    b = m.index(ad) + len(ad)
    s = m.index(";", b)
    m = m[:b] + "(" + m[b:s].replace(" &", ",") + ")" + m[s:]
degis("axistream_bfm_config.clock_period     <= c_clkperiod;", "axistream_bfm_config.clock_period     <= c_clkperiod;\n    axistream_bfm_config.byte_endianness  <= LOWER_BYTE_RIGHT;")

# 8. Gönderme ve bekleme aynı anda sürmeli: ikisi aynı süreçte arka arkaya çağrılırsa ilki diğerini bekler ve
#    simülasyon kilitlenir. Beklenen değer bir sinyale alınır, bekleme ayrı bir sürece taşınır.
degis("    axistream_expect(\n        s00_axis_aclk   => s00_axis_aclk,\n        exp_data_array  => v_exp_data_array,\n"
      "        s_axis          => s_axis\n    );",
      "    beklenen <= v_exp_data_array;\n    basla    <= true;")
degis("    axistream_transmit(\n        s00_axis_aclk   => s00_axis_aclk,\n        v_data_array    => v_data_array,\n"
      "        m_axis          => m_axis\n    );",
      '    axistream_transmit(v_data_array, "10 sozcuk gonder");\n    if not bitti then wait until bitti for c_clkperiod*1000; end if;\n'
      '    check_value(bitti, error, "bekleyen surec bitti", C_SCOPE);')
b, s = m.index("    procedure axistream_expect ("), m.index("    -----------------------------------------------------------------------------\n    -- BEGIN STIMULI")
bekle, m = m[b:s], m[:b] + m[s:]
bekle = bekle.replace("            C_SCOPE, ", "            error, C_SCOPE, ")      # taslakta uyarı düzeyi argümanı unutulmuş
degis("signal axistream_bfm_config     : t_axistream_bfm_config := C_AXISTREAM_BFM_CONFIG_DEFAULT;",
      "signal axistream_bfm_config     : t_axistream_bfm_config := C_AXISTREAM_BFM_CONFIG_DEFAULT;\n"
      "signal beklenen : t_slv_array(0 to 9)(c_axistream_data_width-1 downto 0);\nsignal basla, bitti : boolean := false;")
degis("end process p_main;",
      "end process p_main;\n\np_bekle: process\n    constant C_SCOPE : string := C_TB_SCOPE_DEFAULT;\n    variable ayar : t_axistream_bfm_config;\n" + bekle.replace("axistream_bfm_config    \n", "ayar\n") +
      "begin\n" + m_ilk + "    wait until basla;\n    ayar := axistream_bfm_config;\n    ayar.check_packet_length := true;              -- TLAST son sozcukte olmali\n"
      "    ayar.ready_low_at_word_num := DURMA_SOZCUGU;   -- alici bu sozcukte ...\n    ayar.ready_low_duration    := DURMA_SURESI;    -- ... bu kadar cevrim durur\n"
      "    -- BFM normalde tvalid'i gormeden tready'yi yukseltmez; HAZIR_BASTA ile bastan hazir bekler\n"
      "    if HAZIR_BASTA then ayar.ready_default_value := '1'; m_axis.tready <= '1'; end if;\n"
      '    axistream_expect(beklenen, "10 sonuc bekle");\n    bitti <= true;\n    wait;\nend process p_bekle;')
degis("entity tb_coprocessor_axistream_v1_0 is\n", "entity tb_coprocessor_axistream_v1_0 is\n    generic (DURMA_SOZCUGU : integer := 0; DURMA_SURESI : integer := 0; HAZIR_BASTA : boolean := false);\n")

# 9. Günlük iletileri açılır
degis("    disable_log_msg(ALL_MESSAGES);", "    enable_log_msg(ALL_MESSAGES);")

pathlib.Path(sys.argv[2]).write_bytes(m.encode("latin-1"))
