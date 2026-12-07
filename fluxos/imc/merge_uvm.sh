#!/bin/bash
# Junta a cobertura dos testes UVM numa base só ($UVM_RUN)
set -e
cd "$(dirname "$0")"
source ../common.sh

runs=""
for t in $UVM_TESTS; do
  if [ -d "$COV_BASE/$t" ]; then
    runs="$runs $COV_BASE/$t"
  else
    echo "AVISO: sem cobertura para '$t', ignorando" >&2
  fi
done
[ -n "$runs" ] || { echo "ERRO: nenhuma base UVM em $COV_BASE" >&2; exit 1; }

export IMC_MERGE_RUNS="$runs"
SCRIPT_DIR=$PWD
cd "$IMC_LOG_DIR"    # IMC grava imc.key/mdv.log no diretório atual
imc -exec "$SCRIPT_DIR/merge_uvm.tcl" -logfile imc_merge_uvm.log