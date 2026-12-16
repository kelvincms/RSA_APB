set VERIFICATION_DIR $out_dir/verification
file mkdir $VERIFICATION_DIR

puts "Currently doing: VERIFICATION"

verifyConnectivity -type regular -geomConnect -error 1000 -warning 50 > $VERIFICATION_DIR/verify_drc_nets.rpt
verifyConnectivity -nets {VDD VSS} -type all -error 1000 -warning 50 > $VERIFICATION_DIR/verify_connectivity_vddvss.rpt
verifyGeometry -allowDiffCellViol > $VERIFICATION_DIR/verify_geom.rpt

verify_drc > $VERIFICATION_DIR/verify_drc.rpt

timeDesign -postRoute -expandedViews > $VERIFICATION_DIR/verify_timing_setup.rpt
timeDesign -postRoute -hold -expandedViews > $VERIFICATION_DIR/verify_timing_hold.rpt

verifyConnectivity -type regular -geomConnect -error 1000 -warning 50
verifyConnectivity -nets {VDD VSS} -type all -error 1000 -warning 50
verifyGeometry -allowDiffCellViol

verify_drc

timeDesign -postRoute
timeDesign -postRoute -hold

# Antena e tapcells (distância máxima até um tap: TAP_RULE, do arquivo de tecnologia)
verifyProcessAntenna -report $VERIFICATION_DIR/verify_antenna.rpt
if {$::env(TAP_CELL) ne ""} {
    verifyWellTap -cell $::env(TAP_CELL) -rule $::env(TAP_RULE) > $VERIFICATION_DIR/verify_welltap.rpt
}
checkPlace > $VERIFICATION_DIR/check_place.rpt

defOut $VERIFICATION_DIR/${init_top_cell}_verification.def
saveDesign $VERIFICATION_DIR/L08_verification.enc

