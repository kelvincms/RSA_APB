####################################################################################################
## Synthesizing to generic
####################################################################################################

# CLOCK_GATING=1: cada grupo de registradores com o mesmo enable ganha uma porta
# de clock (TLATNCA da gsclib045) no lugar de um multiplexador por flip-flop
if {$CLOCK_GATING} {
	set_db lp_insert_clock_gating true
	# Sem scan (DFT=0), a porta de clock não precisa de entrada de teste: a TLATNCA não tem,
	# e a TLATNTSCA, que o Genus escolheria, ficaria com ela ligada a uma constante
	if {!$DFT} {
		set_db [get_db designs] .lp_clock_gating_cell [lindex [get_db lib_cells -if {.base_name == TLATNCAX2}] 0]
	}
}

## Constraints Setup: os SDCs vêm do MMMC (mmmc.tcl), um por constraint mode
init_design
check_timing_intent > ${_REPORTS_PATH}/design/check_timing_intent_${DATE}.txt

write_db ${_REPORTS_PATH}/design/snapshot.${DATE}.db

puts "Currently doing: Generic Synthesis"

syn_generic


report_area   > $_REPORTS_PATH/generic/${DESIGN}_area.rpt
report_timing > $_REPORTS_PATH/generic/${DESIGN}_timing.rpt

####################################################################################################
## Synthesizing to gates
####################################################################################################
puts "Currently doing: PORT MAPPING"
syn_map
report_dp     > $_REPORTS_PATH/map/${DESIGN}_datapath.rpt
report_area   > $_REPORTS_PATH/map/${DESIGN}_area.rpt
report_power  > $_REPORTS_PATH/map/${DESIGN}_power.rpt
report_gates  > $_REPORTS_PATH/map/${DESIGN}_gates.rpt
report_timing > $_REPORTS_PATH/map/${DESIGN}_timing.rpt

#######################################################################################################
## Optimize Netlist
#######################################################################################################

if {$DFT} {
	puts "Currently doing: SCAN CHAIN CONNECTION"
	connect_scan_chain
	report dft_chains > ${_REPORTS_PATH}/dft/chains.log
}

puts "Currently doing: NETLIST OPTIMIZATION"
syn_opt

if {$DFT} {
	report dft_registers > ${_REPORTS_PATH}/dft/dftreg.rpt
	report dft_chains    > ${_REPORTS_PATH}/dft/dftchains.rpt
}

write_hdl     > ${_OUTPUTS_PATH}/${DESIGN}-gatelevel.v
write_netlist > ${_OUTPUTS_PATH}/${TOP}-netlist_f.v
write_script  > ${_OUTPUTS_PATH}/${DESIGN}-gatelevel.script

# Um SDC por analysis view do mmmc.tcl (todas, incluindo as de hold e as de scan)
foreach view {FUNC_WC FUNC_WCL FUNC_BC FUNC_LT REDU_WC REDU_BC SCAN_WC SCAN_LT} {
  write_sdc -view $view > ${_OUTPUTS_PATH}/${DESIGN}-gatelevel_${view}.sdc
}

# SDF só das views funcionais de setup: o Genus só calcula timing nas de setup,
# e um write_sdf numa view só de hold (FUNC_BC, FUNC_LT, REDU_BC, SCAN_LT) falha com TUI-614
foreach view {FUNC_WC FUNC_WCL REDU_WC} {
  write_sdf -view $view -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > ${_OUTPUTS_PATH}/${DESIGN}-gatelevel_${view}.sdf
}

if {$DFT} {
	write_scandef > ${_OUTPUTS_PATH}/scan_chain.def
}

# Base de dados para o Innovus (genus_db/cmn/...).
# Numa pasta própria: o write_db -common apaga o diretório de destino inteiro.
write_db -common -legacy -all_root_attributes ${_OUTPUTS_PATH}/genus_db/

write_reports -directory ${_REPORTS_PATH}/opt/ -tag "report"

#################################
### write_do_lec
#################################

#write_do_lec -golden_design fv_map -revised_design ${_OUTPUTS_PATH}/${DESIGN}_m.v -logfile  ${_LOG_PATH}/intermediate2final.lec.log > ${_OUTPUTS_PATH}/intermediate2final.lec.do
##Uncomment if the RTL is to be compared with the final netlist..
##write_do_lec -revised_design ${_OUTPUTS_PATH}/${DESIGN}_m.v -logfile ${_LOG_PATH}/rtl2final.lec.log > ${_OUTPUTS_PATH}/rtl2final.lec.do
puts "Writting final DB"
write_db ${_REPORTS_PATH}/design/final.${DATE}.db
puts "Final Runtime & Memory."
time_info FINAL
puts "============================"
puts "Synthesis Finished ........."
puts "============================"

quit