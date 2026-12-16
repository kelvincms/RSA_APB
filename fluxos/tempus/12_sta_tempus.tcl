# STA de sign-off no Tempus, sobre o netlist pós-rota (09) e os SPEFs do extrator nativo (11).
# Um SPEF por rc corner do MMMC, cada um lido no seu corner.
# Precisa do ambiente do projeto (common.sh): rode com fluxos/tempus/run.sh.

puts "Currently doing: STA_TEMPUS"

set init_top_cell $::env(TOP_MODULE)
set out_dir       $::env(INNOVUS_OUT_DIR)

set STA_DIR $::env(REPORT_DIR)/tempus
file mkdir $STA_DIR

# O MMMC que o Genus escreveu (o mesmo que o 01_setup do Innovus lê)
read_view_definition $::env(GENUS_OUT_DIR)/genus_db/cmn/${init_top_cell}.mmmc.tcl
read_verilog $out_dir/write_outputs/${init_top_cell}_postroute.v
# O MMMC só passa a existir depois do set_top_module
set_top_module $init_top_cell

# Um SPEF por rc corner, com o nome que o 11 grava: <top>_<rc_corner>.spef
foreach rc [all_rc_corners] {
    puts "SPEF do corner $rc"
    read_spef -rc_corner $rc $out_dir/extraction/${init_top_cell}_${rc}.spef
}

# Depois do CTS os clocks são propagados, e não ideais como na síntese
set_interactive_constraint_modes [all_constraint_modes -active]
set_propagated_clock [all_clocks]
set_interactive_constraint_modes {}

# O mesmo modo de análise do Innovus (06_routing): OCV, com remoção do pessimismo
# do caminho comum do clock (CPPR). Sem o CPPR, o hold fica pessimista.
setAnalysisMode -analysisType onChipVariation -cppr both

# Views de setup (corners lentos) e de hold (corners rápidos), as mesmas do mmmc.tcl.
# O modo funcional já tem scan_en = 0 no próprio SDC (set_case_analysis); a cadeia de
# scan é verificada nas views SCAN_* (modo de teste, top_apb_rsa_scan.sdc).
set SETUP_VIEWS {FUNC_WC FUNC_WCL REDU_WC SCAN_WC}
set HOLD_VIEWS  {FUNC_BC FUNC_LT REDU_BC SCAN_LT}

# 1) Sem integridade de sinal
setDelayCalMode -SIAware false
foreach v $SETUP_VIEWS { report_timing -view $v -max_paths 5        > $STA_DIR/setup_${v}_semSI.rpt }
foreach v $HOLD_VIEWS  { report_timing -view $v -early -max_paths 5 > $STA_DIR/hold_${v}_semSI.rpt }
report_analysis_summary > $STA_DIR/resumo_semSI.rpt

# 2) Com integridade de sinal (crosstalk: delta delay)
setDelayCalMode -SIAware true
setSIMode -enable_glitch_report true
foreach v $SETUP_VIEWS { report_timing -view $v -max_paths 5        > $STA_DIR/setup_${v}_SI.rpt }
foreach v $HOLD_VIEWS  { report_timing -view $v -early -max_paths 5 > $STA_DIR/hold_${v}_SI.rpt }
report_analysis_summary > $STA_DIR/resumo_SI.rpt

# Extensão: glitches (ruído funcional)
#report_noise -txtfile $STA_DIR/glitch.rpt