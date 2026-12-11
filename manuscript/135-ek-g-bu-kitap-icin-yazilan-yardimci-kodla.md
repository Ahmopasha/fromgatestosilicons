# Ek G — Bu Kitap İçin Yazılan Yardımcı Kodlar

Kitaptaki bütün Verilog ve assembly kodu, aksi belirtilmedikçe
`mbaykenar/computer-architecture` deposundan alınmıştır. Bu ek,
**depoda ya da derste karşılığı olmayan**, yalnızca doğrulamayı
mümkün kılmak için bu kitap için yazılmış kodları toplar. Bunlar
dersin bir parçası değildir; okurun doğrulamayı kendi ortamında
tekrarlayabilmesi için verilmiştir.

## A.1 `fp_addsub_model.v` — Xilinx FP IP'si için yerine-koyma modeli

Deponun `week6/fpu.v` dosyası, Vivado IP Catalog'un ürettiği
`fp_addsub` bloğuna bağımlıdır. O blok depoda bulunmadığı için
`fpu.v` olduğu gibi derlenmez (bkz. Bölüm 56.5). Aşağıdaki modül,
gerçek IP'nin yerine geçerek AXI-Stream el sıkışmasını ve IEEE-754
single precision toplama/çıkarma işlemini taklit eder ve deponun
kendi testbench'inin (`week6/tb_fpu.v`) çalıştırılmasına imkân verir.

Çalıştırma:

```bash
iverilog -g2005 -o fpu.out week6/fpu.v week6/tb_fpu.v fp_addsub_model.v
./fpu.out
```

**Sınırları.** Bu model gerçek Xilinx IP'si değildir. Boru hattı
derinliği, yuvarlama modu ve özel değer (NaN / Inf / subnormal)
davranışı birebir modellenmemiştir. Doğruladığı şey `fpu.v`'nin çevre
mantığıdır — yükleme kalıbı, `valid` darbeleri ve `ready` ile
senkronizasyon — IP'nin kendi iç davranışı değil.

```verilog
// -----------------------------------------------------------------------
// fp_addsub_model.v
//
// BU DOSYA XILINX IP CEKIRDEGI DEGILDIR.
// Depodaki fpu.v, Vivado IP Catalog'dan uretilen "fp_addsub" bloguna
// bagimlidir ve o blok depoda bulunmadigi icin fpu.v tek basina
// derlenmez. Bu dosya, KITAP ICIN yazilmis davranissal bir yerine-koyma
// (behavioral stand-in) modelidir: AXI-Stream el sikismasini ve IEEE-754
// single precision toplama/cikarma islemini taklit eder.
//
// Amac, fpu.v'nin cevresindeki mantigi (yukleme, valid uretimi, ready
// bekleme) calistirilabilir hale getirmektir. Gercek IP'nin boru hatti
// derinligi, yuvarlama modu ve ozel deger (NaN/Inf) davranisi burada
// birebir modellenmemistir.
// -----------------------------------------------------------------------
`timescale 1ns/1ps

