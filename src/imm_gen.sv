// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Módulo: Immediate Generator
//
// Descripción:
// Genera y extiende a 32 bits el valor inmediato contenido en
// una instrucción RISC-V. Soporta los formatos I y S (Cap. 1)
// los formatos B y J (Cap. 3) y el formato U (lui, auipc). En B y J el bit 0 del inmediato
// no viaja en la instrucción: siempre es 0 porque los destinos
// están alineados a 2 bytes. El signo siempre es Instr[31].
//
// Autor / Developer:
// Nombre: Gabriel Fernández Hidalgo
// Fecha de primera versión: 22/10/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 22/10/2026  | Gabriel Fernández Hidalgo  | Primera versión
// 23/10/2026  | Gabriel Fernández Hidalgo  | Implementación del default para evitar latches
// 27/11/2026  | Gabriel Fernández Hidalgo  | Cap. 3: se agregan los formatos B (10) y J (11)
// 10/12/2026  | Gabriel Fernández Hidalgo  | Códigos de formato movidos a riscv_pkg
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 3: formato U (100); ImmSrc de 3 bits
//
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// Instr        : Instrucción RISC-V de 32 bits.
// ImmSrc       : Formato del inmediato. 000 = I, 001 = S, 010 = B,
//                011 = J, 100 = U.
//
// SALIDAS
// ------------------------------------------------------------
// ImmExt       : Inmediato extendido a 32 bits.
// ============================================================

module imm_gen
    import riscv_pkg::*;
(
    input  logic [31:0] Instr,
    input  logic [2:0]  ImmSrc,
    output logic [31:0] ImmExt
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================

    // Selección del formato y extensión de signo con Instr[31]
    always_comb begin
        case (ImmSrc)
            // I type
            IMM_I:   ImmExt = {{20{Instr[31]}}, Instr[31:20]};
            // S type
            IMM_S:   ImmExt = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]};
            // B type: imm[12|10:5] = Instr[31:25], imm[4:1|11] = Instr[11:7]
            IMM_B:   ImmExt = {{20{Instr[31]}}, Instr[7], Instr[30:25], Instr[11:8], 1'b0};
            // J type: imm[20|10:1|11|19:12] = Instr[31:12]
            IMM_J:   ImmExt = {{12{Instr[31]}}, Instr[19:12], Instr[20], Instr[30:21], 1'b0};
            // U type: imm[31:12] = Instr[31:12], los 12 bits bajos en 0
            IMM_U:   ImmExt = {Instr[31:12], 12'b0};
            default: ImmExt = 32'b0;   // para evitar latches
        endcase
    end

endmodule
