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
// las señales de control del datapath. Está dividida en dos partes:
//   - Decodificador de ALU: traduce funct3/funct7 a ALUControl para
//     todas las operaciones aritmético-lógicas tipo R y tipo I, e
//     indica si la combinación es válida.
//   - Decodificador principal: elige las señales del datapath según
//     el opcode.
// Soporta las 40 instrucciones de RV32I: add, sub, sll, slt, sltu,
// xor, srl, sra, or, and, addi, slti, sltiu, xori, ori, andi, slli,
// srli, srai, lb, lh, lw, lbu, lhu, sb, sh, sw, beq, bne, blt, bge,
// bltu, bgeu, jal, jalr, lui, auipc, fence, ecall, ebreak.
// Usa decodificación completa: RegWrite, MemWrite, Branch y Jump solo
// valen 1 cuando la instrucción es válida. Cualquier otra combinación
// deja todas las salidas en 0: no escribe registros ni memoria y el PC
// sigue en PC + 4.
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
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: decodificador de ALU separado; todas las operaciones
//             |                            | tipo R/I; blt, bltu, bgeu; constantes en riscv_pkg
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 3: lui y auipc; salida ALUSrcA; ImmSrc de 3 bits
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 4: jalr; salida Jalr
// 13/12/2026  | Gabriel Fernández Hidalgo  | Pasos 5 y 6: lb/lh/lbu/lhu/sb/sh, fence (NOP),
//             |                            | ecall/ebreak (salida Halt, entrada rs2)
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// op           : Opcode de la instrucción, Instr[6:0].
// funct3       : Campo funct3, Instr[14:12].
// funct7       : Campo funct7, Instr[31:25].
// rs2          : Campo rs2, Instr[24:20]. Solo se usa para distinguir
//                ecall (0) y ebreak (1) de otras instrucciones SYSTEM.
//
// SALIDAS
// ------------------------------------------------------------
// RegWrite     : 1 = escribe Result en el registro rd.
// ALUSrcA      : Primer operando de la ALU. 00 = RD1, 01 = PC (auipc),
//                10 = 0 (lui).
// ALUSrc       : Segundo operando de la ALU. 0 = RD2, 1 = ImmExt.
// MemWrite     : 1 = escribe WriteData en la memoria de datos.
// ResultSrc    : Dato que se escribe en rd. 00 = ALUResult, 01 = ReadData,
//                10 = PCPlus4 (enlace de jal y jalr).
// ImmSrc       : Formato del inmediato. 000 = I, 001 = S, 010 = B,
//                011 = J, 100 = U.
// ALUControl   : Operación de la ALU (alu_op_e en riscv_pkg).
// Branch       : 1 = bifurcación condicional. El top salta solo si
//                además BranchCond = 1.
// Jump         : 1 = salto incondicional relativo al PC (jal).
// Jalr         : 1 = salto incondicional a rs1 + imm (jalr). El top
//                toma {ALUResult[31:1], 1'b0} como siguiente PC.
// Halt         : 1 = ecall o ebreak. El PC se congela y el procesador
//                se detiene hasta el siguiente reset.
//
// El tamaño de loads y stores no pasa por aquí: data_mem recibe
// funct3 directamente.
//
// En el top: PCSrc = {Jalr, Jump | (Branch & BranchCond)}. Jalr nunca
// vale 1 junto con Jump o Branch.
// ============================================================

module control_unit
    import riscv_pkg::*;
