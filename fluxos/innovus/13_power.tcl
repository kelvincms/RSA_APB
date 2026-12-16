####################################################################################################
## Potência pós-layout (L11): sem vetores e com o VCD da simulação
## Adaptado do 13_power.tcl do lab. Numa sessão nova, parte do banco final do 09:
## restoreDesign $out_dir/write_outputs/L09_write_outputs.enc.dat top_apb_rsa
## O VCD vem da simulação pós-síntese: fluxos/xcelium/xrun_rsa_apb.sh genus vcd
####################################################################################################

puts "Currently doing: POWER"

set VCD   $::env(XCE_OUT_DIR)/${init_top_cell}_tb_genus.vcd
set SCOPE ${init_top_cell}_tb/uut
set POWER_DIR $out_dir/power
file mkdir $POWER_DIR

# lido do SDC
set SDC_FILE $::env(SDC_DIR)/$::env(TOP_MODULE)_functional.sdc
set fp [open $SDC_FILE]
set sdc_txt [read $fp]
close $fp
if {![regexp -- {create_clock[^\n]*-period\s+([0-9.]+)} $sdc_txt -> CLK_PERIOD]} {
    error "create_clock -period não encontrado em $SDC_FILE"
}

set_power_analysis_mode -reset
set_power_analysis_mode -method static -analysis_view FUNC_WC -corner max
set_power_output_dir $POWER_DIR

# 1) Sem vetores: atividade padrao nas entradas, propagada pela logica
read_activity_file -reset
set_default_switching_activity -reset
set_default_switching_activity -input_activity 0.2 -period $CLK_PERIOD
report_power -outfile $POWER_DIR/potencia_sem_vetores.rpt

# 2) Com vetores: a atividade real de uma operacao completa
read_activity_file -reset
read_activity_file -format VCD -scope $SCOPE $VCD
report_power -outfile $POWER_DIR/potencia_vcd.rpt

# Extensao: potencia por bloco da hierarquia
report_power -hierarchy all -outfile $POWER_DIR/potencia_vcd_hier.rpt
