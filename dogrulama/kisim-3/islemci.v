// Bölüm 63–67'de anlatılan üç işlemcinin yedi buyrukluk (lw sw add sub and or beq) Verilog karşılığı.
// Bağlantılar 63.6'daki listeden, denetim değerleri 64.2 ve 64.4'teki tablolardan, çok çevrimli adımlar
// 65.3'ten, boru hattı kuralları 67. bölümden alınmıştır. Ders deposunda bu bölümlerin kodu yoktur.
// Programın sonu: "beq x0, x0, 0" (32'h00000063). `bitti`, bu buyruk tamamlanırken 1 olur.
`timescale 1ns/1ps
`define SON 32'h00000063

module denetim (input [6:0] op, output ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, output [1:0] ALUOp);
  reg [7:0] s;                                   // 64.2; fark etmez değerler x bırakıldı
  assign {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, ALUOp} = s;
  always @* case (op)
    7'b0110011: s = 8'b00100010;
    7'b0000011: s = 8'b11110000;
    7'b0100011: s = 8'b1x001000;
    7'b1100011: s = 8'b0x000101;
    default:    s = 8'b00000000;
  endcase
endmodule

module alu_denetim (input [1:0] ALUOp, input [2:0] f3, input [6:0] f7, output reg [3:0] islem);   // 64.4
  always @* case (ALUOp)
    2'b00: islem = 4'b0010;
    2'b01: islem = 4'b0110;
    default: case ({f7, f3})
      10'b0000000_000: islem = 4'b0010;
      10'b0100000_000: islem = 4'b0110;
      10'b0000000_111: islem = 4'b0000;
      10'b0000000_110: islem = 4'b0001;
      default:         islem = 4'bxxxx;
    endcase
  endcase
endmodule

module alu (input [3:0] islem, input [31:0] a, b, output reg [31:0] y, output Zero);
  assign Zero = (y == 0);
  always @* case (islem)
    4'b0010: y = a + b;
    4'b0110: y = a - b;
    4'b0000: y = a & b;
    4'b0001: y = a | b;
    default: y = 32'bx;
  endcase
endmodule

module imm_gen (input [31:0] b, output reg [31:0] imm);
  always @* case (b[6:0])
    7'b0100011: imm = {{20{b[31]}}, b[31:25], b[11:7]};
    7'b1100011: imm = {{20{b[31]}}, b[7], b[30:25], b[11:8], 1'b0};
    default:    imm = {{20{b[31]}}, b[31:20]};
  endcase
endmodule

module yazmaclar #(parameter ONCE_YAZ = 0) (input clk, we, input [4:0] a1, a2, a3, input [31:0] wd, output [31:0] rd1, rd2);
  reg [31:0] x [0:31];                           // ONCE_YAZ: aynı çevrimde yazılan değer okunur (67.2)
  integer i; initial for (i = 0; i < 32; i = i + 1) x[i] = 0;
  wire yaz = we && a3 != 0;
  assign rd1 = (ONCE_YAZ && yaz && a1 == a3) ? wd : x[a1];
  assign rd2 = (ONCE_YAZ && yaz && a2 == a3) ? wd : x[a2];
  always @(posedge clk) if (yaz) x[a3] <= wd;
endmodule

// ---------------------------------------------------------------- Tek çevrimli (63.6)
module tek_cevrim #(parameter N = 1024) (input clk, rst, output bitti);
  reg [31:0] bb [0:N-1], vb [0:N-1], pc;
  wire [31:0] b = bb[pc[31:2]]; wire [31:0] imm, rd1, rd2, y;
  wire ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, Zero; wire [1:0] ALUOp; wire [3:0] islem;
  denetim     D  (b[6:0], ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, ALUOp);
  alu_denetim AD (ALUOp, b[14:12], b[31:25], islem);
  imm_gen     G  (b, imm);
  wire [31:0] okunan = MemRead ? vb[y[31:2]] : 32'bx;
  yazmaclar   RF (clk, RegWrite & ~rst, b[19:15], b[24:20], b[11:7], MemtoReg ? okunan : y, rd1, rd2);
  alu         A  (islem, rd1, ALUSrc ? imm : rd2, y, Zero);
  wire PCSrc = Branch & Zero;
  always @(posedge clk) if (rst) pc <= 0; else begin
    pc <= PCSrc ? pc + imm : pc + 4;
    if (MemWrite) vb[y[31:2]] <= rd2;
  end
  assign bitti = ~rst && b == `SON;
endmodule

// ---------------------------------------------------------------- Çok çevrimli (65.2–65.6)
// SLAYT=1: 2. adımda slayttaki gibi PC + immediate (PC artık PC+4'tür); 0: OldPC + immediate
module cok_cevrim #(parameter N = 1024, SLAYT = 0) (input clk, rst, output bitti);
  localparam GETIR = 0, COZ = 1, ADRES = 2, YURUT = 3, DALLAN = 4, OKU = 5, YAZ = 6, RYAZ = 7, LYAZ = 8;
  reg [3:0] d; reg [31:0] vb [0:N-1], pc, OldPC, IR, MDR, A, B, ALUOut;      // tek bellek
  wire [31:0] imm, rd1, rd2, y; wire Zero; wire [3:0] islem;
  wire IorD = (d == OKU || d == YAZ), IRWrite = (d == GETIR), PCWrite = (d == GETIR), PCWriteCond = (d == DALLAN), PCSource = (d == DALLAN);
  wire [31:0] okunan = vb[(IorD ? ALUOut : pc) >> 2];
  wire [31:0] a = (d == GETIR) ? pc : (d == COZ) ? (SLAYT ? pc : OldPC) : A;
  wire [31:0] b = (d == GETIR) ? 32'd4 : (d == COZ || d == ADRES) ? imm : B;
  alu_denetim AD (d == YURUT ? 2'b10 : d == DALLAN ? 2'b01 : 2'b00, IR[14:12], IR[31:25], islem);
  imm_gen     G  (IR, imm);
  yazmaclar   RF (clk, (d == RYAZ || d == LYAZ) & ~rst, IR[19:15], IR[24:20], IR[11:7], d == LYAZ ? MDR : ALUOut, rd1, rd2);
  alu         AL (islem, a, b, y, Zero);
  always @(posedge clk) if (rst) begin pc <= 0; d <= GETIR; end else begin
    if (PCWrite | (PCWriteCond & Zero)) pc <= PCSource ? ALUOut : y;
    if (IRWrite) begin IR <= okunan; OldPC <= pc; end
    MDR <= okunan; A <= rd1; B <= rd2; ALUOut <= y;
    if (d == YAZ) vb[ALUOut[31:2]] <= B;
    case (d)
      GETIR: d <= COZ;
      COZ:   d <= (IR[6:0] == 7'b0110011) ? YURUT : (IR[6:0] == 7'b1100011) ? DALLAN : ADRES;
      ADRES: d <= IR[5] ? YAZ : OKU;
      YURUT: d <= RYAZ;
      OKU:   d <= LYAZ;
      default: d <= GETIR;                       // buyruk bitti, sıradaki getirilir
    endcase
  end
  assign bitti = ~rst && d == DALLAN && IR == `SON;