(
    input  logic [6:0] op,
    input  logic [2:0] funct3,
    input  logic [6:0] funct7,
    input  logic [4:0] rs2,
    output logic       RegWrite,
    output logic [1:0] ALUSrcA,
    output logic       ALUSrc,
    output logic       MemWrite,
    output logic [1:0] ResultSrc,
    output logic [2:0] ImmSrc,
    output logic [3:0] ALUControl,
    output logic       Branch,
    output logic       Jump,
    output logic       Jalr,
    output logic       Halt
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================

    // --------------------------------------------------------
    // Decodificador de ALU (tipo R y tipo I aritméticas)
    // --------------------------------------------------------
    // Las dos comparten funct3; las diferencias son:
    //   - En tipo R funct7 = 0100000 selecciona sub (f3=000) o sra (f3=101).
    //   - En tipo I no existe subi: con f3=000 siempre es addi, sin mirar
    //     Instr[31:25], que ahí son parte del inmediato.
    //   - En slli/srli/srai, Instr[31:25] sí funciona como funct7
    //     (imm[11:5]) y distingue srli de srai.
    logic       is_rtype;
    logic [3:0] alu_op;
    logic       alu_valid;

    assign is_rtype = (op == OP_RTYPE);

    always_comb begin
        case (funct3)
            F3_ADD:  alu_op = (is_rtype && funct7 == F7_ALT) ? ALU_SUB : ALU_ADD;
            F3_SLL:  alu_op = ALU_SLL;
            F3_SLT:  alu_op = ALU_SLT;
            F3_SLTU: alu_op = ALU_SLTU;
            F3_XOR:  alu_op = ALU_XOR;
            F3_SR:   alu_op = (funct7 == F7_ALT) ? ALU_SRA : ALU_SRL;
            F3_OR:   alu_op = ALU_OR;
            F3_AND:  alu_op = ALU_AND;
            default: alu_op = ALU_ADD;
        endcase

        // Validez de funct7 (por ejemplo mul usa funct7 = 0000001 y no es RV32I)
        if (is_rtype)
            alu_valid = (funct7 == F7_NORMAL) ||
                        (funct7 == F7_ALT && (funct3 == F3_ADD || funct3 == F3_SR));
        else if (funct3 == F3_SLL)
            alu_valid = (funct7 == F7_NORMAL);
        else if (funct3 == F3_SR)
            alu_valid = (funct7 == F7_NORMAL) || (funct7 == F7_ALT);
        else
            alu_valid = 1'b1;  // addi, slti, sltiu, xori, ori, andi: sin funct7
    end

    // --------------------------------------------------------
    // Decodificador principal
    // --------------------------------------------------------
    always_comb begin
        // 1. Valores por defecto seguros (evita latches) y para
        // que una instrucción no soportada no escriba nada.
        RegWrite   = 1'b0;
        ALUSrcA    = SRCA_RS1;
        ALUSrc     = 1'b0;
        MemWrite   = 1'b0;
        ResultSrc  = RES_ALU;
        ImmSrc     = IMM_I;
        ALUControl = ALU_ADD;
        Branch     = 1'b0;
        Jump       = 1'b0;
        Jalr       = 1'b0;
        Halt       = 1'b0;

        // 2. Decodificación por opcode
        case (op)
            // Tipo R: rd = rs1 op rs2
            OP_RTYPE: begin
                if (alu_valid) begin
                    RegWrite   = 1'b1;
                    ALUControl = alu_op;
                end
            end

            // Tipo I aritméticas: rd = rs1 op imm
            // En los desplazamientos la ALU usa solo ImmExt[4:0] (shamt).
            OP_ITYPE: begin
                if (alu_valid) begin
                    RegWrite   = 1'b1;
                    ALUSrc     = 1'b1;
                    ImmSrc     = IMM_I;
                    ALUControl = alu_op;
                end
            end

            // Loads: dirección = rs1 + imm, rd <- ReadData (data_mem
            // selecciona y extiende según funct3). 011, 110, 111 no existen.
            OP_LOAD: begin
                if (funct3 == F3_LB  || funct3 == F3_LH || funct3 == F3_WORD ||
                    funct3 == F3_LBU || funct3 == F3_LHU) begin
                    RegWrite   = 1'b1;
                    ALUSrc     = 1'b1;
                    ImmSrc     = IMM_I;
                    ResultSrc  = RES_MEM;
                    ALUControl = ALU_ADD;
                end
            end

            // Stores: dirección = rs1 + imm, Mem <- rs2 (sb, sh, sw)
            OP_STORE: begin
                if (funct3 == F3_LB || funct3 == F3_LH || funct3 == F3_WORD) begin
                    ALUSrc     = 1'b1;
                    ImmSrc     = IMM_S;
                    MemWrite   = 1'b1;
                    ALUControl = ALU_ADD;
                end
            end

            // Bifurcaciones: la condición la evalúa branch_comp.
            // f3 = 010 y 011 están reservados.
            OP_BRANCH: begin
                if (funct3 != 3'b010 && funct3 != 3'b011) begin
                    Branch = 1'b1;
                    ImmSrc = IMM_B;
                end
            end

            // jal: rd <- PC + 4, PC <- PC + imm. No tiene funct3: esos
            // bits son parte del inmediato, por eso solo se mira el opcode.
            OP_JAL: begin
                RegWrite  = 1'b1;
                ImmSrc    = IMM_J;
                ResultSrc = RES_PC4;
                Jump      = 1'b1;
            end

            // jalr: rd <- PC + 4, PC <- (rs1 + imm) & ~1.
            // La ALU calcula rs1 + imm igual que addi; el top limpia el bit 0.
            OP_JALR: begin
                if (funct3 == F3_JALR) begin
                    RegWrite   = 1'b1;
                    ALUSrc     = 1'b1;
                    ImmSrc     = IMM_I;
                    ResultSrc  = RES_PC4;
                    ALUControl = ALU_ADD;
                    Jalr       = 1'b1;
                end
            end

            // lui: rd <- 0 + (imm << 12). La ALU suma con SrcA = 0;
            // Instr[19:15] es parte del inmediato, no rs1.
            OP_LUI: begin
                RegWrite   = 1'b1;
                ALUSrcA    = SRCA_ZERO;
                ALUSrc     = 1'b1;
                ImmSrc     = IMM_U;
                ALUControl = ALU_ADD;
            end

            // auipc: rd <- PC + (imm << 12)
            OP_AUIPC: begin
                RegWrite   = 1'b1;
                ALUSrcA    = SRCA_PC;
                ALUSrc     = 1'b1;
                ImmSrc     = IMM_U;
                ALUControl = ALU_ADD;
            end

            // fence: en un uniciclo sin cachés ni buffers de escritura todos
            // los accesos ya están ordenados, así que es un NOP válido.
            // pred/succ/fm y los campos rd/rs1 se ignoran.
            OP_FENCE: begin
            end

            // ecall / ebreak: detienen el procesador (no hay traps ni CSR).
            // Otras instrucciones SYSTEM (csrrw, mret, wfi...) no son de
            // RV32I base y quedan como NOP.
            OP_SYSTEM: begin
                if (funct3 == F3_PRIV && funct7 == F7_NORMAL &&
                    (rs2 == 5'd0 || rs2 == 5'd1))
                    Halt = 1'b1;
            end

            default: begin
                // Opcode inválido: todas las salidas en 0.
            end
        endcase
    end

endmodule
