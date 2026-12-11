// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Testbench: ALU
//
// Descripción:
// Verifica las 10 operaciones de la ALU de RV32I.
//   ALU-01..   : casos dirigidos con valores esperados fijos (límites
//                de signo, desbordamiento, shamt = 0 y 31, shamt que
//                usa solo B[4:0]).
//   ALU-RND    : 2000 vectores aleatorios comparados contra un modelo
//                de referencia escrito con otras expresiones.
//
// Autor / Verification Engineer:
// Nombre: Andrés Rojas Viquez
// Fecha de primera versión: 21/10/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 21/10/2026  | Andrés Rojas Viquez        | Primera versión
// 21/10/2026  | Andrés Rojas Viquez        | Borrador de pruebas automaticas
// 21/10/2026  | Andrés Rojas Viquez        | Simplificacion a las pruebas minimas del enunciado
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: 10 operaciones, sin Zero, autocomprobable
// ============================================================

`timescale 1ns/1ps

module alu_tb;
    import riscv_pkg::*;

    logic [31:0] A, B, Result;
    logic [3:0]  ALUControl;

    integer total = 0, fallos = 0;

    alu dut (.A(A), .B(B), .ALUControl(ALUControl), .Result(Result));

    task automatic probar(input string id, input logic [3:0] op,
                          input logic [31:0] a, input logic [31:0] b,
                          input logic [31:0] esperado);
        A = a; B = b; ALUControl = op;
        #1;
        total++;
        if (Result !== esperado) begin
            fallos++;
            $display("%s FAIL op=%b A=%08h B=%08h esperado=%08h obtenido=%08h",
                     id, op, a, b, esperado, Result);
        end else
            $display("%s PASS op=%b A=%08h B=%08h Result=%08h", id, op, a, b, Result);
    endtask

    // Modelo de referencia independiente (no usa >>> ni $signed en comparaciones)
    function automatic logic [31:0] modelo(logic [3:0] op, logic [31:0] a, logic [31:0] b);
        logic [4:0] sh;
        sh = b[4:0];
        case (op)
            ALU_ADD:  return a + b;
            ALU_SUB:  return a + ~b + 32'd1;
            ALU_AND:  return a & b;
            ALU_OR:   return a | b;
            ALU_XOR:  return a ^ b;
            ALU_SLL:  return a << sh;
            ALU_SRL:  return a >> sh;
            ALU_SRA:  return (a >> sh) | (a[31] ? ~(32'hFFFFFFFF >> sh) : 32'b0);
            ALU_SLT:  return (a[31] != b[31]) ? {31'b0, a[31]} : {31'b0, a < b};
            ALU_SLTU: return {31'b0, a < b};
            default:  return 32'b0;
        endcase
    endfunction

    initial begin
        // Cap. 1 (regresión)
        probar("ALU-01 add",        ALU_ADD,  32'd5,        32'd3,        32'd8);
        probar("ALU-02 sub neg",    ALU_SUB,  32'd3,        32'd5,        32'hFFFFFFFE);
        probar("ALU-03 and",        ALU_AND,  32'd5,        32'd2,        32'd0);
        probar("ALU-04 or",         ALU_OR,   32'd5,        32'd3,        32'd7);
        // Desbordamiento (RISC-V lo ignora)
        probar("ALU-05 add ovf",    ALU_ADD,  32'h7FFFFFFF, 32'd1,        32'h80000000);
        probar("ALU-06 sub ovf",    ALU_SUB,  32'h80000000, 32'd1,        32'h7FFFFFFF);
        // xor
        probar("ALU-07 xor",        ALU_XOR,  32'hF0F0F0F0, 32'hFF00FF00, 32'h0FF00FF0);
        probar("ALU-08 xor not",    ALU_XOR,  32'h12345678, 32'hFFFFFFFF, 32'hEDCBA987);
        // Desplazamientos
        probar("ALU-09 sll",        ALU_SLL,  32'h00000001, 32'd31,       32'h80000000);
        probar("ALU-10 sll 0",      ALU_SLL,  32'hDEADBEEF, 32'd0,        32'hDEADBEEF);
        probar("ALU-11 sll shamt",  ALU_SLL,  32'h00000001, 32'h00000024, 32'h00000010); // solo B[4:0]=4
        probar("ALU-12 srl",        ALU_SRL,  32'h80000000, 32'd31,       32'h00000001);
        probar("ALU-13 srl neg",    ALU_SRL,  32'hF0000000, 32'd4,        32'h0F000000);
        probar("ALU-14 sra neg",    ALU_SRA,  32'hF0000000, 32'd4,        32'hFF000000);
        probar("ALU-15 sra pos",    ALU_SRA,  32'h70000000, 32'd4,        32'h07000000);
        probar("ALU-16 sra 31",     ALU_SRA,  32'h80000000, 32'd31,       32'hFFFFFFFF);
        probar("ALU-17 sra 0",      ALU_SRA,  32'h80000000, 32'd0,        32'h80000000);
        // Comparaciones
        probar("ALU-18 slt",        ALU_SLT,  32'hFFFFFFFF, 32'd1,        32'd1);  // -1 < 1
        probar("ALU-19 slt",        ALU_SLT,  32'd1,        32'hFFFFFFFF, 32'd0);
        probar("ALU-20 slt igual",  ALU_SLT,  32'd7,        32'd7,        32'd0);
        probar("ALU-21 slt lim",    ALU_SLT,  32'h80000000, 32'h7FFFFFFF, 32'd1);
        probar("ALU-22 sltu",       ALU_SLTU, 32'hFFFFFFFF, 32'd1,        32'd0);  // 0xFFFFFFFF > 1
        probar("ALU-23 sltu",       ALU_SLTU, 32'd1,        32'hFFFFFFFF, 32'd1);
        probar("ALU-24 sltu igual", ALU_SLTU, 32'd7,        32'd7,        32'd0);
        probar("ALU-25 sltu 0",     ALU_SLTU, 32'd0,        32'd1,        32'd1);  // así funciona seqz
        // Códigos no definidos
        probar("ALU-26 default",    4'b1111,  32'hFFFFFFFF, 32'hFFFFFFFF, 32'd0);

        // Aleatorias contra el modelo
        for (int i = 0; i < 2000; i++) begin
            ALUControl = 4'($urandom_range(0, 9));
            A = $urandom;
            B = $urandom;
            #1;
            total++;
            if (Result !== modelo(ALUControl, A, B)) begin
                fallos++;
                $display("ALU-RND FAIL op=%b A=%08h B=%08h esperado=%08h obtenido=%08h",
                         ALUControl, A, B, modelo(ALUControl, A, B), Result);
            end
        end
        $display("ALU-RND 2000 vectores aleatorios comparados");

        $display("RESUMEN ALU: total=%0d PASS=%0d FAIL=%0d", total, total - fallos, fallos);
        if (fallos != 0) $fatal(1, "ALU FAIL");
        $finish;
    end
endmodule
