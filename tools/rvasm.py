#!/usr/bin/env python3
"""Ensamblador mínimo de RV32I para los programas de prueba del procesador.

Uso:
    python tools/rvasm.py programa.s -o programa.hex

Soporta las 40 instrucciones de RV32I (sin pseudoinstrucciones), etiquetas,
comentarios con '#', y la directiva '.word'. Las directivas .text, .globl,
.option y .align se ignoran. Escribe una palabra de 32 bits por línea en
hexadecimal (formato de $readmemh).
"""

import argparse
import re
import sys

ABI = {
    "zero": 0, "ra": 1, "sp": 2, "gp": 3, "tp": 4, "t0": 5, "t1": 6, "t2": 7,
    "s0": 8, "fp": 8, "s1": 9, "a0": 10, "a1": 11, "a2": 12, "a3": 13,
    "a4": 14, "a5": 15, "a6": 16, "a7": 17, "s2": 18, "s3": 19, "s4": 20,
    "s5": 21, "s6": 22, "s7": 23, "s8": 24, "s9": 25, "s10": 26, "s11": 27,
    "t3": 28, "t4": 29, "t5": 30, "t6": 31,
}

# mnemónico -> (opcode, funct3, funct7)
R_OPS = {
    "add": (0x33, 0, 0x00), "sub": (0x33, 0, 0x20), "sll": (0x33, 1, 0x00),
    "slt": (0x33, 2, 0x00), "sltu": (0x33, 3, 0x00), "xor": (0x33, 4, 0x00),
    "srl": (0x33, 5, 0x00), "sra": (0x33, 5, 0x20), "or": (0x33, 6, 0x00),
    "and": (0x33, 7, 0x00),
}
I_ALU = {
    "addi": (0x13, 0), "slti": (0x13, 2), "sltiu": (0x13, 3),
    "xori": (0x13, 4), "ori": (0x13, 6), "andi": (0x13, 7),
}
I_SHIFT = {"slli": (0x13, 1, 0x00), "srli": (0x13, 5, 0x00), "srai": (0x13, 5, 0x20)}
LOADS = {"lb": 0, "lh": 1, "lw": 2, "lbu": 4, "lhu": 5}
STORES = {"sb": 0, "sh": 1, "sw": 2}
BRANCHES = {"beq": 0, "bne": 1, "blt": 4, "bge": 5, "bltu": 6, "bgeu": 7}
FIXED = {"ecall": 0x00000073, "ebreak": 0x00100073, "fence": 0x0FF0000F}


class AsmError(Exception):
    pass


def reg(tok):
    tok = tok.strip().lower()
    if tok in ABI:
        return ABI[tok]
    m = re.fullmatch(r"x(\d+)", tok)
    if m and int(m.group(1)) < 32:
        return int(m.group(1))
    raise AsmError(f"registro inválido: {tok!r}")


def num(tok):
    try:
        return int(tok.strip(), 0)
    except ValueError:
        raise AsmError(f"número inválido: {tok!r}")


def check_signed(val, bits, what):
    lo, hi = -(1 << (bits - 1)), (1 << (bits - 1)) - 1
    if not lo <= val <= hi:
        raise AsmError(f"{what} fuera de rango ({bits} bits con signo): {val}")
    return val & ((1 << bits) - 1)


def mem_operand(tok):
    m = re.fullmatch(r"\s*(-?\w*)\s*\(\s*(\w+)\s*\)\s*", tok)
    if not m:
        raise AsmError(f"operando de memoria inválido: {tok!r}")
    off = num(m.group(1)) if m.group(1) else 0
    return off, reg(m.group(2))


