#!/bin/bash
# Roda todos os testes de UVM_TESTS em RTL e resume o resultado.
# Sem "set -e": um teste falhando não pode interromper os outros.

cd "$(dirname "$0")"
source ../common.sh

PASS=()
FAIL=()

for t in $UVM_TESTS; do
  LOG="$XCE_LOG_DIR/xrun_uvm_${t}.log"
  rm -f "$LOG"                     # não ler o log de uma execução anterior

  echo ">> $t"
  ./run_uvm.sh "$t" || true

  # Mensagens do UVM deste teste
  [ -f "$LOG" ] && grep -E "^UVM_(INFO|WARNING|ERROR|FATAL)" "$LOG" | sed 's/^/   /'

  # Passou: chegou ao resumo do UVM, sem nenhum ERROR ou FATAL
  if [ -f "$LOG" ] \
     && grep -q "UVM Report Summary" "$LOG" \
     && ! grep -qE "UVM_(ERROR|FATAL) :[[:space:]]*[1-9]" "$LOG"; then
    PASS+=("$t")
  else
    FAIL+=("$t")
  fi
done

echo
echo "Regressão UVM: ${#PASS[@]} passaram, ${#FAIL[@]} falharam"
for t in "${FAIL[@]}"; do
  echo "  FALHOU: $t  ($XCE_LOG_DIR/xrun_uvm_${t}.log)"
done

[ ${#FAIL[@]} -eq 0 ]