#!/bin/bash

DESIGN=rsa_core
SV_DIR=../../designs/sv/
V_DIR=../../designs/v/
LIB_DIR=../../../lib
REPORT_DIR=../../reports/lec
NETLIST_DIR=../../reports/genus/outputs
LOG_DIR=../../logs/lec/

source ./../../setup_env/setup_env.sh

mkdir -p "$LOG_DIR"
mkdir -p "$REPORT_DIR"
