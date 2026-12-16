# Setup da síntese: variáveis, MMMC, LEF e leitura do RTL
puts "Hostname : [info hostname]"

## Variaveis globais
#####################################################################
set DESIGN    $::env(DESIGN)
set TOP       $::env(TOP_MODULE)
set RTL_LIST  $::env(RTL_FILES)    ;# package primeiro
set _OUTPUTS_PATH $::env(GENUS_OUT_DIR)
set _REPORTS_PATH $::env(GENUS_RPT_DIR)
set LIB_LIST  $::env(LIB_FILES)
set LEF_LIST  $::env(LEF_FILES)
set DESIGN_PATH [list  $::env(DESIGN_V_DIR) $::env(DESIGN_SV_DIR)]
set SDC_PATH  $::env(SDC_DIR)

# Chaves: DFT (scan, padrão 1) e CLOCK_GATING (padrão 0), pelo ambiente
set DFT          [expr {[info exists ::env(DFT)]          ? $::env(DFT)          : 1}]
set CLOCK_GATING [expr {[info exists ::env(CLOCK_GATING)] ? $::env(CLOCK_GATING) : 0}]

set DATE [clock format [clock seconds] -format "%b%d-%H%M%S"]

set_db / .init_hdl_search_path  $DESIGN_PATH
set_db / .information_level 1
set_db / .verification_directory_naming_style ${_OUTPUTS_PATH}/fv/$DESIGN
# Constantes por tie cells e sem assign na netlist (senão o PREADY fica sem driver no LVS)
set_db use_tiehilo_for_const unique
set_db remove_assigns true

file mkdir ${_REPORTS_PATH}/generic
file mkdir ${_REPORTS_PATH}/map
file mkdir ${_REPORTS_PATH}/design
file mkdir ${_REPORTS_PATH}/opt
file mkdir ${_REPORTS_PATH}/dft

file mkdir ${_OUTPUTS_PATH}/generic


## Library setup
#####################################################################
# Liberty pelo MMMC (um read_libs com os dois corners colidiria nomes); MMMC antes do LEF
read_mmmc mmmc.tcl

if {[llength $LEF_LIST] > 0} {
read_physical -lef $LEF_LIST
} else {
puts "AVISO: SINTESE SEM LEF"
}

## Synthesis effort
set_db / .syn_generic_effort medium
set_db / .syn_map_effort high
set_db / .syn_opt_effort high

## Load Design
#####################################################################
read_hdl -sv $RTL_LIST
elaborate $TOP

check_design -all > ${_REPORTS_PATH}/design/check_design_${DATE}.txt

# Os SDCs entram no init_design (synthesis.tcl), depois do dft.tcl
