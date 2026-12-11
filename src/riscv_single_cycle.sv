// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Módulo: Top - Procesador RISC-V Uniciclo
//
// Descripción:
// Integra todos los módulos del datapath (PC, memorias, RF, ALU,
// imm_gen, muxes, control y branch_comp) para ejecutar una instrucción
// por ciclo. Soporta add, sub, and, or, addi, lw, sw (Cap. 2) y
// beq, bne, bge, jal (Cap. 3). El PC elige entre PC+4 y PC+ImmExt
// según PCSrc. jal escribe PC+4 en rd mediante ResultSrc=10.
//
// Autor / Líder:
// Nombre: Ricardo García Aragón
// Fecha de primera versión: 13/11/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 13/11/2026  | Ricardo García Aragón      | Primera versión (integración, declaracion de señales y conexiones)
// 15/11/2026  | Ricardo García Aragón      | Segunda versión (corrección de errores y revisión de nombres de señales y archivos)
// 30/11/2026  | Ricardo García Aragón      | Tercera versión: PCTarget, PCSrc, branch_comp, ResultSrc 2 bits y mux3to1
// 10/12/2026  | Gabriel Fernández Hidalgo  | RV32I: ALU sin Zero (bifurcaciones solo por branch_comp)
//
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// clk   : Reloj. Todo el estado se actualiza en posedge clk.
// reset : Reset síncrono activo en alto. Solo afecta al PC (PC=0).
//
// SALIDAS
// ------------------------------------------------------------
// (ninguna externa; el estado se observa por jerarquía desde el TB)
// ============================================================

module riscv_single_cycle (
    input  logic clk,
    input  logic reset
);

    // ========================================================
    // SEÑALES INTERNAS (nombres fijos del contrato / diagrama)
    // ========================================================
    logic [31:0] PC;
    logic [31:0] PCPlus4;
    logic [31:0] PCTarget;
    logic [31:0] PCNext;
    logic [31:0] Instr;
    logic [31:0] SrcA;
    logic [31:0] WriteData;
    logic [31:0] ImmExt;
    logic [31:0] SrcB;
    logic [31:0] ALUResult;
    logic [31:0] ReadData;
    logic [31:0] Result;

    // Señales de control
    logic        RegWrite;
    logic        ALUSrc;
    logic        MemWrite;
    logic [1:0]  ResultSrc;
    logic [1:0]  ImmSrc;
    logic [3:0]  ALUControl;
    logic        Branch;
    logic        Jump;

    // Señales de bifurcación / salto
    logic        BranchCond;
    logic        PCSrc;

    // ========================================================
    // SUMADORES Y LÓGICA DE SIGUIENTE PC
    // ========================================================
    assign PCPlus4  = PC + 32'd4;
    assign PCTarget = PC + ImmExt;
    assign PCSrc    = Jump | (Branch & BranchCond);

    // =========================================================================
    // INSTANCIAS (nombres y conexiones fijas del diagrama general del programa)
    // =========================================================================

    // Program Counter
    program_counter u_pc (
        .clk    (clk),
        .reset  (reset),
        .PCNext (PCNext),
        .PC     (PC)
    );

    // Memoria de instrucciones
    instr_mem u_imem (
        .A  (PC),
        .RD (Instr)
    );

    // Unidad de control
    control_unit u_ctrl (
        .op         (Instr[6:0]),
        .funct3     (Instr[14:12]),
        .funct7     (Instr[31:25]),
        .RegWrite   (RegWrite),
        .ALUSrc     (ALUSrc),
        .MemWrite   (MemWrite),
        .ResultSrc  (ResultSrc),
        .ImmSrc     (ImmSrc),
        .ALUControl (ALUControl),
        .Branch     (Branch),
        .Jump       (Jump)
    );

    // Banco de registros
    register_file u_rf (
        .clk      (clk),
        .A1       (Instr[19:15]),
        .A2       (Instr[24:20]),
        .A3       (Instr[11:7]),
        .WD3      (Result),
        .RegWrite (RegWrite),
        .RD1      (SrcA),
        .RD2      (WriteData)
    );

    // Generador de inmediatos
    imm_gen u_imm (
        .Instr  (Instr),
        .ImmSrc (ImmSrc),
        .ImmExt (ImmExt)
    );

    // MUX SrcB (RD2 o inmediato)
    mux2to1 u_mux_srcb (
        .A      (WriteData),
        .B      (ImmExt),
        .Select (ALUSrc),
        .Y      (SrcB)
    );

    // ALU
    alu u_alu (
        .A          (SrcA),
        .B          (SrcB),
        .ALUControl (ALUControl),
        .Result     (ALUResult)
    );

    // Comparador de bifurcaciones
    branch_comp u_branch (
        .A          (SrcA),
        .B          (WriteData),
        .funct3     (Instr[14:12]),
        .BranchCond (BranchCond)
    );

    // MUX del siguiente PC: 0 = PC+4, 1 = PCTarget
    mux2to1 u_mux_pc (
        .A      (PCPlus4),
        .B      (PCTarget),
        .Select (PCSrc),
        .Y      (PCNext)
    );

    // Memoria de datos
    data_mem u_dmem (
        .clk (clk),
        .WE  (MemWrite),
        .A   (ALUResult),
        .WD  (WriteData),
        .RD  (ReadData)
    );

    // MUX Result de 3 entradas: 00=ALUResult, 01=ReadData, 10=PCPlus4
    mux3to1 u_mux_result (
        .A      (ALUResult),
        .B      (ReadData),
        .C      (PCPlus4),
        .Select (ResultSrc),
        .Y      (Result)
    );

endmodule
