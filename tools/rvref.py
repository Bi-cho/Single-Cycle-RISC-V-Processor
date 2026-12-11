#!/usr/bin/env python3
"""Modelo de referencia (ISS) de RV32I para generar los resultados esperados.

Uso:
    python tools/rvref.py programa.hex --regs esperado_regs.hex --mem esperado_mem.hex

Ejecuta el programa con la misma organización de memoria que el RTL:
  - memoria de instrucciones y de datos separadas, de 64 palabras cada una;
  - ambas se indexan con A[7:2], así que las direcciones se repiten cada 256 bytes.
La ejecución termina al encontrar un salto a sí mismo (p. ej. 'jal x0, 0'),
ecall o ebreak. Escribe x0..x31 y las 64 palabras de la memoria de datos en
formato $readmemh para que el testbench compare.
"""

import argparse
import sys

MASK = 0xFFFFFFFF
WORDS = 64


def sx(val, bits):
    """Extiende el signo de un valor de 'bits' bits."""
    val &= (1 << bits) - 1
    return val - (1 << bits) if val >> (bits - 1) else val


def s32(val):
    return sx(val, 32)


class RV32I:
    def __init__(self, program):
        self.imem = (program + [0] * WORDS)[:WORDS]
        self.dmem = [0] * WORDS
        self.x = [0] * 32
        self.pc = 0
        self.halt_reason = None

    # ---- memoria de datos (por bytes, little endian) ----
    def load(self, addr, size, signed):
        word = self.dmem[(addr >> 2) % WORDS]
        shift = (addr & 3) * 8
        val = (word >> shift) & ((1 << (8 * size)) - 1)
        return sx(val, 8 * size) & MASK if signed else val

    def store(self, addr, size, val):
        idx = (addr >> 2) % WORDS
        shift = (addr & 3) * 8
        m = ((1 << (8 * size)) - 1) << shift
        self.dmem[idx] = (self.dmem[idx] & ~m | (val << shift) & m) & MASK

    def step(self):
        ins = self.imem[(self.pc >> 2) % WORDS]
        op = ins & 0x7F
        rd = (ins >> 7) & 0x1F
        f3 = (ins >> 12) & 7
        rs1 = (ins >> 15) & 0x1F
        rs2 = (ins >> 20) & 0x1F
        f7 = ins >> 25
        a, b = self.x[rs1], self.x[rs2]
        imm_i = sx(ins >> 20, 12)
        imm_s = sx(((ins >> 25) << 5) | ((ins >> 7) & 0x1F), 12)
        imm_b = sx((((ins >> 31) & 1) << 12) | (((ins >> 7) & 1) << 11)
                   | (((ins >> 25) & 0x3F) << 5) | (((ins >> 8) & 0xF) << 1), 13)
        imm_j = sx((((ins >> 31) & 1) << 20) | (((ins >> 12) & 0xFF) << 12)
                   | (((ins >> 20) & 1) << 11) | (((ins >> 21) & 0x3FF) << 1), 21)
        imm_u = ins & 0xFFFFF000

        next_pc = (self.pc + 4) & MASK
        wb = None

        def alu(fn3, x, y, alt):
            sh = y & 0x1F
            return {
                0: (x - y) if alt else (x + y),
                1: x << sh,
                2: int(s32(x) < s32(y)),
                3: int(x < y),
                4: x ^ y,
                5: (s32(x) >> sh) if alt else (x >> sh),
                6: x | y,
                7: x & y,
            }[fn3] & MASK

        if op == 0x33 and (f7 == 0 or (f7 == 0x20 and f3 in (0, 5))):
            wb = alu(f3, a, b, f7 == 0x20)
        elif op == 0x13 and (f3 not in (1, 5) or f7 == 0 or (f3 == 5 and f7 == 0x20)):
            wb = alu(f3, a, imm_i & MASK, f3 == 5 and f7 == 0x20)
        elif op == 0x03 and f3 in (0, 1, 2, 4, 5):
            size = {0: 1, 1: 2, 2: 4, 4: 1, 5: 2}[f3]
            wb = self.load((a + imm_i) & MASK, size, f3 < 4)
        elif op == 0x23 and f3 in (0, 1, 2):
            self.store((a + imm_s) & MASK, 1 << f3, b)
        elif op == 0x63 and f3 not in (2, 3):
            taken = {
                0: a == b, 1: a != b, 4: s32(a) < s32(b),
                5: s32(a) >= s32(b), 6: a < b, 7: a >= b,
            }[f3]
            if taken:
                next_pc = (self.pc + imm_b) & MASK
        elif op == 0x6F:
            wb = next_pc
            next_pc = (self.pc + imm_j) & MASK
        elif op == 0x67 and f3 == 0:
            wb = next_pc
            next_pc = (a + imm_i) & MASK & ~1
        elif op == 0x37:
            wb = imm_u
        elif op == 0x17:
            wb = (self.pc + imm_u) & MASK
        elif op == 0x0F:
            pass                                    # fence: NOP
        elif op == 0x73 and ins in (0x00000073, 0x00100073):
            self.halt_reason = "ecall" if ins == 0x73 else "ebreak"
            return
        # cualquier otra instrucción: no soportada, se comporta como NOP

        if wb is not None and rd != 0:
            self.x[rd] = wb & MASK
        if next_pc == self.pc:
            self.halt_reason = "bucle final"
        self.pc = next_pc

    def run(self, max_steps):
        for n in range(max_steps):
            self.step()
            if self.halt_reason:
                return n + 1
        raise RuntimeError(f"no terminó en {max_steps} instrucciones")


def read_hex(path):
    with open(path) as f:
        return [int(t, 16) for line in f for t in line.split("//")[0].split()]


def write_hex(path, words):
    with open(path, "w", newline="\n") as f:
        for w in words:
            f.write(f"{w & MASK:08x}\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("program")
    ap.add_argument("--regs", required=True)
    ap.add_argument("--mem", required=True)
    ap.add_argument("--max-steps", type=int, default=1000)
    args = ap.parse_args()
    cpu = RV32I(read_hex(args.program))
    try:
        steps = cpu.run(args.max_steps)
    except RuntimeError as e:
        sys.exit(f"{args.program}: {e}")
    write_hex(args.regs, cpu.x)
    write_hex(args.mem, cpu.dmem)
    print(f"{args.program}: {steps} instrucciones, fin por {cpu.halt_reason}, PC final = {cpu.pc:#010x}")


if __name__ == "__main__":
    main()
