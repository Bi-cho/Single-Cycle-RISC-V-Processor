// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Módulo: Control Unit (descripcion creada con apoyo de IA, 
// para seguir el formato de los modulos proporcionados en el capitulo 1)
//
// Descripción:
// Decodifica la instrucción actual (op, funct3 y funct7) y genera
// las señales de control del datapath para las once instrucciones
// soportadas: add, sub, and, or, addi, lw, sw (Cap. 2) y beq, bne,
// bge, jal (Cap. 3, Grupo 2).
// Usa decodificación completa: RegWrite, MemWrite, Branch y Jump solo
// valen 1 cuando op + funct3 (+ funct7 en tipo R) coinciden exactamente
// con una instrucción soportada. Cualquier otra combinación (por ejemplo
// blt, bltu, bgeu o jalr) deja todas las salidas en 0, así no se
// escriben registros ni memoria y el PC sigue en PC + 4.
//
// Autor / Developer:
// Nombre: Gabriel Fernández Hidalgo
// Fecha de primera versión: 09/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 09/11/2026  | Gabriel Fernández Hidalgo  | Primera versión (esqueleto)
// 11/11/2026  | Gabriel Fernández Hidalgo  | Decodificación Tipo R: add, sub, and, or
// 11/11/2026  | Gabriel Fernández Hidalgo  | Decodificación completa, se agregan casos addi, lw y sw
// 27/11/2026  | Gabriel Fernández Hidalgo  | Cap. 3: beq, bne, bge y jal; salidas Branch y Jump; ResultSrc de 2 bits; ImmSrc B y J
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// op           : Opcode de la instrucción, Instr[6:0].
// funct3       : Campo funct3, Instr[14:12].
// funct7       : Campo funct7, Instr[31:25].
//
// SALIDAS
// ------------------------------------------------------------
// RegWrite     : 1 = escribe Result en el registro rd.
// ALUSrc       : Segundo operando de la ALU. 0 = RD2, 1 = ImmExt.
// MemWrite     : 1 = escribe WriteData en la memoria de datos.
// ResultSrc    : Dato que se escribe en rd. 00 = ALUResult, 01 = ReadData,
//                10 = PCPlus4 (retorno de jal).
// ImmSrc       : Formato del inmediato. 00 = I, 01 = S, 10 = B, 11 = J.
// ALUControl   : Operación de la ALU (códigos del Cap. 1).
// Branch       : 1 = bifurcación condicional (beq, bne, bge). El top
//                salta solo si además BranchCond = 1.
// Jump         : 1 = salto incondicional (jal).
//
// En el top: PCSrc = Jump | (Branch & BranchCond).
// ============================================================

