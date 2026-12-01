# Matriz de pruebas - Sámara

Verificador: Andrés Rojas Viquez.
Fecha de ejecución en EDA Playground: 25/10/2026 18:27 (Costa Rica).

Los 13 casos se ejecutaron en EDA Playground con Icarus Verilog 12.0 y opciones `-Wall -g2012`, usando los mismos módulos y testbenches subidos en la versión fd8430e9a8595bef6d8233d60cf8a485584db7a1 del repositorio. Resultado: 13 PASS. También se habían obtenido 13 PASS en la simulación local con Icarus Verilog 13.0.

| ID | Módulo | Entrada / condición | Esperado | Obtenido | Estado |
|---|---|---|---|---|---|
| ALU-01 | ALU | ADD: 5 + 3 | Result=00000008; Zero=0 | Result=00000008; Zero=0 | PASS |
| ALU-02 | ALU | SUB: 3 - 5 = -2; resultado negativo | Result=fffffffe; Zero=0 | Result=fffffffe; Zero=0 | PASS |
| ALU-03 | ALU | AND: 5 AND 2 = 0; comprobar Zero=1 | Result=00000000; Zero=1 | Result=00000000; Zero=1 | PASS |
| ALU-04 | ALU | OR: 5 OR 3 = 7 | Result=00000007; Zero=0 | Result=00000007; Zero=0 | PASS |
| RF-01 | Register File | Escribir x5=25 y leer x5 | RD1=00000019 | RD1=00000019 | PASS |
| RF-02 | Register File | Escribir x6=50; leer x5 y x6 simultáneamente | RD1=00000019; RD2=00000032 | RD1=00000019; RD2=00000032 | PASS |
| RF-03 | Register File | Intentar escribir x0=100; leer x0 por ambos puertos | RD1=00000000; RD2=00000000 | RD1=00000000; RD2=00000000 | PASS |
| IMM-01 | Immediate Generator | I-type positivo; Instr=00508113; ImmSrc=00 | ImmExt=00000005 | ImmExt=00000005 | PASS |
| IMM-02 | Immediate Generator | I-type negativo; Instr=FFF08113; ImmSrc=00 | ImmExt=ffffffff | ImmExt=ffffffff | PASS |
| IMM-03 | Immediate Generator | S-type positivo; Instr=0220A2A3; ImmSrc=01 | ImmExt=00000025 | ImmExt=00000025 | PASS |
| IMM-04 | Immediate Generator | S-type negativo; Instr=FE20A823; ImmSrc=01 | ImmExt=fffffff0 | ImmExt=fffffff0 | PASS |
| MUX-01 | MUX | A=12345678; B=ABCDEF00; Select=0 | Y=12345678 | Y=12345678 | PASS |
| MUX-02 | MUX | A=12345678; B=ABCDEF00; Select=1 | Y=abcdef00 | Y=abcdef00 | PASS |

La resta de ALU-02 cubre el resultado negativo y ALU-03 cubre resultado cero y Zero=1.

