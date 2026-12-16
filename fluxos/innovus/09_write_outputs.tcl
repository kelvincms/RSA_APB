## Saídas finais: DEF, netlists (pós-rota e LVS), SDF, GDSII e banco

puts "Currently doing: WRITING_OUTPUTS"

set WRITE_OUT_DIR $out_dir/write_outputs
file mkdir $WRITE_OUT_DIR

# Layer map do PDK (não versionado)
if {[info exists ::env(GDS_MAP_FILE)] && $::env(GDS_MAP_FILE) ne ""} {
    set MAP_FILE $::env(GDS_MAP_FILE)
} else {
    set MAP_FILE $::env(PROJ_ROOT)/fluxos/innovus/innovus2gds.layerMap
}

defOut $WRITE_OUT_DIR/${init_top_cell}_write_outputs.def

# Simulação pós-layout e LEC pós-rota
saveNetlist $WRITE_OUT_DIR/${init_top_cell}_postroute.v
write_sdf -view FUNC_WC $WRITE_OUT_DIR/${init_top_cell}_postroute_FUNC_WC.sdf

# Netlist de LVS: com VDD/VSS, sem as células vazias, e com as células físicas que têm
# dispositivos (decaps, diodos); sem elas sobram dispositivos no LVS
set LVS_FISICAS {}
if {$::env(LVS_PHYSICAL_CELLS) ne ""} {
    set LVS_FISICAS [list -includePhysicalCell $::env(LVS_PHYSICAL_CELLS)]
}
saveNetlist -includePowerGround -excludeLeafCell {*}$LVS_FISICAS $WRITE_OUT_DIR/${init_top_cell}_lvs.v

# GDSII com o layout das células (-merge); sem GDS das células ou layer map, não sai
set GDS_CELULAS $::env(GDS_CELL_FILES)
if {$GDS_CELULAS ne "" && [file exists $MAP_FILE]} {
    streamOut $WRITE_OUT_DIR/${init_top_cell}.gds -mapFile $MAP_FILE -libName DesignLib \
      -units 2000 -mode ALL -merge $GDS_CELULAS
} else {
    puts "AVISO: GDSII não gerado (GDS_CELL_FILES vazio ou layer map ausente: $MAP_FILE)"
}

# Banco final: ponto de partida do 13/14
saveDesign $WRITE_OUT_DIR/L09_write_outputs.enc