module control_unit (
    input  logic [6:0] op,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    output logic       RegWrite,
    output logic       ALUSrc,
    output logic       MemWrite,
    output logic [1:0] ResultSrc,
    output logic [1:0] ImmSrc,
    output logic [3:0] ALUControl,
    output logic       Branch,
    output logic       Jump
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================

    // Opcodes de las instrucciones soportadas
    localparam logic [6:0] OP_RTYPE = 7'b0110011;  // add, sub, and, or
    localparam logic [6:0] OP_ITYPE = 7'b0010011;  // addi
    localparam logic [6:0] OP_LOAD  = 7'b0000011;  // lw
    localparam logic [6:0] OP_STORE = 7'b0100011;  // sw
    localparam logic [6:0] OP_BRANCH = 7'b1100011; // beq, bne, bge
    localparam logic [6:0] OP_JAL    = 7'b1101111; // jal

    // Valores de funct3
    localparam logic [2:0] F3_ADD_SUB = 3'b000;    // add, sub, addi
    localparam logic [2:0] F3_AND     = 3'b111;
    localparam logic [2:0] F3_OR      = 3'b110;
    localparam logic [2:0] F3_WORD    = 3'b010;    // lw, sw (palabra de 32 bits)
    localparam logic [2:0] F3_BEQ     = 3'b000;
    localparam logic [2:0] F3_BNE     = 3'b001;
    localparam logic [2:0] F3_BGE     = 3'b101;

    // Valores de funct7 (solo tienen sentido en tipo R)
    localparam logic [6:0] F7_NORMAL = 7'b0000000; // add, and, or
    localparam logic [6:0] F7_SUB    = 7'b0100000; // sub

    // Códigos de la ALU (deben coincidir con alu.sv)
    localparam logic [3:0] ALU_ADD = 4'b0000;
    localparam logic [3:0] ALU_SUB = 4'b0001;
    localparam logic [3:0] ALU_AND = 4'b0010;
    localparam logic [3:0] ALU_OR  = 4'b0011;

    // Formatos de inmediato (deben coincidir con imm_gen.sv)
    localparam logic [1:0] IMM_I = 2'b00;
    localparam logic [1:0] IMM_S = 2'b01;
    localparam logic [1:0] IMM_B = 2'b10;
    localparam logic [1:0] IMM_J = 2'b11;

    // Fuentes de Result 
    localparam logic [1:0] RES_ALU = 2'b00;  // ALUResult
    localparam logic [1:0] RES_MEM = 2'b01;  // ReadData
    localparam logic [1:0] RES_PC4 = 2'b10;  // PCPlus4

    always_comb begin
        // 1. Valores por defecto seguros (evita latches) y para
        // que una instrucción no soportada no escriba nada.
        RegWrite   = 1'b0;
        ALUSrc     = 1'b0;
        MemWrite   = 1'b0;
        ResultSrc  = RES_ALU;
        ImmSrc     = IMM_I;
        ALUControl = ALU_ADD;
        Branch     = 1'b0;
        Jump       = 1'b0;

        // 2. Decodificación por opcode
        case (op)
            // Tipo R: add, sub, and, or  (rd = rs1 op rs2)
            // ALUSrc 0
            // Se revisa funct7, add y sub tienen el mismo funct3, solo los distingue funct7.
            // ------------------------------------------------
            OP_RTYPE: begin
                if (funct3 == F3_ADD_SUB && funct7 == F7_NORMAL) begin
                    RegWrite   = 1'b1;          // add
                    ALUControl = ALU_ADD;
                end
                else if (funct3 == F3_ADD_SUB && funct7 == F7_SUB) begin
                    RegWrite   = 1'b1;          // sub
                    ALUControl = ALU_SUB;
                end
                else if (funct3 == F3_AND && funct7 == F7_NORMAL) begin
                    RegWrite   = 1'b1;          // and
                    ALUControl = ALU_AND;
                end
                else if (funct3 == F3_OR && funct7 == F7_NORMAL) begin
                    RegWrite   = 1'b1;          // or
                    ALUControl = ALU_OR;
                end
                else begin
                    // xor, sll, slt, mul... no soportadas:
                    // se quedan los valores por defecto (RegWrite = 0).
                end
            end
            // Tipo I addi 
            // NO se revisa funct7
            OP_ITYPE: begin
                if (funct3 == F3_ADD_SUB) begin
                    RegWrite   = 1'b1;
                    ALUSrc     = 1'b1;          // segundo operando = ImmExt
                    ImmSrc     = IMM_I;
                    ALUControl = ALU_ADD;
                end
                else begin
                    // xori, slti, ori... no soportadas.
                end
            end

            // lw 
            // La ALU suma rs1 + imm para calcular la dirección, y ResultSrc = 01
            // hace que rd reciba ReadData en vez de ALUResult.
            OP_LOAD: begin
                if (funct3 == F3_WORD) begin
                    RegWrite   = 1'b1;
                    ALUSrc     = 1'b1;
                    ImmSrc     = IMM_I;         // lw usa inmediato tipo I
                    ResultSrc  = RES_MEM;       // rd <- ReadData
                    ALUControl = ALU_ADD;
                end
                else begin
                    // lb, lh, lbu, lhu no soportadas.
                end
            end
            // sw  
            // RegWrite en 0 
            // ResultSrc no importa se deja en 00.
            OP_STORE: begin
                if (funct3 == F3_WORD) begin
                    ALUSrc     = 1'b1;
                    ImmSrc     = IMM_S;
                    MemWrite   = 1'b1;
                    ALUControl = ALU_ADD;
                end
                else begin
                    // sb, sh no soportadas: MemWrite queda en 0.
                end
            end

            // Bifurcaciones: beq, bne, bge (tipo B)
            // No escriben registros ni memoria. La condición la evalúa
            // branch_comp; aquí solo se avisa que es una bifurcación.
            // Se revisa funct3: blt (100), bltu (110), bgeu (111) 
            // ALUSrc, ResultSrc y ALUControl no importan: quedan en default.
            OP_BRANCH: begin
                if (funct3 == F3_BEQ || funct3 == F3_BNE || funct3 == F3_BGE) begin
                    Branch     = 1'b1;
                    ImmSrc     = IMM_B;
                end
                else begin
                    // blt, bltu, bgeu no soportadas.
                end
            end

            // jal (tipo J)
            // rd <- PC + 4 y PC <- PC + imm. No tiene funct3: esos bits
            // son parte del inmediato, por eso solo se mira el opcode.
            OP_JAL: begin
                RegWrite   = 1'b1;
                ImmSrc     = IMM_J;
                ResultSrc  = RES_PC4;           // rd <- PCPlus4
                Jump       = 1'b1;
            end

            default: begin
                // Opcode no soportado (incluye jalr, 1100111)
            end

        endcase
    end

endmodule
