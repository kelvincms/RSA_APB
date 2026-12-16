#!/bin/bash
# Simulações do fluxo físico, com o testbench simples (xrun_rsa_apb.sh):
#   - netlist do Genus com VCD: atividade que o innovus/13_power.tcl lê
#   - netlist pós-rota do Innovus + SDF (09_write_outputs): simulação pós-layout
set -e
cd "$(dirname "$0")"

echo "=== Pós-síntese (Genus) com VCD ==="
./xrun_rsa_apb.sh genus vcd

echo "=== Pós-layout (Innovus) com VCD ==="
./xrun_rsa_apb.sh innovus vcd
