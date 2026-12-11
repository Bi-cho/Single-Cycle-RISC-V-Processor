// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Testbench: Control Unit
//
// Descripción:
// Verifica la unidad de control con instrucciones reales de 32 bits.
// El TB separa cada instrucción en op, funct3 y funct7 igual que el
// top (Instr[6:0], Instr[14:12], Instr[31:25]) y compara las ocho
// salidas contra la tabla de control esperada.
// Casos (ver comentario de cada línea):
//   - Las 10 operaciones tipo R y las 9 tipo I aritméticas.
//   - Trampas tipo I: inmediatos cuyos bits 31:25 parecen un funct7
//     (por ejemplo addi contra sub); deben ignorarse salvo en los
//     desplazamientos.
//   - lw, sw, las 6 bifurcaciones y jal.
//   - Combinaciones inválidas (funct7 incorrecto, funct3 reservado,
//     opcodes inválidos): todas las salidas en 0.
//   - Instrucciones de RV32I todavía no implementadas: todas en 0.
// Las codificaciones se generaron con tools/rvasm.py.
//
// Autor / Developer:
// Nombre: Gabriel Fernández Hidalgo
// Fecha de primera versión: 11/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 11/11/2026  | Gabriel Fernández Hidalgo  | Primera versión (Tipo R)
// 11/11/2026  | Gabriel Fernández Hidalgo  | se agregan casos addi, lw y sw
// 11/11/2026  | Gabriel Fernández Hidalgo  | se agregan casos no soportados
// 26/11/2026  | Gabriel Fernández Hidalgo  | Cap. 3: ResultSrc de 2 bits,
// 27/11/2026  | Gabriel Fernández Hidalgo  | Branch y Jump; casos CTRL-16 a CTRL-26
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: tipo R/I completas, 6 bifurcaciones;
//             |                            | task de verificación y $fatal si hay fallos
// ============================================================

