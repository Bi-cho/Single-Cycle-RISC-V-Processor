// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales (EL-3310)
// Grupo: Sámara
//
// Módulo: Branch Comparator (branch_comp)
//
// Descripción:
// Comparador combinacional para instrucciones de bifurcación
// condicional de RV32I: beq, bne, blt, bge (con signo) y bltu,
// bgeu (sin signo). Evalúa los operandos A y B según funct3 y
// genera la señal BranchCond. Se usa un comparador dedicado en
// lugar de banderas de la ALU: así la ALU queda libre y la
// condición no depende de qué operación esté calculando.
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
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: blt, bltu, bgeu; constantes de riscv_pkg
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

module branch_comp
    import riscv_pkg::*;
(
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
            F3_BEQ:  BranchCond = (A == B);
            F3_BNE:  BranchCond = (A != B);
            F3_BLT:  BranchCond = ($signed(A) <  $signed(B));
            F3_BGE:  BranchCond = ($signed(A) >= $signed(B));
            F3_BLTU: BranchCond = (A <  B);
            F3_BGEU: BranchCond = (A >= B);
            default: BranchCond = 1'b0;   // 010 y 011 reservados
        endcase
    end

endmodule
