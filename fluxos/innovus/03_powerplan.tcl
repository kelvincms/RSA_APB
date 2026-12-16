## Powerplan: anel do núcleo, well taps, stripes e trilhos das linhas (sroute)

puts "Currently doing: POWERPLAN"

set pp_dir $out_dir/powerplan
file mkdir $pp_dir

# Anel: camada horizontal em cima e embaixo, vertical nas laterais
set RING_H $::env(LAYER_RING_H)
set RING_V $::env(LAYER_RING_V)
set RING_LAYERS [list top $RING_H bottom $RING_H left $RING_V right $RING_V]

addRing \
  -nets {VDD VSS} \
  -layer $RING_LAYERS \
  -width 0.3 \
  -spacing 0.32

# Well taps, se a biblioteca pede
if {$::env(TAP_CELL) ne ""} {
    addWellTap -cell $::env(TAP_CELL) -cellInterval $::env(TAP_INTERVAL) -prefix WELLTAP
}

# Stripes verticais ligando os lados de cima e de baixo do anel
addStripe -nets {VDD VSS} -layer $RING_V -direction vertical \
  -width 0.4 -spacing 0.4 -number_of_sets 8

# Trilhos das linhas de células
sroute -connect {corePin}

defOut -floorplan $pp_dir/top_apb_rsa_powerplan.def
saveDesign $pp_dir/L03_powerplan.enc
