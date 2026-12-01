// ============================================================
// Proyecto: Procesador RISC-V Uniciclo - Capitulo 3, Grupo 2
// Curso: Diseno de Sistemas Digitales EL-3310 | Grupo: Samara
// Testbench: Integracion de beq, bne, bge y jal
// Descripcion: Ejecuta programs/capitulo3.hex y verifica la traza
// del PC, resultados, x0, reset y ausencia de escrituras indebidas.
// Entradas: reloj y reset generados aqui; programa y datos iniciales.
// Salidas: esperado/obtenido y PASS/FAIL por caso, resumen final.
// Responsable de verificacion: Andres Rojas Viquez
// Primera version: 30/11/2026
// Historial: 30/11/2026 | Andres Rojas Viquez | Verificacion Cap. 3
// ============================================================
`timescale 1ns/1ps

module capitulo3_tb;
    logic clk = 0, reset = 1;
    integer total = 0, fallos = 0;
    integer i;
    logic [31:0] registros_antes [1:31];
    logic [31:0] memoria_antes [0:63];

    riscv_single_cycle dut (.clk(clk), .reset(reset));
    always #5 clk = ~clk;

    task automatic comprobar(input string id,
                              input logic [31:0] obtenido,
                              input logic [31:0] esperado);
        total = total + 1;
        if (obtenido === esperado)
            $display("%s esperado=%08h obtenido=%08h PASS", id, esperado, obtenido);
        else begin
            fallos = fallos + 1;
            $display("%s esperado=%08h obtenido=%08h FAIL", id, esperado, obtenido);
        end
    endtask

    task automatic guardar_estado;
        for (integer r = 1; r < 32; r = r + 1)
            registros_antes[r] = dut.u_rf.rf[r];
        for (integer m = 0; m < 64; m = m + 1)
            memoria_antes[m] = dut.u_dmem.mem[m];
    endtask

    task automatic sin_escrituras(input string id);
        logic correcto;
        correcto = 1;
        for (integer r = 1; r < 32; r = r + 1)
            if (dut.u_rf.rf[r] !== registros_antes[r]) correcto = 0;
        for (integer m = 0; m < 64; m = m + 1)
            if (dut.u_dmem.mem[m] !== memoria_antes[m]) correcto = 0;
        comprobar(id, {31'b0, correcto}, 32'd1);
    endtask

    // Cada paso comienza y termina con reloj bajo. El estado se observa
    // despues de las escrituras sincronas. Los PC esperados son constantes,
    // calculadas del programa, independientes de las salidas del procesador.
    task automatic paso(input string id,
                         input logic [31:0] pc_actual,
                         input logic [31:0] pc_siguiente,
                         input logic sin_escribir);
        #1;
        comprobar({id, "-PC-ANTES"}, dut.u_pc.PC, pc_actual);
        if (sin_escribir) guardar_estado();
        @(posedge clk);
        #1;
        comprobar({id, "-PC-DESPUES"}, dut.u_pc.PC, pc_siguiente);
        if (sin_escribir) sin_escrituras({id, "-SIN-ESCRITURAS"});
        @(negedge clk);
    endtask

    // Maximo 100 ciclos: evita simulaciones infinitas incluso ante un fallo.
    initial begin
        #1000;
        $fatal(1, "C3-TIMEOUT FAIL: limite de 100 ciclos");
    end

    initial begin
        // No ejecutar una instruccion util durante reset: solo reinicia PC.
        #1;
        for (i = 0; i < 64; i = i + 1) dut.u_imem.mem[i] = 0;
        @(posedge clk);
        #1;
        comprobar("C3-RESET-INICIAL", dut.u_pc.PC, 0);
        @(negedge clk);
        $readmemh("capitulo3.hex", dut.u_imem.mem, 0, 31);
        dut.u_dmem.mem[60] = 32'h80000000;
        dut.u_dmem.mem[61] = 32'h7fffffff;
        reset = 0;

        paso("C3-INI-1",       0,   4, 0);
        paso("C3-INI-2",       4,   8, 0);
        paso("C3-INI-NEG",     8,  12, 0);
        paso("C3-INI-OMISION",12,  16, 0);
        paso("C3-BEQ-T",      16,  24, 1);
        paso("C3-BEQ-NT",     24,  28, 1);
        paso("C3-BNE-T",      28,  36, 1);
        paso("C3-BNE-NT",     36,  40, 1);
        paso("C3-BGE-NEG",    40,  44, 1);
        paso("C3-BGE-POS",    44,  52, 1);
        paso("C3-LW-MIN",     52,  56, 0);
        comprobar("C3-MIN", dut.u_rf.rf[8], 32'h80000000);
        paso("C3-LW-MAX",     56,  60, 0);
        comprobar("C3-MAX", dut.u_rf.rf[9], 32'h7fffffff);
        paso("C3-BGE-MIN",    60,  64, 1);
        paso("C3-BGE-MAX",    64,  72, 1);
        paso("C3-JAL",        72,  80, 0);
        comprobar("C3-JAL-RETORNO", dut.u_rf.rf[5], 76);
        paso("C3-BUCLE-INI",  80,  84, 0);
        paso("C3-BUCLE-DEC1", 84,  88, 0);
        paso("C3-BUCLE-T",    88,  84, 1);
        paso("C3-BUCLE-DEC2", 84,  88, 0);
        paso("C3-BUCLE-NT",   88,  92, 1);
        comprobar("C3-BUCLE-RESULTADO", dut.u_rf.rf[6], 0);
        paso("C3-X0-ADDI",    92,  96, 1);
        paso("C3-X0-JAL",     96, 104, 1);
        paso("C3-X0-LECTURA",104, 108, 0);
        comprobar("C3-X0", dut.u_rf.rf[10], 0);
        paso("C3-SW-BUCLE",  108, 112, 0);
        comprobar("C3-MEM-BUCLE", dut.u_dmem.mem[56], 0);
        paso("C3-NO-SOPORTADA",112,116,1);
        paso("C3-SW-ENLACE", 116, 120, 0);
        comprobar("C3-MEM-ENLACE", dut.u_dmem.mem[57], 76);
        paso("C3-MARCADOR",  120, 124, 0);
        comprobar("C3-FINALIZACION", dut.u_rf.rf[11], 1);
        comprobar("C3-OMISIONES", dut.u_rf.rf[4], 0);
        paso("C3-FIN",       124, 124, 1);

        // Comprobar reset desde PC no nulo sin exigir reset del RF.
        for (i = 0; i < 64; i = i + 1) dut.u_imem.mem[i] = 0;
        reset = 1;
        #1;
        guardar_estado();
        @(posedge clk);
        #1;
        comprobar("C3-RESET-FINAL", dut.u_pc.PC, 0);
        sin_escrituras("C3-RESET-SIN-ESCRITURAS");
        $display("RESUMEN C3: total=%0d PASS=%0d FAIL=%0d", total, total-fallos, fallos);
        if (fallos != 0) $fatal(1, "CAPITULO 3 FAIL");
        $display("CAPITULO 3 PASS");
        $finish;
    end
endmodule
