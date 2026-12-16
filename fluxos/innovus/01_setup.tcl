set init_pwr_net   {VDD}
set init_gnd_net   {VSS}
set init_mmmc_file $::env(GENUS_OUT_DIR)/genus_db/cmn/$::env(TOP_MODULE).mmmc.tcl
set init_lef_file  $::env(LEF_FILES)
set init_verilog   $::env(NETLIST)
set init_top_cell  $::env(TOP_MODULE)
set out_dir        $::env(INNOVUS_OUT_DIR)

set setup_dir $out_dir/setup
file mkdir $setup_dir

init_design
# Nó do processo: vem do arquivo de tecnologia (setup_env/tech.sh)
setDesignMode -process $::env(TECH_PROCESS)

saveDesign $setup_dir/L01_setup.enc