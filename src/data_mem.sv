// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Módulo: Data Memory
//
// Descripción:
// Memoria de datos de WORDS palabras de 32 bits (64 por defecto).
// Permite lectura combinacional y escritura síncrona habilitada
// por la señal WE (MemWrite).
// Desde la extensión RV32I maneja accesos de byte, halfword y
// palabra según funct3 (el de la instrucción de load/store):
//   - Escritura: sb/sh/sw solo modifican los bytes que les tocan;
//     el resto de la palabra se conserva.
//   - Lectura: lb/lh extienden el signo, lbu/lhu rellenan con
//     ceros y lw devuelve la palabra completa.
// Los accesos deben estar alineados (halfword en dirección par,
// palabra en múltiplo de 4). Un acceso desalineado no está
// soportado: usa A[1] (halfword) o ignora A[1:0] (palabra).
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
// 13/12/2026  | Gabriel Fernández Hidalgo  | RV32I paso 5: funct3, byte enables y extensión de loads
// 13/12/2026  | Gabriel Fernández Hidalgo  | Tamaño parametrizable (WORDS, 64 por defecto) para riscv-tests
//
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// clk    : Señal de reloj.
// WE     : Habilitación de escritura (MemWrite).
// funct3 : Tamaño y signo del acceso, Instr[14:12].
//          000 = byte, 001 = halfword, 010 = palabra,
//          100 = byte sin signo, 101 = halfword sin signo.
// A      : Dirección de byte (proviene de ALUResult).
// WD     : Dato a escribir (proviene de RD2 del Register File).
//
// SALIDAS
// ------------------------------------------------------------
// RD     : Dato leído y extendido a 32 bits, combinacional.
// ============================================================

module data_mem
    import riscv_pkg::*;
#(
    parameter int WORDS = 64            // potencia de 2
)(
    input  logic        clk,
    input  logic        WE,
    input  logic [2:0]  funct3,
    input  logic [31:0] A,
    input  logic [31:0] WD,
    output logic [31:0] RD
);

    // ========================================================
    // IMPLEMENTACIÓN DEL MÓDULO
    // ========================================================

    // Arreglo interno de WORDS palabras de 32 bits
    localparam int AW = $clog2(WORDS);
    logic [31:0] mem [0:WORDS-1];

    // Inicialización en ceros para evitar estados X en simulación
    initial begin
        for (int i = 0; i < WORDS; i++) begin
            mem[i] = 32'h00000000;
        end
    end

    logic [31:0] word;      // palabra direccionada
    logic [3:0]  be;        // byte enables de la escritura
    logic [31:0] wdata;     // dato replicado en las posiciones posibles
    logic [31:0] bmask;     // be expandido a bits
    logic [7:0]  rbyte;
    logic [15:0] rhalf;

    assign word = mem[A[AW+1:2]];

    // --------------------------------------------------------
    // Escritura: el dato se replica (byte x4, halfword x2) y los
    // byte enables eligen qué carriles se escriben.
    // --------------------------------------------------------
    always_comb begin
        case (funct3[1:0])
            2'b00: begin   // sb
                be    = 4'b0001 << A[1:0];
                wdata = {4{WD[7:0]}};
            end
            2'b01: begin   // sh
                be    = A[1] ? 4'b1100 : 4'b0011;
                wdata = {2{WD[15:0]}};
            end
            default: begin // sw
                be    = 4'b1111;
                wdata = WD;
            end
        endcase
        bmask = {{8{be[3]}}, {8{be[2]}}, {8{be[1]}}, {8{be[0]}}};
    end

    // Escritura síncrona (lectura-modificación-escritura de la palabra)
    always_ff @(posedge clk) begin
        if (WE) begin
            mem[A[AW+1:2]] <= (word & ~bmask) | (wdata & bmask);
        end
    end

    // --------------------------------------------------------
    // Lectura combinacional con selección y extensión
    // --------------------------------------------------------
    always_comb begin
        case (A[1:0])
            2'b00:   rbyte = word[7:0];
            2'b01:   rbyte = word[15:8];
            2'b10:   rbyte = word[23:16];
            default: rbyte = word[31:24];
        endcase
        rhalf = A[1] ? word[31:16] : word[15:0];

        case (funct3)
            F3_LB:   RD = {{24{rbyte[7]}}, rbyte};
            F3_LH:   RD = {{16{rhalf[15]}}, rhalf};
            F3_LBU:  RD = {24'b0, rbyte};
            F3_LHU:  RD = {16'b0, rhalf};
            default: RD = word;            // lw
        endcase
    end

endmodule
