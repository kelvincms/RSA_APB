# Modo Scan (shift): o que importa é o hold da cadeia (Q -> SI quase sem lógica)
create_clock -name pclk -period 6.0 [get_ports pclk]

set_case_analysis 1 [get_ports scan_en]

# I/O de teste: 20% / 10% do período
set_input_delay  -clock pclk -max 1.2 [get_ports {scanin scan_en}]
set_input_delay  -clock pclk -min 0.6 [get_ports {scanin scan_en}]
set_output_delay -clock pclk -max 1.2 [get_ports scanout]
set_output_delay -clock pclk -min 0.6 [get_ports scanout]

# Barramento APB parado no shift
set_false_path -from [get_ports {psel penable pwrite paddr pwdata}]
set_false_path -to   [get_ports {prdata pready pslverr irq}]
set_false_path -from [get_ports presetn]

set_clock_uncertainty -setup 0.2 [get_clocks pclk]
set_clock_uncertainty -hold 0.1 [get_clocks pclk]

# ns e pF
set_input_transition 1.0 [all_inputs]
set_load 0.05 [all_outputs]
