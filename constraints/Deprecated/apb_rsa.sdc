# ------------------------------------------------------------------
# SDC - apb_rsa (top_apb_rsa)
# Unidades: tempo em ns, capacitância em pF
# ------------------------------------------------------------------

# ---------------------------------------------------------
# Parâmetros (mude aqui; o resto é derivado)
# ---------------------------------------------------------

set PERIOD    1.0                          ; #1GHZ

set IN_MAX    [expr {$PERIOD * 0.10}]      ;# atraso máx. de entrada
set IN_MIN    [expr {$PERIOD * 0.025}]     ;# atraso mín. de entrada
set OUT_MAX   [expr {$PERIOD * 0.10}]      ;# atraso máx. de saída
set OUT_MIN   [expr {$PERIOD * 0.025}]     ;# atraso mín. de saída

# Valores que dependem da tecnologia/clock, e não do período
set UNC_SETUP 0.20                         ;# jitter + skew estimado (ns)
set UNC_HOLD  0.05
set CLK_TRAN  0.05                         ;# transição do clock ideal (ns)
set IN_TRAN   0.10                         ;# transição nas entradas (ns)
set OUT_LOAD  0.01                         ;# carga nas saídas (pF)

# ---------------------------------------------------------
# Clock
# ---------------------------------------------------------

# pclk: clock do barramento APB, que também alimenta o rsa_core
create_clock -name pclk -period $PERIOD [get_ports pclk]

# Incerteza: setup é maior que hold
set_clock_uncertainty -setup $UNC_SETUP [get_clocks pclk]
set_clock_uncertainty -hold  $UNC_HOLD  [get_clocks pclk]

# Tempo de transição do clock
set_clock_transition $CLK_TRAN [get_clocks pclk]

# ---------------------------------------------------------
# Entradas
# ---------------------------------------------------------

set apb_inputs [remove_from_collection [all_inputs] [get_ports pclk]]

set_input_delay -clock pclk -max $IN_MAX $apb_inputs
set_input_delay -clock pclk -min $IN_MIN $apb_inputs

set_input_transition $IN_TRAN $apb_inputs

# ---------------------------------------------------------
# Saídas
# ---------------------------------------------------------

set_output_delay -clock pclk -max $OUT_MAX [all_outputs]
set_output_delay -clock pclk -min $OUT_MIN [all_outputs]

# Carga vista pelas saídas (fio + pino de entrada do master)
set_load $OUT_LOAD [all_outputs]