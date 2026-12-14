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
// beq, bne, bge, jal (Cap. 3); la extensión RV32I agrega el resto de
// operaciones tipo R/I, las 6 bifurcaciones, lui y auipc (mux de SrcA:
// RD1, PC o 0), jalr, loads/stores de byte y halfword (data_mem recibe
// funct3), fence (NOP) y ecall/ebreak (Halt congela el PC). El PC elige entre PC+4, PC+ImmExt y
// {ALUResult[31:1], 0} (jalr) según PCSrc. jal y jalr escriben PC+4
// en rd mediante ResultSrc=10.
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
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 3: mux de SrcA (RD1 / PC / 0) para lui y auipc; RD1 separado de SrcA
// 12/12/2026  | Gabriel Fernández Hidalgo  | Paso 4: jalr; PCSrc de 2 bits y mux del PC de 3 entradas
// 13/12/2026  | Gabriel Fernández Hidalgo  | Pasos 5 y 6: funct3 a data_mem; Halt congela el PC
// 13/12/2026  | Gabriel Fernández Hidalgo  | Parámetros IMEM_WORDS y DMEM_WORDS (64 por defecto)
//
// ============================================================

// ============================================================
// ENTRADAS
// ------------------------------------------------------------
// clk   : Reloj. Todo el estado se actualiza en posedge clk.
// reset : Reset síncrono activo en alto. Solo afecta al PC (PC=0) y
//         saca al procesador del estado Halt.
//
// SALIDAS
// ------------------------------------------------------------
// (ninguna externa; el estado se observa por jerarquía desde el TB)
// ============================================================

module riscv_single_cycle
    import riscv_pkg::*;
#(
    parameter int IMEM_WORDS = 64,      // tamaño de las memorias en palabras
    parameter int DMEM_WORDS = 64       // (potencias de 2)
)(
    input  logic clk,
    input  logic reset
);

    // ========================================================
    // SEÑALES INTERNAS (nombres fijos del contrato / diagrama)
    // ========================================================
    logic [31:0] PC;
    logic [31:0] PCPlus4;
    logic [31:0] PCTarget;
    logic [31:0] JalrTarget;
    logic [31:0] PCNext;
    logic [31:0] Instr;
    logic [31:0] RD1;
    logic [31:0] SrcA;
    logic [31:0] WriteData;
    logic [31:0] ImmExt;
    logic [31:0] SrcB;
    logic [31:0] ALUResult;
    logic [31:0] ReadData;
    logic [31:0] Result;

    // Señales de control
    logic        RegWrite;
    logic [1:0]  ALUSrcA;
    logic        ALUSrc;
    logic        MemWrite;
    logic [1:0]  ResultSrc;
    logic [2:0]  ImmSrc;
    logic [3:0]  ALUControl;
    logic        Branch;
    logic        Jump;
    logic        Jalr;
    logic        Halt;

    // Señales de bifurcación / salto
    logic        BranchCond;
    logic [1:0]  PCSrc;

    // ========================================================
    // SUMADORES Y LÓGICA DE SIGUIENTE PC
    // ========================================================
    assign PCPlus4  = PC + 32'd4;
    assign PCTarget   = PC + ImmExt;
    assign JalrTarget = {ALUResult[31:1], 1'b0};   // (rs1 + imm) & ~1

    // 00 = PC+4, 01 = PCTarget, 10 = JalrTarget (pc_src_e). La unidad de
    // control nunca activa Jalr junto con Jump o Branch, así que basta
    // con concatenar; el código 11 no ocurre.
    assign PCSrc = {Jalr, Jump | (Branch & BranchCond)};

    // =========================================================================
    // INSTANCIAS (nombres y conexiones fijas del diagrama general del programa)
    // =========================================================================

    // Program Counter
    program_counter u_pc (
        .clk    (clk),
        .reset  (reset),
        .PCNext (PCNext),
        .Halt   (Halt),
        .PC     (PC)
    );

    // Memoria de instrucciones
    instr_mem #(.WORDS(IMEM_WORDS)) u_imem (
        .A  (PC),
        .RD (Instr)
    );

    // Unidad de control
    control_unit u_ctrl (
        .op         (Instr[6:0]),
        .funct3     (Instr[14:12]),
        .funct7     (Instr[31:25]),
        .rs2        (Instr[24:20]),
        .RegWrite   (RegWrite),
        .ALUSrcA    (ALUSrcA),
        .ALUSrc     (ALUSrc),
        .MemWrite   (MemWrite),
        .ResultSrc  (ResultSrc),
        .ImmSrc     (ImmSrc),
        .ALUControl (ALUControl),
        .Branch     (Branch),
        .Jump       (Jump),
        .Jalr       (Jalr),
        .Halt       (Halt)
    );

    // Banco de registros
    register_file u_rf (
        .clk      (clk),
        .A1       (Instr[19:15]),
        .A2       (Instr[24:20]),
        .A3       (Instr[11:7]),
        .WD3      (Result),
        .RegWrite (RegWrite),
        .RD1      (RD1),
        .RD2      (WriteData)
    );

    // Generador de inmediatos
    imm_gen u_imm (
        .Instr  (Instr),
        .ImmSrc (ImmSrc),
        .ImmExt (ImmExt)
    );

    // MUX SrcA: 00 = RD1, 01 = PC (auipc), 10 = 0 (lui)
    mux3to1 u_mux_srca (
        .A      (RD1),
        .B      (PC),
        .C      (32'b0),
        .Select (ALUSrcA),
        .Y      (SrcA)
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
        .A          (RD1),
        .B          (WriteData),
        .funct3     (Instr[14:12]),
        .BranchCond (BranchCond)
    );

    // MUX del siguiente PC: 00 = PC+4, 01 = PCTarget, 10 = JalrTarget
    mux3to1 u_mux_pc (
        .A      (PCPlus4),
        .B      (PCTarget),
        .C      (JalrTarget),
        .Select (PCSrc),
        .Y      (PCNext)
    );

    // Memoria de datos
    data_mem #(.WORDS(DMEM_WORDS)) u_dmem (
        .clk    (clk),
        .WE     (MemWrite),
        .funct3 (Instr[14:12]),
        .A      (ALUResult),
        .WD     (WriteData),
        .RD     (ReadData)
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
