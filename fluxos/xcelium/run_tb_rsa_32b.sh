#!/bin/bash

set -e

cd "$(dirname "$0")"
source ../common.sh

mkdir -p "$XCE_LOG_DIR" "$XCE_OUT_DIR"

RTL_DIR=$DESIGN_SV_DIR/apb_rsa_32b/

RTL_FILES="$RTL_DIR/02_rsa_core_32b.sv" 

TOP_MODULE="rsa_core_32b"
TB_TOP="rsa_core_32b_tb"
TB_FILES="$TB_DIR/rsa_core_32b/rsa_core_32b_tb.sv"

# Script de simulação: grava todos os sinais em SHM e roda até o $finish
cat > probe.tcl <<EOF
database -open waves -into ${XCE_OUT_DIR}/waves.shm -default
probe -create ${TB_TOP} -depth all -all -database waves
run
exit
EOF

xrun \
        -64bit \
        -sv \
        -timescale 1ns/1ps \
        -makelib svlib \
        $RTL_FILES \
        $TB_FILES \
        -endlib \
        -top svlib.${TB_TOP} \
        -access +r \
        -input probe.tcl \
        -l "$XCE_LOG_DIR/xrun_svlog.log" \
        -history_file "$XCE_LOG_DIR/xrun.history" \
        -xmlibdirname "$XCE_OUT_DIR/xcelium.d" \
        -coverage all \
        -covdut ${TOP_MODULE} \
        -covworkdir "$COV_RPT_DIR" \
        -covscope "$COV_SCOPE" \
        -covtest "$COV_TEST" \
        -covoverwrite
