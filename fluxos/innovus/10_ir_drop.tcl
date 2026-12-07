####################################################################################################
## IR drop estático da rede VDD (Voltus): potência média por instância e análise de rail
## Adaptado do 10_ir_drop.tcl do lab, sem o ramo de anel de PADs (PADS): o top_apb_rsa não tem,
## e as fontes de VDD ficam no anel do núcleo (powerplan).
####################################################################################################

puts "Currently doing: IR DROP"

set IR_DROP_DIR $out_dir/ir_drop
file mkdir $IR_DROP_DIR

# gpdk045_workspace: dois níveis acima da pasta das células (STDCELL_DIR)
set PDK_DIR [file dirname [file dirname $::env(STDCELL_DIR)]]

# Período do clock da view AV1 (modo Functional), lido do SDC
set SDC_FILE $::env(SDC_DIR)/$::env(TOP_MODULE)_functional.sdc
set fp [open $SDC_FILE]
set sdc_txt [read $fp]
close $fp
if {![regexp -- {create_clock[^\n]*-period\s+([0-9.]+)} $sdc_txt -> CLK_PERIOD]} {
    error "create_clock -period não encontrado em $SDC_FILE"
}

# Power / Power Analysis / Setup

set_power_analysis_mode \
-method static \
-analysis_view AV1 \
-corner max \
-create_binary_db true \
-write_static_currents true \
-honor_negative_energy true \
-ignore_control_signals true

# Power / Power Analysis / Run

set_power_output_dir -reset
set_power_output_dir $IR_DROP_DIR
set_default_switching_activity -reset
set_default_switching_activity -input_activity 0.2 -period $CLK_PERIOD
read_activity_file -reset
set_power -reset
set_powerup_analysis -reset
set_dynamic_power_simulation -reset

report_power -rail_analysis_format VS -outfile $IR_DROP_DIR/${init_top_cell}.rpt

# Power / Rail Analysis / Setup Rail Analysis

set_rail_analysis_mode \
-method era_static \
-power_switch_eco false \
-generate_movies false \
-save_voltage_waveforms false \
-accuracy xd \
-analysis_view AV1 \
-process_techgen_em_rules false \
-enable_rlrp_analysis false \
-extraction_tech_file $PDK_DIR/gpdk045_v_6_0/qrc/rcworst/qrcTechFile \
-vsrc_search_distance 50 \
-ignore_shorts false \
-enable_manufacturing_effects false \
-report_via_current_direction false

# Power / Rail Analysis / Run Rail Analysis

set_pg_nets -net VDD -voltage 0.9 -threshold 0.885
set_power_data -reset
set_power_data -format current -scale 1 $IR_DROP_DIR/static_VDD.ptiavg
set_power_pads -reset

# Fontes de VDD: uma no meio de cada lado do anel VDD do núcleo (Metal5 em cima/embaixo,
# Metal6 nas laterais), lidas do banco em vez de um .pp escrito à mão como o do lab
set PP_FILE $IR_DROP_DIR/${init_top_cell}.pp
# set f [open $PP_FILE w]
# puts $f "*vsrc_name   x   y   layer_name"
# set k 0
# foreach w [dbGet -e [dbGet [dbGet top.nets.name VDD -p].sWires.shape ring -p]] {
#     lassign [lindex [dbGet $w.box] 0] x1 y1 x2 y2
#     puts $f "VDDvsrc[incr k] [expr {($x1 + $x2) / 2.0}] [expr {($y1 + $y2) / 2.0}] [dbGet $w.layer.name]"
# }
# close $f
# if {$k == 0} { error "nenhum anel de VDD no banco: rode o powerplan (03)" }
set_power_pads -net VDD -format xy -file $PP_FILE

set_package -reset
set_package -spice {} -mapping {}
set_net_group -reset
set_advanced_rail_options -reset

analyze_rail -type net -results_directory $IR_DROP_DIR VDD

# Importar o DB gerado para a memória (não tem na GUI!). O analyze_rail cria uma pasta
# VDD_25C_avg_<n> nova a cada rodada: lê a mais recente.
set RAIL_DIR [lindex [lsort -dictionary [glob -type d $IR_DROP_DIR/VDD_25C_avg_*]] end]
read_power_rail_results \
  -power_db $IR_DROP_DIR/power.db \
  -rail_directory $RAIL_DIR

defOut $IR_DROP_DIR/${init_top_cell}_ir_drop.def
saveDesign $IR_DROP_DIR/L10_ir_drop.enc
