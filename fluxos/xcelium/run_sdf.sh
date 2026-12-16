#!/bin/bash
# Simulação gate-level com SDF: netlist do Genus + testes UVM
# Uso: ./run_sdf.sh [teste]

set -e
cd "$(dirname "$0")"
source ../common.sh

UVM_TESTNAME=${1:-$UVM_TESTNAME}
UVM_VERBOSITY=${UVM_VERBOSITY:-UVM_MEDIUM}
TAG=sdf_${UVM_TESTNAME}

SDF_VIEW=${SDF_VIEW:-FUNC_WC}
SDF_FILE=$GENUS_OUT_DIR/${DESIGN}-gatelevel_${SDF_VIEW}.sdf
DUT_INST=${UVM_TOP}.th.duv

[ -f "$NETLIST" ]  || { echo "ERRO: netlist não encontrada: $NETLIST (rodou o Genus?)" >&2; exit 1; }
[ -f "$SDF_FILE" ] || { echo "ERRO: SDF não encontrado: $SDF_FILE (rodou o Genus?)" >&2; exit 1; }

# Um .cmd para todos os testes (se mudar, o xrun re-elabora)
SDF_CMD="$XCE_OUT_DIR/sdf.cmd"
cat > "$SDF_CMD" <<EOF
SDF_FILE    = "$SDF_FILE",
SCOPE       = $DUT_INST,
LOG_FILE    = "$XCE_LOG_DIR/sdf_annotation.log",
MTM_CONTROL = "MAXIMUM";
EOF

# Grava todos os sinais em SHM e roda até o $finish
PROBE_TCL="$XCE_OUT_DIR/probe_${TAG}.tcl"
cat > "$PROBE_TCL" <<EOF
database -open waves -into ${XCE_OUT_DIR}/${TAG}.shm -default
probe -create ${UVM_TOP} -depth all -all -database waves
run
exit
EOF

# GATE_SIM desliga o checker que lê sinais internos do DUT
xrun \
-64bit \
-sv \
-uvm \
-timescale 1ns/1ps \
+define+GATE_SIM \
+define+PCLK_PERIOD_NS=${CLOCK_PERIOD_NS} \
$UVM_INCDIRS \
$RTL_DIR/01_apb_rsa_pkg.sv \
$NETLIST \
$LIB_V_FILES \
$UVM_FILES \
-top ${UVM_TOP} \
+UVM_TESTNAME=${UVM_TESTNAME} \
+UVM_VERBOSITY=${UVM_VERBOSITY} \
+UVM_NO_RELNOTES \
${N_OPS:+"+N_OPS=$N_OPS"} \
-access +r \
-input "$PROBE_TCL" \
-sdf_cmd_file "$SDF_CMD" \
-sdf_verbose \
-nontcglitch \
-l "$XCE_LOG_DIR/xrun_${TAG}.log" \
-history_file "$XCE_LOG_DIR/xrun_sdf.history" \
-xmlibdirname "$XCE_OUT_DIR/xcelium_sdf.d" \
-coverage all \
-covdut ${TOP_MODULE} \
-covworkdir "$COV_RPT_DIR" \
-covscope "$COV_SCOPE" \
-covtest "$TAG" \
-covoverwrite