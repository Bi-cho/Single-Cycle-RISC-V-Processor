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
// salidas contra la tabla de control del contrato de interfaces (v3).
// Casos:
//   CTRL-01..07 : las 7 instrucciones soportadas.
//   CTRL-08..09 : addi cuyos bits 31:25 parecen un funct7 (trampa
//                 addi contra sub); deben dar ADD, nunca SUB.
//   CTRL-10..15 : instrucciones no soportadas que comparten opcode
//                 (xor, mul, xori, lb, sb) y una instrucción en cero;
//                 deben dejar todas las salidas en 0.
//   (Cap. 3) CTRL-01..15 se repiten como regresión con ResultSrc de
//                 2 bits y Branch = Jump = 0.
//   CTRL-16..18 : beq, bne, bge (Branch = 1, ImmSrc = 10).
//   CTRL-19..20 : jal positivo y negativo (Jump = 1, RegWrite = 1,
//                 ResultSrc = 10, ImmSrc = 11). CTRL-20 tiene 111 en los
//                 bits de funct3 y aun así debe decodificarse como jal.
//   CTRL-21..26 : blt, bltu, bgeu, jalr y funct3 010/011 de bifurcación;
//                 no son del Grupo 2 y deben dejar todas las salidas en 0.
// Las codificaciones se calcularon con los campos del formato RISC-V
// (ver comentario de cada caso)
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
// ============================================================

