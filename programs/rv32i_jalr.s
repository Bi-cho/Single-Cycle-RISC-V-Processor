# Proyecto: Procesador RISC-V uniciclo - extensión RV32I (paso 4)
# Programa de integración: jalr (PC <- (rs1 + imm) & ~1, rd <- PC + 4).
# Los resultados esperados los genera tools/rvref.py (ver README).
# Las instrucciones marcadas "saltada" escriben x11 = 0x7AD: si x11 termina
# distinto de 0, algún jalr cayó en la dirección equivocada.
# Termina en 'jal x0, 0' (bucle final): el TB detecta que el PC deja de cambiar.
# Máximo 64 instrucciones (tamaño de instr_mem).
.text
    addi  x31, x0, 0x555     # 0x00  x31 != 0 (registro de relleno)

    # ---- 1. Llamada y retorno: jal + jalr x0, 0(ra) ----
    jal   x1, func           # 0x04  x1 = 0x08
    addi  x10, x10, 1        # 0x08  al volver: x10 = 41 + 1 = 42

    # ---- 2. Salto calculado (auipc + jalr), offset positivo, con enlace ----
    auipc x5, 0              # 0x0C
    jalr  x6, 12(x5)         # 0x10  -> 0x18, x6 = 0x14
    addi  x11, x0, 0x7AD     # 0x14  saltada
    addi  x12, x0, 1         # 0x18

    # ---- 3. Destino impar: el bit 0 se limpia ----
    auipc x5, 0              # 0x1C
    jalr  x0, 13(x5)         # 0x20  0x1C + 13 = 0x29 -> 0x28; x0 no se escribe
    addi  x11, x0, 0x7AD     # 0x24  saltada
    addi  x13, x0, 1         # 0x28

    # ---- 4. rd == rs1: el destino usa el valor viejo de x7 ----
    auipc x7, 0              # 0x2C
    addi  x7, x7, 16         # 0x30  x7 = 0x3C
    jalr  x7, 0(x7)          # 0x34  -> 0x3C, x7 = 0x38
    addi  x11, x0, 0x7AD     # 0x38  saltada
    addi  x14, x0, 1         # 0x3C

    # ---- 5. Offset negativo: bucle cerrado con jalr hacia atrás ----
    addi  x15, x0, 3         # 0x40  contador
bucle:
    addi  x15, x15, -1       # 0x44
    addi  x16, x16, 2        # 0x48  x16 = 6 al salir
    auipc x17, 0             # 0x4C  x17 = 0x4C
    beq   x15, x0, salida    # 0x50
    jalr  x18, -8(x17)       # 0x54  -> 0x44 (bucle), x18 = 0x58
salida:

    # ---- 6. Offset mínimo (-2048) sobre una base alta ----
    addi  x19, x0, 0x7FF     # 0x58
    addi  x19, x19, 0x69     # 0x5C  x19 = 0x868
    jalr  x20, -2048(x19)    # 0x60  0x868 - 0x800 = 0x68, x20 = 0x64
    addi  x11, x0, 0x7AD     # 0x64  saltada
    addi  x21, x0, 1         # 0x68

    jal   x0, 0              # 0x6C  bucle final

    # ---- Subrutina del caso 1 ----
func:
    addi  x10, x0, 41        # 0x70
    jalr  x0, 0(x1)          # 0x74  ret
