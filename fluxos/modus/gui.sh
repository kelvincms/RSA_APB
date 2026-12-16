#!/bin/bash
# Modus com GUI no workdir do run.sh
#   ./gui.sh          abre o resultado do último ./run.sh
#   ./gui.sh --limpo  apaga o workdir; no console, "source .../atpg.tcl" (ou um bloco por vez)
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

source "$DIR/../common.sh"

WORKDIR=$MODUS_OUT_DIR/workdir

case "${1:-}" in
  --limpo)
    # se uma GUI anterior ainda estiver aberta nesse workdir, feche-a antes
    rm -rf "$WORKDIR" "$MODUS_OUT_DIR/vectors"
    mkdir -p "$WORKDIR"
    echo "Workdir limpo: $WORKDIR"
    echo "No console do Modus:  source $DIR/atpg.tcl   (ou um bloco de cada vez)"
    ;;
  "")
    [ -d "$WORKDIR/tbdata" ] || { echo "ERRO: workdir vazio; rode antes ./run.sh ou use ./gui.sh --limpo" >&2; exit 1; }
    echo "Abrindo o resultado do último ./run.sh: $WORKDIR"
    ;;
  *)
    echo "uso: ./gui.sh [--limpo]" >&2; exit 1 ;;
esac

# Mesmo diretório e pasta de log do batch
cd "$MODUS_OUT_DIR"
modus -gui -overwrite \
      -log "$MODUS_LOG_DIR/modus_gui" \
      -execute "set_db workdir $WORKDIR"
