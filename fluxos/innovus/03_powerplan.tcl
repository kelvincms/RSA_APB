####################################################################################################
## Powerplan: anel de alimentação do núcleo, stripes e trilhos das linhas de células (sroute)
## Adaptado do 3_powerplan.tcl do lab, sem os ramos de anel de PADs (PADS) e de macros (MACROS):
## o top_apb_rsa não tem nenhum dos dois.
####################################################################################################

puts "Currently doing: POWERPLAN"

set pp_dir $out_dir/powerplan
file mkdir $pp_dir

# Camadas do anel em cada lado do núcleo: horizontais (top/bottom) e verticais (left/right),
# cada lado na direção preferencial da sua camada. Nomes no arquivo de tecnologia.
set RING_H $::env(LAYER_RING_H)
set RING_V $::env(LAYER_RING_V)
set RING_LAYERS [list top $RING_H bottom $RING_H left $RING_V right $RING_V]

# Anel VDD/VSS em volta do núcleo, nos 5 um de margem do floorplan
addRing \
  -nets {VDD VSS} \
  -layer $RING_LAYERS \
  -width 0.3 \
  -spacing 0.32

#  -type {core_rings block_rings} \
#  -around {default_power_domain user_defined} \

# Well taps: só se a biblioteca pede (TAP_CELL vazio = células já têm o contato de poço)
if {$::env(TAP_CELL) ne ""} {
    addWellTap -cell $::env(TAP_CELL) -cellInterval $::env(TAP_INTERVAL) -prefix WELLTAP
}

# Stripes verticais VDD/VSS na camada vertical do anel, ligando os lados de baixo e de cima
addStripe -nets {VDD VSS} -layer $RING_V -direction vertical \
  -width 0.4 -spacing 0.4 -number_of_sets 8

# Trilhos VDD/VSS na primeira camada de metal ao longo das linhas de células, ligados ao anel e às stripes
sroute -connect {corePin}

defOut -floorplan $pp_dir/top_apb_rsa_powerplan.def
saveDesign $pp_dir/L03_powerplan.enc

#addStripe \
#  -nets {VDD VSS} \
#  -layer Metal4 \
#  -width 0.12 \
#  -spacing 0.4 \
#  -number_of_sets 4 \
#  -start 10 \
#  -stop 60