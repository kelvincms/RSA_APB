####################################################################################################
## Extração de parasitas pós-rota: um SPEF por RC corner do MMMC (extrator do Innovus,
## configurado no 06_routing com setExtractRCMode -engine postRoute)
## Os SPEFs são lidos pelo Tempus (12_sta_tempus.tcl), cada um no seu corner.
####################################################################################################

puts "Currently doing: PARASITE_EXTRACTION"

set EXTRACTION_DIR $out_dir/extraction
file mkdir $EXTRACTION_DIR

# Nome do arquivo: <top>_<rc_corner>.spef (o 12 e o tempus/run.sh usam esse padrão)
foreach rc [all_rc_corners] {
    rcOut -spef $EXTRACTION_DIR/${init_top_cell}_${rc}.spef -rc_corner $rc
}

# Setup - Hold
timeDesign -postRoute -expandedViews       > $EXTRACTION_DIR/time_design_setup.rpt
timeDesign -postRoute -expandedViews -hold > $EXTRACTION_DIR/time_design_hold.rpt

defOut $EXTRACTION_DIR/${init_top_cell}_extraction.def
saveDesign $EXTRACTION_DIR/L11_extraction.enc
