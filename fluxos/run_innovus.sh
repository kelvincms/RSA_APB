#!/bin/bash
# Fluxo físico, depois da síntese: Innovus -> Tempus -> Innovus -> Pegasus
set -e
cd "$(dirname "$0")"

./innovus/run.sh                          # 01 a 11 (até a extração)
./tempus/run.sh                           # 12: STA de sign-off (netlist do 09 + SPEF do 11)
./lec/svl-netlist-postroute.sh            # LEC RTL x netlist pós-rota
./xcelium/run_pos.sh                      # VCD pós-síntese (para o 13) e simulação pós-layout
./innovus/run.sh file_innovus_pos.tcl     # 13 e 14, a partir do banco do 09
./pegasus/run.sh                          # DRC e LVS
