#!/bin/bash
# Abre o Innovus com os logs (innovus.log/.logv/.cmd) em $INNOVUS_LOG_DIR,
# e não na pasta dos scripts. Os .tcl são lidos daqui (02 faz "source 01_setup.tcl").
#   ./run.sh                 -> sessão interativa
#   ./run.sh 02_floorplan.tcl -> roda o script e fica no prompt
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/../common.sh"
cd "$DIR"

mkdir -p "$INNOVUS_LOG_DIR"
innovus -log "$INNOVUS_LOG_DIR/innovus" ${1:+-files "$1"}
