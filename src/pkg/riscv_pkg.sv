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
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 3: IMM_U (ImmSrc de 3 bits) y srca_e
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 4: F3_JALR y pc_src_e
// 13/12/2026  | Gabriel Fernández Hidalgo  | Pasos 5 y 6: funct3 de loads/stores, fence y sistema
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
    localparam logic [2:0] F3_LB   = 3'b000; // lb, sb
    localparam logic [2:0] F3_LH   = 3'b001; // lh, sh
    localparam logic [2:0] F3_WORD = 3'b010; // lw, sw
    localparam logic [2:0] F3_LBU  = 3'b100; // lbu
    localparam logic [2:0] F3_LHU  = 3'b101; // lhu

    // funct3 de fence y de ecall/ebreak
    localparam logic [2:0] F3_FENCE = 3'b000;
    localparam logic [2:0] F3_PRIV  = 3'b000; // ecall, ebreak (SYSTEM sin CSR)

    // funct3 de jalr (el único valor válido)
    localparam logic [2:0] F3_JALR = 3'b000;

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
    typedef enum logic [2:0] {
        IMM_I = 3'b000,
        IMM_S = 3'b001,
        IMM_B = 3'b010,
        IMM_J = 3'b011,
        IMM_U = 3'b100   // lui, auipc
    } imm_src_e;

    // --------------------------------------------------------
    // ALUSrcA: primer operando de la ALU
    // --------------------------------------------------------
    typedef enum logic [1:0] {
        SRCA_RS1  = 2'b00, // RD1 (caso normal)
        SRCA_PC   = 2'b01, // PC   (auipc: PC + imm)
        SRCA_ZERO = 2'b10  // 0    (lui:   0 + imm)
    } srca_e;

    // --------------------------------------------------------
    // ResultSrc: dato que se escribe en rd
    // --------------------------------------------------------
    typedef enum logic [1:0] {
        RES_ALU = 2'b00, // ALUResult
        RES_MEM = 2'b01, // ReadData
        RES_PC4 = 2'b10  // PCPlus4 (jal)
    } result_src_e;

    // --------------------------------------------------------
    // PCSrc: siguiente PC (lo calcula el top)
    // --------------------------------------------------------
    typedef enum logic [1:0] {
        PC_PLUS4  = 2'b00, // PC + 4
        PC_TARGET = 2'b01, // PC + ImmExt (bifurcación tomada, jal)
        PC_JALR   = 2'b10  // (rs1 + imm) & ~1 = {ALUResult[31:1], 1'b0}
    } pc_src_e;

endpackage
