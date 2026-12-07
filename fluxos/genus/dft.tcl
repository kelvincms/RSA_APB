####################################################################################################
## DFT: configuração da cadeia de scan (antes do syn_generic)
####################################################################################################

# Design sem scan (DFT=0): nada a configurar
if {!$DFT} { return }

puts "Currently doing: DFT SETUP"

set_db dft_scan_style muxed_scan
set_db dft_identify_top_level_test_clocks true
set_db dft_identify_test_signals true

# O top_apb_rsa não tem scan_en, scanin e scanout no RTL: o Genus cria as portas.
# Se um dia o RTL passar a ter essas portas, o -create_port(s) some sozinho.
set cria [expr {[llength [get_db ports -if {.base_name == scan_en}]] ? "" : "-create_port"}]
define_dft shift_enable -name test_signal1 -active high {*}$cria scan_en
set cria [expr {[llength [get_db ports -if {.base_name == scanin}]] ? "" : "-create_ports"}]
define_dft scan_chain -name scan_chain_1 -sdi scanin -sdo scanout -shift_enable test_signal1 {*}$cria

set_compatible_test_clocks -all

check_dft_rules > ${_REPORTS_PATH}/dft/${DESIGN}-DFTcheck
check_design -multiple_driver

report dft_registers  > ${_REPORTS_PATH}/dft/${DESIGN}-DFTregs
report_dft_violations > ${_REPORTS_PATH}/dft/${DESIGN}-DFTViols
