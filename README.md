# Procesador RISC-V Uniciclo

## Diseño de Sistemas Digitales

### Capítulo 1 - Los cimientos

Módulos fundamentales verificados: ALU, Register File, Immediate Generator y MUX.

### Capítulo 2 - El datapath cobra vida

Integración de los módulos del Cap. 1 con PC, memorias, unidad de control y top para ejecutar `add`, `sub`, `and`, `or`, `addi`, `lw` y `sw` (una instrucción por ciclo). `PCNext = PC + 4` siempre.

## Grupo

Nombre de grupo: Equipo Sámara

## Integrantes y roles

- Team Lead: Ricardo García Aragón
- Hardware Developer 1: Luis Montoya Madrigal
- Hardware Developer 2: Gabriel Fernández Hidalgo
- Verification Engineer: Andrés Rojas Viquez
- Documentation & Configuration Engineer: Franco Jesús Plano

## Estructura

```text
Single-Cycle-RISC-V-Processor/
├── src/
│   ├── alu.sv
│   ├── control_unit.sv
│   ├── data_mem.sv
│   ├── imm_gen.sv
│   ├── instr_mem.sv
│   ├── mux.sv
│   ├── program_counter.sv
│   ├── register_file.sv
│   └── riscv_single_cycle.sv
├── testbench/
│   ├── alu_tb.sv
│   ├── control_unit_tb.sv
│   ├── imm_gen_tb.sv
│   ├── mux_tb.sv
│   ├── register_file_tb.sv
│   └── riscv_single_cycle_tb.sv
├── programs/
│   ├── program.s
│   └── program.hex
├── docs/
│   └── matriz_pruebas.md
└── README.md
```

## Módulos del Capítulo 2

- Program Counter (`program_counter`): registro de 32 bits con reset síncrono activo en alto.
- Instruction Memory (`instr_mem`): 64 palabras, lectura combinacional `mem[A[7:2]]`, carga con `$readmemh`.
- Data Memory (`data_mem`): 64 palabras, lectura combinacional y escritura síncrona con `WE`.
- Control Unit (`control_unit`): decodificación completa de las 7 instrucciones. Instrucciones no soportadas dejan `RegWrite=0` y `MemWrite=0`.
- Top (`riscv_single_cycle`): integra todo el datapath. Puertos solo `clk` y `reset`.

## Ambiente de trabajo

Simulación oficial: EDA Playground con Icarus Verilog 12 (`-Wall -g2012`).

## Características del diseño

- El reset se activa con un 1 y reinicia el PC en el flanco positivo del reloj.
- Las memorias usan los bits `A[7:2]` para seleccionar la palabra que se lee o se escribe.
- El banco de registros no tiene reset; `x0` siempre lee cero.

## Estado de los módulos

| Módulo | Implementación | Verificación | Estado |
|---|---|---|---|
| ALU | Implementada | 4/4 PASS | Verificado |
| Register File | Implementado | 3/3 PASS | Verificado |
| Immediate Generator | Implementado | 4/4 PASS | Verificado |
| MUX | Implementado | 2/2 PASS | Verificado |
| Control Unit | Implementada | 15/15 PASS | Verificado |
| Program Counter | Implementado | Integración PASS | Verificado |
| Instruction Memory | Implementado | Integración PASS | Verificado |
| Data Memory | Implementado | Integración PASS | Verificado |
| Top (`riscv_single_cycle`) | Implementado | INT-01 a INT-09 PASS | Verificado |

## Verificación

- Cap. 1: 13/13 PASS (ALU, RF, imm_gen, MUX).
- Control Unit: 15/15 PASS en EDA Playground.
- Integración Cap. 2: programa propio de 8 instrucciones. Resultados: x1=12, x2=-5, x3=7, x4=17, x5=8, x6=-1, x7=8, Mem[56]=8.
- Todos los casos de integración (INT-01 a INT-09) obtuvieron PASS en EDA Playground.

Se revisaron los campos de los formatos R, I y S para obtener el código hexadecimal de cada instrucción. Luego se ejecutaron el programa en ensamblador y su versión binaria en Ripes 2.2.6, con el procesador uniciclo RV32I sin extensiones. En ambos casos se obtuvieron los mismos valores en los registros y la memoria.

