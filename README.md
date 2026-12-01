# Procesador RISC-V Uniciclo

Proyecto final de EL-3310 Diseño de Sistemas Digitales (TEC). Procesador RISC-V de 32 bits que ejecuta una instrucción por ciclo.

- **Capítulo 1 - Los cimientos:** ALU, Register File, Immediate Generator y MUX.
- **Capítulo 2 - El datapath cobra vida:** PC, memorias, unidad de control e integración. Instrucciones `add`, `sub`, `and`, `or`, `addi`, `lw` y `sw`.
- **Capítulo 3 - Nuestro procesador:** bifurcaciones y saltos. Se agregan `beq`, `jal` y las instrucciones del Grupo 2: `bne` y `bge`.

## Grupo

Equipo Sámara — Grupo 2

| Integrante | Rol |
|---|---|
| Ricardo García Aragón | Team Lead |
| Luis Montoya Madrigal | Hardware Developer 1 |
| Gabriel Fernández Hidalgo | Hardware Developer 2 |
| Andrés Rojas Viquez | Verification Engineer |
| Franco Jesús Plano | Documentation & Configuration Engineer |

No hubo cambios de roles respecto al Capítulo 2.

## Estructura

```text
Single-Cycle-RISC-V-Processor/
├── src/
│   ├── alu.sv                  ALU (add, sub, and, or)
│   ├── branch_comp.sv          Comparador de bifurcaciones (Cap. 3)
│   ├── control_unit.sv         Unidad de control
│   ├── data_mem.sv             Memoria de datos (64 palabras)
│   ├── imm_gen.sv              Generador de inmediatos I, S, B, J
│   ├── instr_mem.sv            Memoria de instrucciones (64 palabras)
│   ├── mux.sv                  MUX 2:1
│   ├── mux3to1.sv              MUX 3:1 para Result (Cap. 3)
│   ├── program_counter.sv      PC con reset síncrono
│   ├── register_file.sv        Banco de 32 registros
│   └── riscv_single_cycle.sv   Top del procesador
├── testbench/
│   ├── alu_tb.sv, register_file_tb.sv, mux_tb.sv, imm_gen_tb.sv
│   ├── control_unit_tb.sv, branch_comp_tb.sv, mux3to1_tb.sv
│   ├── riscv_single_cycle_tb.sv   Integración Cap. 2 (regresión)
│   └── capitulo3_tb.sv            Integración Cap. 3
├── programs/
│   ├── program.s / program.hex        Programa del Cap. 2
│   └── capitulo3.s / capitulo3.hex    Programa integrador del Cap. 3
├── docs/
│   ├── informe/                   Informe técnico y diagrama del datapath (LaTeX y PDF)
│   ├── matriz_pruebas.md          Matriz de pruebas
│   └── resultados_capitulo3.txt   Salida de las simulaciones
└── README.md
```

## Instrucciones soportadas

| Tipo | Instrucciones |
|---|---|
| R | `add`, `sub`, `and`, `or` |
| I | `addi`, `lw` |
| S | `sw` |
| B | `beq`, `bne`, `bge` (con signo) |
| J | `jal` |

Las instrucciones no soportadas no escriben registros ni memoria; el PC avanza a PC + 4.

## Cambios del Capítulo 3

- `imm_gen`: nuevos inmediatos B y J. Codificación de `ImmSrc`: I=00, S=01, B=10, J=11.
- `control_unit`: nuevas salidas `Branch` y `Jump`; `ResultSrc` pasa a 2 bits (00 = ALUResult, 01 = ReadData, 10 = PC+4).
- `branch_comp` (nuevo): calcula `BranchCond` según `funct3` (`beq`: A = B, `bne`: A ≠ B, `bge`: A ≥ B con signo).
- `mux3to1` (nuevo): elige el valor que se escribe en `rd`.
- Top: sumador `PCTarget = PC + ImmExt`, MUX del siguiente PC y `PCSrc = Jump | (Branch & BranchCond)`.

El diagrama del datapath, la tabla de control completa y la justificación del diseño están en `docs/informe/informe.pdf`. El diagrama también está solo en `docs/informe/datapath.pdf`.

## Verificación

Simulador: Icarus Verilog 12, opciones `-Wall -g2012`.

| Testbench | Resultado |
|---|---|
| ALU / Register File / MUX 2:1 | 4/4, 3/3 y 2/2 PASS |
| Immediate Generator | 14/14 PASS |
| Control Unit | 26/26 PASS |
| Branch Comparator | 13/13 PASS |
| MUX 3:1 | 8/8 PASS |
| Integración Cap. 2 (regresión) | INT-01 a INT-09: 9/9 PASS |
| Integración Cap. 3 | 82/82 PASS |

El programa `programs/capitulo3.s` prueba `beq`, `bne` y `bge` tomadas y no tomadas, valores negativos y límites (0x80000000 y 0x7FFFFFFF), `jal` con su retorno y la omisión de una instrucción, un bucle con desplazamiento negativo, `x0`, el reset y la ausencia de escrituras indebidas. El testbench tiene un límite de 100 ciclos.

Las codificaciones se obtuvieron con GNU Binutils para RISC-V 2.35.2 y se revisaron a mano. El detalle está en el informe.

## Enlaces de EDA Playground

| Simulación | Enlace |
|---|---|
| **Integración Capítulo 3** | [Abrir](https://www.edaplayground.com/x/jVRY) |
| Integración Capítulo 2 | [Abrir](https://edaplayground.com/x/wYH8) |
| ALU | [Abrir](https://edaplayground.com/x/N9xm) |
| Register File | [Abrir](https://edaplayground.com/x/YxXV) |
| Immediate Generator | [Abrir](https://edaplayground.com/x/wYfw) |
| MUX | [Abrir](https://edaplayground.com/x/i8md) |
| Control Unit | [Abrir](https://edaplayground.com/x/TUw6) |

## Cómo ejecutar la simulación

### EDA Playground (Capítulo 3)

1. Abrir el enlace de la integración del Capítulo 3 e iniciar sesión.
2. Pulsar **Run**. Ya están cargados todos los módulos de `src/`, `capitulo3_tb.sv`, `program.hex` y `capitulo3.hex`.
3. Al final de la salida debe aparecer `RESUMEN C3: total=82 PASS=82 FAIL=0` y `CAPITULO 3 PASS`.

Para armarlo desde cero: SystemVerilog con Icarus Verilog 12, opciones `-Wall -g2012 -s capitulo3_tb`; poner todos los archivos de `src/` en el diseño y `testbench/capitulo3_tb.sv` como testbench; crear los archivos `program.hex` y `capitulo3.hex` con el contenido de `programs/`.

### Local

Desde la raíz del repositorio:

```sh
mkdir -p /tmp/samara-c3
cp programs/program.hex programs/capitulo3.hex /tmp/samara-c3/
iverilog -Wall -g2012 -s capitulo3_tb -o /tmp/samara-c3/capitulo3.vvp src/*.sv testbench/capitulo3_tb.sv
(cd /tmp/samara-c3 && vvp capitulo3.vvp)
```

Para otro testbench, se cambia `capitulo3_tb` por su nombre (por ejemplo, `riscv_single_cycle_tb` para la regresión del Cap. 2).

## Características del diseño

- Reset síncrono activo en alto; solo reinicia el PC a 0x00000000.
- Las memorias usan `A[7:2]` para elegir la palabra.
- El banco de registros no tiene reset; `x0` siempre lee cero y no se puede escribir.
