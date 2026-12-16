## Extração pós-rota: nativa (um SPEF por RC corner) e, se QUANTUS_TECH_FILES, Quantus
## (um SPEF por arquivo). Os timeDesign de cada uma mostram o erro do extrator nativo.

puts "Currently doing: PARASITE_EXTRACTION"

set EXTRACTION_DIR $out_dir/extraction
file mkdir $EXTRACTION_DIR $EXTRACTION_DIR/nativo

# 1) Nativo: <top>_<rc_corner>.spef
extractRC
foreach rc [all_rc_corners] {
    rcOut -spef $EXTRACTION_DIR/${init_top_cell}_${rc}.spef -rc_corner $rc
}

timeDesign -postRoute -expandedViews       > $EXTRACTION_DIR/nativo/time_design_setup.rpt
timeDesign -postRoute -expandedViews -hold > $EXTRACTION_DIR/nativo/time_design_hold.rpt

defOut $EXTRACTION_DIR/${init_top_cell}_extraction.def

# 2) Quantus: <top>_quantus_<nome>.spef (troca o RC dos corners no banco)
foreach item $::env(QUANTUS_TECH_FILES) {
    lassign [split $item =] nome arq
    puts "Quantus: $nome ($arq)"
    file mkdir $EXTRACTION_DIR/quantus_$nome
    foreach rc [all_rc_corners] {
        update_rc_corner -name $rc -qx_tech_file $arq
    }
    setExtractRCMode -engine postRoute -effortLevel high
    extractRC
    rcOut -spef $EXTRACTION_DIR/${init_top_cell}_quantus_${nome}.spef -rc_corner [lindex [all_rc_corners] 0]

    timeDesign -postRoute -expandedViews       > $EXTRACTION_DIR/quantus_$nome/time_design_setup.rpt
    timeDesign -postRoute -expandedViews -hold > $EXTRACTION_DIR/quantus_$nome/time_design_hold.rpt
}

saveDesign $EXTRACTION_DIR/L11_extraction.enc
