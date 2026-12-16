#!/bin/bash
# Abre o Modus com GUI já apontado para o workdir do projeto
# (reports/$DESIGN/modus/outputs/workdir, o mesmo do run.sh).
#
# Uso:
#   ./gui.sh          abre o resultado do último ./run.sh (não apaga nada);
#                     clique em refresh no painel Tasks se ele não aparecer
#   ./gui.sh --limpo  apaga o workdir e abre a GUI vazia para rodar o ATPG passo a passo:
#                     no console do Modus, "source .../atpg.tcl" (caminho mostrado ao abrir) roda tudo;
#                     para ir passo a passo, cole as variáveis do topo do atpg.tcl e depois um bloco por vez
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

# Mesmo diretório atual do batch (o Modus solta temporários nele).
# O log da GUI fica ao lado do log do batch.
cd "$MODUS_OUT_DIR"
modus -gui -overwrite \
      -log "$MODUS_LOG_DIR/modus_gui" \
      -execute "set_db workdir $WORKDIR"
