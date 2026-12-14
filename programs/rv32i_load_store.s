# Proyecto: Procesador RISC-V uniciclo - extensión RV32I (paso 5)
# Programa de integración: lb, lh, lbu, lhu, sb, sh (además de lw/sw).
# Solo usa accesos alineados (los desalineados no están soportados).
# Los resultados esperados los genera tools/rvref.py (ver README).
# Termina en 'ebreak' (paso 6): el procesador se detiene y el TB compara.
# Máximo 64 instrucciones (tamaño de instr_mem).
.text
    addi  x2, x0, 0x80       # base de datos: 0x80
    lui   x1, 0x12345
    addi  x1, x1, 0x678      # x1 = 0x12345678

    # ---- sb en los 4 bytes de una palabra vacía (0x84) ----
    addi  x3, x0, 0xAA
    sb    x3, 4(x2)          # byte 0
    addi  x3, x0, 0xBB
    sb    x3, 5(x2)          # byte 1
    addi  x3, x0, -1
    sb    x3, 6(x2)          # byte 2: solo se guarda el byte bajo (0xFF)
    addi  x3, x0, 0x17F
    sb    x3, 7(x2)          # byte 3: 0x7F (el bit 8 se descarta)
                             # palabra 0x84 = 0x7FFFBBAA

    # ---- sb/sh sobre una palabra existente: no tocan los demás bytes ----
    sw    x1, 0(x2)          # 0x80 = 0x12345678
    addi  x4, x0, 0xEE
    sb    x4, 1(x2)          # 0x80 = 0x1234EE78
    sw    x1, 12(x2)         # 0x8C = 0x12345678
    lui   x5, 0xFEDCB
    addi  x5, x5, 0x7A9      # x5 = 0xFEDCB7A9
    sh    x5, 14(x2)         # mitad alta: 0x8C = 0xB7A95678
    sh    x5, 8(x2)          # mitad baja de una palabra vacía: 0x88 = 0x0000B7A9

    # ---- Loads de byte: signo y ceros ----
    lb    x6, 4(x2)          # 0xAA -> 0xFFFFFFAA
    lbu   x7, 4(x2)          # 0xAA -> 0x000000AA
    lb    x8, 5(x2)          # 0xBB -> 0xFFFFFFBB
    lb    x9, 6(x2)          # 0xFF -> -1
    lbu   x10, 6(x2)         # 0xFF -> 255
    lb    x11, 7(x2)         # 0x7F -> 127 (positivo)

    # ---- Loads de halfword ----
    lh    x12, 4(x2)         # 0xBBAA -> 0xFFFFBBAA
    lhu   x13, 4(x2)         # 0xBBAA -> 0x0000BBAA
    lh    x14, 6(x2)         # 0x7FFF -> 0x00007FFF (positivo)
    lhu   x15, 6(x2)         # 0x7FFF
    lh    x16, 14(x2)        # 0xB7A9 -> 0xFFFFB7A9
    lw    x17, 4(x2)         # 0x7FFFBBAA

    # ---- Offset negativo, rd == rs1 y rd = x0 ----
    addi  x18, x2, 8
    lbu   x19, -3(x18)       # 0x85 -> 0xBB
    addi  x20, x2, 1         # x20 = 0x81
    lbu   x20, 0(x20)        # rd == rs1: lee 0x81 -> 0xEE
    lb    x0, 4(x2)          # x0 no se escribe

    # ---- sb/sh con dirección calculada y lectura de vuelta ----
    addi  x21, x2, 0x20      # 0xA0
    sh    x8, 2(x21)         # 0xA0 = 0xFFBB0000
    sb    x7, 0(x21)         # 0xA0 = 0xFFBB00AA
    lw    x22, 0(x21)
    lhu   x23, 2(x21)        # 0xFFBB

    ebreak                   # fin (Halt)
    addi  x31, x0, 0x7AD     # no debe ejecutarse
