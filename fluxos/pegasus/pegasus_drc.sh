#!/bin/bash
# DRC de sign-off no Pegasus, com o deck PVL do PDK, sobre o GDSII do Innovus (09_write_outputs).
# Uso (de qualquer pasta):   ./pegasus_drc.sh
# Saídas em $REPORT_DIR/pegasus/drc, log em $LOG_DIR/pegasus.
# O deck traz CELLNAME no lugar do nome da célula; o script cria uma cópia com o nome certo.

set -e
cd "$(dirname "$0")"
source ../common.sh

PEGASUS_LOG_DIR=$LOG_DIR/pegasus
DRC_DIR=$REPORT_DIR/pegasus/drc
mkdir -p "$PEGASUS_LOG_DIR" "$DRC_DIR"

# Deck de DRC do PDK: PVS_DRC_RULES, do arquivo de tecnologia (setup_env/tech.sh)
[ -n "$PVS_DRC_RULES" ] && [ -f "$PVS_DRC_RULES" ] || {
    echo "ERRO: deck de DRC não encontrado (PVS_DRC_RULES='$PVS_DRC_RULES')" >&2; exit 1; }

GDS=$INNOVUS_OUT_DIR/write_outputs/$TOP_MODULE.gds
[ -f "$GDS" ] || { echo "ERRO: GDSII não encontrado: $GDS (rode o 09_write_outputs)" >&2; exit 1; }

cd "$DRC_DIR"

# O DNS da rede resolve o nome desta máquina para um IP que não é o dela, e o Pegasus não
# consegue falar com os próprios subprocessos ("failed to start utility process"):
# o HOSTALIASES faz o nome dela apontar para localhost só para estes processos.
echo "$(hostname -s) localhost" > .hostaliases
export HOSTALIASES=$PWD/.hostaliases

ln -sf "$GDS" "$TOP_MODULE.gds"
sed "s/CELLNAME/$TOP_MODULE/g" "$PVS_DRC_RULES" > "drc_$TOP_MODULE.rul"

pegasus -drc -dp 4 "drc_$TOP_MODULE.rul" > "$PEGASUS_LOG_DIR/pegasus_drc.log" 2>&1 || true

echo "Log: $PEGASUS_LOG_DIR/pegasus_drc.log"
echo "Resultados: $DRC_DIR (resumo em *.sum)"
