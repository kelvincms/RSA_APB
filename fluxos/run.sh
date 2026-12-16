#!/bin/bash
set -e
cd "$(dirname "$0")"

./genus/run.sh
./lec/run.sh
./modus/run.sh
./xcelium/run.sh
./imc/run.sh
./run_innovus.sh
