// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales (EL-3310)
// Grupo: Sámara
//
// Módulo: Branch Comparator (branch_comp)
//
// Descripción:
// Comparador combinacional para instrucciones de bifurcación
// condicional (beq, bne y bge con signo). Evalúa los operandos
// A y B según funct3 y genera la señal BranchCond.
//
// Autor / Desarrollador 1:
// Nombre: Luis Montoya Madrigal
// Fecha de primera versión: 27/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 27/11/2026  | Luis Montoya Madrigal      | Cap. 3: Primera versión
//
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// A          : Primer operando de 32 bits (SrcA / rs1).
// B          : Segundo operando de 32 bits (WriteData / rs2).
// funct3     : Campo Instr[14:12] que indica el tipo de salto.
//
// SALIDAS
// ------------------------------------------------------------
// BranchCond : 1 si se cumple la condición de salto, 0 si no.
// ============================================================

module branch_comp (
    input  logic [31:0] A,
    input  logic [31:0] B,
    input  logic [2:0]  funct3,
    output logic        BranchCond
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================
    always_comb begin
        case (funct3)
            3'b000:  BranchCond = (A == B);                   // beq
            3'b001:  BranchCond = (A != B);                   // bne
            3'b101:  BranchCond = ($signed(A) >= $signed(B)); // bge (con signo)
            default: BranchCond = 1'b0;                       // No soportadas
        endcase
    end

endmodule