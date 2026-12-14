#!/usr/bin/env sh
# Compila las pruebas oficiales rv32ui de riscv-tests para el procesador
# uniciclo y deja las imágenes de memoria en programs/riscv-tests/.
#
# Uso (desde la raíz del repositorio):  sh tools/riscv-tests/build.sh
#
# Requiere un toolchain de GCC para RISC-V (por defecto el de xPack,
# riscv-none-elf-*) en el PATH; otro prefijo se elige con RISCV_PREFIX,
# por ejemplo RISCV_PREFIX=riscv64-unknown-elf-.
# Las imágenes generadas se guardan en el repositorio, así que la
# regresión (tools/regresion.sh) no necesita el toolchain.
set -eu
cd "$(dirname "$0")/../.."

PREFIX=${RISCV_PREFIX:-riscv-none-elf-}
PY=${PYTHON:-python}
SRC=build/riscv-tests
ENV=tools/riscv-tests/env
OUT=programs/riscv-tests
COMMIT=61d7d48      # versión de riscv-tests usada para las imágenes guardadas

if [ ! -d "$SRC/isa" ]; then
    git clone -q https://github.com/riscv-software-src/riscv-tests.git "$SRC"
    git -C "$SRC" checkout -q "$COMMIT"
fi

# Lista oficial de pruebas rv32ui (isa/rv32ui/Makefrag)
TESTS=$(sed -n '/^rv32ui_sc_tests/,/^$/p' "$SRC/isa/rv32ui/Makefrag" |
        sed 's/rv32ui_sc_tests = //; s/\\//g')

mkdir -p "$OUT" build/riscv-tests-elf
for t in $TESTS; do
    elf=build/riscv-tests-elf/rv32ui-$t.elf
    "${PREFIX}gcc" -march=rv32i_zicsr_zifencei -mabi=ilp32 -static -mcmodel=medany \
        -fvisibility=hidden -nostdlib -nostartfiles -mno-relax \
        -I"$ENV" -I"$SRC/isa/macros/scalar" -T"$ENV/link.ld" \
        "$SRC/isa/rv32ui/$t.S" -o "$elf"
    "${PREFIX}objcopy" -O binary -j .text "$elf" "$elf.text.bin"
    "${PREFIX}objcopy" -O binary -j .data "$elf" "$elf.data.bin"
    "${PREFIX}objdump" -d "$elf" > "$elf.dump"
    "$PY" tools/riscv-tests/bin2hex.py "$elf.text.bin" "$OUT/rv32ui-$t.imem.hex"
    # .data empieza en 0x2000 = palabra 0x800 de data_mem
    "$PY" tools/riscv-tests/bin2hex.py "$elf.data.bin" "$OUT/rv32ui-$t.dmem.hex" --word-addr 0x800
    echo "rv32ui-$t"
done
