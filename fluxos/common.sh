#!/bin/bash
# ------------------------------------------------------------------
# Ambiente do projeto. Deve ser carregado com "source common.sh",
# e não executado ("./common.sh"): as variáveis precisam chegar ao
# shell atual, e o script usa "return" em caso de erro.
# ------------------------------------------------------------------

# Diretório home dos projetos
export PROJ_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Diretório de designs
export DESIGN=apb_rsa                 # nome do projeto (pastas, SDC, relatórios)
export TOP_MODULE=top_apb_rsa         # nome do módulo top (elaborate, LEC, sim)
export DESIGN_V_DIR=$PROJ_ROOT/designs/v
export DESIGN_SV_DIR=$PROJ_ROOT/designs/sv
export SDC_DIR=$PROJ_ROOT/constraints
export TOP_MODULE_FILENAME=06_top_apb_rsa


# Arquivos RTL em ordem de compilação
export RTL_DIR=$DESIGN_SV_DIR/apb_rsa_32b
export RTL_FILES="\
$RTL_DIR/01_apb_rsa_pkg.sv \
$RTL_DIR/02_rsa_core_32b.sv \
$RTL_DIR/03_reg_file.sv \
$RTL_DIR/04_fsm_reg_file.sv \
$RTL_DIR/05_fsm_reg.sv \
$RTL_DIR/06_top_apb_rsa.sv"

# Testbench UVM
export TB_DIR=$PROJ_ROOT/testbench

export UVM_DIR=$TB_DIR/venv
export UVM_TOP=top

export UVM_TESTS=${UVM_TESTS:-$(for f in "$UVM_DIR"/tests/test_base.svh "$UVM_DIR"/tests/testes/*/test_*.svh; do basename "$f" .svh; done)}

# Diretórios de UVM
export UVM_INCDIRS="\
-incdir $UVM_DIR/agent \
-incdir $UVM_DIR/env \
-incdir $UVM_DIR/tests \
-incdir $UVM_DIR/top"

# Arquivos UVM pra síntese
export UVM_FILES="\
$UVM_DIR/top/top_pkg.sv \
$UVM_DIR/agent/apb_if.sv \
$UVM_DIR/top/rsa_if.sv \
$UVM_DIR/agent/agent_pkg.sv \
$UVM_DIR/env/env_pkg.sv \
$UVM_DIR/tests/test_pkg.sv \
$UVM_DIR/top/top_th.sv \
$UVM_DIR/top/top.sv"

## Possivelmente apagar em algum momento // Deprecated // TB eventualmente vai sair
export TB_TOP=tb_top_apb_rsa
export TB_FILES="$TB_DIR/apb_rsa/07_tb_top_apb_rsa.sv"

# executar env / Garantir que so um env rodou

## setup_env/setup_tools.sh é local (não versionado): licenças e caminhos das
## ferramentas mudam de máquina para máquina. Modelo: setup_env/setup_tools.example.sh
if [ -z "$CDS_ENV_LOADED" ]; then
if [ -f "$PROJ_ROOT/setup_env/setup_tools.sh" ]; then
source "$PROJ_ROOT/setup_env/setup_tools.sh"
else
echo "AVISO: setup_env/setup_tools.sh não encontrado; usando o PATH atual" >&2
echo "       (copie setup_env/setup_tools.example.sh e ajuste para a sua máquina)" >&2
fi
export CDS_ENV_LOADED=1
fi

# libs

## Caminho geral (pode ser sobrescrito pelo ambiente: TECH_DIR=/caminho ./run.sh)
export TECH_DIR=${TECH_DIR:-$HOME/libs}

## gsclib045 (GPDK45). Corner slow: é o que LEC e simulação gate-level leem;
## os demais corners e o QRC ficam no MMMC da síntese (genus/mmmc.tcl).
export STDCELL_DIR=$TECH_DIR/gpdk045_workspace/gsclib045_all_v4.4/gsclib045

export LIB_FILES="$STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib"
export LIB_V_FILES="$STDCELL_DIR/verilog/slow_vdd1v0_basicCells.v"
export LEF_FILES="$STDCELL_DIR/lef/gsclib045_tech.lef $STDCELL_DIR/lef/gsclib045_macro.lef"


# logs
##Caminho geral
export LOG_DIR=$PROJ_ROOT/logs/$DESIGN
export IMC_LOG_DIR=$LOG_DIR/imc
export GENUS_LOG_DIR=$LOG_DIR/genus_syn
export INNOVUS_LOG_DIR=$LOG_DIR/innovus
export LEC_LOG_DIR=$LOG_DIR/lec
export XCE_LOG_DIR=$LOG_DIR/xcelium

# Reports - Outputs
## Caminho geral
export REPORT_DIR=$PROJ_ROOT/reports/$DESIGN
export IMC_RPT_DIR=$REPORT_DIR/imc
export COV_RPT_DIR=$IMC_RPT_DIR/coverage/cov_work
export GENUS_OUT_DIR=$REPORT_DIR/genus/outputs
export GENUS_RPT_DIR=$REPORT_DIR/genus/reports
export INNOVUS_OUT_DIR=$REPORT_DIR/innovus/outputs
export INNOVUS_RPT_DIR=$REPORT_DIR/innovus/reports
export LEC_RPT_DIR=$REPORT_DIR/lec
export NETLIST=$GENUS_OUT_DIR/${TOP_MODULE}-netlist_f.v
export XCE_OUT_DIR=$REPORT_DIR/xcelium

## Coverage - IMC - Setup
export COV_SCOPE=scope
export COV_TEST=${COV_TEST:-tb_default}
export COV_BASE=$COV_RPT_DIR/$COV_SCOPE
export UVM_RUN=$COV_RPT_DIR/merged_uvm
export SDF_RUN=$COV_RPT_DIR/merged_sdf

# Cria as pastas de saída (as ferramentas não criam sozinhas)
mkdir -p "$GENUS_LOG_DIR" "$LEC_LOG_DIR" "$XCE_LOG_DIR" \
         "$GENUS_OUT_DIR" "$GENUS_RPT_DIR" "$LEC_RPT_DIR" \
         "$INNOVUS_LOG_DIR" "$INNOVUS_OUT_DIR" "$INNOVUS_RPT_DIR" "$XCE_OUT_DIR" "$IMC_LOG_DIR" "$IMC_RPT_DIR" "$COV_RPT_DIR"

# Verificações

for f in $LIB_FILES; do

[ -f "$f" ] || { echo "ERRO: lib não encontrada: $f" >&2; return 1; }

done

for f in $RTL_FILES $TB_FILES $UVM_FILES; do

[ -f "$f" ] || { echo "ERRO: arquivo HDL não encontrado: $f" >&2; return 1; }

done

LEF_FOUND=""
for f in $LEF_FILES; do
if [ -f "$f" ]; then
LEF_FOUND="$LEF_FOUND $f"
else
echo "LEF Nao encontrado, ignorando: $f" >&2
fi
done



export LEF_FILES="${LEF_FOUND# }"
unset LEF_FOUND f
