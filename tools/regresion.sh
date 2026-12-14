#!/usr/bin/env sh
# Corre todos los testbenches con Icarus Verilog 12.
# Uso (desde la raíz del repositorio):  sh tools/regresion.sh
#
# 1. Regenera los .hex y los resultados esperados de programs/rv32i_*.s
#    con tools/rvasm.py y tools/rvref.py.
# 2. Compila y ejecuta cada testbench; un TB falla si imprime FAIL o
#    termina con $fatal.
# 3. Corre las pruebas oficiales rv32ui (programs/riscv-tests, generadas
#    con tools/riscv-tests/build.sh). fence_i y ma_data son fallos
#    esperados (XFAIL): Zifencei y accesos desalineados no se soportan.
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

# ---- riscv-tests rv32ui ----
XFAIL="fence_i ma_data"
if ls programs/riscv-tests/*.imem.hex >/dev/null 2>&1; then
    cp programs/riscv-tests/*.hex "$OUT"/
    if iverilog -Wall -g2012 -s riscv_tests_tb -o "$OUT/riscv_tests_tb.vvp" $SRC \
            testbench/riscv_tests_tb.sv >"$OUT/riscv_tests_tb.log" 2>&1; then
        for f in programs/riscv-tests/*.imem.hex; do
            t=$(basename "${f%.imem.hex}")
            log="$OUT/$t.log"
            esperado=PASS
            for x in $XFAIL; do [ "$t" = "rv32ui-$x" ] && esperado=XFAIL; done
            if (cd "$OUT" && vvp -n riscv_tests_tb.vvp "+IMEM=$t.imem.hex" "+DMEM=$t.dmem.hex") >"$log" 2>&1 &&
               grep -q " PASS" "$log"; then r=PASS; else r=FAIL; fi
            if [ "$esperado" = XFAIL ]; then
                [ "$r" = FAIL ] && echo "XFAIL $t   ($(grep -m1 -E 'FAIL|TIMEOUT' "$log" | sed 's/^[^ ]* //'))" \
                                || echo "XPASS $t"
            elif [ "$r" = PASS ]; then
                ok=$((ok + 1)); echo "PASS  $t"
            else
                bad=$((bad + 1)); echo "FAIL  $t   (ver $log)"
            fi
        done
    else
        bad=$((bad + 1)); echo "FAIL  riscv_tests_tb no compila (ver $OUT/riscv_tests_tb.log)"
    fi
fi

echo "Regresión: $ok PASS, $bad FAIL"
[ "$bad" -eq 0 ]
