#!/bin/bash

set -e

cd "$(dirname "$0")"
source ../common.sh

mkdir -p "$XCE_LOG_DIR" "$XCE_OUT_DIR"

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