def enc_r(op, f3, f7, rd, rs1, rs2):
    return (f7 << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_i(op, f3, rd, rs1, imm):
    return (check_signed(imm, 12, "inmediato I") << 20) | (rs1 << 15) | (f3 << 12) | (rd << 7) | op


def enc_s(op, f3, rs1, rs2, imm):
    u = check_signed(imm, 12, "inmediato S")
    return ((u >> 5) << 25) | (rs2 << 20) | (rs1 << 15) | (f3 << 12) | ((u & 0x1F) << 7) | op


def enc_b(f3, rs1, rs2, off):
    if off % 2:
        raise AsmError(f"offset de bifurcación impar: {off}")
    u = check_signed(off, 13, "offset B")
    return (((u >> 12) & 1) << 31) | (((u >> 5) & 0x3F) << 25) | (rs2 << 20) | (rs1 << 15) \
        | (f3 << 12) | (((u >> 1) & 0xF) << 8) | (((u >> 11) & 1) << 7) | 0x63


def enc_j(rd, off):
    if off % 2:
        raise AsmError(f"offset de salto impar: {off}")
    u = check_signed(off, 21, "offset J")
    return (((u >> 20) & 1) << 31) | (((u >> 1) & 0x3FF) << 21) | (((u >> 11) & 1) << 20) \
        | (((u >> 12) & 0xFF) << 12) | (rd << 7) | 0x6F


def enc_u(op, rd, imm):
    if not 0 <= imm <= 0xFFFFF:
        raise AsmError(f"inmediato U fuera de rango (0..0xFFFFF): {imm}")
    return (imm << 12) | (rd << 7) | op


def tokenize(text):
    """Devuelve lista de (num_línea, mnemónico, [operandos]) y dict de etiquetas."""
    items, labels, pc = [], {}, 0
    for n, raw in enumerate(text.splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        while True:
            m = re.match(r"([A-Za-z_.][\w.]*)\s*:\s*(.*)", line)
            if not m:
                break
            if m.group(1) in labels:
                raise AsmError(f"línea {n}: etiqueta repetida {m.group(1)!r}")
            labels[m.group(1)] = pc
            line = m.group(2).strip()
        if not line:
            continue
        parts = line.split(None, 1)
        mnem = parts[0].lower()
        ops = [o.strip() for o in parts[1].split(",")] if len(parts) > 1 else []
        if mnem in (".text", ".globl", ".global", ".option", ".align", ".section"):
            continue
        items.append((n, mnem, ops, pc))
        pc += 4
    return items, labels


def target(tok, labels, pc):
    tok = tok.strip()
    if tok in labels:
        return labels[tok] - pc
    return num(tok)


def assemble(text):
    items, labels = tokenize(text)
    words = []
    for n, mnem, ops, pc in items:
        try:
            def need(k):
                if len(ops) != k:
                    raise AsmError(f"{mnem} espera {k} operandos, recibió {len(ops)}")

            if mnem == ".word":
                need(1)
                words.append(num(ops[0]) & 0xFFFFFFFF)
            elif mnem in R_OPS:
                need(3)
                op, f3, f7 = R_OPS[mnem]
                words.append(enc_r(op, f3, f7, reg(ops[0]), reg(ops[1]), reg(ops[2])))
            elif mnem in I_ALU:
                need(3)
                op, f3 = I_ALU[mnem]
                words.append(enc_i(op, f3, reg(ops[0]), reg(ops[1]), num(ops[2])))
            elif mnem in I_SHIFT:
                need(3)
                op, f3, f7 = I_SHIFT[mnem]
                sh = num(ops[2])
                if not 0 <= sh <= 31:
                    raise AsmError(f"shamt fuera de rango: {sh}")
                words.append(enc_r(op, f3, f7, reg(ops[0]), reg(ops[1]), sh))
            elif mnem in LOADS:
                need(2)
                off, rs1 = mem_operand(ops[1])
                words.append(enc_i(0x03, LOADS[mnem], reg(ops[0]), rs1, off))
            elif mnem in STORES:
                need(2)
                off, rs1 = mem_operand(ops[1])
                words.append(enc_s(0x23, STORES[mnem], rs1, reg(ops[0]), off))
            elif mnem in BRANCHES:
                need(3)
                words.append(enc_b(BRANCHES[mnem], reg(ops[0]), reg(ops[1]),
                                   target(ops[2], labels, pc)))
            elif mnem == "jal":
                need(2)
                words.append(enc_j(reg(ops[0]), target(ops[1], labels, pc)))
            elif mnem == "jalr":
                if len(ops) == 2:          # jalr rd, imm(rs1)
                    off, rs1 = mem_operand(ops[1])
                else:                       # jalr rd, rs1, imm
                    need(3)
                    rs1, off = reg(ops[1]), num(ops[2])
                words.append(enc_i(0x67, 0, reg(ops[0]), rs1, off))
            elif mnem in ("lui", "auipc"):
                need(2)
                words.append(enc_u(0x37 if mnem == "lui" else 0x17, reg(ops[0]), num(ops[1])))
            elif mnem in FIXED:
                need(0)
                words.append(FIXED[mnem])
            else:
                raise AsmError(f"instrucción desconocida: {mnem!r}")
        except AsmError as e:
            raise AsmError(f"línea {n}: {e}") from None
    return words


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("source")
    ap.add_argument("-o", "--output", required=True)
    args = ap.parse_args()
    with open(args.source, encoding="utf-8") as f:
        try:
            words = assemble(f.read())
        except AsmError as e:
            sys.exit(f"{args.source}: {e}")
    with open(args.output, "w", newline="\n") as f:
        for w in words:
            f.write(f"{w:08x}\n")
    print(f"{args.output}: {len(words)} palabras")


if __name__ == "__main__":
    main()
