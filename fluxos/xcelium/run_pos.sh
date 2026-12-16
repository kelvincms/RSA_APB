#!/bin/bash
# Netlist do Genus com VCD (para o 13_power) e simulação pós-layout com SDF
set -e
cd "$(dirname "$0")"

echo "=== Pós-síntese (Genus) com VCD ==="
./xrun_rsa_apb.sh genus vcd

echo "=== Pós-layout (Innovus) com VCD ==="
./xrun_rsa_apb.sh innovus vcd
