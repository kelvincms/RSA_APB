#source 01_setup.tcl

set place_dir $out_dir/placement
file mkdir $place_dir

puts "Currently doing: PLACEMENT"

setDesignMode -topRoutingLayer 4
setDesignMode -bottomRoutingLayer 1
place_design
scanReorder
assignIoPins

defOut -floorplan $place_dir/top_apb_rsa_placement.def
saveDesign $place_dir/L04_placement.enc