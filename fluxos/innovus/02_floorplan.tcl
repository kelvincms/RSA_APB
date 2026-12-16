#source 01_setup.tcl
####################################################################################################
## Floorplan: conexão global de alimentação, cadeia de scan, área do núcleo e pinos de I/O
## Adaptado do 2_floorplan.tcl do lab, sem os ramos de anel de PADs (PADS) e de macros (MACROS):
## o top_apb_rsa não tem nenhum dos dois.
####################################################################################################

puts "Currently doing: FLOORPLAN"

set fp_dir $out_dir/floorplan
file mkdir $fp_dir

# Pinos de alimentação de todas as células nas redes do setup.tcl (init_pwr_net / init_gnd_net)
globalNetConnect VDD -type pgpin -pin VDD
globalNetConnect VSS -type pgpin -pin VSS

# Núcleo quadrado (aspect ratio 1.0) com 70% de ocupação e 5 um entre o núcleo e a borda do die,
# espaço do anel de alimentação (powerplan: 2 x 0,3 um de fio + 0,32 um de espaçamento).
# O -adjustToSite acerta o núcleo na grade de sítios (largura) e de linhas (altura).
floorPlan -adjustToSite -su 1.0 0.7 5.0 5.0 5.0 5.0

# Cadeia de scan do Genus. Decide pela netlist (tem a porta scan_en?), e não por uma variável
# DFT: assim não depende de como o Genus foi chamado.
set SCAN_DEF $::env(GENUS_OUT_DIR)/scan_chain.def
if {[llength [dbGet -e top.terms.name scan_en]]} {
    if {![file exists $SCAN_DEF]} {
        error "netlist com scan, mas $SCAN_DEF não existe: rode o Genus de novo"
    }
    # O DEF tem que ser da mesma síntese da netlist (o Genus grava os dois na mesma rodada)
    if {[file mtime $SCAN_DEF] < [file mtime $::env(NETLIST)]} {
        error "$SCAN_DEF é mais antigo que a netlist: rode o Genus de novo"
    }
    defIn $SCAN_DEF
}

# Pinos de I/O: entradas APB à esquerda, saídas à direita, scan_en em cima
# # (Metal3 horizontal nas laterais, Metal4 vertical no topo)
# editPin -side Left -layer Metal3 -spreadType center -spacing 1.0 \
#   -pin {pclk presetn psel penable pwrite paddr[*] pwdata[*] scanin}

# editPin -side Right -layer Metal3 -spreadType center -spacing 1.0 \
#   -pin {scanout prdata[*] pready pslverr irq}

# editPin -side Top -layer Metal4 -spreadType center -spacing 1.0 \
#   -pin {scan_en}

defOut -floorplan $fp_dir/top_apb_rsa_floorplan.def
saveDesign $fp_dir/L02_floorplan.enc