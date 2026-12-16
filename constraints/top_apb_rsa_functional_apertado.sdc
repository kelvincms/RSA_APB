# Só para o 14_timing_closure (substitui o funcional depois da rota)
create_clock -name pclk -period 2.0 [get_ports pclk]

# I/O APB: 20% do período (máx) e 10% (mín) para o mestre e a interconexão
set_input_delay -clock pclk -max 0.4 [get_ports {psel penable pwrite paddr pwdata presetn}]
set_input_delay -clock pclk -min 0.2 [get_ports {psel penable pwrite paddr pwdata presetn}]
set_output_delay -clock pclk -max 0.4 [get_ports {prdata pready pslverr irq}]
set_output_delay -clock pclk -min 0.2 [get_ports {prdata pready pslverr irq}]

set_false_path -from [get_ports presetn]

set_clock_uncertainty -setup 0.2 [get_clocks pclk]
set_clock_uncertainty -hold 0.1 [get_clocks pclk]

# ns e pF
set_input_transition 1.0 [all_inputs]
set_load 0.05 [all_outputs]

# Scan desligado (os caminhos de scan ficam no modo Scan)
set_case_analysis 0 [get_ports scan_en]
