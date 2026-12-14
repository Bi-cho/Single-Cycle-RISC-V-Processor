# Proyecto: Procesador RISC-V uniciclo - extensión RV32I (paso 6)
# Programa de integración: fence (NOP) y ecall (Halt).
# Los resultados esperados los genera tools/rvref.py (ver README).
# ecall detiene el procesador: el PC se queda en la dirección del ecall y
# nada de lo que sigue debe ejecutarse (si se ejecuta, x31 = 0x7AD).
# Máximo 64 instrucciones (tamaño de instr_mem).
.text
    addi  x1, x0, 1
    fence                    # fence iorw, iorw: NOP
    addi  x2, x0, 2

    # fence entre un store y un load: no cambia nada en un uniciclo
    sw    x2, 0x40(x0)
    fence
    lw    x3, 0x40(x0)

    # Otras codificaciones de fence (pred/succ distintos, fence.tso): NOP
    .word 0x0330000F         # fence rw, rw
    .word 0x8330000F         # fence.tso
    addi  x4, x0, 4

    # fence con rd y rs1 distintos de 0 (campos reservados): tampoco escribe
    .word 0x0FF0828F         # fence con rd = x5, rs1 = x1
    addi  x6, x5, 6          # x5 sigue en 0 -> x6 = 6

    # Llegar al ecall con un salto, para ver que Halt manda sobre PC+4
    jal   x7, fin
    addi  x31, x0, 0x7AD     # saltada
fin:
    ecall
    addi  x31, x0, 0x7AD     # no debe ejecutarse
    sw    x31, 0x44(x0)      # no debe ejecutarse
