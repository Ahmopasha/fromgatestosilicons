# fence.i'den hemen sonraki buyruk değiştirilir ve ilk yürütülüşünde yeni hâli beklenir.
# Resmî fence_i sınaması değişen buyruğa bir jalr ile gider; bu durumu denemez.
#include "riscv_test.h"
RVTEST_RV32U
RVTEST_CODE_BEGIN
  li gp, 2
  la a0, hedef; la a1, yeni; lw a2, 0(a1)
  .align 4                        # sw, fence.i ve hedef aynı önbellek bloğunda
  sw a2, 0(a0)
  fence.i
hedef: addi t0, x0, 1             # "addi t0, x0, 77" olmuş olmalı
  li t1, 77; bne t0, t1, kaldi
  li gp, 1; ecall
kaldi: li gp, 5; ecall
yeni: addi t0, x0, 77
RVTEST_CODE_END
