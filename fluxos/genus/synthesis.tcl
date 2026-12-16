####################################################################################################
## Synthesizing to generic
####################################################################################################

# CLOCK_GATING=1: portas de clock (ICG) no lugar dos enables dos registradores
if {$CLOCK_GATING} {
	set_db lp_insert_clock_gating true
	# Sem scan, ICG sem entrada de teste
	if {!$DFT} {
		set_db [get_db designs] .lp_clock_gating_cell [lindex [get_db lib_cells -if {.base_name == TLATNCAX2}] 0]
	}
}

## Constraints (SDCs do MMMC)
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

# SDC de todas as views; SDF só das funcionais de setup (em view de hold dá TUI-614)
foreach view [lsort -unique [concat $::env(MMMC_SETUP_VIEWS) $::env(MMMC_HOLD_VIEWS)]] {
  write_sdc -view $view > ${_OUTPUTS_PATH}/${DESIGN}-gatelevel_${view}.sdc
}

foreach view [lsearch -all -inline -not -glob $::env(MMMC_SETUP_VIEWS) SCAN_*] {
  write_sdf -view $view -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > ${_OUTPUTS_PATH}/${DESIGN}-gatelevel_${view}.sdf
}

if {$DFT} {
	write_scandef > ${_OUTPUTS_PATH}/scan_chain.def
}

# Banco para o Innovus, numa pasta própria (o write_db -common apaga o destino)
write_db -common -legacy -all_root_attributes ${_OUTPUTS_PATH}/genus_db/

write_reports -directory ${_REPORTS_PATH}/opt/ -tag "report"

puts "Writting final DB"
write_db ${_REPORTS_PATH}/design/final.${DATE}.db
puts "Final Runtime & Memory."
time_info FINAL
puts "============================"
puts "Synthesis Finished ........."
puts "============================"

quit