module fp_addsub
#(parameter LATENCY = 4)          // gercek IP'de yapilandirilabilir
(
input         aclk,
input         s_axis_a_tvalid,
output        s_axis_a_tready,
input  [31:0] s_axis_a_tdata,
input         s_axis_b_tvalid,
output        s_axis_b_tready,
input  [31:0] s_axis_b_tdata,
input         s_axis_operation_tvalid,
output        s_axis_operation_tready,
input  [7:0]  s_axis_operation_tdata,
output        m_axis_result_tvalid,
output [31:0] m_axis_result_tdata
);

  assign s_axis_a_tready         = 1'b1;
  assign s_axis_b_tready         = 1'b1;
  assign s_axis_operation_tready = 1'b1;

  // ---- IEEE-754 single precision <-> real donusumu -------------------
  function real f2r(input [31:0] w);
    integer  s, e, i;
    real     m;
    begin
      s = w[31];
      e = w[30:23];
      m = 0.0;
      for (i = 0; i < 23; i = i + 1)
        if (w[i]) m = m + 2.0 ** (i - 23);
      if (e == 0) begin                       // subnormal
        f2r = m * (2.0 ** (-126));
      end else begin
        f2r = (1.0 + m) * (2.0 ** (e - 127));
      end
      if (s) f2r = -f2r;
    end
  endfunction

  function [31:0] r2f(input real v);
    integer  s, e, i;
    real     m, av;
    reg [22:0] frac;
      reg [7:0]  ebits;
      reg        sbit;
    begin
      if (v == 0.0) begin
        r2f = 32'h0000_0000;
      end else begin
        s  = (v < 0.0);
        av = s ? -v : v;
        e  = 0;
        while (av >= 2.0) begin av = av / 2.0; e = e + 1; end
        while (av <  1.0) begin av = av * 2.0; e = e - 1; end
        m = av - 1.0;                          // 0 <= m < 1
        frac = 0;
        for (i = 22; i >= 0; i = i - 1) begin
          m = m * 2.0;
          if (m >= 1.0) begin frac[i] = 1'b1; m = m - 1.0; end
        end
        ebits = e + 127;
        sbit  = (s != 0);
        r2f = {sbit, ebits, frac};
      end
    end
  endfunction

  // ---- boru hatti ----------------------------------------------------
  reg [31:0] pipe_data [0:LATENCY-1];
  reg        pipe_vld  [0:LATENCY-1];
  integer    k;
  real       ra, rb, rr;
  reg        fire;

  initial begin
    for (k = 0; k < LATENCY; k = k + 1) begin
      pipe_data[k] = 32'h0;
      pipe_vld[k]  = 1'b0;
    end
  end

  always @(posedge aclk) begin
    fire = (s_axis_a_tvalid===1'b1) & (s_axis_b_tvalid===1'b1) & (s_axis_operation_tvalid===1'b1);
    ra   = f2r(s_axis_a_tdata);
    rb   = f2r(s_axis_b_tdata);
    rr   = (s_axis_operation_tdata == 8'd0) ? (ra + rb) : (ra - rb);

    for (k = LATENCY-1; k > 0; k = k - 1) begin
      pipe_data[k] <= pipe_data[k-1];
      pipe_vld[k]  <= pipe_vld[k-1];
    end
    pipe_data[0] <= r2f(rr);
    pipe_vld[0]  <= fire;
  end

  assign m_axis_result_tvalid = pipe_vld[LATENCY-1];
  assign m_axis_result_tdata  = pipe_data[LATENCY-1];

endmodule
```

## A.2 `rv32i.py` — RV32I yorumlayıcısı

Depodaki `assembly/` klasöründeki programlar RARS, Ripes ya da Venus
gibi bir simülatörde çalıştırılmak üzere yazılmıştır (bkz. Bölüm 48.1).
Bu kitabın doğrulama ortamında grafik arayüzlü bir simülatör
bulunmadığı için, programların yazmaç ve bellek etkilerini adım adım
izleyebilmek üzere küçük bir RV32I yorumlayıcısı yazıldı. Kitapta
gösterilen bütün yazmaç dökümlerinin kaynağı budur; sonuçlar ayrıca
elle de doğrulanmıştır.

Kullanımı, GNU araç zinciriyle birlikte:

```bash
riscv64-unknown-elf-as -march=rv32i -mabi=ilp32 -o prog.o prog.asm
riscv64-unknown-elf-objcopy -O binary --only-section=.text prog.o prog.bin
python3 rv32i.py prog.bin                      # son yazmaç durumu
python3 rv32i.py prog.bin --trace               # adım adım
python3 rv32i.py prog.bin --mem 0x120:4         # bellek dökümü
```

**Sınırları.** Yalnızca RV32I temel buyruk kümesini kapsar; `M`, `C`
ve diğer uzantılar yoktur. `ecall` gerçek bir sistem çağrısı yapmaz,
programı durdurur. CSR buyrukları desteklenmez. Bellek düz bir dizi
olarak modellenmiştir; sayfalama, hizalama denetimi ve kesme
mekanizması yoktur.

```python
#!/usr/bin/env python3
"""Minimal RV32I interpreter for verifying the course's RISC-V assembly examples.

Usage: rv32i.py program.bin [--trace] [--max N] [--mem addr:count]
Reads a flat little-endian binary of the .text section, starts at PC=0.
"""
import sys, struct

ABI = ["zero","ra","sp","gp","tp","t0","t1","t2","s0","s1","a0","a1","a2","a3",
       "a4","a5","a6","a7","s2","s3","s4","s5","s6","s7","s8","s9","s10","s11",
       "t3","t4","t5","t6"]

M32 = 0xFFFFFFFF

def sx(v, bits):
    m = 1 << (bits - 1)
    return (v ^ m) - m

class CPU:
    def __init__(self, code, memsize=1 << 25):
        self.x = [0] * 32
        self.pc = 0
        self.mem = bytearray(memsize)
        self.mem[0:len(code)] = code
        self.codelen = len(code)
        self.halted = False
        self.ecall = False

    def ld(self, a, n):
        return int.from_bytes(self.mem[a:a + n], "little")

    def st(self, a, n, v):
        self.mem[a:a + n] = (v & ((1 << (8 * n)) - 1)).to_bytes(n, "little")

    def step(self):
        pc = self.pc
        if pc + 4 > len(self.mem):
            self.halted = True
            return None
        ins = self.ld(pc, 4)
        op = ins & 0x7F
        rd = (ins >> 7) & 0x1F
        f3 = (ins >> 12) & 7
        rs1 = (ins >> 15) & 0x1F
        rs2 = (ins >> 20) & 0x1F
        f7 = (ins >> 25) & 0x7F
        a = self.x[rs1]
        b = self.x[rs2]
        nxt = pc + 4
        w = None      # (reg, value)

        if op == 0x33:                                   # R-type
            sh = b & 31
            if   f3 == 0: w = (rd, (a - b) if f7 == 0x20 else (a + b))
            elif f3 == 1: w = (rd, a << sh)
            elif f3 == 2: w = (rd, 1 if sx(a, 32) < sx(b, 32) else 0)
            elif f3 == 3: w = (rd, 1 if a < b else 0)
            elif f3 == 4: w = (rd, a ^ b)
            elif f3 == 5: w = (rd, (sx(a, 32) >> sh) if f7 == 0x20 else (a >> sh))
            elif f3 == 6: w = (rd, a | b)
            elif f3 == 7: w = (rd, a & b)
        elif op == 0x13:                                 # I-type ALU
            imm = sx(ins >> 20, 12)
            sh = (ins >> 20) & 31
            if   f3 == 0: w = (rd, a + imm)
            elif f3 == 1: w = (rd, a << sh)
            elif f3 == 2: w = (rd, 1 if sx(a, 32) < imm else 0)
            elif f3 == 3: w = (rd, 1 if a < (imm & M32) else 0)
            elif f3 == 4: w = (rd, a ^ imm)
            elif f3 == 5: w = (rd, (sx(a, 32) >> sh) if f7 == 0x20 else (a >> sh))
            elif f3 == 6: w = (rd, a | imm)
            elif f3 == 7: w = (rd, a & imm)
        elif op == 0x03:                                 # loads
            adr = (a + sx(ins >> 20, 12)) & M32
            if   f3 == 0: w = (rd, sx(self.ld(adr, 1), 8))
            elif f3 == 1: w = (rd, sx(self.ld(adr, 2), 16))
            elif f3 == 2: w = (rd, self.ld(adr, 4))
            elif f3 == 4: w = (rd, self.ld(adr, 1))
            elif f3 == 5: w = (rd, self.ld(adr, 2))
        elif op == 0x23:                                 # stores
            imm = sx((f7 << 5) | rd, 12)
            adr = (a + imm) & M32
            self.st(adr, {0: 1, 1: 2, 2: 4}[f3], b)
        elif op == 0x63:                                 # branches
            imm = sx((((ins >> 31) & 1) << 12) | (((ins >> 7) & 1) << 11) |
                     (((ins >> 25) & 0x3F) << 5) | (((ins >> 8) & 0xF) << 1), 13)
            sa, sb = sx(a, 32), sx(b, 32)
            take = {0: sa == sb, 1: sa != sb, 4: sa < sb,
                    5: sa >= sb, 6: a < b, 7: a >= b}[f3]
            if take:
                nxt = (pc + imm) & M32
        elif op == 0x6F:                                 # jal
            imm = sx((((ins >> 31) & 1) << 20) | (((ins >> 12) & 0xFF) << 12) |
                     (((ins >> 20) & 1) << 11) | (((ins >> 21) & 0x3FF) << 1), 21)
            w = (rd, pc + 4)
            nxt = (pc + imm) & M32
        elif op == 0x67:                                 # jalr
            t = (a + sx(ins >> 20, 12)) & ~1 & M32
            w = (rd, pc + 4)
            nxt = t
        elif op == 0x37:                                 # lui
            w = (rd, ins & 0xFFFFF000)
        elif op == 0x17:                                 # auipc
            w = (rd, pc + (ins & 0xFFFFF000))
        elif op == 0x73:                                 # ecall / ebreak
            self.ecall = True
            self.halted = True
            return ("ecall", pc, ins)
        else:
            self.halted = True
            return ("illegal", pc, ins)

        if w and w[0] != 0:
            self.x[w[0]] = w[1] & M32
        self.pc = nxt
        if nxt >= self.codelen:
            self.halted = True
        return ("ok", pc, ins)


def dump(cpu, regs=None):
    names = regs or [i for i in range(32) if cpu.x[i] != 0]
    parts = []
    for i in names:
        v = cpu.x[i]
        parts.append(f"{ABI[i]}(x{i})={sx(v,32)}")
    return "  ".join(parts)


if __name__ == "__main__":
    path = sys.argv[1]
    trace = "--trace" in sys.argv
    maxn = 10000
    for i, a in enumerate(sys.argv):
        if a == "--max":
            maxn = int(sys.argv[i + 1])
    code = open(path, "rb").read()
    cpu = CPU(code)
    n = 0
    while not cpu.halted and n < maxn:
        r = cpu.step()
        n += 1
        if trace and r:
            print(f"  pc={r[1]:04x} ins={r[2]:08x}  {dump(cpu)}")
    print(f"[{n} instruction executed, pc={cpu.pc:#06x}, ecall={cpu.ecall}]")
    print("registers:", dump(cpu))
    for i, a in enumerate(sys.argv):
        if a == "--mem":
            base, cnt = sys.argv[i + 1].split(":")
            base, cnt = int(base, 0), int(cnt)
            for k in range(cnt):
                adr = base + 4 * k
                print(f"  mem[{adr:#05x}] = {sx(cpu.ld(adr,4),32)}")
```
