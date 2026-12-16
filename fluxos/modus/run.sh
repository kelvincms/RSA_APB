#!/bin/bash
# ATPG (Modus) em batch da netlist com scan gerada pelo genus/run.sh (DFT=1)
# Para ver o resultado na GUI depois: ./gui.sh
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/../common.sh"

ASSIGNFILE=$SDC_DIR/${TOP_MODULE}.pinassign

[ -f "$NETLIST" ]    || { echo "ERRO: netlist não encontrada (rodar genus/run.sh antes): $NETLIST" >&2; exit 1; }
[ -f "$ASSIGNFILE" ] || { echo "ERRO: assignfile não encontrado: $ASSIGNFILE" >&2; exit 1; }
grep -q "scanin" "$NETLIST" || { echo "ERRO: netlist sem scan (síntese com DFT=0?): $NETLIST" >&2; exit 1; }

# Workdir refeito a cada rodada
rm -rf "$MODUS_OUT_DIR/workdir" "$MODUS_OUT_DIR/vectors"

# Roda na pasta de saídas (o Modus solta temporários no diretório atual)
cd "$MODUS_OUT_DIR"
modus -batch -abort_on_error -overwrite \
      -log "$MODUS_LOG_DIR/modus" \
      -files "$DIR/atpg.tcl"
