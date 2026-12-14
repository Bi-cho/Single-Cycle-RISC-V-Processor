// ============================================================
// Proyecto: Procesador RISC-V Uniciclo (extensión RV32I)
//
// Testbench: riscv-tests (rv32ui)
//
// Descripción:
// Ejecuta una prueba oficial de riscv-tests compilada con el entorno
// de tools/riscv-tests/env (ver tools/riscv-tests/build.sh).
//   - Instancia el procesador con memorias de 4096 palabras (16 KB):
//     el código empieza en 0x0000 y los datos en 0x2000.
//   - Carga +IMEM (código) y +DMEM (datos, con directiva @800).
//   - Corre hasta que ecall activa Halt y lee el resultado en gp (x3):
//       gp == 1            -> PASS
//       gp == (n << 1) | 1 -> FAIL en la prueba n
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor                      | Descripción
// ------------------------------------------------------------
// 13/12/2026  | Gabriel Fernández Hidalgo  | Primera versión
// ============================================================

`timescale 1ns/1ps

module riscv_tests_tb;
    localparam int WORDS = 4096;

    logic clk = 0, reset = 1;
    string  f_imem = "rv32ui-simple.imem.hex";
    string  f_dmem = "rv32ui-simple.dmem.hex";
    string  nombre;
    integer max_ciclos = 100000;
    integer ciclos = 0;
    logic [31:0] gp;

    riscv_single_cycle #(.IMEM_WORDS(WORDS), .DMEM_WORDS(WORDS)) dut (.clk(clk), .reset(reset));
    always #5 clk = ~clk;

    initial begin
        if ($value$plusargs("IMEM=%s", f_imem)) ;
        if ($value$plusargs("DMEM=%s", f_dmem)) ;
        if ($value$plusargs("MAX_CICLOS=%d", max_ciclos)) ;
        nombre = f_imem.substr(0, f_imem.len() - 10);   // quita ".imem.hex"

        // Igual que rv32i_tb: esperar a que terminen los initial de las
        // memorias antes de cargar.
        #1;
        for (int i = 0; i < WORDS; i++) begin
            dut.u_imem.mem[i] = 32'h0;
            dut.u_dmem.mem[i] = 32'h0;
        end
        for (int r = 0; r < 32; r++) dut.u_rf.rf[r] = 32'h0;
        $readmemh(f_imem, dut.u_imem.mem);
        $readmemh(f_dmem, dut.u_dmem.mem);

        @(posedge clk); #1;
        reset = 0;

        while (!dut.Halt) begin
            @(posedge clk); #1;
            ciclos++;
            if (ciclos >= max_ciclos)
                $fatal(1, "%s TIMEOUT: %0d ciclos sin ecall (PC=%08h)", nombre, ciclos, dut.PC);
        end

        gp = dut.u_rf.rf[3];
        if (gp === 32'd1) begin
            $display("%s PASS (%0d ciclos)", nombre, ciclos);
        end else begin
            $display("%s FAIL en la prueba %0d (gp=%08h, PC=%08h, %0d ciclos)",
                     nombre, gp >> 1, gp, dut.PC, ciclos);
            $fatal(1, "RISCV-TESTS FAIL");
        end
        $finish;
    end
endmodule
