#source 01_setup.tcl

set ROUTING_DIR $out_dir/routing
file mkdir $ROUTING_DIR

puts "Currently doing: ROUTING"

set_db timing_analysis_type ocv
routeDesign -globalDetail 
route_opt_design -opt
optDesign -postRoute 

timeDesign -postRoute -expandedViews -hold > $ROUTING_DIR/postroute_timing_hold.rpt
timeDesign -postRoute -expandedViews > $ROUTING_DIR/postroute_timing_setup.rpt

defOut $ROUTING_DIR/${init_top_cell}_routing.def
saveDesign $ROUTING_DIR/L06_routing.enc