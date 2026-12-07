#!/bin/bash
# Junta a cobertura dos testes UVM em gate-level + SDF numa base só ($SDF_RUN)
# Se a regressão SDF ainda não rodou, só avisa e sai sem erro.
set -e
cd "$(dirname "$0")"
source ../common.sh

runs=""
missing=""
for t in $UVM_TESTS; do
  if [ -d "$COV_BASE/sdf_$t" ]; then
    runs="$runs $COV_BASE/sdf_$t"
  else
    missing="$missing $t"
  fi
done

if [ -z "$runs" ]; then
  echo "AVISO: nenhuma base SDF em $COV_BASE (regressão SDF ainda não rodou), merge SDF pulado" >&2
  exit 0
fi
[ -z "$missing" ] || echo "AVISO: sem cobertura SDF para:$missing" >&2

export IMC_MERGE_RUNS="$runs" IMC_MERGE_OUT="$SDF_RUN"
SCRIPT_DIR=$PWD
cd "$IMC_LOG_DIR"    # IMC grava imc.key/mdv.log no diretório atual
imc -exec "$SCRIPT_DIR/merge.tcl" -logfile imc_merge_sdf.log