Simulaciones: [ALU](https://edaplayground.com/x/N9xm), [Register File](https://edaplayground.com/x/YxXV), [Immediate Generator](https://edaplayground.com/x/wYfw), [MUX](https://edaplayground.com/x/i8md).


## Capítulo 2 - verificación de integración

El 14/11/2026 se repitieron las pruebas del Capítulo 1 y de la unidad de control con Icarus Verilog 13.0 (`-Wall -g2012`). Se obtuvieron 13/13 PASS y 15/15 PASS, respectivamente. Los resultados anteriores del Capítulo 1 se mantienen en la tabla de arriba.

El programa propio se encuentra en `programs/program.s` y `programs/program.hex` y contiene ocho instrucciones. Sus resultados esperados se comprobaron en Ripes con el procesador uniciclo RV32I. La dirección de byte 0xe0 corresponde a la posición 56 de la memoria de datos.

El 15/11/2026 se probó el procesador completo con Icarus Verilog 13.0 y las opciones `-Wall -g2012`. Se usaron los módulos y el testbench de la versión `5e34967` del repositorio. Los nueve casos obtuvieron **PASS**. Los resultados del procesador coincidieron con los esperados en Ripes.

La simulación del equipo está disponible en [EDA Playground](https://edaplayground.com/x/wYH8).

| ID | Instrucción o secuencia | Condición inicial | Esperado | Obtenido local (Icarus 13) | Estado |
|---|---|---|---|---|---|
| INT-01 | Reset | reset=1; flanco positivo | PC=00000000 | PC=00000000 | PASS |
| INT-02 | Secuencia del PC | PC=0; ejecutar ocho instrucciones | 0,4,8,12,16,20,24,28,32 | 0,4,8,12,16,20,24,28,32 | PASS |
| INT-03 | addi | x0=0; cargar 12 y -5 | x1=0000000c; x2=fffffffb | x1=0000000c; x2=fffffffb | PASS |
| INT-04 | add | x1=12; x2=-5 | x3=00000007 | x3=00000007 | PASS |
| INT-05 | sub | x1=12; x2=-5 | x4=00000011 | x4=00000011 | PASS |
| INT-06 | and | x1=0000000c; x2=fffffffb | x5=00000008 | x5=00000008 | PASS |
| INT-07 | or | x1=0000000c; x2=fffffffb | x6=ffffffff | x6=ffffffff | PASS |
| INT-08 | sw | x5=8; dirección 0xe0 | DMEM[56]=00000008 | DMEM[56]=00000008 | PASS |
| INT-09 | lw | Mem[0xe0]=8 | x7=00000008 | x7=00000008 | PASS |


## Capítulo 3 — verificación mínima, Grupo 2

Responsable: Andrés Rojas Viquez. Ejecución local: 01/12/2026 (Costa Rica).
Base: `77e9713`; Icarus Verilog 12.0, `-Wall -g2012`.
Evidencia completa: [resultados_capitulo3.txt](resultados_capitulo3.txt).
Instrucciones de reproducción y codificación: sección de Capítulo 3 del README.

### Regresión y pruebas unitarias

Se ejecutaron los testbenches existentes sin modificar módulos de `src/` ni los
TB anteriores. Los resultados de esta ejecución son:

| Tipo | ID / testbench | Condición / esperado | Obtenido | Estado |
|---|---|---|---|---|
| Regresión | ALU-01..04 / alu_tb | ADD, SUB, AND, OR, negativo y Zero según matriz anterior | 4/4 coinciden | PASS |
| Regresión | RF-01..03 / register_file_tb | Escritura, dos lecturas y x0=0 según matriz anterior | 3/3 coinciden | PASS |
| Regresión | MUX-01..02 / mux_tb | Seleccionar A y B | 2/2 coinciden | PASS |
| Regresión y nueva | IMM-01..14 / imm_gen_tb | I/S anteriores; B/J positivos, negativos y reconstrucción de campos | 14/14 coinciden | PASS |
| Regresión y nueva | CTRL-01..26 / control_unit_tb | Siete instrucciones anteriores, beq/bne/bge/jal y bloqueo de no soportadas | 26/26 coinciden | PASS |
| Nueva | BCMP-01..13 / branch_comp_tb | Igualdad/desigualdad; bge positivo, negativo, igualdad, signos opuestos y MIN/MAX; funct3 no soportados | 13/13 coinciden | PASS |
| Nueva | MUX3-01..08 / mux3to1_tb | Select 00/01/10 elige A/B/C; 11 produce cero | 8/8 coinciden | PASS |
| Regresión | INT-01..09 / riscv_single_cycle_tb | Reset, PC 0..32 y siete instrucciones del programa anterior | PC correcto; x1=12, x2=-5, x3=7, x4=17, x5=8, x6=-1, x7=8, DMEM[56]=8 | PASS |

### Integración nueva — capitulo3_tb / programs/capitulo3.s y .hex

Todos los casos siguientes son nuevos. Las condiciones iniciales de cada fila
son las previstas al seguir la traza correcta del programa; el TB verifica el
PC antes y después de cada paso. PC y valores obtenidos se muestran en hexadecimal;
las direcciones de Mem son de byte y DMEM indica el índice de palabra.
`sin escrituras=1` significa que los registros x1..x31 y las 64 palabras de
memoria conservan el estado observado antes del flanco; x0 se comprueba mediante
el TB del banco de registros y las instrucciones de lectura del programa.

**Resultado global: PASS, 82 comprobaciones, 82 PASS y 0 FAIL.**
Se ejecutó la traza completa, incluido el salto hacia atrás, el retorno de jal,
las instrucciones omitidas, x0 y ambos resets, sobre el datapath integrado.

| ID | Instrucción / secuencia | Condición inicial prevista | Condición de salto | PC esperado (antes → después) | Registros / memoria esperados | Obtenido | Estado |
|---|---|---|---|---|---|---|---|
| C3-RESET-INICIAL | Reset | reset=1; IMEM en cero | — | indeterminado → 00000000 | Sin ejecutar instrucción útil | PC=00000000 | PASS |
| C3-INI-1 | `addi x1,x0,1` | x0=0 | — | 00000000 → 00000004 | Preparación | PC=00000000 → 00000004 | PASS |
| C3-INI-2 | `addi x2,x0,2` | x0=0 | — | 00000004 → 00000008 | Preparación | PC=00000004 → 00000008 | PASS |
| C3-INI-NEG | `addi x3,x0,-1` | x0=0 | — | 00000008 → 0000000c | Preparación | PC=00000008 → 0000000c | PASS |
| C3-INI-OMISION | `addi x4,x0,0` | x0=0 | — | 0000000c → 00000010 | Preparación | PC=0000000c → 00000010 | PASS |
| C3-BEQ-T | `beq x1,x1,+8` | x1=1 | Iguales: tomada | 00000010 → 00000018 | RF y memoria sin cambios | PC=00000010 → 00000018; sin escrituras=00000001 | PASS |
| C3-BEQ-NT | `beq x1,x2,+12` | x1=1; x2=2 | Distintos: no tomada | 00000018 → 0000001c | RF y memoria sin cambios | PC=00000018 → 0000001c; sin escrituras=00000001 | PASS |
| C3-BNE-T | `bne x1,x2,+8` | x1=1; x2=2 | Distintos: tomada | 0000001c → 00000024 | RF y memoria sin cambios | PC=0000001c → 00000024; sin escrituras=00000001 | PASS |
| C3-BNE-NT | `bne x1,x1,+16` | x1=1 | Iguales: no tomada | 00000024 → 00000028 | RF y memoria sin cambios | PC=00000024 → 00000028; sin escrituras=00000001 | PASS |
| C3-BGE-NEG | `bge x3,x1,+12` | x3=-1; x1=1 | -1 >= 1: no tomada | 00000028 → 0000002c | RF y memoria sin cambios | PC=00000028 → 0000002c; sin escrituras=00000001 | PASS |
| C3-BGE-POS | `bge x1,x3,+8` | x1=1; x3=-1 | 1 >= -1: tomada | 0000002c → 00000034 | RF y memoria sin cambios | PC=0000002c → 00000034; sin escrituras=00000001 | PASS |
| C3-LW-MIN | `lw x8,240(x0)` | Mem[240]=80000000 | — | 00000034 → 00000038 | x8=80000000 | PC=00000034 → 00000038; C3-MIN=80000000 | PASS |
| C3-LW-MAX | `lw x9,244(x0)` | Mem[244]=7fffffff | — | 00000038 → 0000003c | x9=7fffffff | PC=00000038 → 0000003c; C3-MAX=7fffffff | PASS |
| C3-BGE-MIN | `bge x8,x9,+12` | x8=80000000; x9=7fffffff | MIN >= MAX: no tomada | 0000003c → 00000040 | RF y memoria sin cambios | PC=0000003c → 00000040; sin escrituras=00000001 | PASS |
| C3-BGE-MAX | `bge x9,x8,+8` | x9=7fffffff; x8=80000000 | MAX >= MIN: tomada | 00000040 → 00000048 | RF y memoria sin cambios | PC=00000040 → 00000048; sin escrituras=00000001 | PASS |
| C3-JAL | `jal x5,+8` | PC=72 | Incondicional | 00000048 → 00000050 | x5=0000004c; omitir PC=76 | PC=00000048 → 00000050; C3-JAL-RETORNO=0000004c | PASS |
| C3-BUCLE-INI | `addi x6,x0,2` | x0=0 | — | 00000050 → 00000054 | Preparar bucle | PC=00000050 → 00000054 | PASS |
| C3-BUCLE-DEC1 | `addi x6,x6,-1` | x6=2 | — | 00000054 → 00000058 | Preparar comparación con x6=1 | PC=00000054 → 00000058 | PASS |
| C3-BUCLE-T | `bne x6,x0,-4` | x6=1 | Distintos: tomada hacia atrás | 00000058 → 00000054 | RF y memoria sin cambios | PC=00000058 → 00000054; sin escrituras=00000001 | PASS |
| C3-BUCLE-DEC2 | `addi x6,x6,-1` | x6=1 | — | 00000054 → 00000058 | Preparar comparación con x6=0 | PC=00000054 → 00000058 | PASS |
| C3-BUCLE-NT | `bne x6,x0,-4` | x6=0 | Iguales: no tomada; fin del bucle | 00000058 → 0000005c | x6=0; RF y memoria sin cambios | PC=00000058 → 0000005c; sin escrituras=00000001; C3-BUCLE-RESULTADO=00000000 | PASS |
| C3-X0-ADDI | `addi x0,x0,123` | x0=0 | — | 0000005c → 00000060 | RF y memoria sin cambios; lectura posterior x0=0 | PC=0000005c → 00000060; sin escrituras=00000001 | PASS |
| C3-X0-JAL | `jal x0,+8` | x0=0 | Incondicional | 00000060 → 00000068 | RF y memoria sin cambios; omitir PC=100 | PC=00000060 → 00000068; sin escrituras=00000001 | PASS |
| C3-X0-LECTURA | `addi x10,x0,0` | Intentos de escritura a x0 previos | — | 00000068 → 0000006c | x10=0 | PC=00000068 → 0000006c; C3-X0=00000000 | PASS |
| C3-SW-BUCLE | `sw x6,224(x0)` | x6=0 | — | 0000006c → 00000070 | DMEM[56]=0 | PC=0000006c → 00000070; C3-MEM-BUCLE=00000000 | PASS |
| C3-NO-SOPORTADA | `ffffffff` | Estado anterior al opcode no soportado | Secuencial | 00000070 → 00000074 | RF y memoria sin cambios | PC=00000070 → 00000074; sin escrituras=00000001 | PASS |
| C3-SW-ENLACE | `sw x5,228(x0)` | x5=76 | — | 00000074 → 00000078 | DMEM[57]=0000004c | PC=00000074 → 00000078; C3-MEM-ENLACE=0000004c | PASS |
| C3-MARCADOR | `addi x11,x0,1` | Programa completado | — | 00000078 → 0000007c | x11=1; x4=0 (todas las omisiones) | PC=00000078 → 0000007c; C3-FINALIZACION=00000001; C3-OMISIONES=00000000 | PASS |
| C3-FIN | `jal x0,0` | Marcador x11=1; PC=124 | Incondicional; un ciclo controlado | 0000007c → 0000007c | RF y memoria sin cambios | PC=0000007c → 0000007c; sin escrituras=00000001 | PASS |
| C3-RESET-FINAL / C3-RESET-SIN-ESCRITURAS | Reset desde PC no nulo | reset=1; IMEM en cero | — | PC no nulo → 00000000 | RF y memoria sin cambios | PC=00000000; sin escrituras=00000001 | PASS |

La simulación terminó en 296 ns con código de salida 0, antes del límite de
100 ciclos. El TB ejecuta una cantidad fija de pasos y falla si no encuentra
el marcador y la traza esperados; no depende de esperar indefinidamente al programa.

El commit `77e9713` integra el comparador, Branch/Jump, el cálculo del destino,
la selección del PC y el retorno de PC+4 mediante ResultSrc de 2 bits y MUX 3:1.
La advertencia anterior por ancho de ResultSrc ya no aparece.
No se modificaron módulos ni testbenches durante esta repetición de pruebas.
Las 82 comprobaciones de integración también se ejecutaron en
[EDA Playground](https://www.edaplayground.com/x/jVRY) el 01/12/2026 con Icarus
Verilog 12.0 y `-Wall -g2012 -s capitulo3_tb`: **82 PASS, 0 FAIL**, 296 ns.
Se ejecutó nuevamente la copia guardada con el mismo resultado. Los valores
esperados y obtenidos de las 30 filas de integración coinciden en ambos entornos.
La evidencia de EDA está al final de `resultados_capitulo3.txt`; las pruebas
unitarias y de regresión de esta actualización corresponden a ejecución local.
