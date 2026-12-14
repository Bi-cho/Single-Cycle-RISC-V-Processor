// ============================================================
// Proyecto: Procesador RISC-V Uniciclo (extensión RV32I)
//
// Testbench: integración genérica contra el modelo de referencia
//
// Descripción:
// Carga un programa en la memoria de instrucciones, lo ejecuta hasta
// el bucle final (un salto a sí mismo: el PC deja de cambiar) y compara
// x1..x31 y las 64 palabras de la memoria de datos contra los archivos
// que genera tools/rvref.py para el mismo programa.
//
// Archivos (plusargs, con valores por defecto):
//   +PROG=rv32i_alu_branch.hex        programa
//   +REGS=rv32i_alu_branch_regs.hex   registros esperados (x0..x31)
//   +MEM=rv32i_alu_branch_mem.hex     memoria de datos esperada
//   +MAX_CICLOS=2000                  límite de ciclos
//
// Antes de empezar pone el banco de registros en 0, igual que el
// modelo (el RTL no tiene reset en el RF).
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 10/12/2026  | Gabriel Fernández Hidalgo  | Primera versión
// ============================================================

`timescale 1ns/1ps

module rv32i_tb;
    logic clk = 0, reset = 1;

    string  prog  = "rv32i_alu_branch.hex";
    string  f_reg = "rv32i_alu_branch_regs.hex";
    string  f_mem = "rv32i_alu_branch_mem.hex";
    integer max_ciclos = 2000;

    logic [31:0] exp_regs [0:31];
    logic [31:0] exp_mem  [0:63];
    logic [31:0] pc_anterior;
    integer ciclos = 0, total = 0, fallos = 0;

    riscv_single_cycle dut (.clk(clk), .reset(reset));
    always #5 clk = ~clk;

    task automatic comparar(input string id, input logic [31:0] obtenido,
                            input logic [31:0] esperado);
        total++;
        if (obtenido !== esperado) begin
            fallos++;
            $display("%s FAIL esperado=%08h obtenido=%08h", id, esperado, obtenido);
        end
    endtask

    initial begin
        if ($value$plusargs("PROG=%s", prog)) ;
        if ($value$plusargs("REGS=%s", f_reg)) ;
        if ($value$plusargs("MEM=%s", f_mem)) ;
        if ($value$plusargs("MAX_CICLOS=%d", max_ciclos)) ;
        $display("Programa: %s", prog);

        // Cargar programa y valores esperados. Se espera #1 para que los
        // initial de instr_mem/data_mem (que cargan program.hex y ponen
        // ceros en t = 0) no sobrescriban lo que se carga aquí.
        #1;
        for (int i = 0; i < 64; i++) begin
            dut.u_imem.mem[i] = 32'h0;
            dut.u_dmem.mem[i] = 32'h0;
        end
        for (int r = 0; r < 32; r++) dut.u_rf.rf[r] = 32'h0;
        $readmemh(prog,  dut.u_imem.mem);
        $readmemh(f_reg, exp_regs);
        $readmemh(f_mem, exp_mem);

        // Reset de un ciclo
        @(posedge clk); #1;
        reset = 0;

        // Ejecutar hasta que el PC no cambie entre dos ciclos (bucle final
        // o Halt por ecall/ebreak)
        do begin
            pc_anterior = dut.PC;
            @(posedge clk); #1;
            ciclos++;
            if (ciclos >= max_ciclos)
                $fatal(1, "TIMEOUT: %0d ciclos sin llegar al bucle final (PC=%08h)", ciclos, dut.PC);
        end while (dut.PC !== pc_anterior);
        $display("Fin en PC=%08h después de %0d ciclos (%s)", dut.PC, ciclos,
                 dut.Halt ? "Halt: ecall/ebreak" : "bucle final");

        // Comparar estado final
        for (int r = 1; r < 32; r++)
            comparar($sformatf("REG x%0d", r), dut.u_rf.rf[r], exp_regs[r]);
        for (int m = 0; m < 64; m++)
            comparar($sformatf("MEM[0x%02h]", m * 4), dut.u_dmem.mem[m], exp_mem[m]);

        $display("RESUMEN RV32I (%s): total=%0d PASS=%0d FAIL=%0d", prog, total, total - fallos, fallos);
        if (fallos != 0) $fatal(1, "RV32I FAIL");
        $display("RV32I PASS");
        $finish;
    end
endmodule