`timescale 1ns/1ps

module control_unit_tb;
    logic [31:0] Instr;
    logic [6:0]  op, funct7;
    logic [2:0]  funct3;

    logic       RegWrite, ALUSrc, MemWrite, Branch, Jump;
    logic [1:0] ResultSrc, ImmSrc;
    logic [3:0] ALUControl;

    assign op     = Instr[6:0];
    assign funct3 = Instr[14:12];
    assign funct7 = Instr[31:25];

    control_unit dut (.op(op), .funct3(funct3), .funct7(funct7),
                      .RegWrite(RegWrite), .ALUSrc(ALUSrc), .MemWrite(MemWrite),
                      .ResultSrc(ResultSrc), .ImmSrc(ImmSrc), .ALUControl(ALUControl),
                      .Branch(Branch), .Jump(Jump));

    initial begin
        // ================= Instrucciones soportadas del Cap. 2 (regresión) =================
        // CTRL-01: add x3, x1, x2 (op=0110011 f3=000 f7=0000000).
        Instr = 32'h002081B3;
        #10;
        $display("CTRL-01 esperado=RegWrite=1 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-01 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-01 PASS");
        else $display("CTRL-01 FAIL");

        // CTRL-02: sub (op=0110011 f3=000 f7=0100000).
        Instr = 32'h40118233;
        #10;
        $display("CTRL-02 esperado=RegWrite=1 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0001 Branch=0 Jump=0");
        $display("CTRL-02 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0001 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-02 PASS");
        else $display("CTRL-02 FAIL");

        // CTRL-03: and (op=0110011 f3=111 f7=0000000).
        Instr = 32'h0020F2B3;
        #10;
        $display("CTRL-03 esperado=RegWrite=1 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0010 Branch=0 Jump=0");
        $display("CTRL-03 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0010 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-03 PASS");
        else $display("CTRL-03 FAIL");

        // CTRL-04: or (op=0110011 f3=110 f7=0000000).
        Instr = 32'h0020E333;
        #10;
        $display("CTRL-04 esperado=RegWrite=1 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0011 Branch=0 Jump=0");
        $display("CTRL-04 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0011 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-04 PASS");
        else $display("CTRL-04 FAIL");

        // CTRL-05: addi (op=0010011 f3=000).
        Instr = 32'h00A00093;
        #10;
        $display("CTRL-05 esperado=RegWrite=1 ALUSrc=1 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-05 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b1 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-05 PASS");
        else $display("CTRL-05 FAIL");

        // CTRL-06: lw (op=0000011 f3=010).
        Instr = 32'h00002283;
        #10;
        $display("CTRL-06 esperado=RegWrite=1 ALUSrc=1 MemWrite=0 ResultSrc=01 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-06 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b1 && MemWrite === 1'b0 &&
            ResultSrc === 2'b01 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-06 PASS");
        else $display("CTRL-06 FAIL");

        // CTRL-07: sw (op=0100011 f3=010).
        Instr = 32'h00402023;
        #10;
        $display("CTRL-07 esperado=RegWrite=0 ALUSrc=1 MemWrite=1 ResultSrc=00 ImmSrc=01 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-07 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b1 && MemWrite === 1'b1 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b01 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-07 PASS");
        else $display("CTRL-07 FAIL");

        // ================= addi contra sub (regresión) =================
        // CTRL-08: addi x1, x0, -1 (bits 31:25 = 1111111, bit 30 = 1). Debe dar ADD.
        Instr = 32'hFFF00093;
        #10;
        $display("CTRL-08 esperado=RegWrite=1 ALUSrc=1 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-08 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b1 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-08 PASS");
        else $display("CTRL-08 FAIL");

        // CTRL-09: addi x1, x0, 1024 (bits 31:25 = 0100000, igual al funct7 de sub). Debe dar ADD.
        Instr = 32'h40000093;
        #10;
        $display("CTRL-09 esperado=RegWrite=1 ALUSrc=1 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-09 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b1 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-09 PASS");
        else $display("CTRL-09 FAIL");

        // ================= No soportadas: todas las salidas en 0 (regresión) =================
        // CTRL-10: xor x7, x1, x2 (mismo opcode que add, f3=100).
        Instr = 32'h0020C3B3;
        #10;
        $display("CTRL-10 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-10 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-10 PASS");
        else $display("CTRL-10 FAIL");

        // CTRL-11: mul (mismo op y f3 que add, f7=0000001).
        Instr = 32'h022081B3;
        #10;
        $display("CTRL-11 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-11 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-11 PASS");
        else $display("CTRL-11 FAIL");

        // CTRL-12: xori (mismo opcode que addi, f3=100).
        Instr = 32'h0050C393;
        #10;
        $display("CTRL-12 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-12 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-12 PASS");
        else $display("CTRL-12 FAIL");

        // CTRL-13: lb (mismo opcode que lw, f3=000).
        Instr = 32'h00000283;
        #10;
        $display("CTRL-13 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-13 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-13 PASS");
        else $display("CTRL-13 FAIL");

        // CTRL-14: sb (mismo opcode que sw, f3=000).
        Instr = 32'h00400023;
        #10;
        $display("CTRL-14 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-14 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-14 PASS");
        else $display("CTRL-14 FAIL");

        // CTRL-15: 0x00000000, opcode inválido.
        Instr = 32'h00000000;
        #10;
        $display("CTRL-15 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-15 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-15 PASS");
        else $display("CTRL-15 FAIL");

        // ================= Cap. 3: bifurcaciones del Grupo 2 =================
        // CTRL-16: beq x1, x2, +8 (op=1100011 f3=000).
        Instr = 32'h00208463;
        #10;
        $display("CTRL-16 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=10 ALUControl=0000 Branch=1 Jump=0");
        $display("CTRL-16 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b10 && ALUControl === 4'b0000 &&
            Branch === 1'b1 && Jump === 1'b0)
            $display("CTRL-16 PASS");
        else $display("CTRL-16 FAIL");

        // CTRL-17: bne x1, x2, +8 (op=1100011 f3=001).
        Instr = 32'h00209463;
        #10;
        $display("CTRL-17 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=10 ALUControl=0000 Branch=1 Jump=0");
        $display("CTRL-17 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b10 && ALUControl === 4'b0000 &&
            Branch === 1'b1 && Jump === 1'b0)
            $display("CTRL-17 PASS");
        else $display("CTRL-17 FAIL");

        // CTRL-18: bge x1, x2, +8 (op=1100011 f3=101).
        Instr = 32'h0020D463;
        #10;
        $display("CTRL-18 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=10 ALUControl=0000 Branch=1 Jump=0");
        $display("CTRL-18 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b10 && ALUControl === 4'b0000 &&
            Branch === 1'b1 && Jump === 1'b0)
            $display("CTRL-18 PASS");
        else $display("CTRL-18 FAIL");

        // ================= Cap. 3: jal =================
        // CTRL-19: jal x1, +8 (op=1101111).
        Instr = 32'h008000EF;
        #10;
        $display("CTRL-19 esperado=RegWrite=1 ALUSrc=0 MemWrite=0 ResultSrc=10 ImmSrc=11 ALUControl=0000 Branch=0 Jump=1");
        $display("CTRL-19 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b10 && ImmSrc === 2'b11 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b1)
            $display("CTRL-19 PASS");
        else $display("CTRL-19 FAIL");

        // CTRL-20: jal x0, -12 (op=1101111, bits 14:12 = 111 son parte del inmediato).
        Instr = 32'hFF5FF06F;
        #10;
        $display("CTRL-20 esperado=RegWrite=1 ALUSrc=0 MemWrite=0 ResultSrc=10 ImmSrc=11 ALUControl=0000 Branch=0 Jump=1");
        $display("CTRL-20 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b1 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b10 && ImmSrc === 2'b11 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b1)
            $display("CTRL-20 PASS");
        else $display("CTRL-20 FAIL");

        // ================= Cap. 3: no soportadas con opcode de salto: todas las salidas en 0 =================
        // CTRL-21: blt x1, x2, +8 (op=1100011 f3=100). No es del Grupo 2.
        Instr = 32'h0020C463;
        #10;
        $display("CTRL-21 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-21 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-21 PASS");
        else $display("CTRL-21 FAIL");

        // CTRL-22: bltu x1, x2, +8 (op=1100011 f3=110). No es del Grupo 2.
        Instr = 32'h0020E463;
        #10;
        $display("CTRL-22 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-22 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-22 PASS");
        else $display("CTRL-22 FAIL");

        // CTRL-23: bgeu x1, x2, +8 (op=1100011 f3=111). No es del Grupo 2.
        Instr = 32'h0020F463;
        #10;
        $display("CTRL-23 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-23 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-23 PASS");
        else $display("CTRL-23 FAIL");

        // CTRL-24: jalr x1, 0(x2) (op=1100111). No se exige.
        Instr = 32'h000100E7;
        #10;
        $display("CTRL-24 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-24 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-24 PASS");
        else $display("CTRL-24 FAIL");

        // CTRL-25: bifurcación con f3=010 (código reservado).
        Instr = 32'h0020A463;
        #10;
        $display("CTRL-25 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-25 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-25 PASS");
        else $display("CTRL-25 FAIL");

        // CTRL-26: bifurcación con f3=011 (código reservado).
        Instr = 32'h0020B463;
        #10;
        $display("CTRL-26 esperado=RegWrite=0 ALUSrc=0 MemWrite=0 ResultSrc=00 ImmSrc=00 ALUControl=0000 Branch=0 Jump=0");
        $display("CTRL-26 obtenido=RegWrite=%b ALUSrc=%b MemWrite=%b ResultSrc=%b ImmSrc=%b ALUControl=%b Branch=%b Jump=%b",
                 RegWrite, ALUSrc, MemWrite, ResultSrc, ImmSrc, ALUControl, Branch, Jump);
        if (RegWrite === 1'b0 && ALUSrc === 1'b0 && MemWrite === 1'b0 &&
            ResultSrc === 2'b00 && ImmSrc === 2'b00 && ALUControl === 4'b0000 &&
            Branch === 1'b0 && Jump === 1'b0)
            $display("CTRL-26 PASS");
        else $display("CTRL-26 FAIL");

        $finish;
    end
endmodule
