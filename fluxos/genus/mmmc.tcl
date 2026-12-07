#################################################################################
#
# MMMC (Multi-Mode Multi-Corner) do top_apb_rsa
#   2 library sets x 1 RC corner -> 2 delay corners (slow / fast)
#   2 constraint modes (Functional 100 MHz / Redu_clock 50 MHz)
#   4 analysis views (AV1..AV4), todas ativas para setup e hold
#
#################################################################################

# Lido pelo read_mmmc (setup.tcl). Os caminhos vêm do ambiente (common.sh),
# e não de variáveis do setup.tcl: assim o arquivo vale sozinho.
set STDCELL_DIR $::env(STDCELL_DIR)
set SDC_PREFIX  $::env(SDC_DIR)/$::env(TOP_MODULE)

## libraries:

create_library_set -name Slow1.0 -timing $STDCELL_DIR/timing/slow_vdd1v0_basicCells.lib
create_library_set -name Fast1.0 -timing $STDCELL_DIR/timing/fast_vdd1v0_basicCells.lib

## RC Corner (o QRC fica ao lado da pasta das células)
create_rc_corner -name RC_C -qrc_tech [file dirname $STDCELL_DIR]/gsclib045_tech/qrc/qx/gpdk045.tch


## Timing conditions
create_timing_condition -name T_SLOW -library_sets Slow1.0
create_timing_condition -name T_FAST -library_sets Fast1.0

## Delay corner

create_delay_corner -name D_SLOW -timing_condition T_SLOW -rc_corner RC_C
create_delay_corner -name D_FAST -timing_condition T_FAST -rc_corner RC_C

## Constraint mode

create_constraint_mode -name Functional -sdc_files ${SDC_PREFIX}_functional.sdc
create_constraint_mode -name Redu_clock -sdc_files ${SDC_PREFIX}_redu_clock.sdc

## Analysis view

create_analysis_view -name AV1 -constraint_mode Functional -delay_corner D_SLOW
create_analysis_view -name AV2 -constraint_mode Functional -delay_corner D_FAST
create_analysis_view -name AV3 -constraint_mode Redu_clock -delay_corner D_SLOW
create_analysis_view -name AV4 -constraint_mode Redu_clock -delay_corner D_FAST

set_analysis_view -setup AV1 AV2 AV3 AV4 -hold AV1 AV2 AV3 AV4
