#!/bin/bash
# Roda a regressão UVM (RTL) e a gate-level com SDF.
# Uso: ./run.sh            → todos os testes
#      ./run.sh <teste>    → só aquele teste

cd "$(dirname "$0")"

STATUS=0

echo "=== UVM (RTL) ===" # Gate Level simulation + SDF
if [ -n "$1" ]; then
  ./run_uvm.sh "$1"      || STATUS=1
else
  ./regression_uvm.sh    || STATUS=1
fi

echo "=== GLS (netlist + SDF) ===" # Gate Level simulation + SDF
if [ -n "$1" ]; then
  ./run_sdf.sh "$1"      || STATUS=1
else
  ./regression_sdf.sh    || STATUS=1
fi

exit $STATUS