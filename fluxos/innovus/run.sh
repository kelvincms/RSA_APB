#!/bin/bash
# Innovus com os logs em $INNOVUS_LOG_DIR
#   ./run.sh                       -> 01 a 11, com pausa após cada etapa ("resume" + Enter)
#   PAUSA=0 ./run.sh               -> 01 a 11 direto, e sai
#   ./run.sh file_innovus_pos.tcl  -> 13 e 14, a partir do banco do 09, e sai
#   ./run.sh 02_floorplan.tcl      -> roda só esse script e fica no prompt
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/../common.sh"
cd "$DIR"

mkdir -p "$INNOVUS_LOG_DIR"
innovus -log "$INNOVUS_LOG_DIR/innovus" -files "${1:-file_innovus.tcl}"
