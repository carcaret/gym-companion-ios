#!/bin/bash
# xcodebuild con la hora delante de cada línea, el log entero en diagnostico/ y solo el final en
# la salida del paso; al acabar, apunta la marca en la cronología y, si falló, enseña los errores.
# Sale con el código de xcodebuild. Si los tests de UI no han llegado a empezar, deja la anotación con la que
# rerun.yml repite el job (TESTS_NOT_STARTED, scripts/ci_rules.py).
#
#   ci-xcodebuild.sh <log> <líneas> <marca> <argumentos de xcodebuild…>
set -euo pipefail

log="diagnostico/$1"
lines="$2"
mark="$3"
shift 3

mkdir -p diagnostico
set +e
xcodebuild "$@" 2>&1 | perl -MPOSIX -pe 'BEGIN { $| = 1 } print strftime("%H:%M:%S ", localtime)' \
    | tee "$log" | tail -n "$lines"
status=${PIPESTATUS[0]}
set -e
scripts/ci-timeline.sh mark "$mark"
if [ "$status" -ne 0 ]; then
    grep -E ': error:' "$log" | sort -u | head -n 30 || true
    if grep -q 'failed to initialize for UI testing' "$log" && ! grep -q "Test Case '" "$log"; then
        echo "::error::Los tests no han llegado a empezar: el simulador no ha respondido a tiempo"
    fi
fi
exit "$status"
