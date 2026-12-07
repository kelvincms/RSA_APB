
set FILLER_DIR $out_dir/filler
file mkdir $FILLER_DIR

puts "Currently doing: INSERTING FILLS"

## Violation Fixes BEFORE verification
## attachDiode -diodeCell ANTENNA -pin CTS_ccl_a_buf_00046 A
refinePlace
ecoRoute
optDesign -postRoute -hold

addFiller -cell { FILL1 FILL2 FILL4 FILL8 FILL16 FILL32 FILL64 } -prefix FILL
ecoRoute -target 

defOut $FILLER_DIR/${init_top_cell}_filler.def
saveDesign $FILLER_DIR/L07_filler.enc