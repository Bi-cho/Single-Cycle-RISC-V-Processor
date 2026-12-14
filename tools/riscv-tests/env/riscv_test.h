// Entorno mínimo de riscv-tests para el procesador uniciclo RV32I.
//
// Reemplaza a env/p/riscv_test.h del repositorio oficial. Ese entorno
// configura CSR (mtvec, mstatus, ...) y reporta el resultado escribiendo
// en 'tohost'; este procesador no tiene CSR ni traps, así que:
//   - el código arranca directamente en _start (dirección 0x0);
//   - el resultado queda en TESTNUM (gp = x3) y el programa termina con
//     ecall, que activa Halt y congela el PC:
//       gp == 1            -> todas las pruebas pasaron
//       gp == (n << 1) | 1 -> falló la prueba número n
//
// Las macros de las pruebas (isa/macros/scalar/test_macros.h) se usan
// sin cambios.

#ifndef _ENV_RV32I_SINGLE_CYCLE_H
#define _ENV_RV32I_SINGLE_CYCLE_H

#define RVTEST_RV64U .macro init; .endm
#define RVTEST_RV32U .macro init; .endm

#define TESTNUM gp

#define RVTEST_CODE_BEGIN                                               \
        .section .text.init;                                            \
        .align  6;                                                      \
        .globl _start;                                                  \
_start:                                                                 \
        li TESTNUM, 0;                                                  \
        init;

#define RVTEST_CODE_END                                                 \
        unimp

#define RVTEST_PASS                                                     \
        fence;                                                          \
        li TESTNUM, 1;                                                  \
        li a7, 93;                                                      \
        li a0, 0;                                                       \
        ecall

#define RVTEST_FAIL                                                     \
        fence;                                                          \
1:      beqz TESTNUM, 1b;                                               \
        sll TESTNUM, TESTNUM, 1;                                        \
        or TESTNUM, TESTNUM, 1;                                         \
        li a7, 93;                                                      \
        addi a0, TESTNUM, 0;                                            \
        ecall

#define EXTRA_DATA

#define RVTEST_DATA_BEGIN                                               \
        EXTRA_DATA                                                      \
        .align 4; .global begin_signature; begin_signature:

#define RVTEST_DATA_END .align 4; .global end_signature; end_signature:

#endif
