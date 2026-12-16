#################################################################################
#
# MMMC (Multi-Mode Multi-Corner) do top_apb_rsa
#   4 library sets x 4 RC corners -> 4 delay corners (WC, WCL, BC, LT)
#   3 constraint modes (Functional, Redu_clock e Scan)
#   8 analysis views: setup nos corners lentos, hold nos rápidos
#
#   Corner  Significado                 Processo  Tensão   Temperatura  Uso
#   WC      Worst Case                  lento     mínima   máxima       setup
#   WCL     Worst Case Low temperature  lento     mínima   mínima       setup (inversão de temperatura)
#   BC      Best Case                   rápido    máxima   típica/baixa hold
#   LT      Low Temperature             rápido    máxima   mínima       hold
#
# Lido pelo read_mmmc (setup.tcl). Os arquivos de cada corner vêm do arquivo de
# tecnologia (setup_env/tech.sh, carregado pelo common.sh): o MMMC em si não
# depende do PDK.
#################################################################################

set SDC_PREFIX $::env(SDC_DIR)/$::env(TOP_MODULE)

## Libraries
create_library_set -name WORST_CASE         -timing $::env(MMMC_LIB_WC)
create_library_set -name WORST_CASE_LOWTEMP -timing $::env(MMMC_LIB_WCL)
create_library_set -name BEST_CASE          -timing $::env(MMMC_LIB_BC)
create_library_set -name LOW_TEMPERATURE    -timing $::env(MMMC_LIB_LT)

## RC corners: as opções (arquivo do Quantus ou captable, temperatura) vêm do arquivo de tecnologia
create_rc_corner -name RC_WC  {*}$::env(MMMC_RC_WC)
create_rc_corner -name RC_WCL {*}$::env(MMMC_RC_WCL)
create_rc_corner -name RC_BC  {*}$::env(MMMC_RC_BC)
create_rc_corner -name RC_LT  {*}$::env(MMMC_RC_LT)

## Timing conditions
create_timing_condition -name T_WORST_CASE         -library_sets WORST_CASE
create_timing_condition -name T_WORST_CASE_LOWTEMP -library_sets WORST_CASE_LOWTEMP
create_timing_condition -name T_BEST_CASE          -library_sets BEST_CASE
create_timing_condition -name T_LOW_TEMPERATURE    -library_sets LOW_TEMPERATURE

## Delay corners: lento com RC pior, rápido com RC melhor
create_delay_corner -name D_WORST_CASE         -timing_condition T_WORST_CASE         -rc_corner RC_WC
create_delay_corner -name D_WORST_CASE_LOWTEMP -timing_condition T_WORST_CASE_LOWTEMP -rc_corner RC_WCL
create_delay_corner -name D_BEST_CASE          -timing_condition T_BEST_CASE          -rc_corner RC_BC
create_delay_corner -name D_LOW_TEMPERATURE    -timing_condition T_LOW_TEMPERATURE    -rc_corner RC_LT

## Constraint modes (períodos nos próprios SDCs)
create_constraint_mode -name Functional -sdc_files ${SDC_PREFIX}_functional.sdc
create_constraint_mode -name Redu_clock -sdc_files ${SDC_PREFIX}_redu_clock.sdc
create_constraint_mode -name Scan       -sdc_files ${SDC_PREFIX}_scan.sdc

## Analysis views: <modo>_<corner>
##   FUNC = Functional | REDU = Redu_clock | SCAN = Scan (shift da cadeia)
##   WC/WCL = lentos (setup) | BC/LT = rápidos (hold)
create_analysis_view -name FUNC_WC  -constraint_mode Functional -delay_corner D_WORST_CASE
create_analysis_view -name FUNC_WCL -constraint_mode Functional -delay_corner D_WORST_CASE_LOWTEMP
create_analysis_view -name FUNC_BC  -constraint_mode Functional -delay_corner D_BEST_CASE
create_analysis_view -name FUNC_LT  -constraint_mode Functional -delay_corner D_LOW_TEMPERATURE
create_analysis_view -name REDU_WC  -constraint_mode Redu_clock -delay_corner D_WORST_CASE
create_analysis_view -name REDU_BC  -constraint_mode Redu_clock -delay_corner D_BEST_CASE
## Modo de teste (scan shift): o que importa é o hold da cadeia, nos corners rápidos
create_analysis_view -name SCAN_WC  -constraint_mode Scan -delay_corner D_WORST_CASE
create_analysis_view -name SCAN_LT  -constraint_mode Scan -delay_corner D_LOW_TEMPERATURE
## Setup nos lentos, hold nos rápidos
set_analysis_view -setup {FUNC_WC FUNC_WCL REDU_WC SCAN_WC} -hold {FUNC_BC FUNC_LT REDU_BC SCAN_LT}
