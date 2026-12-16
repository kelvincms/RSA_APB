#source 01_setup.tcl

set ROUTING_DIR $out_dir/routing
file mkdir $ROUTING_DIR

puts "Currently doing: ROUTING"

# Esforço do extrator pós-rota: depende dos dados de RC do PDK (EXTRACT_EFFORT no arquivo de
# tecnologia). "low" precisa de captables; com só o arquivo do Quantus, use "medium" ou "high".
setExtractRCMode -engine postRoute -effortLevel $::env(EXTRACT_EFFORT)

setNanoRouteMode -drouteFixAntenna true
# Diodos de antena só se a biblioteca tem a célula (ANTENNA_CELL no arquivo de tecnologia)
if {$::env(ANTENNA_CELL) ne ""} {
    setNanoRouteMode -routeInsertAntennaDiode true
    setNanoRouteMode -routeAntennaCellName $::env(ANTENNA_CELL)
}

set_db timing_analysis_type ocv
routeDesign -globalDetail
route_opt_design -opt
optDesign -postRoute

timeDesign -postRoute -expandedViews -hold > $ROUTING_DIR/postroute_timing_hold.rpt
timeDesign -postRoute -expandedViews > $ROUTING_DIR/postroute_timing_setup.rpt

defOut $ROUTING_DIR/${init_top_cell}_routing.def
saveDesign $ROUTING_DIR/L06_routing.enc