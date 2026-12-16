
set FILLER_DIR $out_dir/filler
file mkdir $FILLER_DIR

puts "Currently doing: INSERTING FILLS"

# Correções antes da verificação
refinePlace
ecoRoute
optDesign -postRoute -hold

# Decaps primeiro, depois fillers nos vãos restantes
if {$::env(DECAP_CELLS) ne ""} {
    addFiller -cell $::env(DECAP_CELLS) -prefix DCAP
}
addFiller -cell $::env(FILLER_CELLS) -prefix FILL
ecoRoute -target

defOut $FILLER_DIR/${init_top_cell}_filler.def
saveDesign $FILLER_DIR/L07_filler.enc

