set place_dir $out_dir/placement
file mkdir $place_dir

puts "Currently doing: PLACEMENT"

setDesignMode -topRoutingLayer 4
setDesignMode -bottomRoutingLayer $::env(ROUTE_BOTTOM_LAYER)
setPlaceMode -place_global_place_io_pins true

# Pin guides de 1 um nas bordas: entradas à esquerda, saídas à direita
lassign [lindex [dbGet top.fPlan.box] 0] dx1 dy1 dx2 dy2
set BORDA_ESQ [list $dx1 $dy1 [expr {$dx1 + 1.0}] $dy2]
set BORDA_DIR [list [expr {$dx2 - 1.0}] $dy1 $dx2 $dy2]

foreach s {pclk presetn psel penable pwrite paddr pwdata scanin scan_en} {
    createPinGuide -area $BORDA_ESQ -layer $::env(LAYER_PIN) -name $s
}
foreach s {prdata pready pslverr irq scanout} {
    createPinGuide -area $BORDA_DIR -layer $::env(LAYER_PIN) -name $s
}

place_design
scanReorder
assignIoPins

if {$::env(TAP_CELL) ne ""} {
    verifyWellTap -cell $::env(TAP_CELL) -rule $::env(TAP_RULE) > $place_dir/verify_welltap.rpt
}
checkPinAssignment > $place_dir/check_pins.rpt

# Margem núcleo-borda bloqueada, exceto na frente dos pinos
source margem_io.tcl

defOut -floorplan $place_dir/top_apb_rsa_placement.def
saveDesign $place_dir/L04_placement.enc

