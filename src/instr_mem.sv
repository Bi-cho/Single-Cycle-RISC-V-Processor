// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Módulo: Instruction Memory
//
// Descripción:
// Memoria de instrucciones de solo lectura con capacidad para 
// 64 palabras de 32 bits (256 bytes). Carga el programa desde 
// un archivo hexadecimal.
//
// Autor / Developer 1:
// Nombre: Luis Montoya Madrigal
// Fecha de primera versión: 10/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 10/11/2026  | Luis Montoya Madrigal      | Primera versión
// 13/12/2026  | Gabriel Fernández Hidalgo  | Tamaño parametrizable (WORDS, 64 por defecto) para riscv-tests
//
// ============================================================

// ============================================================
// PARÁMETROS
// ------------------------------------------------------------
// MEM_FILE : Nombre del archivo hexadecimal con el programa.
//
// ENTRADAS
// ------------------------------------------------------------
// A        : Dirección de byte proveniente del PC.
//
// SALIDAS
// ------------------------------------------------------------
// RD       : Instrucción leída (combinacional).
// ============================================================

module instr_mem #(
    parameter MEM_FILE = "program.hex",
    parameter int WORDS = 64            // potencia de 2
)(
    input  logic [31:0] A,
    output logic [31:0] RD
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================
    // Arreglo de WORDS posiciones, cada una de 32 bits
    localparam int AW = $clog2(WORDS);
    logic [31:0] mem [0:WORDS-1];

    // Inicialización de la memoria
    initial begin
        // 1. Llenar toda la memoria con ceros (NOPs o instrucciones no soportadas)
        for (int i = 0; i < WORDS; i++) begin
            mem[i] = 32'h00000000;
        end
        // 2. Cargar el programa real encima
        $readmemh(MEM_FILE, mem);
    end

    // Lectura combinacional indexando con A[AW+1:2] (A[7:2] con 64 palabras)
    assign RD = mem[A[AW+1:2]];

endmodule