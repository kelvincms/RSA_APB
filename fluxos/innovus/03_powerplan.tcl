####################################################################################################
## Powerplan: anel de alimentação do núcleo, stripes e trilhos das linhas de células (sroute)
## Adaptado do 3_powerplan.tcl do lab, sem os ramos de anel de PADs (PADS) e de macros (MACROS):
## o top_apb_rsa não tem nenhum dos dois.
####################################################################################################

puts "Currently doing: POWERPLAN"

set pp_dir $out_dir/powerplan
file mkdir $pp_dir

# Camadas do anel em cada lado do núcleo: horizontais (top/bottom) em Metal5 e verticais
# (left/right) em Metal6, cada lado na direção preferencial da sua camada
set RING_LAYERS {top Metal5 bottom Metal5 left Metal6 right Metal6}

# Anel VDD/VSS em volta do núcleo, nos 5 um de margem do floorplan
addRing \
  -nets {VDD VSS} \
  -layer $RING_LAYERS \
  -width 0.3 \
  -spacing 0.32

#  -type {core_rings block_rings} \
#  -around {default_power_domain user_defined} \

#addWellTap -cell FILL1 -cellInterval 6

# Stripes verticais VDD/VSS em Metal6, ligando os lados de baixo e de cima do anel
addStripe -nets {VDD VSS} -layer Metal6 -direction vertical \
  -width 0.4 -spacing 0.4 -number_of_sets 8

# Trilhos VDD/VSS em Metal1 ao longo das linhas de células, ligados ao anel e às stripes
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