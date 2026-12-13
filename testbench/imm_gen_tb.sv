// ============================================================
// Proyecto: Procesador RISC-V Uniciclo
// Curso: Diseño de Sistemas Digitales
// Grupo: Sámara
//
// Testbench: Immediate Generator
//
// Descripción:
// Verifica la generación y extensión de los valores inmediatos.
// Casos:
//   IMM-01..04 : formatos I y S del Cap. 1 (regresión).
//   IMM-05..09 : formato B (Cap. 3). Positivo, negativo, bit 11
//                (viene de Instr[7]), campos medios en 1 y mínimo -4096.
//   IMM-10..14 : formato J (Cap. 3). Positivo, negativo, bit 11
//                (viene de Instr[20]), bit 12 (viene de Instr[19:12])
//                y jal x0, 0 (fin de los programas).
// Las codificaciones se calcularon con los campos del formato RISC-V
// (ver comentario de cada caso) y se pueden revisar en Ripes o rvcodec.js.
//
// Autor / Verification Engineer:
// Nombre: Andrés Rojas Viquez
// Fecha de primera versión: 21/10/2026
//
// Historial de modificaciones:
// ------------------------------------------------------------
// Fecha       | Autor              | Descripción
// ------------------------------------------------------------
// 21/10/2026| Andrés Rojas Viquez | Primera versión
// 21/10/2026 | Andrés Rojas Viquez  | Borrador de pruebas automaticas
// 21/10/2026 | Andrés Rojas Viquez  | Simplificacion a las pruebas minimas del enunciado
// 27/11/2026 | Gabriel Fernández Hidalgo | Cap. 3: casos B y J (IMM-05 a IMM-14)
//
// ============================================================

