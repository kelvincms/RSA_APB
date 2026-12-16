#!/bin/bash
# LVS no Pegasus: layout (GDSII do Innovus) contra o netlist pós-rota com alimentação.
# Uso (de qualquer pasta):   ./pegasus_lvs.sh
# Saídas em $REPORT_DIR/pegasus/lvs, log em $LOG_DIR/pegasus.
# O esquemático é o <top>_lvs.v do 09_write_outputs; os transistores das células vêm do CDL
# da biblioteca (LVS_CDL_FILES, do arquivo de tecnologia). Sem os ramos de anel de PADs e de macros do lab: o top_apb_rsa não tem nenhum.

set -e
cd "$(dirname "$0")"
source ../common.sh

PEGASUS_LOG_DIR=$LOG_DIR/pegasus
LVS_DIR=$REPORT_DIR/pegasus/lvs
mkdir -p "$PEGASUS_LOG_DIR" "$LVS_DIR"

# Deck de LVS, arquivo de controle e CDL das células: do arquivo de tecnologia (setup_env/tech.sh)
for f in "$PVS_LVS_RULES" "$PVS_CONTROL_FILE" $LVS_CDL_FILES; do
    [ -n "$f" ] && [ -f "$f" ] || { echo "ERRO: arquivo do PDK para o LVS não encontrado: '$f'" >&2; exit 1; }
done
[ -n "$LVS_CDL_FILES" ] || { echo "ERRO: LVS_CDL_FILES vazio" >&2; exit 1; }

GDS=$INNOVUS_OUT_DIR/write_outputs/$TOP_MODULE.gds
LVS_NETLIST=$INNOVUS_OUT_DIR/write_outputs/${TOP_MODULE}_lvs.v
for f in "$GDS" "$LVS_NETLIST"; do
    [ -f "$f" ] || { echo "ERRO: não encontrado: $f (rode o 09_write_outputs)" >&2; exit 1; }
done

cd "$LVS_DIR"

# O DNS da rede resolve o nome desta máquina para um IP que não é o dela, e o Pegasus não
# consegue falar com os próprios subprocessos ("failed to start utility process"):
# o HOSTALIASES faz o nome dela apontar para localhost só para estes processos.
echo "$(hostname -s) localhost" > .hostaliases
export HOSTALIASES=$PWD/.hostaliases

ln -sf "$GDS" "$TOP_MODULE.gds"
cp "$PVS_CONTROL_FILE" .

CDL_LINHAS=""
for c in $LVS_CDL_FILES; do CDL_LINHAS="${CDL_LINHAS}schematic_path \"$c\" cdl;
"; done

cat > "lvs_$TOP_MODULE.rul" << FIM
layout_path "$TOP_MODULE.gds" gdsii;
layout_primary "$TOP_MODULE";
// O CDL das células antes do Verilog, que só as instancia
${CDL_LINHAS}schematic_path "$LVS_NETLIST" verilog;
schematic_primary "$TOP_MODULE";
results_db -erc "$TOP_MODULE.erc.db" -ascii;
lvs_power_name VDD;
lvs_ground_name VSS;
// Reconhece portas lógicas (INV, NAND, NOR, AOI...) nos dois lados: assim a troca
// de entradas equivalentes de uma porta não vira divergência
lvs_recognize_gates -all;
include "$PVS_LVS_RULES"
FIM

# Comparação plana (sem -automatch): as células são expandidas nos dois lados.
# O "|| true" deixa o resumo abaixo sair mesmo se o Pegasus terminar com erro.
pegasus -lvs -dp 4 -check_schematic "lvs_$TOP_MODULE.rul" > "$PEGASUS_LOG_DIR/pegasus_lvs.log" 2>&1 || true

grep -E "Run Result|\[(ERROR|WARN)\]" "$TOP_MODULE.lvsrpt.cls" || true
echo "Log: $PEGASUS_LOG_DIR/pegasus_lvs.log"
echo "Relatório: $LVS_DIR/$TOP_MODULE.lvsrpt.cls"
