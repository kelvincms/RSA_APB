#!/bin/bash

set -e  #Flag de erros
cd "$(dirname "$0")"
source ../common.sh

mkdir -p "$LEC_LOG_DIR/svl-netlist"
mkdir -p "$LEC_RPT_DIR/svl-netlist"

# A netlist com DFT tem a cadeia de scan, que o RTL não tem: em modo funcional, scan_en = 0
SCAN_CONSTRAINTS=""
if grep -qw scan_en "$NETLIST"; then
SCAN_CONSTRAINTS="add pin constraints 0 scan_en -revised
add ignored outputs scanout -revised"
fi

cat > svl-netlist.do << EOF

set log file ${LEC_LOG_DIR}/svl-netlist/conformal_svl-netlist.log -replace

// Biblioteca (lida antes dos designs)
read library -liberty -revised ${LIB_FILES}

// Golden: RTL completo, package primeiro
read design -systemverilog -golden ${RTL_FILES} -root ${TOP_MODULE}

// Revised: netlist do Genus
read design -verilog -revised ${NETLIST} -root ${TOP_MODULE}

set root module ${TOP_MODULE} -Golden
set root module ${TOP_MODULE} -Revised

set log file ${LEC_RPT_DIR}/svl-netlist/design_data.rpt -replace

report design data
report black box -detail  // Caso tenha algumas IPs consideradas blackbox

// Flops que guardam constantes (ID_R, bits reservados, CTRL_R[31:2])
// foram removidos pelo Genus; isso faz o LEC tratá-los como constantes
set flatten model -seq_constant

${SCAN_CONSTRAINTS}

set log file ${LEC_RPT_DIR}/svl-netlist/lec_mode.rpt -replace

set system mode lec
report unmapped points
add compared points -all
compare

set log file ${LEC_RPT_DIR}/svl-netlist/final_verif.rpt -replace
report verification

exit -force
EOF

lec -64 -nogui -dofile svl-netlist.do