`timescale 1ns/1ps

module control_unit_tb;
    import riscv_pkg::*;

    logic [31:0] Instr;
    logic [6:0]  op, funct7;
    logic [2:0]  funct3;

    logic       RegWrite, ALUSrc, MemWrite, Branch, Jump;
    logic [1:0] ResultSrc, ImmSrc;
    logic [3:0] ALUControl;

    integer total = 0, fallos = 0;

    assign op     = Instr[6:0];
    assign funct3 = Instr[14:12];
    assign funct7 = Instr[31:25];

    control_unit dut (.op(op), .funct3(funct3), .funct7(funct7),
                      .RegWrite(RegWrite), .ALUSrc(ALUSrc), .MemWrite(MemWrite),
                      .ResultSrc(ResultSrc), .ImmSrc(ImmSrc), .ALUControl(ALUControl),
                      .Branch(Branch), .Jump(Jump));

    task automatic verificar(input string id, input logic [31:0] instr,
                             input logic e_rw, input logic e_alusrc, input logic e_mw,
                             input logic [1:0] e_res, input logic [1:0] e_imm,
                             input logic [3:0] e_alu, input logic e_br, input logic e_j);
        Instr = instr;
        #1;
        total++;
        if ({RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump} !==
            {e_rw, e_alusrc, e_mw, e_res, e_imm, e_alu, e_br, e_j}) begin
            fallos++;
            $display("%s FAIL Instr=%08h", id, instr);
            $display("   esperado: RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                     e_rw, e_alusrc, e_mw, e_res, e_imm, e_alu, e_br, e_j);
            $display("   obtenido: RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                     RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        end else
            $display("%s PASS Instr=%08h", id, instr);
    endtask

    initial begin
        // Orden de los campos esperados:
        // RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump
        // ---- Tipo R (las 10) ----
        verificar("CTRL-01", 32'h002081B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // add x3, x1, x2
        verificar("CTRL-02", 32'h40118233, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SUB, 1'b0, 1'b0); // sub x4, x3, x1
        verificar("CTRL-03", 32'h002092B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SLL, 1'b0, 1'b0); // sll x5, x1, x2
        verificar("CTRL-04", 32'h0020A2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SLT, 1'b0, 1'b0); // slt x5, x1, x2
        verificar("CTRL-05", 32'h0020B2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SLTU, 1'b0, 1'b0); // sltu x5, x1, x2
        verificar("CTRL-06", 32'h0020C3B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_XOR, 1'b0, 1'b0); // xor x7, x1, x2
        verificar("CTRL-07", 32'h0020D2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SRL, 1'b0, 1'b0); // srl x5, x1, x2
        verificar("CTRL-08", 32'h4020D2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SRA, 1'b0, 1'b0); // sra x5, x1, x2
        verificar("CTRL-09", 32'h0020E333, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_OR, 1'b0, 1'b0); // or x6, x1, x2
        verificar("CTRL-10", 32'h0020F2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_AND, 1'b0, 1'b0); // and x5, x1, x2

        // ---- Tipo I aritméticas (las 9) ----
        verificar("CTRL-11", 32'h00C00093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // addi x1, x0, 12
        verificar("CTRL-12", 32'hFFD12093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SLT, 1'b0, 1'b0); // slti x1, x2, -3
        verificar("CTRL-13", 32'hFFF13093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SLTU, 1'b0, 1'b0); // sltiu x1, x2, -1
        verificar("CTRL-14", 32'h0050C393, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_XOR, 1'b0, 1'b0); // xori x7, x1, 5
        verificar("CTRL-15", 32'h7FF16093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_OR, 1'b0, 1'b0); // ori x1, x2, 0x7ff
        verificar("CTRL-16", 32'h80017093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_AND, 1'b0, 1'b0); // andi x1, x2, -2048
        verificar("CTRL-17", 32'h01F11093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SLL, 1'b0, 1'b0); // slli x1, x2, 31
        verificar("CTRL-18", 32'h00115093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SRL, 1'b0, 1'b0); // srli x1, x2, 1
        verificar("CTRL-19", 32'h40715093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SRA, 1'b0, 1'b0); // srai x1, x2, 7

        // ---- Trampas tipo I: Instr[31:25] parece funct7 pero es inmediato ----
        verificar("CTRL-20", 32'h40010093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // addi x1, x2, 1024
        verificar("CTRL-21", 32'hFFF10093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // addi x1, x2, -1
        verificar("CTRL-22", 32'h40014093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_XOR, 1'b0, 1'b0); // xori x1, x2, 1024
        verificar("CTRL-23", 32'hFFF17093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_AND, 1'b0, 1'b0); // andi x1, x2, -1

        // ---- Memoria (lw, sw) ----
        verificar("CTRL-24", 32'h0E002383, 1'b1, 1'b1, 1'b0, RES_MEM, IMM_I, ALU_ADD, 1'b0, 1'b0); // lw x7, 224(x0)
        verificar("CTRL-25", 32'h0E502023, 1'b0, 1'b1, 1'b1, RES_ALU, IMM_S, ALU_ADD, 1'b0, 1'b0); // sw x5, 224(x0)

        // ---- Bifurcaciones (las 6) ----
        verificar("CTRL-26", 32'h00208463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0); // beq x1, x2, 8
        verificar("CTRL-27", 32'h00209463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0); // bne x1, x2, 8
        verificar("CTRL-28", 32'h0020C463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0); // blt x1, x2, 8
        verificar("CTRL-29", 32'hFE20DCE3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0); // bge x1, x2, -8
        verificar("CTRL-30", 32'h0020E463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0); // bltu x1, x2, 8
        verificar("CTRL-31", 32'h0020F463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0); // bgeu x1, x2, 8

        // ---- jal ----
        verificar("CTRL-32", 32'h008000EF, 1'b1, 1'b0, 1'b0, RES_PC4, IMM_J, ALU_ADD, 1'b0, 1'b1); // jal x1, 8
        verificar("CTRL-33", 32'hFF5FF06F, 1'b1, 1'b0, 1'b0, RES_PC4, IMM_J, ALU_ADD, 1'b0, 1'b1); // jal x0, -12 (bits 14:12 = 111 son inmediato)

        // ---- Inválidas: todas las salidas en 0 ----
        verificar("CTRL-34", 32'h022081B3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // mul x3, x1, x2 (funct7 = 0000001, RV32M)
        verificar("CTRL-35", 32'h4020C1B3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // tipo R xor con funct7 = 0100000
        verificar("CTRL-36", 32'h402091B3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // tipo R sll con funct7 = 0100000
        verificar("CTRL-37", 32'h40311093, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // slli con imm[11:5] = 0100000
        verificar("CTRL-38", 32'h02315093, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // srli con imm[11:5] = 0000001
        verificar("CTRL-39", 32'h0020A463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // bifurcación con funct3 = 010 (reservado)
        verificar("CTRL-40", 32'h0020B463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // bifurcación con funct3 = 011 (reservado)
        verificar("CTRL-41", 32'h00000000, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // 0x00000000
        verificar("CTRL-42", 32'hFFFFFFFF, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // 0xFFFFFFFF

        // ---- Pendientes (pasos 3-6): por ahora todas las salidas en 0 ----
        verificar("CTRL-43", 32'h00000283, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // lb x5, 0(x0)
        verificar("CTRL-44", 32'h00205283, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // lhu x5, 2(x0)
        verificar("CTRL-45", 32'h00400023, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // sb x4, 0(x0)
        verificar("CTRL-46", 32'h00401023, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // sh x4, 0(x0)
        verificar("CTRL-47", 32'h000100E7, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // jalr x1, 0(x2)
        verificar("CTRL-48", 32'h123450B7, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // lui x1, 0x12345
        verificar("CTRL-49", 32'h00001097, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // auipc x1, 1
        verificar("CTRL-50", 32'h0FF0000F, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // fence
        verificar("CTRL-51", 32'h00000073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // ecall
        verificar("CTRL-52", 32'h00100073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0); // ebreak

        $display("RESUMEN CTRL: total=%0d PASS=%0d FAIL=%0d", total, total - fallos, fallos);
        if (fallos != 0) $fatal(1, "CONTROL_UNIT FAIL");
        $finish;
    end
endmodule
