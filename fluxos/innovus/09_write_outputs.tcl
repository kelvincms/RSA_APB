####################################################################################################
## Saídas finais: banco, DEF, netlists (pós-layout e LVS), SDF e GDSII
## Adaptado do 9_write_outputs.tcl do lab, sem os ramos de anel de PADs (PADS) e de macros (MACROS):
## o top_apb_rsa não tem nenhum dos dois.
####################################################################################################

puts "Currently doing: WRITING_OUTPUTS"

set WRITE_OUT_DIR $out_dir/write_outputs
file mkdir $WRITE_OUT_DIR

# Mapa de camadas Innovus -> GDSII. Vem do PDK e por isso não é versionado:
# GDS_MAP_FILE (setup_env/tech.sh) ou uma cópia em fluxos/innovus/innovus2gds.layerMap
if {[info exists ::env(GDS_MAP_FILE)] && $::env(GDS_MAP_FILE) ne ""} {
    set MAP_FILE $::env(GDS_MAP_FILE)
} else {
    set MAP_FILE $::env(PROJ_ROOT)/fluxos/innovus/innovus2gds.layerMap
}

defOut $WRITE_OUT_DIR/${init_top_cell}_write_outputs.def

# Netlist e SDF pós-rota, para a simulação pós-layout e o LEC
saveNetlist $WRITE_OUT_DIR/${init_top_cell}_postroute.v
write_sdf -view FUNC_WC $WRITE_OUT_DIR/${init_top_cell}_postroute_FUNC_WC.sdf

# Netlist para o LVS: com as ligações de VDD e VSS de cada célula, e sem as
# definições vazias das células (que esconderiam os subcircuitos do CDL)
saveNetlist -includePowerGround -excludeLeafCell $WRITE_OUT_DIR/${init_top_cell}_lvs.v

# GDSII: -merge inclui o layout das células (GDS_CELL_FILES, do arquivo de tecnologia).
# Sem o GDS das células ou sem o layer map, o GDSII não é gerado (e o Pegasus não roda).
set GDS_CELULAS $::env(GDS_CELL_FILES)
if {$GDS_CELULAS ne "" && [file exists $MAP_FILE]} {
    streamOut $WRITE_OUT_DIR/${init_top_cell}.gds -mapFile $MAP_FILE -libName DesignLib \
      -units 2000 -mode ALL -merge $GDS_CELULAS
} else {
    puts "AVISO: GDSII não gerado (GDS_CELL_FILES vazio ou layer map ausente: $MAP_FILE)"
}

# Banco final: é dele que partem o IR drop (10) e a extração (11) numa sessão nova
saveDesign $WRITE_OUT_DIR/L09_write_outputs.enc
