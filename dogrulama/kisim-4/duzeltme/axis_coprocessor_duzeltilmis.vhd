-- Bölüm 91.10: ders17'deki yardımcı işlemcinin, alıcı durduğunda veri yitirmeyen hâli.
-- "axis_islem" hesabı ve akış denetimini yapar. En alttaki mimari onu hocanın varlığına ve AXI4-Lite dosyasına
-- bağlar; en son derlenen mimari kullanıldığı için bu dosya hocanın iki dosyasından sonra derlenir.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity axis_islem is
	port (
		clk, rstn : in  std_logic;
		operation : in  std_logic_vector(1 downto 0);
		s_tvalid  : in  std_logic;
		s_tready  : out std_logic;
		s_tdata   : in  std_logic_vector(63 downto 0);
		s_tlast   : in  std_logic;
		m_tvalid  : out std_logic;
		m_tready  : in  std_logic;
		m_tdata   : out std_logic_vector(63 downto 0);
		m_tlast   : out std_logic
	);
end entity;

architecture rtl of axis_islem is
	signal a, b   : signed(31 downto 0);
	signal result : signed(63 downto 0);
	signal dolu   : std_logic := '0';        -- çıkış yazmacında alıcının henüz almadığı veri var
	signal hazir  : std_logic;
begin

	a <= signed(s_tdata(63 downto 32));
	b <= signed(s_tdata(31 downto 0));

	result <= resize(a - b, 64) when operation = "01" else
	          signed(unsigned(a) * unsigned(b)) when operation = "10" else
	          resize(a + b, 64);

	hazir    <= not dolu or m_tready;        -- yazmaç boş ya da içindeki veri bu çevrimde alınıyor
	s_tready <= hazir;
	m_tvalid <= dolu;

	P_CIKIS : process (clk)
	begin
	if rising_edge(clk) then
		if rstn = '0' then
			dolu <= '0';
		elsif hazir = '1' then               -- hazir = '0' iken tvalid, tdata ve tlast değişmez
			dolu    <= s_tvalid;
			m_tdata <= std_logic_vector(result);
			m_tlast <= s_tlast;
		end if;
	end if;
	end process P_CIKIS;

end architecture;

architecture duzeltilmis of axis_coprocessor_v1_0 is
	signal operation : std_logic_vector(1 downto 0);
begin

	LITE : entity work.axis_coprocessor_v1_0_S00_AXI
		generic map (C_S00_AXI_DATA_WIDTH, C_S00_AXI_ADDR_WIDTH)
		port map (operation, s00_axi_aclk, s00_axi_aresetn,
			s00_axi_awaddr, s00_axi_awprot, s00_axi_awvalid, s00_axi_awready,
			s00_axi_wdata, s00_axi_wstrb, s00_axi_wvalid, s00_axi_wready,
			s00_axi_bresp, s00_axi_bvalid, s00_axi_bready,
			s00_axi_araddr, s00_axi_arprot, s00_axi_arvalid, s00_axi_arready,
			s00_axi_rdata, s00_axi_rresp, s00_axi_rvalid, s00_axi_rready);

	ISLEM : entity work.axis_islem
		port map (s00_axis_aclk, s00_axis_aresetn, operation,
			s00_axis_tvalid, s00_axis_tready, s00_axis_tdata, s00_axis_tlast,
			m00_axis_tvalid, m00_axis_tready, m00_axis_tdata, m00_axis_tlast);

end architecture duzeltilmis;
