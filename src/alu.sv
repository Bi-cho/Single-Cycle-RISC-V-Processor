// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Módulo: ALU
//
// Descripción:
// Implementa las operaciones aritméticas y lógicas requeridas
// por el procesador RISC-V.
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
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: xor, sll, srl, sra, slt, sltu; códigos en riscv_pkg;
//             |                            | se elimina Zero (las bifurcaciones usan branch_comp)
//
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// A            : Operando de 32 bits (rs1, PC o 0).
// B            : Operando de 32 bits (rs2 o inmediato).
// ALUControl   : Código de operación (alu_op_e en riscv_pkg).
//
// SALIDAS
// ------------------------------------------------------------
// Result       : Resultado de la operación.
//
// Nota: los desplazamientos usan solo B[4:0] (shamt), como exige
// RV32I. slt/sltu devuelven 1 o 0.
// ============================================================

module alu
    import riscv_pkg::*;
(
    input  logic [31:0] A,
    input  logic [31:0] B,
    input  logic [3:0]  ALUControl,
    output logic [31:0] Result
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================
    always_comb begin
        case (ALUControl)
            ALU_ADD:  Result = A + B;
            ALU_SUB:  Result = A - B;
            ALU_AND:  Result = A & B;
            ALU_OR:   Result = A | B;
            ALU_XOR:  Result = A ^ B;
            ALU_SLL:  Result = A << B[4:0];
            ALU_SRL:  Result = A >> B[4:0];
            ALU_SRA:  Result = $signed(A) >>> B[4:0];
            ALU_SLT:  Result = {31'b0, $signed(A) < $signed(B)};
            ALU_SLTU: Result = {31'b0, A < B};
            default:  Result = 32'b0;   // códigos no definidos, evita latches
        endcase
    end

endmodule
