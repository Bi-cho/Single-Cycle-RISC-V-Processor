/* Linker script de riscv-tests para el procesador uniciclo RV32I.
 *
 * El procesador tiene memorias separadas (Harvard):
 *   - instrucciones: el código va desde 0x0000 (donde arranca el PC);
 *   - datos: desde 0x2000. Las pruebas llegan a sus datos con 'la'
 *     (auipc + addi), así que basta con que las direcciones coincidan
 *     con las que el testbench usa al cargar cada memoria.
 * riscv_tests_tb instancia memorias de 4096 palabras (16 KB), indexadas
 * con A[13:2]: la dirección 0x2000 es la palabra 0x800 de data_mem.
 */
OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
  IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 8K
  DMEM (rw) : ORIGIN = 0x00002000, LENGTH = 8K
}

SECTIONS
{
  .text : { *(.text.init) *(.text) *(.text.*) } > IMEM
  .data : { *(.data) *(.data.*) *(.sdata) *(.sdata.*) *(.rodata) *(.rodata.*) } > DMEM
  .bss  : { *(.bss) *(.bss.*) *(.sbss) *(.sbss.*) } > DMEM
}
