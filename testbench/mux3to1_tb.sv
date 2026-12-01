// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales (EL-3310)
// Grupo: Sámara
//
// Módulo: Multiplexor 3 a 1 Testbench (mux3to1_tb)
//
// Descripción:
// Testbench unitario del Multiplexor 3 a 1 Parametrizable (mux3to1).
// Verifica la selección de las tres entradas (00, 01, 10) y el
// comportamiento por defecto en cero para Select = 11.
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
//
// ============================================================

`timescale 1ns/1ps

module mux3to1_tb;

    logic [31:0] A;
    logic [31:0] B;
    logic [31:0] C;
    logic [1:0]  Select;
    logic [31:0] Y;

    integer total_casos = 0;
    integer total_pass  = 0;
    integer total_fail  = 0;

    mux3to1 #(.WIDTH(32)) dut (
        .A(A),
        .B(B),
        .C(C),
        .Select(Select),
        .Y(Y)
    );

    task automatic verificar(
        input string       id,
        input logic [31:0] in_a,
        input logic [31:0] in_b,
        input logic [31:0] in_c,
        input logic [1:0]  sel,
        input logic [31:0] esperado
    );
        begin
            A      = in_a;
            B      = in_b;
            C      = in_c;
            Select = sel;
            #1;

            total_casos = total_casos + 1;
            if (Y === esperado) begin
                total_pass = total_pass + 1;
                $display("%s esperado=Y=%08h obtenido=Y=%08h PASS",
                         id, esperado, Y);
            end else begin
                total_fail = total_fail + 1;
                $display("%s esperado=Y=%08h obtenido=Y=%08h FAIL",
                         id, esperado, Y);
            end
        end
    endtask

    initial begin
        // --- Selección de las 3 entradas y código no usado (11) ---
        verificar("MUX3-01", 32'h11111111, 32'h22222222, 32'h33333333, 2'b00, 32'h11111111); // A (ALUResult)
        verificar("MUX3-02", 32'h11111111, 32'h22222222, 32'h33333333, 2'b01, 32'h22222222); // B (ReadData)
        verificar("MUX3-03", 32'h11111111, 32'h22222222, 32'h33333333, 2'b10, 32'h33333333); // C (PCPlus4)
        verificar("MUX3-04", 32'h11111111, 32'h22222222, 32'h33333333, 2'b11, 32'h00000000); // 11 -> 0

        // --- Cambio dinámico de datos con Select fijo ---
        verificar("MUX3-05", 32'hAAAA5555, 32'h12345678, 32'hDEADBEEF, 2'b00, 32'hAAAA5555);
        verificar("MUX3-06", 32'hAAAA5555, 32'h12345678, 32'hDEADBEEF, 2'b01, 32'h12345678);
        verificar("MUX3-07", 32'hAAAA5555, 32'h12345678, 32'hDEADBEEF, 2'b10, 32'hDEADBEEF);
        verificar("MUX3-08", 32'hAAAA5555, 32'h12345678, 32'hDEADBEEF, 2'b11, 32'h00000000);

        $display("RESUMEN MUX3: total=%0d PASS=%0d FAIL=%0d",
                 total_casos, total_pass, total_fail);
        $finish;
    end

endmodule