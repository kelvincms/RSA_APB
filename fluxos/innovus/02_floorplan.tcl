## Floorplan: conexão de alimentação, cadeia de scan e área do núcleo (pinos no 04)

puts "Currently doing: FLOORPLAN"

set fp_dir $out_dir/floorplan
file mkdir $fp_dir

globalNetConnect VDD -type pgpin -pin VDD
globalNetConnect VSS -type pgpin -pin VSS

# Núcleo quadrado, 70% de ocupação, 5 um de margem para o anel
floorPlan -adjustToSite -su 1.0 0.7 5.0 5.0 5.0 5.0

# Cadeia de scan do Genus, se a netlist tiver scan_en
set SCAN_DEF $::env(GENUS_OUT_DIR)/scan_chain.def
if {[llength [dbGet -e top.terms.name scan_en]]} {
    if {![file exists $SCAN_DEF]} {
        error "netlist com scan, mas $SCAN_DEF não existe: rode o Genus de novo"
    }
    if {[file mtime $SCAN_DEF] < [file mtime $::env(NETLIST)]} {
        error "$SCAN_DEF é mais antigo que a netlist: rode o Genus de novo"
    }
    defIn $SCAN_DEF
}

defOut -floorplan $fp_dir/top_apb_rsa_floorplan.def
saveDesign $fp_dir/L02_floorplan.enc
