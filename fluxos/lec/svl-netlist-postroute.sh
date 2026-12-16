#!/bin/bash
# LEC RTL x netlist pós-rota do Innovus (09_write_outputs). Mesmo dofile do svl-netlist.sh,
# com a netlist que sai do place & route no lugar da netlist do Genus: prova que o CTS,
# as otimizações e os ECOs do Innovus não mudaram a função.

set -e  #Flag de erros
cd "$(dirname "$0")"
source ../common.sh

POSTROUTE_NETLIST=$INNOVUS_OUT_DIR/write_outputs/${TOP_MODULE}_postroute.v
[ -f "$POSTROUTE_NETLIST" ] || { echo "ERRO: netlist pós-rota não encontrada (rode o innovus/run.sh): $POSTROUTE_NETLIST" >&2; exit 1; }

mkdir -p "$LEC_LOG_DIR/svl-netlist-postroute"
mkdir -p "$LEC_RPT_DIR/svl-netlist-postroute"

# A netlist com DFT tem a cadeia de scan, que o RTL não tem: em modo funcional, scan_en = 0
SCAN_CONSTRAINTS=""
if grep -qw scan_en "$POSTROUTE_NETLIST"; then
SCAN_CONSTRAINTS="add pin constraints 0 scan_en -revised
add ignored outputs scanout -revised"
fi

cat > svl-netlist-postroute.do << EOF

set log file ${LEC_LOG_DIR}/svl-netlist-postroute/conformal_svl-netlist-postroute.log -replace

// Biblioteca (lida antes dos designs)
read library -liberty -revised ${LIB_FILES}

// Golden: RTL completo, package primeiro
read design -systemverilog -golden ${RTL_FILES} -root ${TOP_MODULE}

// Revised: netlist pós-rota do Innovus
read design -verilog -revised ${POSTROUTE_NETLIST} -root ${TOP_MODULE}

set root module ${TOP_MODULE} -Golden
set root module ${TOP_MODULE} -Revised

set log file ${LEC_RPT_DIR}/svl-netlist-postroute/design_data.rpt -replace

report design data
report black box -detail

// Flops que guardam constantes (ID_R, bits reservados) foram removidos pelo Genus
set flatten model -seq_constant

${SCAN_CONSTRAINTS}

set log file ${LEC_RPT_DIR}/svl-netlist-postroute/lec_mode.rpt -replace

set system mode lec
report unmapped points
add compared points -all
compare

set log file ${LEC_RPT_DIR}/svl-netlist-postroute/final_verif.rpt -replace
report verification
report statistics

exit -force
EOF

lec -64 -nogui -dofile svl-netlist-postroute.do
