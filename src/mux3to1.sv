// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales (EL-3310)
// Grupo: Sámara
//
// Módulo: Multiplexor 3 a 1 Parametrizable (mux3to1)
//
// Descripción:
// Multiplexor combinacional de 3 entradas parametrizable en
// ancho de bits. Se utiliza en la etapa de escritura de
// resultados (Result) para seleccionar entre ALUResult,
// ReadData o PCPlus4 (retorno de jal).
//
// Autor / Desarrollador 1:
// Nombre: Luis Montoya Madrigal
// Fecha de primera versión: 27/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 27/11/2026  | Luis Montoya Madrigal      | Cap. 3: Primera versión
//
// ============================================================

// ============================================================
// PARÁMETROS
// ------------------------------------------------------------
// WIDTH  : Ancho de bits de las entradas y salida (default 32).
//
// ENTRADAS
// ------------------------------------------------------------
// A      : Entrada 00 (ALUResult).
// B      : Entrada 01 (ReadData).
// C      : Entrada 10 (PCPlus4).
// Select : Selector de 2 bits (ResultSrc).
//
// SALIDAS
// ------------------------------------------------------------
// Y      : Dato seleccionado de WIDTH bits (Result).
// ============================================================

module mux3to1 #(
    parameter WIDTH = 32
)(
    input  logic [WIDTH-1:0] A,
    input  logic [WIDTH-1:0] B,
    input  logic [WIDTH-1:0] C,
    input  logic [1:0]       Select,
    output logic [WIDTH-1:0] Y
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================
    always_comb begin
        case (Select)
            2'b00:   Y = A;
            2'b01:   Y = B;
            2'b10:   Y = C;
            default: Y = {WIDTH{1'b0}}; // Select = 2'b11 no se usa; evita latches
        endcase
    end

endmodule