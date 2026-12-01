# Proyecto: Procesador RISC-V uniciclo - Capitulo 3, Grupo 2 (Samara)
# Responsable de verificacion: Andres Rojas Viquez
# Primera version: 30/11/2026
# Historial: 30/11/2026 | Andres Rojas Viquez | Programa integrador minimo
# Condicion inicial de memoria de datos preparada por el TB:
# Mem[240] = 0x80000000; Mem[244] = 0x7fffffff (direcciones de byte).
# Todos los registros leidos se inicializan mediante instrucciones, excepto x0.
# Sin pseudoinstrucciones. Destinos alineados a 4 bytes.
.option norvc
.text
.globl inicio
inicio:
    addi x1, x0, 1          # 0x00
    addi x2, x0, 2          # 0x04
    addi x3, x0, -1         # 0x08
    addi x4, x0, 0          # 0x0c: indicador de instrucciones omitidas
    beq  x1, x1, beq_si     # 0x10 -> 0x18, tomada
    addi x4, x4, 1          # 0x14: debe omitirse
beq_si:
    beq  x1, x2, bne_si     # 0x18 -> 0x1c, no tomada
    bne  x1, x2, bne_si     # 0x1c -> 0x24, tomada
    addi x4, x4, 2          # 0x20: debe omitirse
bne_si:
    bne  x1, x1, limites    # 0x24 -> 0x28, no tomada (destino alterno 0x34)
    bge  x3, x1, limites    # 0x28 -> 0x2c: -1 >= 1, no tomada
    bge  x1, x3, limites    # 0x2c -> 0x34: 1 >= -1, tomada
    addi x4, x4, 4          # 0x30: debe omitirse
limites:
    lw   x8, 240(x0)        # 0x34: minimo entero con signo
    lw   x9, 244(x0)        # 0x38: maximo entero con signo
    bge  x8, x9, enlace     # 0x3c -> 0x40, no tomada
    bge  x9, x8, enlace     # 0x40 -> 0x48, tomada
    addi x4, x4, 8          # 0x44: debe omitirse
enlace:
    jal  x5, preparar_bucle # 0x48 -> 0x50; x5 = 0x4c
    addi x4, x4, 16         # 0x4c: debe omitirse
preparar_bucle:
    addi x6, x0, 2          # 0x50
bucle:
    addi x6, x6, -1         # 0x54
    bne  x6, x0, bucle      # 0x58: offset -4; tomada una vez y luego no
    addi x0, x0, 123        # 0x5c: intento de escritura a x0
    jal  x0, comprobar_x0   # 0x60 -> 0x68; retorno descartado
    addi x4, x4, 32         # 0x64: debe omitirse
comprobar_x0:
    addi x10, x0, 0         # 0x68: x10 debe ser cero
    sw   x6, 224(x0)        # 0x6c: Mem[224] = 0
    .word 0xffffffff       # 0x70: no soportada; sin escrituras
    sw   x5, 228(x0)        # 0x74: Mem[228] = 0x4c
    addi x11, x0, 1         # 0x78: marcador de finalizacion
fin:
    jal  x0, fin            # 0x7c: el TB comprueba un ciclo y termina
