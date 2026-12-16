#!/bin/bash
# ------------------------------------------------------------------
# Arquivo de tecnologia: tudo o que depende do PDK fica aqui, e os
# scripts do fluxo leem só estas variáveis.
#
# Este modelo usa o GPDK045 (gsclib045 v4.4), o PDK genérico da Cadence.
# Para outra tecnologia, copie para setup_env/tech.sh (não versionado)
# e ajuste:
#
#   cp setup_env/tech.example.sh setup_env/tech.sh
#
# O fluxos/common.sh carrega o tech.sh se ele existir; senão, este modelo.
# ------------------------------------------------------------------

STDCELL_DIR=$TECH_DIR/gpdk045_workspace/gsclib045_all_v4.4/gsclib045
PDK_DIR=$TECH_DIR/gpdk045_workspace/gpdk045_v_6_0
QRC_TECH=$(dirname "$STDCELL_DIR")/gsclib045_tech/qrc/qx/gpdk045.tch

# ---------------------------------------------------------
# Corner lento: o que LEC, simulação gate-level e Modus leem
# ---------------------------------------------------------
export LIB_FILES="$STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib"
export LIB_V_FILES="$STDCELL_DIR/verilog/slow_vdd1v0_basicCells.v"
export LEF_FILES="$STDCELL_DIR/lef/gsclib045_tech.lef $STDCELL_DIR/lef/gsclib045_macro.lef"

# ---------------------------------------------------------
# MMMC (fluxos/genus/mmmc.tcl): uma .lib por corner e as opções
# de cada create_rc_corner (-qrc_tech <arq> ou -cap_table <arq>,
# com -temperature quando fizer sentido).
# O gsclib045 só tem os corners slow e fast: WCL e LT repetem WC e BC.
# ---------------------------------------------------------
export MMMC_LIB_WC="$STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib"
export MMMC_LIB_WCL="$STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib"
export MMMC_LIB_BC="$STDCELL_DIR/timing/fast_vdd1v0_basicCells.lib"
export MMMC_LIB_LT="$STDCELL_DIR/timing/fast_vdd1v0_basicCells.lib"

export MMMC_RC_WC="-qrc_tech $QRC_TECH"
export MMMC_RC_WCL="-qrc_tech $QRC_TECH"
export MMMC_RC_BC="-qrc_tech $QRC_TECH"
export MMMC_RC_LT="-qrc_tech $QRC_TECH"

# ---------------------------------------------------------
# Innovus
# ---------------------------------------------------------
export TECH_PROCESS=45                 # setDesignMode -process (nm)
export EXTRACT_EFFORT=medium           # setExtractRCMode -effortLevel ("low" exige captables)

# Camadas
export LAYER_PIN=Metal3                # pinos de I/O (04_placement)
export LAYER_RING_H=Metal5             # anel: lados de cima e de baixo (horizontal)
export LAYER_RING_V=Metal6             # anel: laterais e stripes (vertical)
export LAYERS_SIGNAL="Metal1 Metal2 Metal3 Metal4"   # bloqueio da margem de I/O (margem_io.tcl)
export LAYER_CTS_NDR="Metal1:Metal4"   # faixa da regra de largura dupla do clock
export LAYER_CTS_TOP=Metal4            # camada preferida do clock (top e trunk)
export LAYER_CTS_TRUNK_BOTTOM=Metal3   # camada inferior preferida do trunk

# Células (vazio = etapa pulada ou escolha da ferramenta)
export TAP_CELL=""                     # well tap (03); as células do gsclib045 não precisam
export TAP_INTERVAL=""                 # distância entre taps (um)
export TAP_RULE=""                     # distância máxima até um tap no verifyWellTap (um)
export CTS_BUF_REGEX=""                # regex dos buffers de clock (05)
export CTS_INV_REGEX=""                # regex dos inversores de clock (05)
export ANTENNA_CELL="ANTENNA"          # diodo de antena (06)
export DECAP_CELLS=""                  # decaps (07)
export FILLER_CELLS="FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1"   # fillers (07)

# GDSII (09): layout das células e mapa de camadas
export GDS_CELL_FILES="$STDCELL_DIR/gds/gsclib045.gds"
export GDS_MAP_FILE=""                 # vazio = fluxos/innovus/innovus2gds.layerMap

# IR drop (10)
export IR_EXTRACTION_TECH="$PDK_DIR/qrc/rcworst/qrcTechFile"
export VDD_NOMINAL=0.9                 # tensão do corner analisado (V)
export VDD_THRESHOLD=0.885             # limiar de queda aceitável (V)

# ---------------------------------------------------------
# Pegasus (DRC e LVS)
# ---------------------------------------------------------
export PVS_DRC_RULES="$PDK_DIR/pvs/pvlDRC.rul"
export PVS_LVS_RULES="$PDK_DIR/pvs/pvlLVS.rul"
export PVS_CONTROL_FILE="$PDK_DIR/pvs/pvs_control_file"
export LVS_CDL_FILES="$STDCELL_DIR/cdl/gsclib045.cdl"

unset STDCELL_DIR PDK_DIR QRC_TECH
