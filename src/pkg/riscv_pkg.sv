// ============================================================
// Proyecto: Procesador RISC-V Uniciclo (extensión RV32I)
//
// Paquete: riscv_pkg
//
// Descripción:
// Constantes compartidas por el datapath y la unidad de control:
// opcodes, valores de funct3/funct7 y los códigos internos de
// ALUControl, ImmSrc y ResultSrc. Definirlas en un solo lugar evita
// que alu.sv, imm_gen.sv y control_unit.sv se desincronicen.
//
// Debe compilarse antes que el resto de src/ (ver README).
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 10/12/2026  | Gabriel Fernández Hidalgo  | Primera versión (ALU RV32I completa)
// ============================================================

package riscv_pkg;

    // --------------------------------------------------------
    // Opcodes (Instr[6:0])
    // --------------------------------------------------------
    localparam logic [6:0] OP_RTYPE  = 7'b0110011; // add, sub, sll, slt, sltu, xor, srl, sra, or, and
    localparam logic [6:0] OP_ITYPE  = 7'b0010011; // addi, slti, sltiu, xori, ori, andi, slli, srli, srai
    localparam logic [6:0] OP_LOAD   = 7'b0000011; // lb, lh, lw, lbu, lhu
    localparam logic [6:0] OP_STORE  = 7'b0100011; // sb, sh, sw
    localparam logic [6:0] OP_BRANCH = 7'b1100011; // beq, bne, blt, bge, bltu, bgeu
    localparam logic [6:0] OP_JAL    = 7'b1101111; // jal
    localparam logic [6:0] OP_JALR   = 7'b1100111; // jalr
    localparam logic [6:0] OP_LUI    = 7'b0110111; // lui
    localparam logic [6:0] OP_AUIPC  = 7'b0010111; // auipc
    localparam logic [6:0] OP_FENCE  = 7'b0001111; // fence
    localparam logic [6:0] OP_SYSTEM = 7'b1110011; // ecall, ebreak

    // --------------------------------------------------------
    // funct3 de operaciones aritmético-lógicas (tipo R e I)
    // --------------------------------------------------------
    localparam logic [2:0] F3_ADD  = 3'b000; // add, sub, addi
    localparam logic [2:0] F3_SLL  = 3'b001; // sll, slli
    localparam logic [2:0] F3_SLT  = 3'b010; // slt, slti
    localparam logic [2:0] F3_SLTU = 3'b011; // sltu, sltiu
    localparam logic [2:0] F3_XOR  = 3'b100; // xor, xori
    localparam logic [2:0] F3_SR   = 3'b101; // srl, sra, srli, srai
    localparam logic [2:0] F3_OR   = 3'b110; // or, ori
    localparam logic [2:0] F3_AND  = 3'b111; // and, andi

    // funct3 de bifurcaciones (010 y 011 están reservados)
    localparam logic [2:0] F3_BEQ  = 3'b000;
    localparam logic [2:0] F3_BNE  = 3'b001;
    localparam logic [2:0] F3_BLT  = 3'b100;
    localparam logic [2:0] F3_BGE  = 3'b101;
    localparam logic [2:0] F3_BLTU = 3'b110;
    localparam logic [2:0] F3_BGEU = 3'b111;

    // funct3 de accesos a memoria
    localparam logic [2:0] F3_WORD = 3'b010; // lw, sw

    // --------------------------------------------------------
    // funct7
    // --------------------------------------------------------
    localparam logic [6:0] F7_NORMAL = 7'b0000000;
    localparam logic [6:0] F7_ALT    = 7'b0100000; // sub, sra, srai (bit 30 = 1)

    // --------------------------------------------------------
    // ALUControl
    // Los 4 primeros conservan los códigos del Cap. 1.
    // --------------------------------------------------------
    typedef enum logic [3:0] {
        ALU_ADD  = 4'b0000,
        ALU_SUB  = 4'b0001,
        ALU_AND  = 4'b0010,
        ALU_OR   = 4'b0011,
        ALU_XOR  = 4'b0100,
        ALU_SLL  = 4'b0101,
        ALU_SRL  = 4'b0110,
        ALU_SRA  = 4'b0111,
        ALU_SLT  = 4'b1000,
        ALU_SLTU = 4'b1001
    } alu_op_e;

    // --------------------------------------------------------
    // ImmSrc: formato del inmediato
    // --------------------------------------------------------
    typedef enum logic [1:0] {
        IMM_I = 2'b00,
        IMM_S = 2'b01,
        IMM_B = 2'b10,
        IMM_J = 2'b11
    } imm_src_e;

    // --------------------------------------------------------
    // ResultSrc: dato que se escribe en rd
    // --------------------------------------------------------
    typedef enum logic [1:0] {
        RES_ALU = 2'b00, // ALUResult
        RES_MEM = 2'b01, // ReadData
        RES_PC4 = 2'b10  // PCPlus4 (jal)
    } result_src_e;

endpackage