`timescale 1ns/1ps

module imm_gen_tb;
    logic [31:0] Instr, ImmExt;
    logic [2:0] ImmSrc;

    imm_gen dut (.Instr(Instr), .ImmSrc(ImmSrc), .ImmExt(ImmExt));

    initial begin
        // IMM-01: I-type positivo, addi x2, x1, 5.
        Instr = 32'h00508113; ImmSrc = 3'b000;
        #10;
        $display("IMM-01 esperado=ImmExt=00000005 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'd5) $display("IMM-01 PASS");
        else $display("IMM-01 FAIL");

        // IMM-02: I-type negativo, addi x2, x1, -1.
        Instr = 32'hFFF08113; ImmSrc = 3'b000;
        #10;
        $display("IMM-02 esperado=ImmExt=ffffffff obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'hFFFFFFFF) $display("IMM-02 PASS");
        else $display("IMM-02 FAIL");

        // IMM-03: S-type positivo, sw x2, 37(x1).
        Instr = 32'h0220A2A3; ImmSrc = 3'b001;
        #10;
        $display("IMM-03 esperado=ImmExt=00000025 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'd37) $display("IMM-03 PASS");
        else $display("IMM-03 FAIL");

        // IMM-04: S-type negativo, sw x2, -16(x1).
        Instr = 32'hFE20A823; ImmSrc = 3'b001;
        #10;
        $display("IMM-04 esperado=ImmExt=fffffff0 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'hFFFFFFF0) $display("IMM-04 PASS");
        else $display("IMM-04 FAIL");

        // ================= Cap. 3: formato B (ImmSrc = 10) =================
        // IMM-05: B positivo, beq x1, x2, +8.
        Instr = 32'h00208463; ImmSrc = 3'b010;
        #10;
        $display("IMM-05 esperado=ImmExt=00000008 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h00000008) $display("IMM-05 PASS");
        else $display("IMM-05 FAIL");

        // IMM-06: B negativo, bne x6, x0, -8 (bucle hacia atrás).
        Instr = 32'hFE031CE3; ImmSrc = 3'b010;
        #10;
        $display("IMM-06 esperado=ImmExt=fffffff8 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'hFFFFFFF8) $display("IMM-06 PASS");
        else $display("IMM-06 FAIL");

        // IMM-07: B con solo el bit 11, bge x5, x7, +2048. Instr[7] = 1 debe ir al bit 11.
        Instr = 32'h0072D0E3; ImmSrc = 3'b010;
        #10;
        $display("IMM-07 esperado=ImmExt=00000800 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h00000800) $display("IMM-07 PASS");
        else $display("IMM-07 FAIL");

        // IMM-08: B con imm[10:1] en 1, beq x1, x2, +2046. Revisa Instr[30:25] e Instr[11:8].
        Instr = 32'h7E208F63; ImmSrc = 3'b010;
        #10;
        $display("IMM-08 esperado=ImmExt=000007fe obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h000007FE) $display("IMM-08 PASS");
        else $display("IMM-08 FAIL");

        // IMM-09: B mínimo, beq x0, x0, -4096. Solo Instr[31] = 1 en el inmediato.
        Instr = 32'h80000063; ImmSrc = 3'b010;
        #10;
        $display("IMM-09 esperado=ImmExt=fffff000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'hFFFFF000) $display("IMM-09 PASS");
        else $display("IMM-09 FAIL");


        // ================= Cap. 3: formato J (ImmSrc = 11) =================
        // IMM-10: J positivo, jal x1, +8.
        Instr = 32'h008000EF; ImmSrc = 3'b011;
        #10;
        $display("IMM-10 esperado=ImmExt=00000008 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h00000008) $display("IMM-10 PASS");
        else $display("IMM-10 FAIL");

        // IMM-11: J negativo, jal x0, -12.
        Instr = 32'hFF5FF06F; ImmSrc = 3'b011;
        #10;
        $display("IMM-11 esperado=ImmExt=fffffff4 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'hFFFFFFF4) $display("IMM-11 PASS");
        else $display("IMM-11 FAIL");

        // IMM-12: J con solo el bit 11, jal x0, +2048. Instr[20] = 1 debe ir al bit 11.
        Instr = 32'h0010006F; ImmSrc = 3'b011;
        #10;
        $display("IMM-12 esperado=ImmExt=00000800 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h00000800) $display("IMM-12 PASS");
        else $display("IMM-12 FAIL");

        // IMM-13: J con solo el bit 12, jal x0, +4096. Instr[12] = 1 debe ir al bit 12.
        Instr = 32'h0000106F; ImmSrc = 3'b011;
        #10;
        $display("IMM-13 esperado=ImmExt=00001000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h00001000) $display("IMM-13 PASS");
        else $display("IMM-13 FAIL");

        // IMM-14: J cero, jal x0, 0 (0x0000006F, fin de los programas).
        Instr = 32'h0000006F; ImmSrc = 3'b011;
        #10;
        $display("IMM-14 esperado=ImmExt=00000000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h00000000) $display("IMM-14 PASS");
        else $display("IMM-14 FAIL");

        // ================= Paso 3: formato U (ImmSrc = 100) =================
        // IMM-15: U, lui x1, 0x12345.
        Instr = 32'h123450B7; ImmSrc = 3'b100;
        #10;
        $display("IMM-15 esperado=ImmExt=12345000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h12345000) $display("IMM-15 PASS");
        else $display("IMM-15 FAIL");

        // IMM-16: U, lui x1, 0xFFFFF.
        Instr = 32'hFFFFF0B7; ImmSrc = 3'b100;
        #10;
        $display("IMM-16 esperado=ImmExt=fffff000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'hFFFFF000) $display("IMM-16 PASS");
        else $display("IMM-16 FAIL");

        // IMM-17: U, auipc x5, 0x80000.
        Instr = 32'h80000297; ImmSrc = 3'b100;
        #10;
        $display("IMM-17 esperado=ImmExt=80000000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h80000000) $display("IMM-17 PASS");
        else $display("IMM-17 FAIL");

        // IMM-18: U, lui x14, 0x000F8.
        Instr = 32'h000F8737; ImmSrc = 3'b100;
        #10;
        $display("IMM-18 esperado=ImmExt=000f8000 obtenido=ImmExt=%h", ImmExt);
        if (ImmExt === 32'h000F8000) $display("IMM-18 PASS");
        else $display("IMM-18 FAIL");

        $finish;
    end
endmodule
