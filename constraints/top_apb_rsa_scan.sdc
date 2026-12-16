# Modo de teste: scan shift. O testador desloca os dados pela cadeia com um clock lento.
# O que interessa aqui é o HOLD da cadeia (Q de um flop -> SI do próximo: caminho quase
# sem lógica), que não depende da frequência. O setup sobra com 20 ns.
# Período numérico: mesmo padrão dos outros SDCs.
create_clock -name pclk -period 20.0 [get_ports pclk]

# Cadeia ligada: o mux de cada flop de scan seleciona a entrada SI
set_case_analysis 1 [get_ports scan_en]

# Entradas e saídas de teste: 20% do período (máx) e 10% (mín), a mesma regra do funcional
set_input_delay  -clock pclk -max 4.0 [get_ports {scanin scan_en}]
set_input_delay  -clock pclk -min 2.0 [get_ports {scanin scan_en}]
set_output_delay -clock pclk -max 4.0 [get_ports scanout]
set_output_delay -clock pclk -min 2.0 [get_ports scanout]

# No shift, o barramento APB fica parado: as entradas funcionais não fazem parte deste modo
set_false_path -from [get_ports {psel penable pwrite paddr pwdata}]
set_false_path -to   [get_ports {prdata pready pslverr irq}]
set_false_path -from [get_ports presetn]

# Incerteza do clock (mesmos valores do funcional)
set_clock_uncertainty -setup 0.2 [get_clocks pclk]
set_clock_uncertainty -hold 0.1 [get_clocks pclk]

# Ambiente elétrico (unidades: ns e pF)
set_input_transition 0.2 [remove_from_collection [all_inputs] [get_ports pclk]]
set_clock_transition 0.1 [get_clocks pclk]
set_load 0.02 [all_outputs]
