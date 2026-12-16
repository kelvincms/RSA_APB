# MMMC: corners WC e BC (+ WCL e LT, se a biblioteca tiver), modos Functional, Redu_clock e Scan.
# Setup nos corners lentos, hold nos rápidos. Arquivos do tech.sh; listas de views do common.sh.

set SDC_PREFIX $::env(SDC_DIR)/$::env(TOP_MODULE)

## <corner> <library set> <.lib> <opções do RC corner>; sem .lib, o corner é pulado
set CORNERS [list \
    WC  WORST_CASE         $::env(MMMC_LIB_WC)  $::env(MMMC_RC_WC) \
    WCL WORST_CASE_LOWTEMP $::env(MMMC_LIB_WCL) $::env(MMMC_RC_WCL) \
    BC  BEST_CASE          $::env(MMMC_LIB_BC)  $::env(MMMC_RC_BC) \
    LT  LOW_TEMPERATURE    $::env(MMMC_LIB_LT)  $::env(MMMC_RC_LT) ]

foreach {c lib_set libs rc_opts} $CORNERS {
    if {$libs eq ""} { continue }
    create_library_set      -name $lib_set   -timing $libs
    create_rc_corner        -name RC_$c      {*}$rc_opts
    create_timing_condition -name T_$lib_set -library_sets $lib_set
    create_delay_corner     -name D_$c       -timing_condition T_$lib_set -rc_corner RC_$c
}

## Constraint modes
create_constraint_mode -name Functional -sdc_files ${SDC_PREFIX}_functional.sdc
create_constraint_mode -name Redu_clock -sdc_files ${SDC_PREFIX}_redu_clock.sdc
create_constraint_mode -name Scan       -sdc_files ${SDC_PREFIX}_scan.sdc

## Views <modo>_<corner> (ex.: FUNC_WC = Functional em D_WC)
array set MODO {FUNC Functional REDU Redu_clock SCAN Scan}
foreach v [lsort -unique [concat $::env(MMMC_SETUP_VIEWS) $::env(MMMC_HOLD_VIEWS)]] {
    lassign [split $v _] m c
    create_analysis_view -name $v -constraint_mode $MODO($m) -delay_corner D_$c
}

set_analysis_view -setup $::env(MMMC_SETUP_VIEWS) -hold $::env(MMMC_HOLD_VIEWS)
