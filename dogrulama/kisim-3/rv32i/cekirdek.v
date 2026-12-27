// Beş aşamalı, tam RV32I işlemci çekirdeği. Yapı Bölüm 66–67'dekiyle aynıdır (iletme, load-use beklemesi,
// EX aşamasında dallanma); fark, buyruk kümesinin 7'den 40'a çıkması ve belleklerin "hazır" sinyalidir.
// ecall/ebreak işlemciyi durdurur (`bitti`); CSR, kesme ve ayrıcalık düzeyi yoktur. Hizasız erişim desteklenmez.
// fence.i (Zifencei) veri önbelleğini boşaltıp buyruk önbelleğini geçersiz kılar.
module cekirdek (
  input clk, rst,
  output [31:0] iadr, input [31:0] iveri, input ihazir,                      // buyruk tarafı
  output doku, dyaz, output [31:0] dadr, dveri_o, output [3:0] dsec,         // veri tarafı
  input [31:0] dveri_i, input dhazir, output temizle,
  output ilerle, output emekli, output bitti);

  // ---- IF
  reg [31:0] pc; assign iadr = pc;
  assign ilerle = ihazir & dhazir & ~bitti;      // önbelleklerden biri hazır değilse bütün aşamalar durur (71.1)

  // ---- ID
  reg [31:0] pcD, bD; reg gD;
  wire [6:0] op = bD[6:0];
  wire LUI = op == 7'h37, AUIPC = op == 7'h17, JAL = op == 7'h6f, JALR = op == 7'h67, DAL = op == 7'h63,
       OKU = op == 7'h03, YAZ = op == 7'h23, ALI = op == 7'h13, ALR = op == 7'h33, FENCE = op == 7'h0f, SIS = op == 7'h73;
  wire [31:0] immI = {{20{bD[31]}}, bD[31:20]}, immS = {{20{bD[31]}}, bD[31:25], bD[11:7]},
              immB = {{20{bD[31]}}, bD[7], bD[30:25], bD[11:8], 1'b0}, immU = {bD[31:12], 12'b0},
              immJ = {{12{bD[31]}}, bD[19:12], bD[20], bD[30:21], 1'b0};
  wire [31:0] immD = YAZ ? immS : DAL ? immB : (LUI | AUIPC) ? immU : JAL ? immJ : immI;
  wire rs1var = JALR | DAL | OKU | YAZ | ALI | ALR, rs2var = DAL | YAZ | ALR;
  wire yazarD = LUI | AUIPC | JAL | JALR | OKU | ALI | ALR;
  reg [31:0] x [1:31]; wire [31:0] sonuc; reg [4:0] rdW; reg yazarW, gW;
  wire yazmaca = gW & yazarW & rdW != 0;
  wire [4:0] rs1D = bD[19:15], rs2D = bD[24:20];
  wire [31:0] rd1 = rs1D == 0 ? 0 : (yazmaca && rdW == rs1D) ? sonuc : x[rs1D];      // aynı çevrimde yazılan okunur (67.2)
  wire [31:0] rd2 = rs2D == 0 ? 0 : (yazmaca && rdW == rs2D) ? sonuc : x[rs2D];
  always @(posedge clk) if (yazmaca & ilerle) x[rdW] <= sonuc;

  // ---- EX
  reg [31:0] pcE, r1E, r2E, immE; reg [4:0] rdE, rs1E, rs2E; reg [2:0] f3E; reg gE;
  reg luiE, auipcE, jalE, jalrE, dalE, okuE, yazE, immliE, alE, altE, yazarE, fenceiE, sisE;
  reg [31:0] yM, r2M; reg [4:0] rdM; reg [2:0] f3M; reg gM, okuM, yazM, yazarM, fenceiM, sisM;
  wire ileM = gM & yazarM & ~okuM & rdM != 0;    // iletme birimi (67.3); load'un verisi MEM'den değil WB'den iletilir
  wire [31:0] a = (ileM && rdM == rs1E) ? yM : (yazmaca && rdW == rs1E) ? sonuc : r1E;
  wire [31:0] b = (ileM && rdM == rs2E) ? yM : (yazmaca && rdW == rs2E) ? sonuc : r2E;
  wire [31:0] s1 = luiE ? 0 : auipcE ? pcE : a, s2 = immliE ? immE : b;
  wire [2:0] f = alE ? f3E : 3'b000;             // ALU buyruğu olmayanlar toplar
  wire [31:0] sra = $signed(s1) >>> s2[4:0];     // ayrı satırda: ?: içinde işaretsiz bir değerle yan yana gelirse >>> işaretsiz olur
  reg [31:0] y;
  always @* case (f)
    3'b000: y = altE ? s1 - s2 : s1 + s2;
    3'b001: y = s1 << s2[4:0];
    3'b010: y = {31'b0, $signed(s1) < $signed(s2)};
    3'b011: y = {31'b0, s1 < s2};
    3'b100: y = s1 ^ s2;
    3'b101: y = altE ? sra : s1 >> s2[4:0];
    3'b110: y = s1 | s2;
    3'b111: y = s1 & s2;
  endcase
  wire kosul = (f3E[2] ? (f3E[1] ? a < b : $signed(a) < $signed(b)) : a == b) ^ f3E[0];      // beq bne blt bge bltu bgeu
  wire sapE = gE & (jalE | jalrE | fenceiE | (dalE & kosul));
  wire [31:0] sonrakiE = pcE + 4;
  wire [31:0] hedefE = jalrE ? {y[31:1], 1'b0} : fenceiE ? sonrakiE : pcE + immE;
  wire bekle = gD & gE & okuE & rdE != 0 & ((rs1var && rdE == rs1D) || (rs2var && rdE == rs2D));   // load-use (67.3)

  // ---- MEM
  assign doku = gM & okuM, dyaz = gM & yazM, temizle = gM & fenceiM, dadr = yM;
  assign dveri_o = f3M[1] ? r2M : f3M[0] ? {2{r2M[15:0]}} : {4{r2M[7:0]}};
  assign dsec = f3M[1] ? 4'b1111 : f3M[0] ? 4'b0011 << {yM[1], 1'b0} : 4'b0001 << yM[1:0];

  // ---- WB
  reg [31:0] yW, mW; reg [2:0] f3W; reg okuW, sisW;
  wire [31:0] kay = mW >> {yW[1:0], 3'b000};
  assign sonuc = !okuW ? yW : f3W[1] ? mW : f3W[0] ? {{16{kay[15] & ~f3W[2]}}, kay[15:0]} : {{24{kay[7] & ~f3W[2]}}, kay[7:0]};
  assign emekli = gW & ilerle, bitti = gW & sisW;

  always @(posedge clk) if (rst) begin pc <= 0; {gD, gE, gM, gW} <= 0; end else if (ilerle) begin
    if (sapE) begin pc <= hedefE; gD <= 0; end   // yanlış getirilen iki buyruk atılır (67.4)
    else if (temizle) gD <= 0;                   // fence.i bitene kadar buyruk önbelleğinin çıkışı geçersizdir
    else if (!bekle) begin pc <= pc + 4; pcD <= pc; bD <= iveri; gD <= 1; end

    gE <= gD & ~bekle & ~sapE; pcE <= pcD; r1E <= rd1; r2E <= rd2; immE <= immD; rdE <= bD[11:7]; rs1E <= rs1D; rs2E <= rs2D; f3E <= bD[14:12];
    luiE <= LUI; auipcE <= AUIPC; jalE <= JAL; jalrE <= JALR; dalE <= DAL; okuE <= OKU; yazE <= YAZ; immliE <= ~(ALR | DAL);
    alE <= ALI | ALR; altE <= bD[30] & (ALR | (ALI & bD[14:12] == 3'b101)); yazarE <= yazarD; fenceiE <= FENCE & bD[12]; sisE <= SIS;

    gM <= gE; yM <= (jalE | jalrE) ? sonrakiE : y; r2M <= b; rdM <= rdE; f3M <= f3E;
    okuM <= okuE; yazM <= yazE; yazarM <= yazarE; fenceiM <= fenceiE; sisM <= sisE;

    gW <= gM; yW <= yM; mW <= dveri_i; rdW <= rdM; f3W <= f3M; okuW <= okuM; yazarW <= yazarM; sisW <= sisM;
  end
endmodule
