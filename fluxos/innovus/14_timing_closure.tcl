# Fechamento de timing (L13): aperta o modo funcional e tenta fechar com optDesign.

puts "Currently doing: TIMING_CLOSURE"

set TIMING_CLOSURE $out_dir/timing_closure
set PERIOD 7ns

file mkdir $TIMING_CLOSURE

timeDesign -postRoute -expandedViews -outDir $TIMING_CLOSURE/10ns_pre${PERIOD}

summaryReport > $TIMING_CLOSURE/10ns_summary_report_pre
reportGateCount > $TIMING_CLOSURE/10ns_gate_count_pre

update_constraint_mode -name Functional -sdc_files $::env(SDC_DIR)/${init_top_cell}_functional_apertado.sdc
# Depois do CTS os clocks sao propagados
set_interactive_constraint_modes Functional
set_propagated_clock [all_clocks]
set_interactive_constraint_modes {}
timeDesign -postRoute -expandedViews -outDir $TIMING_CLOSURE/${PERIOD}_preopt

optDesign -postRoute -setup -hold -outDir $TIMING_CLOSURE/${PERIOD}_optDesign

# Resultado final em diretorios proprios: o optDesign grava resumos de setup e de hold
# no mesmo diretorio, e e facil ler um pelo outro

summaryReport > $TIMING_CLOSURE/${PERIOD}_summary_report
reportGateCount > $TIMING_CLOSURE/${PERIOD}_gate_count

timeDesign -postRoute -expandedViews -outDir $TIMING_CLOSURE/${PERIOD}_final_setup
timeDesign -postRoute -expandedViews -hold -outDir $TIMING_CLOSURE/${PERIOD}_final_hold


