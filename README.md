# Procesador RISC-V RV32I Uniciclo

Procesador RISC-V de 32 bits escrito en SystemVerilog que ejecuta una instrucción por ciclo de reloj. El objetivo es implementar el conjunto base **RV32I completo**, es decir, las 40 instrucciones de la green card.

Es una continuación personal del proyecto final del curso EL-3310 Diseño de Sistemas Digitales (TEC). Lo que se hizo en el curso está resumido en [Legacy](#legacy-proyecto-del-curso-el-3310).

## Estado

**40 de 40 instrucciones de RV32I: el conjunto base está completo** y pasa las pruebas oficiales [riscv-tests](https://github.com/riscv-software-src/riscv-tests) `rv32ui` (41 de 43; las otras 2 están fuera de alcance, ver [Verificación](#verificación)).

| Grupo | Instrucciones | Estado |
|---|---|---|
| Tipo R | `add sub sll slt sltu xor srl sra or and` | ✅ |
| Tipo I aritméticas | `addi slti sltiu xori ori andi slli srli srai` | ✅ |
| Bifurcaciones | `beq bne blt bge bltu bgeu` | ✅ |
| Saltos | `jal jalr` | ✅ |
| Memoria | `lb lh lw lbu lhu sb sh sw` | ✅ |
| Tipo U | `lui auipc` | ✅ |
| Sistema | `fence ecall ebreak` | ✅ |

El siguiente paso natural es la extensión **RV32M** (`mul`, `mulh`, `mulhsu`, `mulhu`, `div`, `divu`, `rem`, `remu`). Hoy la unidad de control rechaza a propósito el `funct7 = 0000001` que usan esas instrucciones.

## Arquitectura

![Datapath del procesador RV32I uniciclo](docs/datapath.svg)

Es el datapath uniciclo clásico (Harris & Harris), con algunas decisiones propias:

- **Bifurcaciones con un comparador dedicado.** `branch_comp` evalúa las seis condiciones directamente sobre rs1 y rs2. La ALU no genera banderas (no hay `Zero`), así que la condición de salto no depende de qué operación esté calculando la ALU.
- **`lui` y `auipc` pasan por la ALU.** Un mux antes de la ALU elige el primer operando (`ALUSrcA`: rs1, PC o 0), así que `lui` calcula 0 + imm y `auipc` calcula PC + imm con la misma suma de siempre. El mux de `Result` no crece y `branch_comp` sigue leyendo rs1 directamente.
- **`jalr` también usa la ALU.** La ALU calcula rs1 + imm como en un `addi`, y el siguiente PC es `{ALUResult[31:1], 1'b0}`. El mux del PC tiene 3 entradas y `PCSrc = {Jalr, Jump | (Branch & BranchCond)}`: la unidad de control nunca activa `Jalr` junto con `Jump` o `Branch`, así que no hace falta lógica de prioridad. El enlace (PC + 4) usa la misma ruta que `jal`.
- **Loads y stores de cualquier tamaño en `data_mem`.** La memoria recibe `funct3` directamente (como `branch_comp`). Al escribir arma byte enables y solo modifica los bytes de `sb`/`sh`; al leer elige el byte o halfword y extiende con signo (`lb`, `lh`) o con ceros (`lbu`, `lhu`). Los accesos deben estar alineados: un acceso desalineado no está soportado.
- **`fence` es un NOP** válido: en un uniciclo sin cachés ni buffers de escritura los accesos ya están ordenados.
- **`ecall` y `ebreak` detienen el procesador.** Activan `Halt`, que congela el PC hasta el siguiente reset. No hay traps ni CSR (eso es Zicsr / modo privilegiado, fuera de RV32I base). Para distinguirlas de otras instrucciones SYSTEM, la unidad de control también recibe `rs2`.
- **Control en dos partes.** Un decodificador principal por opcode y un decodificador de ALU que comparten las instrucciones tipo R y tipo I. En tipo I, `Instr[31:25]` solo se interpreta como funct7 en `slli`, `srli` y `srai`; en el resto es inmediato, así que un `addi` nunca se confunde con `sub`.
- **Constantes en un paquete.** Opcodes, funct3/funct7 y los códigos internos (`ALUControl`, `ALUSrcA`, `ImmSrc`, `ResultSrc`, `PCSrc`) están definidos una sola vez en `src/pkg/riscv_pkg.sv`.
- **Decodificación completa.** Una instrucción inválida o fuera de RV32I (por ejemplo de RV64, RV32M o Zicsr) no escribe registros ni memoria, y el PC avanza a PC + 4.
- **Memorias.** La memoria de instrucciones y la de datos están separadas. El tamaño es un parámetro (`IMEM_WORDS`, `DMEM_WORDS`); por defecto son 64 palabras indexadas con `A[7:2]`, así que las direcciones se repiten cada 256 bytes. Las pruebas oficiales usan 4096 palabras (16 KB) cada una.
- **Reset.** Es síncrono y activo en alto, y solo reinicia el PC a `0x00000000`. El banco de registros no tiene reset; `x0` siempre lee cero.

## Estructura

```text
src/
├── pkg/riscv_pkg.sv        Constantes compartidas (se compila primero)
├── riscv_single_cycle.sv   Top del procesador
├── control_unit.sv         Decodificador principal + decodificador de ALU
├── alu.sv                  10 operaciones de RV32I
├── branch_comp.sv          Condición de las 6 bifurcaciones
├── imm_gen.sv              Inmediatos I, S, B, J, U
├── register_file.sv        32 x 32 bits, x0 = 0
├── program_counter.sv      PC con reset síncrono y Halt
├── instr_mem.sv            Memoria de instrucciones
├── data_mem.sv             Memoria de datos (byte, halfword, palabra)
└── mux.sv, mux3to1.sv
testbench/
├── rv32i_tb.sv             Integración: ejecuta un programa y compara contra el modelo
├── riscv_tests_tb.sv       Ejecuta una prueba oficial rv32ui
├── *_tb.sv                 Pruebas unitarias por módulo
└── riscv_single_cycle_tb.sv, capitulo3_tb.sv   Integración del curso (regresión)
programs/
├── rv32i_*.s               Programas de prueba de la extensión
├── riscv-tests/            Imágenes compiladas de las pruebas oficiales rv32ui
└── program.s, capitulo3.s  Programas del curso
tools/
├── rvasm.py                Ensamblador RV32I
├── rvref.py                Modelo de referencia (ISS) RV32I
├── regresion.sh            Corre toda la verificación
├── riscv-tests/            Entorno, linker script y build.sh de las pruebas oficiales
└── datapath_svg.py         Genera docs/datapath.svg
docs/
├── datapath.svg            Diagrama del datapath actual
└── informe/, ...           Informe y documentación del curso
```

## Verificación

Cada programa de prueba se ejecuta dos veces: en el RTL y en un modelo de referencia escrito en Python. Al final se comparan los dos estados.

```text
programs/rv32i_x.s ──rvasm.py──▶ rv32i_x.hex ──rvref.py──▶ rv32i_x_regs.hex, rv32i_x_mem.hex
                                      │                              │
                                      └────────▶ rv32i_tb.sv ◀───────┘
                              (x1..x31 y las 64 palabras de memoria deben coincidir)
```

- **`tools/rvasm.py`**: ensambla las 40 instrucciones de RV32I, con etiquetas y `.word`, sin pseudoinstrucciones. Reensambla los programas del curso y da archivos idénticos a los que generó GNU Binutils.
- **`tools/rvref.py`**: modelo de RV32I completo, con la misma organización de memoria que el RTL. Termina en un salto a sí mismo, en `ecall` o en `ebreak`.
- **Pruebas unitarias**: `alu_tb` compara casos de límite y 2000 vectores aleatorios contra un modelo propio; `control_unit_tb` revisa las señales de control de cada instrucción y de las combinaciones inválidas.

### Pruebas oficiales riscv-tests (rv32ui)

Son las pruebas de la ISA escritas por los autores de RISC-V: una por instrucción, con casos de borde y de dependencias entre instrucciones. Son la referencia independiente del modelo propio.

- Se compilan con GCC (xPack `riscv-none-elf-gcc` 15.2.0) mediante `tools/riscv-tests/build.sh`, usando un entorno propio (`tools/riscv-tests/env/`) en lugar del oficial: el procesador no tiene CSR ni `tohost`, así que el código arranca en `0x0`, los datos van en `0x2000` y el resultado queda en `gp` al ejecutar `ecall` (Halt). Las macros de las pruebas se usan sin cambios.
- Las imágenes compiladas están en `programs/riscv-tests/`, así que la regresión no necesita el toolchain.
- Resultado: **41 de 43 pasan**. Las dos restantes son fallos esperados (XFAIL):
  - `fence_i`: prueba Zifencei (código que se modifica a sí mismo), que no es parte de RV32I y no aplica a memorias separadas.
  - `ma_data`: accesos desalineados, que este procesador no soporta.

Resultados actuales (Icarus Verilog 12):

| Testbench | Resultado |
|---|---|
| `alu_tb` | 2026/2026 |
| `branch_comp_tb` | 28/28 |
| `control_unit_tb` | 70/70 |
| `rv32i_tb` con `rv32i_alu_branch` | 95/95 |
| `rv32i_tb` con `rv32i_lui_auipc` | 95/95 |
| `rv32i_tb` con `rv32i_jalr` | 95/95 |
| `rv32i_tb` con `rv32i_load_store` | 95/95 |
| `rv32i_tb` con `rv32i_system` | 95/95 |
| `imm_gen_tb` (18 casos), `register_file_tb`, `mux_tb`, `mux3to1_tb` | PASS |
| `riscv_single_cycle_tb`, `capitulo3_tb` (curso) | PASS |
| riscv-tests `rv32ui` | 41 PASS, 2 XFAIL |

## Cómo correrlo

Requisitos: [Icarus Verilog 12](https://bleyer.org/icarus/) (en Windows: `winget install Icarus.Verilog`), Python 3 y un shell POSIX (Git Bash sirve).

Desde la raíz del repositorio:

```sh
sh tools/regresion.sh
```

El script regenera los `.hex` y los resultados esperados de cada `programs/rv32i_*.s`, compila y ejecuta todos los testbenches (incluidas las 43 pruebas `rv32ui`), y deja los logs en `build/`.

Para recompilar las pruebas oficiales (solo hace falta si cambia el entorno o la versión de riscv-tests) se necesita un toolchain de GCC para RISC-V en el `PATH`, por ejemplo el de [xPack](https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack/releases):

```sh
sh tools/riscv-tests/build.sh      # o RISCV_PREFIX=riscv64-unknown-elf- sh tools/riscv-tests/build.sh
```

Para correr un solo testbench:

```sh
mkdir -p build && cp programs/*.hex build/
iverilog -Wall -g2012 -s alu_tb -o build/alu_tb.vvp src/pkg/riscv_pkg.sv src/*.sv testbench/alu_tb.sv
(cd build && vvp alu_tb.vvp)
```

### Agregar un programa de prueba

1. Crear `programs/rv32i_<nombre>.s`, con un máximo de 64 instrucciones y sin pseudoinstrucciones.
2. Terminarlo con `ebreak` (o `ecall`), o con un salto a sí mismo como `fin: jal x0, fin`. En los dos casos el PC deja de cambiar y el testbench detecta ahí el final.
3. Correr `sh tools/regresion.sh`. El programa se ensambla, se ejecuta en el modelo y se compara contra el RTL automáticamente.

## Legacy: proyecto del curso EL-3310

La base del procesador se construyó en el curso Diseño de Sistemas Digitales (TEC), en tres capítulos, por el **Equipo Sámara (Grupo 2)**. La versión que se entregó está en la rama `main`, commit `91d528b`.

| Capítulo | Aporte |
|---|---|
| 1. Los cimientos | ALU (`add`, `sub`, `and`, `or`), banco de registros, generador de inmediatos y MUX. |
| 2. El datapath cobra vida | PC, memorias, unidad de control e integración: `add`, `sub`, `and`, `or`, `addi`, `lw`, `sw`. |
| 3. Nuestro procesador | Bifurcaciones y saltos: `beq`, `jal`, y `bne`, `bge` del Grupo 2. Se agregan `branch_comp`, `mux3to1` y los inmediatos B y J. |

| Integrante | Rol |
|---|---|
| Ricardo García Aragón | Team Lead |
| Luis Montoya Madrigal | Hardware Developer 1 |
| Gabriel Fernández Hidalgo | Hardware Developer 2 |
| Andrés Rojas Viquez | Verification Engineer |
| Franco Jesús Plano | Documentation & Configuration Engineer |

El informe técnico, el diagrama del datapath y la matriz de pruebas de esa versión están en [docs/](docs/) ([informe.pdf](docs/informe/informe.pdf)). Las simulaciones de EDA Playground de la entrega final ([integración del Capítulo 3](https://www.edaplayground.com/x/jVRY)) corresponden a la versión del curso, no a esta extensión.