endmodule

// ---------------------------------------------------------------- Beş aşamalı boru hattı (66–67)
// ILETIM: forwarding açık/kapalı. TAHMIN=1: "not taken" tahmini, yanlışsa iki buyruk boşaltılır; 0: karar çıkana dek beklenir
module boru_hatti #(parameter N = 1024, ILETIM = 1, TAHMIN = 1) (input clk, rst, output bitti);
  reg [31:0] bb [0:N-1], vb [0:N-1], pc;
  // IF/ID
  reg [31:0] pcD, bD; reg gD;
  wire ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch; wire [1:0] ALUOp;
  denetim D (bD[6:0], ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, ALUOp);
  wire [31:0] immD, rd1, rd2; imm_gen G (bD, immD);
  // ID/EX, EX/MEM, MEM/WB
  reg [31:0] pcE, bE, r1E, r2E, immE; reg [4:0] rdE, rdM, rdW; reg gE, gM, gW;
  reg ALUSrcE, M2RE, RWE, MRE, MWE, BrE, M2RM, RWM, MRM, MWM, M2RW, RWW; reg [1:0] ALUOpE;
  reg [31:0] yM, r2M, yW, mW, bM, bW;
  wire [31:0] sonuc = M2RW ? mW : yW;
  yazmaclar #(1) RF (clk, RWW & gW, bD[19:15], bD[24:20], rdW, sonuc, rd1, rd2);
  // iletme birimi (67.3)
  wire ileM = ILETIM & gM & RWM & rdM != 0, ileW = ILETIM & gW & RWW & rdW != 0;
  wire [1:0] fa = (ileM && rdM == bE[19:15]) ? 2 : (ileW && rdW == bE[19:15]) ? 1 : 0;
  wire [1:0] fb = (ileM && rdM == bE[24:20]) ? 2 : (ileW && rdW == bE[24:20]) ? 1 : 0;
  wire [31:0] a = fa == 2 ? yM : fa == 1 ? sonuc : r1E, b2 = fb == 2 ? yM : fb == 1 ? sonuc : r2E; wire [31:0] yE;
  wire [3:0] islem; wire Zero;
  alu_denetim AD (ALUOpE, bE[14:12], bE[31:25], islem);
  alu A (islem, a, ALUSrcE ? immE : b2, yE, Zero);
  wire dal = gE & BrE & Zero;
  // tehlike birimi
  wire rs2var = bD[6:0] != 7'b0000011;           // lw'nin rs2 alanı yoktur
  wire cakE = gE & RWE & rdE != 0 && (rdE == bD[19:15] || (rs2var && rdE == bD[24:20]));
  wire cakM = gM & RWM & rdM != 0 && (rdM == bD[19:15] || (rs2var && rdM == bD[24:20]));
  wire bekle = gD & (ILETIM ? cakE & MRE : cakE | cakM);
  wire dal_bekle = !TAHMIN & ((gD & Branch) | (gE & BrE));                     // tahmin yoksa getirme durur
  always @(posedge clk) if (rst) begin pc <= 0; gD <= 0; gE <= 0; gM <= 0; gW <= 0; end else begin
    // IF
    if (dal) begin pc <= pcE + immE; gD <= 0; end
    else if (!bekle) begin
      if (dal_bekle) gD <= 0; else begin pc <= pc + 4; pcD <= pc; bD <= bb[pc[31:2]]; gD <= 1; end
    end
    // DEC
    gE <= gD & ~bekle & ~dal; pcE <= pcD; bE <= bD; r1E <= rd1; r2E <= rd2; immE <= immD; rdE <= bD[11:7];
    {ALUSrcE, M2RE, RWE, MRE, MWE, BrE, ALUOpE} <= {ALUSrc, MemtoReg, RegWrite, MemRead, MemWrite, Branch, ALUOp};
    // EXE
    gM <= gE; yM <= yE; r2M <= b2; rdM <= rdE; bM <= bE; {M2RM, RWM, MRM, MWM} <= {M2RE, RWE, MRE, MWE};
    // MEM
    gW <= gM; yW <= yM; mW <= vb[yM[31:2]]; rdW <= rdM; bW <= bM; {M2RW, RWW} <= {M2RM, RWM};
    if (gM & MWM) vb[yM[31:2]] <= r2M;
  end
  assign bitti = gW && bW == `SON;
endmodule
