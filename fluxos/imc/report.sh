#!/bin/bash
# Gera summary/detail das bases UVM (RTL), SDF (gate-level) e TB em $IMC_RPT_DIR
set -e
cd "$(dirname "$0")"
source ../common.sh
# Exclusoes justificadas da cobertura (so aplicadas na base UVM)
export IMC_REFINE="$UVM_DIR/coverage/exclusions.vRefine"
SCRIPT_DIR=$PWD
cd "$IMC_LOG_DIR"    # IMC grava imc.key/mdv.log no diretório atual

# report <nome> <base>
report() {
  if [ -d "$2" ]; then
    IMC_NAME=$1 IMC_RUN=$2 imc -exec "$SCRIPT_DIR/report.tcl" -logfile "imc_report_$1.log"
  else
    echo "AVISO: base '$1' não encontrada ($2), pulando" >&2
  fi
}

report uvm "$UVM_RUN"
report sdf "$SDF_RUN"
report tb  "$COV_BASE/$COV_TEST"

echo "Relatórios em $IMC_RPT_DIR (summary_uvm.rpt x summary_sdf.rpt)"
echo "GUI: imc -load $UVM_RUN &"
echo "     imc -load $SDF_RUN &"