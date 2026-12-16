#!/bin/bash
# Roda todos os testes de UVM_TESTS em gate-level (netlist + SDF) e resume o resultado.

cd "$(dirname "$0")"
source ../common.sh

PASS=()
FAIL=()

for t in $UVM_TESTS; do
  LOG="$XCE_LOG_DIR/xrun_sdf_${t}.log"
  rm -f "$LOG"

  echo ">> $t"
  ./run_sdf.sh "$t" || true

  [ -f "$LOG" ] && grep -E "^UVM_(INFO|WARNING|ERROR|FATAL)" "$LOG" | sed 's/^/   /'

  # Passou: resumo do UVM sem ERROR ou FATAL
  if [ -f "$LOG" ] \
     && grep -q "UVM Report Summary" "$LOG" \
     && ! grep -qE "UVM_(ERROR|FATAL) :[[:space:]]*[1-9]" "$LOG"; then
    PASS+=("$t")
  else
    FAIL+=("$t")
  fi
done

echo
echo "Regressão SDF: ${#PASS[@]} passaram, ${#FAIL[@]} falharam"
for t in "${FAIL[@]}"; do
  echo "  FALHOU: $t  ($XCE_LOG_DIR/xrun_sdf_${t}.log)"
done

[ ${#FAIL[@]} -eq 0 ]
