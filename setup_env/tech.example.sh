#!/bin/bash
# Arquivo de tecnologia: tudo o que depende do PDK. Modelo para o GPDK045 (gsclib045 v4.4).
# Para outra tecnologia: cp setup_env/tech.example.sh setup_env/tech.sh (local) e ajuste.
# Vazio = etapa pulada ou escolha da ferramenta.

STDCELL_DIR=$TECH_DIR/gpdk045_workspace/gsclib045_all_v4.4/gsclib045
PDK_DIR=$TECH_DIR/gpdk045_workspace/gpdk045_v_6_0
QRC_TECH=$(dirname "$STDCELL_DIR")/gsclib045_tech/qrc/qx/gpdk045.tch

# Corner lento (LEC, simulação gate-level, Modus)
export LIB_FILES="$STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib"
export LIB_V_FILES="$STDCELL_DIR/verilog/slow_vdd1v0_basicCells.v"
export LEF_FILES="$STDCELL_DIR/lef/gsclib045_tech.lef $STDCELL_DIR/lef/gsclib045_macro.lef"

# MMMC: .lib e opções do create_rc_corner por corner (só slow e fast: sem WCL e LT)
export MMMC_LIB_WC="$STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib"
export MMMC_LIB_WCL=""
export MMMC_LIB_BC="$STDCELL_DIR/timing/fast_vdd1v0_basicCells.lib"
export MMMC_LIB_LT=""
export MMMC_RC_WC="-qrc_tech $QRC_TECH"
export MMMC_RC_WCL=""
export MMMC_RC_BC="-qrc_tech $QRC_TECH"
export MMMC_RC_LT=""

# SDCs próprios (padrão: constraints/)
# export SDC_DIR=$PROJ_ROOT/setup_env/constraints

# Innovus
export TECH_PROCESS=45                 # setDesignMode -process
export EXTRACT_EFFORT=medium           # "low" exige captables
export ROUTE_BOTTOM_LAYER=1

# Camadas
export LAYER_PIN=Metal3
export LAYER_RING_H=Metal5             # anel: cima e baixo
export LAYER_RING_V=Metal6             # anel: laterais e stripes
export LAYERS_SIGNAL="Metal1 Metal2 Metal3 Metal4"
export LAYER_CTS_NDR="Metal1:Metal4"   # faixa da regra de largura dupla do clock
export LAYER_CTS_TOP=Metal4
export LAYER_CTS_TRUNK_BOTTOM=Metal3

# Células
export TAP_CELL=""                     # o gsclib045 não precisa de well taps
export TAP_INTERVAL=""                 # um
export TAP_RULE=""                     # um
export CTS_BUF_REGEX=""
export CTS_INV_REGEX=""
export ANTENNA_CELL="ANTENNA"
export DECAP_CELLS="DECAP10 DECAP9 DECAP8 DECAP7 DECAP6 DECAP5 DECAP4 DECAP3"   # sem DECAP2: viola o DRC
export FILLER_CELLS="FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1"
export LVS_PHYSICAL_CELLS="$DECAP_CELLS $ANTENNA_CELL"   # células físicas com dispositivos

# GDSII
export GDS_CELL_FILES="$STDCELL_DIR/gds/gsclib045.gds"
export GDS_MAP_FILE=""                 # vazio = fluxos/innovus/innovus2gds.layerMap

# IR drop
export IR_EXTRACTION_TECH="$PDK_DIR/qrc/rcworst/qrcTechFile"
export VDD_NOMINAL=0.9
export VDD_THRESHOLD=0.885

# Quantus (<nome>=<qrcTechFile>) e SPEF lido pelo Tempus (vazio = nativo por RC corner)
export QUANTUS_TECH_FILES="typical=$PDK_DIR/qrc/typical/qrcTechFile rcworst=$PDK_DIR/qrc/rcworst/qrcTechFile rcbest=$PDK_DIR/qrc/rcbest/qrcTechFile"
export TEMPUS_SPEF=quantus_typical

# Pegasus
export PVS_DRC_RULES="$PDK_DIR/pvs/pvlDRC.rul"
export PVS_LVS_RULES="$PDK_DIR/pvs/pvlLVS.rul"
export PVS_CONTROL_FILE="$PDK_DIR/pvs/pvs_control_file"
export LVS_CDL_FILES="$STDCELL_DIR/cdl/gsclib045.cdl"

unset STDCELL_DIR PDK_DIR QRC_TECH
