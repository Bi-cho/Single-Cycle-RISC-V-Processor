#!/usr/bin/env python3
"""Convierte una imagen binaria (objcopy -O binary) a formato $readmemh.

Uso:
    python bin2hex.py entrada.bin salida.hex [--word-addr 0x800]

Escribe una palabra de 32 bits (little endian) por línea. Con --word-addr
agrega una directiva '@<dirección>' al inicio para que $readmemh cargue
la imagen a partir de esa palabra de la memoria.
"""

import argparse


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("entrada")
    ap.add_argument("salida")
    ap.add_argument("--word-addr", type=lambda v: int(v, 0), default=0)
    args = ap.parse_args()

    data = open(args.entrada, "rb").read()
    data += b"\0" * (-len(data) % 4)
    with open(args.salida, "w", newline="\n") as f:
        f.write(f"@{args.word_addr:x}\n")
        for i in range(0, len(data), 4):
            f.write(f"{int.from_bytes(data[i:i + 4], 'little'):08x}\n")


if __name__ == "__main__":
    main()