## Enlaces de EDA Playground

| Módulo | Enlace |
|---|---|
| ALU | [Abrir](https://edaplayground.com/x/N9xm) |
| Register File | [Abrir](https://edaplayground.com/x/YxXV) |
| Immediate Generator | [Abrir](https://edaplayground.com/x/wYfw) |
| MUX | [Abrir](https://edaplayground.com/x/i8md) |
| Control Unit | [Abrir](https://edaplayground.com/x/TUw6) |
| Integración Capítulo 2 | [Abrir](https://edaplayground.com/x/wYH8) |
| **Integración Capítulo 3** | [Abrir](https://www.edaplayground.com/x/jVRY) |

## Cómo ejecutar la simulación en EDA Playground

1. Se seleccionan SystemVerilog e Icarus Verilog 12, con las opciones `-Wall -g2012`.
2. Se agregan al diseño todos los archivos de `src/`, incluido `riscv_single_cycle.sv`.
3. Se agrega `testbench/riscv_single_cycle_tb.sv` como archivo de pruebas.
4. Se crea un archivo llamado `program.hex` en la raíz del Playground y se copia el contenido de `programs/program.hex`.
5. Se pulsa Run. La simulación comprueba el reset, el avance del PC y los resultados de las siete instrucciones, mediante los casos INT-01 a INT-09.

## Verificación del Capítulo 3 — Grupo 2

Responsable: Andrés Rojas Viquez. Ejecución local: 01/12/2026 (Costa Rica),
Icarus Verilog 12.0, `-Wall -g2012`. Base del código: `77e9713`.
Las secciones anteriores conservan la documentación de los capítulos 1 y 2.

Archivos de esta verificación:

- `programs/capitulo3.s` y `programs/capitulo3.hex`: programa integrador de
  32 instrucciones/palabras, con `addi`, `lw`, `sw`, `beq`, `bne`, `bge` y `jal`.
- `testbench/capitulo3_tb.sv`: PC antes/después de cada paso, resultados,
  ausencia de escrituras en bifurcaciones y casos relevantes, x0 y reset.
- `docs/matriz_pruebas.md`: condiciones, esperados, obtenidos y estado.
- `docs/resultados_capitulo3.txt`: salida real de las simulaciones y advertencias
  de compilación de la integración nueva.

El TB prepara `DMEM[60]=80000000` y `DMEM[61]=7fffffff` (direcciones de byte
240 y 244) para comparar los extremos con signo. El programa carga estos valores
con `lw`; inicializa mediante instrucciones todos los registros que utiliza.
El bucle decrementa x6 de 2 a 0 usando `bne` con desplazamiento -4.
El resultado esperado final es x4=0 (instrucciones omitidas), x5=76 (retorno de
`jal`), x6=0, x8=80000000, x9=7fffffff, x10=0, x11=1,
DMEM[56]=0 y DMEM[57]=76. El marcador x11=1 y PC=124 identifican el final;
se comprueba un ciclo de `jal x0, 0` y se termina. Hay un límite de 100 ciclos.
La regresión de `add`, `sub`, `and`, `or`, `addi`, `lw` y `sw` se conserva en
`riscv_single_cycle_tb.sv`, con el programa anterior sin cambios.

### Ejecución local

Desde la raíz del repositorio, con Icarus Verilog instalado:

```sh
mkdir -p /tmp/samara-c3
cp programs/program.hex programs/capitulo3.hex /tmp/samara-c3/
iverilog -Wall -g2012 -s capitulo3_tb -o /tmp/samara-c3/capitulo3.vvp src/*.sv testbench/capitulo3_tb.sv
(cd /tmp/samara-c3 && vvp capitulo3.vvp)
```

Para repetir las pruebas unitarias y la regresión:

```sh
for tb in alu register_file imm_gen mux control_unit branch_comp mux3to1 riscv_single_cycle; do
    iverilog -Wall -g2012 -s "${tb}_tb" -o "/tmp/samara-c3/${tb}.vvp" src/*.sv "testbench/${tb}_tb.sv" || break
    (cd /tmp/samara-c3 && vvp "${tb}.vvp")
done
```

El TB nuevo reporta cada comprobación, resume PASS/FAIL y devuelve error con
`$fatal` si falla alguna o se excede el límite. En los TB anteriores se debe
revisar PASS/FAIL en la salida, pues terminan con `$finish` aunque fallen casos.
El aviso de `$readmemh(program.hex)` por tener solo ocho palabras proviene de
la precarga del módulo existente; el TB limpia y carga su programa antes de
desactivar reset.

### Codificación del programa

Se usó GNU Binutils para RISC-V 2.35.2, sin desarrollar un ensamblador:

```sh
riscv64-linux-gnu-as -march=rv32i -mabi=ilp32 programs/capitulo3.s -o /tmp/capitulo3.o
riscv64-linux-gnu-ld -m elf32lriscv --no-relax -e inicio -Ttext=0 /tmp/capitulo3.o -o /tmp/capitulo3.elf
riscv64-linux-gnu-objdump -d -M no-aliases /tmp/capitulo3.elf
riscv64-linux-gnu-objcopy -O binary -j .text /tmp/capitulo3.elf /tmp/capitulo3.bin
```

Se revisó el desensamblado contra las instrucciones, registros y direcciones
comentadas en `capitulo3.s`. Se convirtió cada grupo de cuatro bytes little-endian
del binario en una palabra hexadecimal para `$readmemh`, y se comprobó la igualdad
de las 32 palabras. Los desplazamientos son en bytes desde el PC actual.
En B: imm[12|10:5|4:1|11] ocupa Instr[31|30:25|11:8|7];
en J: imm[20|10:1|11|19:12] ocupa Instr[31|30:21|20|19:12].
El bit 0 es implícito y el signo se extiende desde Instr[31].
Ejemplos: `00108463` en PC=16 es `beq x1,x1,+8` hacia 24;
`fe031ee3` en PC=88 es `bne x6,x0,-4` hacia 84;
`008002ef` en PC=72 es `jal x5,+8` hacia 80, con retorno 76.
ImmSrc: I=00, S=01, B=10, J=11; ResultSrc=10 debe seleccionar PC+4 para `jal`.

### Resultado y EDA Playground

| Prueba | Resultado local |
|---|---|
| ALU / Register File / MUX 2:1 | 4/4, 3/3 y 2/2 PASS |
| Immediate Generator | 14/14 PASS |
| Control Unit | 26/26 PASS |
| Branch Comparator | 13/13 PASS |
| MUX 3:1 | 8/8 PASS |
| Integración anterior (regresión) | INT-01 a INT-09: 9/9 PASS |
| Integración Capítulo 3 | 82 comprobaciones: 82 PASS, 0 FAIL; salida de proceso 0 |

El datapath integrado del commit `77e9713` supera todas las comprobaciones:
bifurcaciones tomadas/no tomadas, signos y límites, jal y su retorno, omisiones,
bucle finito, x0, reset y ausencia de escrituras indebidas. La simulación finaliza
en 296 ns, antes del límite de 100 ciclos. No se modificaron módulos de `src/`
ni testbenches para obtener estos resultados.

La integración final está guardada en [EDA Playground](https://www.edaplayground.com/x/jVRY).
El 01/12/2026 se ejecutó con Icarus Verilog 12.0 y opciones
`-Wall -g2012 -s capitulo3_tb`: **82 PASS, 0 FAIL**, finalización en 296 ns.
Se volvió a ejecutar la copia guardada y se obtuvo el mismo resultado.
El Playground es público para quien tenga el enlace. Para reproducirlo, abrirlo
y pulsar Run con una sesión de EDA Playground iniciada.

`design.sv` reúne sin cambios los módulos de `src/`; `testbench.sv` contiene
el mismo `capitulo3_tb.sv`, junto con `program.hex` y `capitulo3.hex` como archivos
auxiliares. La salida de EDA está al final de `docs/resultados_capitulo3.txt`.
Las pruebas unitarias y la regresión de esta actualización se ejecutaron localmente;
el enlace del Capítulo 2 se conserva como referencia anterior.

