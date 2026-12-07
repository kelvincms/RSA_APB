# STA de sign-off no Tempus (L10), sobre o netlist pos-rota (09) e o SPEF do Quantus (11).
# Precisa do ambiente do projeto (common.sh). Rode em fluxos/tempus/:
#   source ../common.sh && tempus -log $LOG_DIR/tempus/tempus -files 12_sta_tempus.tcl

puts "Currently doing: STA_TEMPUS"

set init_top_cell $::env(TOP_MODULE)
set out_dir       $::env(INNOVUS_OUT_DIR)

set STA_DIR $::env(REPORT_DIR)/tempus
file mkdir $STA_DIR

# gpdk045_workspace: dois níveis acima da pasta das células (STDCELL_DIR)
set PDK_DIR [file dirname [file dirname $::env(STDCELL_DIR)]]

# Período do clock da view AV1 (modo Functional), lido do SDC
set SDC_FILE $::env(SDC_DIR)/$::env(TOP_MODULE)_functional.sdc
set fp [open $SDC_FILE]
set sdc_txt [read $fp]
close $fp

set QRC_DIR $PDK_DIR/gpdk045_v_6_0/qrc

# O MMMC que o Genus escreveu (o mesmo que o 01_setup do Innovus le)
read_view_definition $::env(GENUS_OUT_DIR)/genus_db/cmn/${init_top_cell}.mmmc.tcl
read_verilog $out_dir/write_outputs/${init_top_cell}_postroute.v
# O MMMC so passa a existir depois do set_top_module
set_top_module $init_top_cell
puts "Corners de RC: [all_rc_corners]"
# RC corner do MMMC (genus/mmmc.tcl): RC_C
read_spef -rc_corner RC_C $out_dir/extraction/${init_top_cell}_quantus_typical.spef

# Depois do CTS os clocks sao propagados, e nao ideais como na sintese
set_interactive_constraint_modes [all_constraint_modes -active]
set_propagated_clock [all_clocks]
set_interactive_constraint_modes {}

# O mesmo modo de analise do Innovus (6_routing): OCV, com remocao do pessimismo
# do caminho comum do clock (CPPR). Sem o CPPR, o hold fica pessimista.
setAnalysisMode -analysisType onChipVariation -cppr both

# 1) Sem integridade de sinal
setDelayCalMode -SIAware false
foreach v {AV1 AV2 AV3 AV4} {
  report_timing -view $v -max_paths 5 > $STA_DIR/setup_${v}_semSI.rpt
  report_timing -view $v -early -max_paths 5 > $STA_DIR/hold_${v}_semSI.rpt
}
report_analysis_summary > $STA_DIR/resumo_semSI.rpt

# 2) Com integridade de sinal (crosstalk: delta delay)
setDelayCalMode -SIAware true
setSIMode -enable_glitch_report true
foreach v {AV1 AV2 AV3 AV4} {
  report_timing -view $v -max_paths 5 > $STA_DIR/setup_${v}_SI.rpt
  report_timing -view $v -early -max_paths 5 > $STA_DIR/hold_${v}_SI.rpt
}
report_analysis_summary > $STA_DIR/resumo_SI.rpt

# Extensao: glitches (ruido funcional)
#report_noise -txtfile $STA_DIR/glitch.rpt


# 3) Modo funcional sem scan: scan_en = 0 nos dois modos (Functional e Redu_clock)
set STA_DIR_FUNC $STA_DIR/sem_scan
file mkdir $STA_DIR_FUNC

set_interactive_constraint_modes [all_constraint_modes -active]
set_case_analysis 0 [get_ports scan_en]
set_interactive_constraint_modes {}

# Sem SI
setDelayCalMode -SIAware false
foreach v {AV1 AV2 AV3 AV4} {
  report_timing -view $v -max_paths 5       > $STA_DIR_FUNC/setup_${v}_semSI.rpt
  report_timing -view $v -early -max_paths 5 > $STA_DIR_FUNC/hold_${v}_semSI.rpt
}

# Com SI
setDelayCalMode -SIAware true
foreach v {AV1 AV2 AV3 AV4} {
  report_timing -view $v -max_paths 5       > $STA_DIR_FUNC/setup_${v}_SI.rpt
  report_timing -view $v -early -max_paths 5 > $STA_DIR_FUNC/hold_${v}_SI.rpt
}