# Template Script for RTL->Gate-Level Flow
# (generated from GENUS 17.10-p007_1)
puts "Hostname : [info hostname]"

## Variaveis globais
#####################################################################
set DESIGN    $::env(DESIGN)       ;# nome do projeto (pastas, SDC, relatórios)
set TOP       $::env(TOP_MODULE)   ;# nome do módulo top (elaborate)
set RTL_LIST  $::env(RTL_FILES)    ;# arquivos em ordem, package primeiro
set _OUTPUTS_PATH $::env(GENUS_OUT_DIR)
set _REPORTS_PATH $::env(GENUS_RPT_DIR)
set LIB_LIST  $::env(LIB_FILES)
set LEF_LIST  $::env(LEF_FILES)
set DESIGN_PATH [list  $::env(DESIGN_V_DIR) $::env(DESIGN_SV_DIR)]
set SDC_PATH  $::env(SDC_DIR)

# Chaves da síntese, com o padrão de quem não as define no ambiente:
#   DFT          1: cadeia de scan (dft.tcl); DFT=0 ./run.sh sintetiza sem scan
#   CLOCK_GATING 0: com 1, o Genus troca os enables dos registradores por portas de clock (ICG)
set DFT          [expr {[info exists ::env(DFT)]          ? $::env(DFT)          : 1}]
set CLOCK_GATING [expr {[info exists ::env(CLOCK_GATING)] ? $::env(CLOCK_GATING) : 0}]

set DATE [clock format [clock seconds] -format "%b%d-%H%M%S"]

#set_db / .init_lib_search_path  [list $LIB_PATH $LEF_PATH]
#set_db / .script_search_path {. <path>}
set_db / .init_hdl_search_path  $DESIGN_PATH
set_db / .information_level 1
set_db / .verification_directory_naming_style ${_OUTPUTS_PATH}/fv/$DESIGN
set_db use_tiehilo_for_const unique
set_db remove_assigns true

#Directories

file mkdir ${_REPORTS_PATH}/generic
file mkdir ${_REPORTS_PATH}/map
file mkdir ${_REPORTS_PATH}/design
file mkdir ${_REPORTS_PATH}/opt
file mkdir ${_REPORTS_PATH}/dft

file mkdir ${_OUTPUTS_PATH}/generic


## Library setup
#####################################################################
# As bibliotecas (Liberty) vêm do MMMC, uma por library set.
# Um read_libs com as duas aqui faria o Genus descartar as células
# da segunda biblioteca (colisão de nomes, LBR-...).

# O MMMC vem antes do LEF: o Genus exige timing inicializado antes da parte física.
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
# Lê todos os arquivos RTL de uma vez, na ordem da lista
# (o package apb_rsa_pkg precisa ser lido antes dos módulos que o importam)
read_hdl -sv $RTL_LIST
elaborate $TOP

#check_design
#check_design -unresolved

check_design -all > ${_REPORTS_PATH}/design/check_design_${DATE}.txt

# Constraints: os SDCs vêm do MMMC e entram no init_design (synthesis.tcl),
# depois da configuração de DFT (dft.tcl).
