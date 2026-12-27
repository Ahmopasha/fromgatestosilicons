// riscv-tests için en küçük ortam: CSR ve ayrıcalık düzeyi yok. Sonuç gp'de (x3) bırakılır, ecall işlemciyi durdurur.
#ifndef _ORTAM_H
#define _ORTAM_H
#define RVTEST_RV32U
#define RVTEST_RV64U
#define TESTNUM gp
#define RVTEST_CODE_BEGIN .section .text.init; .globl _start; _start: li gp, 0;
#define RVTEST_CODE_END
#define RVTEST_PASS li gp, 1; ecall
#define RVTEST_FAIL 1: beqz gp, 1b; sll gp, gp, 1; or gp, gp, 1; ecall
#define EXTRA_DATA
#define RVTEST_DATA_BEGIN EXTRA_DATA .align 4; .global begin_signature; begin_signature:
#define RVTEST_DATA_END .align 4; .global end_signature; end_signature:
#endif
