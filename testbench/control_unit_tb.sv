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
// top (Instr[6:0], Instr[14:12], Instr[31:25]) y compara las once
// salidas contra la tabla de control esperada.
// Casos (ver comentario de cada línea):
//   - Las 10 operaciones tipo R y las 9 tipo I aritméticas.
//   - Trampas tipo I: inmediatos cuyos bits 31:25 parecen un funct7
//     (por ejemplo addi contra sub); deben ignorarse salvo en los
//     desplazamientos.
//   - Los 5 loads y 3 stores, las 6 bifurcaciones, jal, jalr, lui,
//     auipc, fence, ecall y ebreak (las 40 de RV32I).
//   - Combinaciones inválidas (funct7 incorrecto, funct3 reservado,
//     opcodes inválidos): todas las salidas en 0.
//   - Instrucciones fuera de RV32I (csrrw, mret, wfi, fence.i): todas en 0.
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
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 3: salida ALUSrcA, ImmSrc de 3 bits, lui y auipc
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 4: salida Jalr, casos de jalr
// 13/12/2026  | Gabriel Fernández Hidalgo  | Pasos 5 y 6: loads/stores de byte y halfword,
//             |                            | fence, ecall/ebreak (Halt); entrada rs2
// ============================================================

`timescale 1ns/1ps

module control_unit_tb;
    import riscv_pkg::*;

    logic [31:0] Instr;
    logic [6:0]  op, funct7;
    logic [4:0]  rs2;
    logic [2:0]  funct3;

    logic       RegWrite, ALUSrc, MemWrite, Branch, Jump, Jalr, Halt;
    logic [1:0] ResultSrc, ALUSrcA;
    logic [2:0] ImmSrc;
    logic [3:0] ALUControl;

    integer total = 0, fallos = 0;

    assign op     = Instr[6:0];
    assign funct3 = Instr[14:12];
    assign funct7 = Instr[31:25];
    assign rs2    = Instr[24:20];

    control_unit dut (.op(op), .funct3(funct3), .funct7(funct7), .rs2(rs2),
                      .RegWrite(RegWrite), .ALUSrcA(ALUSrcA), .ALUSrc(ALUSrc), .MemWrite(MemWrite),
                      .ResultSrc(ResultSrc), .ImmSrc(ImmSrc), .ALUControl(ALUControl),
                      .Branch(Branch), .Jump(Jump), .Jalr(Jalr), .Halt(Halt));

    task automatic verificar(input string id, input logic [31:0] instr,
                             input logic e_rw, input logic e_alusrc, input logic e_mw,
                             input logic [1:0] e_res, input logic [2:0] e_imm,
                             input logic [3:0] e_alu, input logic e_br, input logic e_j,
                             input logic [1:0] e_srca, input logic e_jalr = 1'b0,
                             input logic e_halt = 1'b0);
        Instr = instr;
        #1;
        total++;
        if ({RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump, ALUSrcA, Jalr, Halt} !==
            {e_rw, e_alusrc, e_mw, e_res, e_imm, e_alu, e_br, e_j, e_srca, e_jalr, e_halt}) begin
            fallos++;
            $display("%s FAIL Instr=%08h", id, instr);
            $display("   esperado: RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b ALUSrcA=%b Jalr=%b Halt=%b",
                     e_rw, e_alusrc, e_mw, e_res, e_imm, e_alu, e_br, e_j, e_srca, e_jalr, e_halt);
            $display("   obtenido: RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b ALUSrcA=%b Jalr=%b Halt=%b",
                     RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump, ALUSrcA, Jalr, Halt);
        end else
            $display("%s PASS Instr=%08h", id, instr);
    endtask

    initial begin
        // Orden de los campos esperados:
        // RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump, ALUSrcA[, Jalr[, Halt]]
        // ---- Tipo R (las 10) ----
        verificar("CTRL-01", 32'h002081B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // add x3, x1, x2
        verificar("CTRL-02", 32'h40118233, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SUB, 1'b0, 1'b0, SRCA_RS1); // sub x4, x3, x1
        verificar("CTRL-03", 32'h002092B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SLL, 1'b0, 1'b0, SRCA_RS1); // sll x5, x1, x2
        verificar("CTRL-04", 32'h0020A2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SLT, 1'b0, 1'b0, SRCA_RS1); // slt x5, x1, x2
        verificar("CTRL-05", 32'h0020B2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SLTU, 1'b0, 1'b0, SRCA_RS1); // sltu x5, x1, x2
        verificar("CTRL-06", 32'h0020C3B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_XOR, 1'b0, 1'b0, SRCA_RS1); // xor x7, x1, x2
        verificar("CTRL-07", 32'h0020D2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SRL, 1'b0, 1'b0, SRCA_RS1); // srl x5, x1, x2
        verificar("CTRL-08", 32'h4020D2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_SRA, 1'b0, 1'b0, SRCA_RS1); // sra x5, x1, x2
        verificar("CTRL-09", 32'h0020E333, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_OR, 1'b0, 1'b0, SRCA_RS1); // or x6, x1, x2
        verificar("CTRL-10", 32'h0020F2B3, 1'b1, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_AND, 1'b0, 1'b0, SRCA_RS1); // and x5, x1, x2

        // ---- Tipo I aritméticas (las 9) ----
        verificar("CTRL-11", 32'h00C00093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // addi x1, x0, 12
        verificar("CTRL-12", 32'hFFD12093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SLT, 1'b0, 1'b0, SRCA_RS1); // slti x1, x2, -3
        verificar("CTRL-13", 32'hFFF13093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SLTU, 1'b0, 1'b0, SRCA_RS1); // sltiu x1, x2, -1
        verificar("CTRL-14", 32'h0050C393, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_XOR, 1'b0, 1'b0, SRCA_RS1); // xori x7, x1, 5
        verificar("CTRL-15", 32'h7FF16093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_OR, 1'b0, 1'b0, SRCA_RS1); // ori x1, x2, 0x7ff
        verificar("CTRL-16", 32'h80017093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_AND, 1'b0, 1'b0, SRCA_RS1); // andi x1, x2, -2048
        verificar("CTRL-17", 32'h01F11093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SLL, 1'b0, 1'b0, SRCA_RS1); // slli x1, x2, 31
        verificar("CTRL-18", 32'h00115093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SRL, 1'b0, 1'b0, SRCA_RS1); // srli x1, x2, 1
        verificar("CTRL-19", 32'h40715093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_SRA, 1'b0, 1'b0, SRCA_RS1); // srai x1, x2, 7

        // ---- Trampas tipo I: Instr[31:25] parece funct7 pero es inmediato ----
        verificar("CTRL-20", 32'h40010093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // addi x1, x2, 1024
        verificar("CTRL-21", 32'hFFF10093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // addi x1, x2, -1
        verificar("CTRL-22", 32'h40014093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_XOR, 1'b0, 1'b0, SRCA_RS1); // xori x1, x2, 1024
        verificar("CTRL-23", 32'hFFF17093, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_I, ALU_AND, 1'b0, 1'b0, SRCA_RS1); // andi x1, x2, -1

        // ---- Memoria (5 loads, 3 stores) ----
        verificar("CTRL-24", 32'h00000283, 1'b1, 1'b1, 1'b0, RES_MEM, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // lb x5, 0(x0)
        verificar("CTRL-25", 32'hFFE09283, 1'b1, 1'b1, 1'b0, RES_MEM, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // lh x5, -2(x1)
        verificar("CTRL-26", 32'h0E002383, 1'b1, 1'b1, 1'b0, RES_MEM, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // lw x7, 224(x0)
        verificar("CTRL-27", 32'h00314283, 1'b1, 1'b1, 1'b0, RES_MEM, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // lbu x5, 3(x2)
        verificar("CTRL-28", 32'h00205283, 1'b1, 1'b1, 1'b0, RES_MEM, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // lhu x5, 2(x0)
        verificar("CTRL-29", 32'h00400023, 1'b0, 1'b1, 1'b1, RES_ALU, IMM_S, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // sb x4, 0(x0)
        verificar("CTRL-30", 32'hFE409F23, 1'b0, 1'b1, 1'b1, RES_ALU, IMM_S, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // sh x4, -2(x1)
        verificar("CTRL-31", 32'h0E502023, 1'b0, 1'b1, 1'b1, RES_ALU, IMM_S, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // sw x5, 224(x0)
        verificar("CTRL-32", 32'h00003283, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // load con funct3 = 011 (ld, RV64)
        verificar("CTRL-33", 32'h00006283, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // load con funct3 = 110 (lwu, RV64)
        verificar("CTRL-34", 32'h00007283, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // load con funct3 = 111 (reservado)
        verificar("CTRL-35", 32'h00403023, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // store con funct3 = 011 (sd, RV64)
        verificar("CTRL-36", 32'h00404023, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // store con funct3 = 100 (reservado)

        // ---- Bifurcaciones (las 6) ----
        verificar("CTRL-37", 32'h00208463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0, SRCA_RS1); // beq x1, x2, 8
        verificar("CTRL-38", 32'h00209463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0, SRCA_RS1); // bne x1, x2, 8
        verificar("CTRL-39", 32'h0020C463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0, SRCA_RS1); // blt x1, x2, 8
        verificar("CTRL-40", 32'hFE20DCE3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0, SRCA_RS1); // bge x1, x2, -8
        verificar("CTRL-41", 32'h0020E463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0, SRCA_RS1); // bltu x1, x2, 8
        verificar("CTRL-42", 32'h0020F463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_B, ALU_ADD, 1'b1, 1'b0, SRCA_RS1); // bgeu x1, x2, 8

        // ---- jal ----
        verificar("CTRL-43", 32'h008000EF, 1'b1, 1'b0, 1'b0, RES_PC4, IMM_J, ALU_ADD, 1'b0, 1'b1, SRCA_RS1); // jal x1, 8
        verificar("CTRL-44", 32'hFF5FF06F, 1'b1, 1'b0, 1'b0, RES_PC4, IMM_J, ALU_ADD, 1'b0, 1'b1, SRCA_RS1); // jal x0, -12 (bits 14:12 = 111 son inmediato)

        // ---- jalr ----
        verificar("CTRL-45", 32'h000100E7, 1'b1, 1'b1, 1'b0, RES_PC4, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1, 1'b1); // jalr x1, 0(x2)
        verificar("CTRL-46", 32'h800F8067, 1'b1, 1'b1, 1'b0, RES_PC4, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1, 1'b1); // jalr x0, -2048(x31)
        verificar("CTRL-47", 32'h000110E7, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // jalr con funct3 = 001 (inválida)

        // ---- lui y auipc (formato U) ----
        verificar("CTRL-48", 32'h123450B7, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_U, ALU_ADD, 1'b0, 1'b0, SRCA_ZERO); // lui x1, 0x12345
        verificar("CTRL-49", 32'h000F8737, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_U, ALU_ADD, 1'b0, 1'b0, SRCA_ZERO); // lui x14, 0xF8 (Instr[19:15] = 11111 no es rs1)
        verificar("CTRL-50", 32'h00001097, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_U, ALU_ADD, 1'b0, 1'b0, SRCA_PC); // auipc x1, 1
        verificar("CTRL-51", 32'hFFFFF297, 1'b1, 1'b1, 1'b0, RES_ALU, IMM_U, ALU_ADD, 1'b0, 1'b0, SRCA_PC); // auipc x5, 0xFFFFF

        // ---- Inválidas: todas las salidas en 0 ----
        verificar("CTRL-52", 32'h022081B3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // mul x3, x1, x2 (funct7 = 0000001, RV32M)
        verificar("CTRL-53", 32'h4020C1B3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // tipo R xor con funct7 = 0100000
        verificar("CTRL-54", 32'h402091B3, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // tipo R sll con funct7 = 0100000
        verificar("CTRL-55", 32'h40311093, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // slli con imm[11:5] = 0100000
        verificar("CTRL-56", 32'h02315093, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // srli con imm[11:5] = 0000001
        verificar("CTRL-57", 32'h0020A463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // bifurcación con funct3 = 010 (reservado)
        verificar("CTRL-58", 32'h0020B463, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // bifurcación con funct3 = 011 (reservado)
        verificar("CTRL-59", 32'h00000000, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // 0x00000000
        verificar("CTRL-60", 32'hFFFFFFFF, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // 0xFFFFFFFF

        // ---- fence (NOP válido) ----
        verificar("CTRL-61", 32'h0FF0000F, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // fence iorw, iorw
        verificar("CTRL-62", 32'h8330000F, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // fence.tso
        verificar("CTRL-63", 32'h0FF0828F, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // fence con rd = x5, rs1 = x1

        // ---- ecall / ebreak: Halt ----
        verificar("CTRL-64", 32'h00000073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1, 1'b0, 1'b1); // ecall
        verificar("CTRL-65", 32'h00100073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1, 1'b0, 1'b1); // ebreak

        // ---- SYSTEM fuera de RV32I y fence.i: todas en 0 (sin Halt) ----
        verificar("CTRL-66", 32'h30200073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // mret
        verificar("CTRL-67", 32'h10500073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // wfi
        verificar("CTRL-68", 32'h00200073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // uret (rs2 = 2)
        verificar("CTRL-69", 32'h30029073, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // csrrw x0, mstatus, x5 (Zicsr)
        verificar("CTRL-70", 32'h0000100F, 1'b0, 1'b0, 1'b0, RES_ALU, IMM_I, ALU_ADD, 1'b0, 1'b0, SRCA_RS1); // fence.i (Zifencei)

        $display("RESUMEN CTRL: total=%0d PASS=%0d FAIL=%0d", total, total - fallos, fallos);
        if (fallos != 0) $fatal(1, "CONTROL_UNIT FAIL");
        $finish;
    end
endmodule
