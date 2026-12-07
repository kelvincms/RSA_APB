#!/bin/bash

set -e  #Flag de erros
cd "$(dirname "$0")"
source ../common.sh

mkdir -p "$LEC_LOG_DIR/eq-4b"
mkdir -p "$LEC_RPT_DIR/eq-4b"

RTL_FILES_V="$DESIGN_V_DIR/rsa_4b/rsa_core.v" 
RTL_FILES_SV="$DESIGN_SV_DIR/rsa_4b/rsa_core.sv" 

TOP_MODULE_V="rsa_core"
TOP_MODULE_SV="rsa_core"

cat > eq-4b.do << EOF

set log file ${LEC_LOG_DIR}/eq-4b/conformal_eq-4b.log -replace

// Biblioteca (lida antes dos designs)
read library -liberty -revised ${LIB_FILES}

// Golden: RTL Golden 4b
read design -verilog -golden ${RTL_FILES_V} -root ${TOP_MODULE_V}

// Revised: RTL ajustada SV
read design -systemverilog -revised ${RTL_FILES_SV} -root ${TOP_MODULE_SV}

set root module ${TOP_MODULE_V} -Golden
set root module ${TOP_MODULE_SV} -Revised

set log file ${LEC_RPT_DIR}/eq-4b/design_data.rpt -replace

report design data
report black box -detail  // Caso tenha algumas IPs consideradas blackbox

// Flops que guardam constantes (ID_R, bits reservados, CTRL_R[31:2])
// foram removidos pelo Genus; isso faz o LEC tratá-los como constantes
set flatten model -seq_constant

set log file ${LEC_RPT_DIR}/eq-4b/lec_mode.rpt -replace

set system mode lec
report unmapped points
add compared points -all
compare

set log file ${LEC_RPT_DIR}/eq-4b/final_verif.rpt -replace
report verification

exit -force
EOF

lec -64 -nogui -dofile eq-4b.do
