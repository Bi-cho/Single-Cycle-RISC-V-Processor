# Proyecto: Procesador RISC-V uniciclo - extensión RV32I (pasos 1 y 2)
# Programa de integración: operaciones tipo R/I completas y las 6 bifurcaciones.
# Los resultados esperados los genera tools/rvref.py (ver README).
# Termina en 'jal x0, 0' (bucle final): el TB detecta que el PC deja de cambiar.
# Máximo 64 instrucciones (tamaño de instr_mem).
.text
    # ---- Operandos ----
    addi x1, x0, -1          # x1 = 0xFFFFFFFF (-1)
    addi x2, x0, 1           # x2 = 1
    addi x3, x0, 0x7ff       # x3 = 2047
    slli x4, x2, 31          # x4 = 0x80000000 (mínimo con signo)
    srli x5, x1, 1           # x5 = 0x7FFFFFFF (máximo con signo)

    # ---- Tipo R nuevas ----
    xor  x6, x3, x1          # x6 = ~2047 = 0xFFFFF800
    sll  x7, x3, x2          # x7 = 4094
    srl  x8, x4, x3          # shamt = 2047 & 31 = 31 -> x8 = 1
    sra  x9, x4, x3          # x9 = 0xFFFFFFFF
    slt  x10, x1, x2         # -1 < 1 con signo  -> 1
    sltu x11, x1, x2         # 0xFFFFFFFF < 1 sin signo -> 0
    slt  x12, x5, x4         # máx < mín -> 0
    sltu x13, x0, x3         # 0 < 2047 -> 1 (snez)

    # ---- Tipo I nuevas ----
    slti  x14, x1, 0         # -1 < 0 -> 1
    sltiu x15, x2, -1        # 1 < 0xFFFFFFFF -> 1 (el inmediato se extiende con signo)
    xori  x16, x3, -1        # not 2047 = 0xFFFFF800
    ori   x17, x4, 0x123     # 0x80000123
    andi  x18, x1, 0x0f0     # 0x000000F0
    srai  x19, x4, 4         # 0xF8000000
    srli  x20, x4, 4         # 0x08000000
    addi  x21, x3, 1024      # trampa addi/sub: imm[11:5] = 0100000 -> 3071 (no resta)

    # ---- Guardar algunos resultados en memoria ----
    sw   x6, 0(x0)
    sw   x9, 4(x0)
    sw   x19, 8(x0)

    # ---- Bifurcaciones: x22 cuenta las tomadas; x23 marca errores ----
    addi x22, x0, 0
    addi x23, x0, 0
    blt  x1, x2, t1          # -1 < 1: tomada
    addi x23, x23, 1         # no debe ejecutarse
t1: blt  x2, x1, mal         # 1 < -1: no tomada
    addi x22, x22, 1
    bltu x2, x1, t2          # 1 < 0xFFFFFFFF: tomada
    addi x23, x23, 2
t2: bltu x1, x2, mal         # no tomada
    addi x22, x22, 1
    bgeu x1, x2, t3          # tomada
    addi x23, x23, 4
t3: bgeu x2, x1, mal         # no tomada
    bgeu x2, x2, t4          # iguales: tomada
    addi x23, x23, 8
t4: blt  x2, x2, mal         # iguales: no tomada
    bltu x4, x5, mal         # 0x80000000 < 0x7FFFFFFF sin signo: no tomada
    blt  x4, x5, t5          # con signo sí: tomada
    addi x23, x23, 16
t5: addi x22, x22, 1

    # ---- Bucle con bltu: suma 0+1+2+3+4 ----
    addi x24, x0, 0          # i
    addi x25, x0, 5          # límite
    addi x26, x0, 0          # suma
loop:
    add  x26, x26, x24
    addi x24, x24, 1
    bltu x24, x25, loop
    sw   x26, 12(x0)         # Mem[12] = 10
    sw   x22, 16(x0)         # Mem[16] = 3
    jal  x0, fin
mal:
    addi x23, x23, 64        # solo llega aquí si una bifurcación falló
fin:
    jal  x0, fin
