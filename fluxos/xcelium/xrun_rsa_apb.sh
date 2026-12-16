#!/bin/bash
# Simula o top_apb_rsa com o testbench simples do lab (testbench/apb_rsa/08_top_apb_rsa_tb.sv).
# Uso: ./xrun_rsa_apb.sh rtl|genus|innovus [vcd] [opcoes extras do xrun]
# "vcd" grava $XCE_OUT_DIR/top_apb_rsa_tb_<modo>.vcd durante uma cifragem completa (lab de potencia).
# Exemplo de opcao extra: -define NOME, para ligar um bloco `ifdef NOME do testbench.
set -e
cd "$(dirname "$0")"
source ../common.sh

TB=$TB_DIR/apb_rsa/08_top_apb_rsa_tb.sv
TB_TOP_RSA=top_apb_rsa_tb
DUT_INST=${TB_TOP_RSA}.uut
GENUS_SDF=$GENUS_OUT_DIR/${DESIGN}-gatelevel_FUNC_WC.sdf
INNOVUS_NETLIST=$INNOVUS_OUT_DIR/write_outputs/${TOP_MODULE}_postroute.v
INNOVUS_SDF=$INNOVUS_OUT_DIR/write_outputs/${TOP_MODULE}_postroute_FUNC_WC.sdf

OPTS="-64bit -sv -timescale 1ns/1ps -top $TB_TOP_RSA -access +r -nocopyright"
MODO=$1; shift
OPTS="$OPTS -l $XCE_LOG_DIR/xrun_rsa_apb_${MODO}.log -xmlibdirname $XCE_OUT_DIR/xcelium_rsa_apb_${MODO}.d"
[ "$1" = vcd ] && { OPTS="$OPTS -define DUMP_VCD +VCD_FILE=$XCE_OUT_DIR/${TB_TOP_RSA}_${MODO}.vcd"; shift; }
OPTS="$OPTS $*"

# Gera o .cmd do SDF (no lab eram os scripts/sdf_rsa_*.cmd, escritos a mao).
# O SDF é compilado antes (xmsdfc), para o .sdf.X ir para $XCE_OUT_DIR e não para esta pasta.
sdf_cmd() {
  xmsdfc "$1" -output "$XCE_OUT_DIR/sdf_rsa_$MODO.sdf.X" -nocopyright
  cat > "$XCE_OUT_DIR/sdf_rsa_$MODO.cmd" <<EOF
COMPILED_SDF_FILE="$XCE_OUT_DIR/sdf_rsa_$MODO.sdf.X",
LOG_FILE="$XCE_LOG_DIR/sdf_rsa_$MODO.log",
SCOPE=$DUT_INST,
MTM_CONTROL="MAXIMUM",
SCALE_FACTORS="1.0:1.0:1.0",
SCALE_TYPE="FROM_MAXIMUM";
EOF
}

case "$MODO" in
  rtl)
    xrun $OPTS $RTL_FILES $TB ;;
  genus)
    sdf_cmd "$GENUS_SDF"
    xrun $OPTS -define USE_NETLIST -maxdelays -sdf_cmd_file $XCE_OUT_DIR/sdf_rsa_genus.cmd \
      $LIB_V_FILES $NETLIST $TB ;;
  innovus)
    sdf_cmd "$INNOVUS_SDF"
    xrun $OPTS -define USE_NETLIST -maxdelays -sdf_cmd_file $XCE_OUT_DIR/sdf_rsa_innovus.cmd \
      $LIB_V_FILES $INNOVUS_NETLIST $TB ;;
  *)
    echo "uso: ./xrun_rsa_apb.sh rtl|genus|innovus [vcd]"; exit 1 ;;
esac
