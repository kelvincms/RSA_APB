set cts_dir $out_dir/CTS

# Cria a pasta se ela não existir (file mkdir não dá erro se já existir)
file mkdir $cts_dir


puts "Currently doing: CTS"
#----------------------------------------------------------------
# NDR e route types para o clock
#----------------------------------------------------------------
add_ndr \
  -name CTS_2W1S \
  -width_multiplier {Metal1:Metal4 2.0}

create_route_type \
  -name top_rule \
  -non_default_rule CTS_2W1S \
  -top_preferred_layer Metal4 \
  -bottom_preferred_layer Metal4

create_route_type \
  -name trunk_rule \
  -non_default_rule CTS_2W1S \
  -top_preferred_layer Metal4 \
  -bottom_preferred_layer Metal3

set_ccopt_property route_type trunk_rule -net_type trunk
set_ccopt_property route_type top_rule   -net_type top

set_ccopt_property routing_top_min_fanout 10000
set_ccopt_property update_io_latency false


#----------------------------------------------------------------
# Pré-CTS
#----------------------------------------------------------------
optDesign -preCTS -outDir $cts_dir -prefix cts_preopt

timeDesign -preCTS       -outDir $cts_dir -prefix cts_pre_setup
timeDesign -preCTS -hold -outDir $cts_dir -prefix cts_pre_hold

#----------------------------------------------------------------
# CTS
#----------------------------------------------------------------
create_ccopt_clock_tree_spec -file $cts_dir/ccopt.spec

source $cts_dir/ccopt.spec

ccopt_design -outDir $cts_dir

timeDesign -postCTS       -outDir $cts_dir -prefix cts_post_setup
timeDesign -postCTS -hold -outDir $cts_dir -prefix cts_post_hold

#----------------------------------------------------------------
# Otimização pós-CTS (setup)
#----------------------------------------------------------------
optDesign -postCTS -outDir $cts_dir -prefix cts_postopt

timeDesign -postCTS       -outDir $cts_dir -prefix cts_postopt_setup
timeDesign -postCTS -hold -outDir $cts_dir -prefix cts_postopt_hold

#----------------------------------------------------------------
# Otimização pós-CTS (hold)
#----------------------------------------------------------------
optDesign -postCTS -hold -outDir $cts_dir -prefix cts_posthopt

timeDesign -postCTS       -outDir $cts_dir -prefix cts_posthopt_setup
timeDesign -postCTS -hold -outDir $cts_dir -prefix cts_posthopt_hold

#----------------------------------------------------------------
# Relatórios de clock
#----------------------------------------------------------------
report_ccopt_skew_groups -file $cts_dir/cts_skew.rpt
report_ccopt_clock_trees -file $cts_dir/cts_clocktree.rpt

#----------------------------------------------------------------
# Salva o banco
#----------------------------------------------------------------
defOut $cts_dir/${init_top_cell}_cts.def
saveDesign $cts_dir/L05_cts.enc