# Fechamento de timing: troca o SDC funcional pelo apertado e roda o optDesign pós-rota

puts "Currently doing: TIMING_CLOSURE"

set TIMING_CLOSURE $out_dir/timing_closure
# Períodos dos SDCs, usados nos nomes dos relatórios (ex.: 4ns, 2ns)
proc periodo_sdc {arq} {
    set fp [open $arq]
    set txt [read $fp]
    close $fp
    if {![regexp -- {create_clock[^\n]*-period\s+([0-9.]+)} $txt -> p]} {
        error "create_clock -period não encontrado em $arq"
    }
    return "[format %g $p]ns"
}
set PERIOD_BASE [periodo_sdc $::env(SDC_DIR)/${init_top_cell}_functional.sdc]          ;# antes de apertar
set PERIOD      [periodo_sdc $::env(SDC_DIR)/${init_top_cell}_functional_apertado.sdc] ;# apertado
puts "TIMING_CLOSURE: functional $PERIOD_BASE -> apertado $PERIOD"

file mkdir $TIMING_CLOSURE

timeDesign -postRoute -expandedViews -outDir $TIMING_CLOSURE/${PERIOD_BASE}_pre${PERIOD}

summaryReport > $TIMING_CLOSURE/${PERIOD_BASE}_summary_report_pre
reportGateCount > $TIMING_CLOSURE/${PERIOD_BASE}_gate_count_pre

update_constraint_mode -name Functional -sdc_files $::env(SDC_DIR)/${init_top_cell}_functional_apertado.sdc
# Clocks propagados
set_interactive_constraint_modes Functional
set_propagated_clock [all_clocks]
set_interactive_constraint_modes {}
timeDesign -postRoute -expandedViews -outDir $TIMING_CLOSURE/${PERIOD}_preopt

optDesign -postRoute -setup -hold -outDir $TIMING_CLOSURE/${PERIOD}_optDesign

# Setup e hold finais em pastas separadas
summaryReport > $TIMING_CLOSURE/${PERIOD}_summary_report
reportGateCount > $TIMING_CLOSURE/${PERIOD}_gate_count

timeDesign -postRoute -expandedViews -outDir $TIMING_CLOSURE/${PERIOD}_final_setup
timeDesign -postRoute -expandedViews -hold -outDir $TIMING_CLOSURE/${PERIOD}_final_hold


