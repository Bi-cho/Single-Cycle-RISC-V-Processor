// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales (EL-3310)
// Grupo: Sámara
//
// Módulo: Branch Comparator Testbench (branch_comp_tb)
//
// Descripción:
// Testbench unitario del comparador de bifurcaciones (branch_comp).
// Verifica las seis condiciones de RV32I: beq, bne, blt, bge (con
// signo) y bltu, bgeu (sin signo), con casos límite donde el
// resultado con signo y sin signo difieren, y el bloqueo de los
// funct3 reservados (010, 011).
//
// Autor:
// Nombre: Franco Jesús Plano
// Fecha de primera versión: 30/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 30/11/2026  | Franco Jesús Plano         | Cap. 3: Primera versión
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: blt, bltu, bgeu; $fatal si hay fallos
//
// ============================================================

`timescale 1ns/1ps

module branch_comp_tb;

    logic [31:0] A;
    logic [31:0] B;
    logic [2:0]  funct3;
    logic        BranchCond;

    integer total_casos = 0;
    integer total_pass  = 0;
    integer total_fail  = 0;

    branch_comp dut (
        .A(A),
        .B(B),
        .funct3(funct3),
        .BranchCond(BranchCond)
    );

    task automatic verificar(
        input string       id,
        input logic [31:0] in_a,
        input logic [31:0] in_b,
        input logic [2:0]  in_f3,
        input logic        esperado
    );
        begin
            A = in_a;
            B = in_b;
            funct3 = in_f3;
            #1;

            total_casos = total_casos + 1;
            if (BranchCond === esperado) begin
                total_pass = total_pass + 1;
                $display("%s esperado=BranchCond=%b obtenido=BranchCond=%b PASS",
                         id, esperado, BranchCond);
            end else begin
                total_fail = total_fail + 1;
                $display("%s esperado=BranchCond=%b obtenido=BranchCond=%b FAIL",
                         id, esperado, BranchCond);
            end
        end
    endtask

    initial begin
        // --- beq (funct3 = 3'b000): salta si A == B ---
        verificar("BCMP-01", 32'd10,        32'd10,         3'b000, 1'b1); // iguales
        verificar("BCMP-02", 32'd10,        32'd20,         3'b000, 1'b0); // distintos

        // --- bne (funct3 = 3'b001): salta si A != B ---
        verificar("BCMP-03", 32'd10,        32'd20,         3'b001, 1'b1); // distintos
        verificar("BCMP-04", 32'd10,        32'd10,         3'b001, 1'b0); // iguales

        // --- bge (funct3 = 3'b101): salta si $signed(A) >= $signed(B) ---
        verificar("BCMP-05", 32'd5,         32'd3,          3'b101, 1'b1); // 5 >= 3
        verificar("BCMP-06", 32'd3,         32'd5,          3'b101, 1'b0); // 3 >= 5 (no)
        verificar("BCMP-07", -32'sd4,       -32'sd4,        3'b101, 1'b1); // iguales negativos
        verificar("BCMP-08", -32'sd1,       32'sd1,         3'b101, 1'b0); // -1 >= 1 (con signo no salta)
        verificar("BCMP-09", 32'sd1,        -32'sd1,        3'b101, 1'b1); // 1 >= -1
        verificar("BCMP-10", 32'h7FFFFFFF,  32'h80000000,   3'b101, 1'b1); // max+ >= min- (con signo sí)
        verificar("BCMP-11", 32'h80000000,  32'h7FFFFFFF,   3'b101, 1'b0); // min- >= max+ (con signo no)

        // --- funct3 reservado -> 0 ---
        verificar("BCMP-12", 32'd5,         32'd5,          3'b010, 1'b0); // reservado
        verificar("BCMP-13", 32'd5,         32'd5,          3'b011, 1'b0); // reservado

        // --- blt (funct3 = 3'b100): salta si $signed(A) < $signed(B) ---
        verificar("BCMP-14", 32'd3,         32'd5,          3'b100, 1'b1); // 3 < 5
        verificar("BCMP-15", 32'd5,         32'd5,          3'b100, 1'b0); // iguales
        verificar("BCMP-16", -32'sd1,       32'sd1,         3'b100, 1'b1); // -1 < 1 con signo
        verificar("BCMP-17", 32'h80000000,  32'h7FFFFFFF,   3'b100, 1'b1); // min- < max+
        verificar("BCMP-18", 32'h7FFFFFFF,  32'h80000000,   3'b100, 1'b0);

        // --- bltu (funct3 = 3'b110): salta si A < B sin signo ---
        verificar("BCMP-19", 32'd3,         32'd5,          3'b110, 1'b1);
        verificar("BCMP-20", 32'd5,         32'd5,          3'b110, 1'b0); // iguales
        verificar("BCMP-21", -32'sd1,       32'sd1,         3'b110, 1'b0); // 0xFFFFFFFF < 1 no
        verificar("BCMP-22", 32'h7FFFFFFF,  32'h80000000,   3'b110, 1'b1); // sin signo sí
        verificar("BCMP-23", 32'd0,         32'hFFFFFFFF,   3'b110, 1'b1);

        // --- bgeu (funct3 = 3'b111): salta si A >= B sin signo ---
        verificar("BCMP-24", 32'd5,         32'd3,          3'b111, 1'b1);
        verificar("BCMP-25", 32'd5,         32'd5,          3'b111, 1'b1); // iguales
        verificar("BCMP-26", 32'h7FFFFFFF,  32'h80000000,   3'b111, 1'b0); // antes era BCMP-13
        verificar("BCMP-27", -32'sd1,       32'sd1,         3'b111, 1'b1); // 0xFFFFFFFF >= 1
        verificar("BCMP-28", 32'd0,         32'hFFFFFFFF,   3'b111, 1'b0);

        $display("RESUMEN BCMP: total=%0d PASS=%0d FAIL=%0d",
                 total_casos, total_pass, total_fail);
        if (total_fail != 0) $fatal(1, "BRANCH_COMP FAIL");
        $finish;
    end

endmodule