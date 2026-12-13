# Proyecto: Procesador RISC-V uniciclo - extensión RV32I (paso 3)
# Programa de integración: lui y auipc (formato U).
# Los resultados esperados los genera tools/rvref.py (ver README).
# Termina en 'jal x0, 0' (bucle final): el TB detecta que el PC deja de cambiar.
# Máximo 64 instrucciones (tamaño de instr_mem).
.text
    addi  x31, x0, 0x555     # x31 != 0: trampa para un SrcA que lea rs1 por error

    # ---- lui: rd = imm << 12 ----
    lui   x1, 0x12345        # 0x12345000
    lui   x2, 0xFFFFF        # 0xFFFFF000 (bit 31 = 1)
    lui   x3, 0x80000        # 0x80000000
    lui   x4, 0              # 0
    lui   x0, 0xABCDE        # x0 no se escribe
    lui   x14, 0x000F8       # Instr[19:15] = 11111 (= x31), debe ignorarse -> 0x000F8000

    # ---- Constantes de 32 bits con lui + addi ----
    lui   x5, 0x12345
    addi  x5, x5, 0x678      # 0x12345678
    lui   x6, 0xDEADC
    addi  x6, x6, -273       # parte baja negativa: 0xDEADC000 - 0x111 = 0xDEADBEEF

    # ---- auipc: rd = PC + (imm << 12) ----
    auipc x7, 0              # PC de esta instrucción (0x2C)
    auipc x8, 1              # PC + 0x1000
    auipc x9, 0xFFFFF        # PC - 0x1000 (da la vuelta: 0xFFFFF0xx)
    auipc x10, 0x80000       # PC + 0x80000000
    auipc x15, 0x000F8       # Instr[19:15] = x31, debe ignorarse

    # Cada auipc usa su propio PC: dos seguidas difieren en 4
    auipc x11, 0
    auipc x12, 0
    sub   x13, x12, x11      # 4

    # ---- auipc comparado contra el PC esperado con una bifurcación ----
    auipc x18, 0             # PC = 0x4C
    addi  x19, x0, 0x4C
    addi  x20, x0, 0
    bne   x18, x19, fin      # si auipc falla, x20 queda en 0
    addi  x20, x0, 1

    # ---- Dirección construida con lui (memoria de 256 B: se repite) ----
fin:
    lui   x16, 0x00001       # 0x1000
    sw    x5, 0x10(x16)      # dirección 0x1010 -> palabra 4
    sw    x6, 0x14(x16)      # dirección 0x1014 -> palabra 5
    lw    x17, 0x10(x16)     # 0x12345678
    lw    x21, 0x14(x16)     # 0xDEADBEEF

    jal   x0, 0              # bucle final
