#!/bin/bash

# xrun \
#         -64bit \
#         -sv \
#         -uvm \
#         -timescale 1ns/1ns \
#         $UVM_INCDIRS \
#         $RTL_FILES \
#         $UVM_FILES \
#         -top ${UVM_TOP} \
#         +UVM_TESTNAME=${UVM_TESTNAME} \
#         +UVM_VERBOSITY=${UVM_VERBOSITY} \
#         +UVM_NO_RELNOTES \
#         -access +r \
#         -input "$PROBE_TCL" \
#         -l "$XCE_LOG_DIR/xrun_${TAG}.log" \
#         -history_file "$XCE_LOG_DIR/xrun_uvm.history" \
#         -xmlibdirname "$XCE_OUT_DIR/xcelium_uvm.d" \
#         -coverage all \
#         -covdut ${TOP_MODULE} \
#         -covworkdir "$COV_RPT_DIR" \
#         -covscope "$COV_SCOPE" \
#         -covtest "$UVM_TESTNAME" \
#         -covoverwrite

set -e

cd "$(dirname "$0")"
source ../common.sh

# Nome do teste
UVM_TESTNAME=${1:-$UVM_TESTNAME}
# Verbosidade
UVM_VERBOSITY=${UVM_VERBOSITY:-UVM_MEDIUM}

TAG=uvm_${UVM_TESTNAME}
mkdir -p "$XCE_LOG_DIR" "$XCE_OUT_DIR"

# Script de simulação: grava todos os sinais em SHM e roda até o $finish
PROBE_TCL="$XCE_OUT_DIR/probe_${TAG}.tcl"
cat > "$PROBE_TCL" <<EOF
database -open waves -into ${XCE_OUT_DIR}/${TAG}.shm -default
probe -create ${UVM_TOP} -depth all -all -database waves
run
exit
EOF

xrun \
        -64bit \
        -sv \
        -uvm \
        -timescale 1ns/1ns \
        $UVM_INCDIRS \
        $RTL_FILES \
        $UVM_FILES \
        -top ${UVM_TOP} \
        +UVM_TESTNAME=${UVM_TESTNAME} \
        +UVM_VERBOSITY=${UVM_VERBOSITY} \
        +UVM_NO_RELNOTES \
        -access +r \
        -input "$PROBE_TCL" \
        -l "$XCE_LOG_DIR/xrun_${TAG}.log" \
        -history_file "$XCE_LOG_DIR/xrun_uvm.history" \
        -xmlibdirname "$XCE_OUT_DIR/xcelium_uvm.d" \
        -coverage all \
        -covworkdir "$COV_RPT_DIR" \
        -covscope "$COV_SCOPE" \
        -covtest "$UVM_TESTNAME" \
        -covoverwrite