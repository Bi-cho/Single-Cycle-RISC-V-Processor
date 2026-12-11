#!/usr/bin/env sh
# Corre todos los testbenches con Icarus Verilog 12.
# Uso (desde la raíz del repositorio):  sh tools/regresion.sh
#
# 1. Regenera los .hex y los resultados esperados de programs/rv32i_*.s
#    con tools/rvasm.py y tools/rvref.py.
# 2. Compila y ejecuta cada testbench; un TB falla si imprime FAIL o
#    termina con $fatal.
set -u
cd "$(dirname "$0")/.."

PY=${PYTHON:-python}
OUT=${OUT:-build}
SRC="src/pkg/riscv_pkg.sv $(ls src/*.sv)"
mkdir -p "$OUT"

# ---- Programas RV32I y resultados esperados ----
for s in programs/rv32i_*.s; do
    b=${s%.s}
    "$PY" tools/rvasm.py "$s" -o "$b.hex" >/dev/null || exit 1
    "$PY" tools/rvref.py "$b.hex" --regs "${b}_regs.hex" --mem "${b}_mem.hex" >/dev/null || exit 1
done
cp programs/*.hex "$OUT"/

ok=0; bad=0
run() {  # run <top> [plusargs...]
    top=$1; shift
    log="$OUT/$top${1:+_$(echo "$1" | sed 's/.*=//; s/\.hex//')}.log"
    if iverilog -Wall -g2012 -s "$top" -o "$OUT/$top.vvp" $SRC "testbench/$top.sv" >"$log" 2>&1 &&
       (cd "$OUT" && vvp -n "$top.vvp" "$@") >>"$log" 2>&1 &&
       ! grep -Eq "(^| )FAIL( |$)" "$log"; then
        ok=$((ok + 1)); echo "PASS  $top $*"
    else
        bad=$((bad + 1)); echo "FAIL  $top $*   (ver $log)"
    fi
}

for tb in alu_tb branch_comp_tb control_unit_tb imm_gen_tb mux_tb mux3to1_tb \
          register_file_tb riscv_single_cycle_tb capitulo3_tb; do
    run "$tb"
done
for s in programs/rv32i_*.s; do
    b=$(basename "${s%.s}")
    run rv32i_tb "+PROG=$b.hex" "+REGS=${b}_regs.hex" "+MEM=${b}_mem.hex"
done

echo "Regresión: $ok PASS, $bad FAIL"
[ "$bad" -eq 0 ]
