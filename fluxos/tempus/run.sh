#!/bin/bash
# Tempus com os logs em $LOG_DIR/tempus. Precisa do 09 e do 11 do Innovus.
#   ./run.sh                     -> STA (file_tempus.tcl) e sai
#   ./run.sh 12_sta_tempus.tcl   -> roda o script e fica no prompt
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/../common.sh"
cd "$DIR"

TEMPUS_LOG_DIR=$LOG_DIR/tempus
mkdir -p "$TEMPUS_LOG_DIR"

for f in "$INNOVUS_OUT_DIR/write_outputs/${TOP_MODULE}_postroute.v" \
         "$INNOVUS_OUT_DIR/extraction/${TOP_MODULE}_${TEMPUS_SPEF:-RC_WC}.spef"; do
  [ -f "$f" ] || { echo "ERRO: não encontrado: $f (rode o innovus/run.sh)" >&2; exit 1; }
done

tempus -log "$TEMPUS_LOG_DIR/tempus" -files "${1:-file_tempus.tcl}"

