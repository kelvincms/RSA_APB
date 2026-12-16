
set FILLER_DIR $out_dir/filler
file mkdir $FILLER_DIR

puts "Currently doing: INSERTING FILLS"

## Violation Fixes BEFORE verification
## attachDiode -diodeCell ANTENNA -pin CTS_ccl_a_buf_00046 A
refinePlace
ecoRoute
optDesign -postRoute -hold

# Decaps primeiro: além de preencher, estabilizam o VDD perto das células
if {$::env(DECAP_CELLS) ne ""} {
    addFiller -cell $::env(DECAP_CELLS) -prefix DCAP
}
# Fillers comuns completam os espaços que sobraram (o menor deles fecha qualquer vão)
addFiller -cell $::env(FILLER_CELLS) -prefix FILL
ecoRoute -target

defOut $FILLER_DIR/${init_top_cell}_filler.def
saveDesign $FILLER_DIR/L07_filler.enc

