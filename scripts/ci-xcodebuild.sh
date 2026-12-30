#!/bin/bash
# xcodebuild con la hora delante de cada línea, el log entero en diagnostico/ y solo el final en
# la salida del paso; al acabar, apunta la marca en la cronología y, si falló, enseña los errores.
# Sale con el código de xcodebuild.
#
# Si los tests de UI no han llegado a empezar (en los Mac Intel, el simulador recién creado ocupa la
# máquina y a veces no responde a tiempo), los lanza otra vez. Si tampoco, deja la anotación con la que
# rerun.yml repite el job en otra máquina (TESTS_NOT_STARTED, scripts/ci_rules.py).
#
#   ci-xcodebuild.sh <log> <líneas> <marca> <argumentos de xcodebuild…>
set -euo pipefail

log="diagnostico/$1"
lines="$2"
mark="$3"
shift 3

run() {
    xcodebuild "$@" 2>&1 | perl -MPOSIX -pe 'BEGIN { $| = 1 } print strftime("%H:%M:%S ", localtime)' \
        | tee "$log" | tail -n "$lines"
    return "${PIPESTATUS[0]}"
}

# El lanzador de los tests ha fallado y no ha corrido ninguno: con uno solo que corra, el fallo es de verdad.
tests_not_started() {
    grep -q 'UITests-Runner .*encountered an error' "$log" && ! grep -q "Test Case '" "$log"
}

result_bundle() {
    while [ $# -gt 1 ]; do
        [ "$1" = -resultBundlePath ] && echo "$2"
        shift
    done
}

mkdir -p diagnostico
status=0
run "$@" || status=$?
if [ "$status" -ne 0 ] && tests_not_started; then
    scripts/ci-timeline.sh mark "los tests no han empezado: otra vez"
    cp "$log" "${log%.log}-sin-empezar.log"
    bundle=$(result_bundle "$@")
    rm -rf "${bundle:?}"   # xcodebuild no escribe encima de uno que ya existe
    status=0
    run "$@" || status=$?
fi
scripts/ci-timeline.sh mark "$mark"
if [ "$status" -ne 0 ]; then
    grep -E ': error:' "$log" | sort -u | head -n 30 || true
    if tests_not_started; then
        echo "::error::Los tests no han llegado a empezar: el simulador no ha respondido a tiempo"
    fi
fi
exit "$status"
