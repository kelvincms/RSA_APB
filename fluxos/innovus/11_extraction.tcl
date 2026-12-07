####################################################################################################
## Extração de parasitas pós-rota: extrator nativo do Innovus e Quantus (sign-off)
## Numa sessão nova, parte do banco final do 09:
## restoreDesign $out_dir/write_outputs/L09_write_outputs.enc.dat top_apb_rsa
####################################################################################################

puts "Currently doing: PARASITE_EXTRACTION"

set EXTRACTION_DIR $out_dir/extraction
file mkdir $EXTRACTION_DIR

# gpdk045_workspace: dois níveis acima da pasta das células (STDCELL_DIR)
set PDK_DIR [file dirname [file dirname $::env(STDCELL_DIR)]]
set QRC_DIR $PDK_DIR/gpdk045_v_6_0/qrc

# RC corner do MMMC (genus/mmmc.tcl)
set RC_CORNER RC_C

# 1) Extrator nativo do Innovus: o mesmo que a otimização usa, rápido e aproximado.
#    (O esforço low exige captables, que este setup não tem: IMPEXT-6192.)
setExtractRCMode -engine postRoute -effortLevel medium
extractRC
rcOut -spef $EXTRACTION_DIR/${init_top_cell}_nativo.spef -rc_corner $RC_CORNER

# timeDesign -postRoute -expandedViews -outDir $EXTRACTION_DIR/nativo

# Setup - Hold
timeDesign -expandedViews -postRoute > $EXTRACTION_DIR/nativo/time_design_setup.rpt
timeDesign -expandedViews -postRoute -hold > $EXTRACTION_DIR/nativo/time_design_hold.rpt


# 2) Quantus (sign-off), com o arquivo de tecnologia do corner típico
update_rc_corner -name $RC_CORNER -qx_tech_file $QRC_DIR/typical/qrcTechFile
setExtractRCMode -engine postRoute -effortLevel high
extractRC
rcOut -spef $EXTRACTION_DIR/${init_top_cell}_quantus_typical.spef -rc_corner $RC_CORNER

#timeDesign -expandedViews -postRoute -outDir $EXTRACTION_DIR/quantus_typical

# Setup - Hold
timeDesign -expandedViews -postRoute > $EXTRACTION_DIR/quantus_typical/time_design_setup.rpt
timeDesign -expandedViews -postRoute -hold > $EXTRACTION_DIR/quantus_typical/time_design_hold.rpt

##Worst-best case
# Extensão: os corners de RC pior e melhor caso
foreach c {rcworst rcbest} {
    update_rc_corner -name $RC_CORNER -qx_tech_file $QRC_DIR/$c/qrcTechFile
    extractRC
    rcOut -spef $EXTRACTION_DIR/${init_top_cell}_quantus_$c.spef -rc_corner $RC_CORNER
    timeDesign -expandedViews -postRoute -outDir $EXTRACTION_DIR/quantus_$c
#Setup - Hold
    timeDesign -expandedViews -postRoute > $EXTRACTION_DIR/quantus_$c/time_design_setup.rpt
    timeDesign -expandedViews -postRoute -hold > $EXTRACTION_DIR/quantus_$c/time_design_hold.rpt

}

defOut $EXTRACTION_DIR/${init_top_cell}_extraction.def
saveDesign $EXTRACTION_DIR/L11_extraction.enc
