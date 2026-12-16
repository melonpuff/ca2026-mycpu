// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.
// Every routine below returns zeros, so every check fails until you replace it.

   .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    srli    t0, a0, 16
    andi    t0, t0, 1           # the lowest bit of the part to be kept
    lui     t1, 8
    addi    t1, t1, -1          # t1 = 0x7fff
    add     t1, t1, t0
    add     a0, a0, t1
    srli    a0, a0, 16
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    a1, a0, 11
    andi    a1, a1, 1           # the half-turn bit
    andi    a0, a0, 2047        # p, the position within the half turn
    addi    t0, x0, 1024        # Q
    bge     t0, a0, .Lfold_ret  # p <= Q: no mirror
    slli    t0, t0, 1           # 2Q
    sub     a0, t0, a0          # r = 2Q - p
.Lfold_ret:
    ret
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    addi    t0, x0, 0           # the sum
    beq     a1, x0, .Lmul_done
    bgeu    a0, a1, .Lmul_loop  # keep the smaller factor in a1
    addi    t1, a0, 0
    addi    a0, a1, 0
    addi    a1, t1, 0
.Lmul_loop:
    andi    t1, a1, 1
    beq     t1, x0, .Lmul_skip
    add     t0, t0, a0
.Lmul_skip:
    slli    a0, a0, 1
    srli    a1, a1, 1
    bne     a1, x0, .Lmul_loop
.Lmul_done:
    srli    a0, t0, 15
    ret
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    addi    sp, sp, -16
    sw      ra, 12(sp)
    sw      s0, 8(sp)
    sw      s1, 4(sp)
    slli    s0, a0, 5           # s0 = u = x / Q in Q15
    addi    a0, s0, 0
    addi    a1, s0, 0
    jal     ra, quiz_mulq15
    addi    s1, a0, 0           # s1 = u2 = (u * u) >> 15
    li      a1, 2269            # C
    jal     ra, quiz_mulq15
    li      a1, 20922           # B
    sub     a1, a1, a0          # t = B - ((C * u2) >> 15)
    addi    a0, s1, 0
    jal     ra, quiz_mulq15
    li      a1, 51421           # A
    sub     a1, a1, a0          # t = A - ((u2 * t) >> 15)
    addi    a0, s0, 0
    jal     ra, quiz_mulq15     # p = (u * t) >> 15
    lw      s1, 4(sp)
    lw      s0, 8(sp)
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_sinq, .-quiz_sinq