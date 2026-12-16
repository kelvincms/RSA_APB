# STA de sign-off: netlist pós-rota (09) e SPEFs do 11. Rode com fluxos/tempus/run.sh.

puts "Currently doing: STA_TEMPUS"

set init_top_cell $::env(TOP_MODULE)
set out_dir       $::env(INNOVUS_OUT_DIR)

set STA_DIR $::env(REPORT_DIR)/tempus
file mkdir $STA_DIR

# MMMC gravado pelo Genus
read_view_definition $::env(GENUS_OUT_DIR)/genus_db/cmn/${init_top_cell}.mmmc.tcl
read_verilog $out_dir/write_outputs/${init_top_cell}_postroute.v
set_top_module $init_top_cell

# SPEF de TEMPUS_SPEF em todos os corners, ou um nativo por RC corner
foreach rc [all_rc_corners] {
    if {$::env(TEMPUS_SPEF) ne ""} {
        set spef $out_dir/extraction/${init_top_cell}_$::env(TEMPUS_SPEF).spef
    } else {
        set spef $out_dir/extraction/${init_top_cell}_${rc}.spef
    }
    puts "SPEF do corner $rc: $spef"
    read_spef -rc_corner $rc $spef
}

# Clocks propagados
set_interactive_constraint_modes [all_constraint_modes -active]
set_propagated_clock [all_clocks]
set_interactive_constraint_modes {}

# OCV com CPPR, como no Innovus
setAnalysisMode -analysisType onChipVariation -cppr both

set SETUP_VIEWS $::env(MMMC_SETUP_VIEWS)
set HOLD_VIEWS  $::env(MMMC_HOLD_VIEWS)

# 1) Sem SI
setDelayCalMode -SIAware false
foreach v $SETUP_VIEWS { report_timing -view $v -max_paths 5        > $STA_DIR/setup_${v}_semSI.rpt }
foreach v $HOLD_VIEWS  { report_timing -view $v -early -max_paths 5 > $STA_DIR/hold_${v}_semSI.rpt }
report_analysis_summary > $STA_DIR/resumo_semSI.rpt

# 2) Com SI (delta delay de crosstalk)
setDelayCalMode -SIAware true
setSIMode -enable_glitch_report true
foreach v $SETUP_VIEWS { report_timing -view $v -max_paths 5        > $STA_DIR/setup_${v}_SI.rpt }
foreach v $HOLD_VIEWS  { report_timing -view $v -early -max_paths 5 > $STA_DIR/hold_${v}_SI.rpt }
report_analysis_summary > $STA_DIR/resumo_SI.rpt

