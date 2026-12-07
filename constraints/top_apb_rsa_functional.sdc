# Clock do barramento APB
create_clock -name pclk -period 10.0 [get_ports pclk]
# Entradas APB: chegam do mestre, que as lança na mesma borda de pclk.

# Suposição: o mestre e a interconexão consomem 20% do período.
set_input_delay -clock pclk -max 2.0 [get_ports {psel penable pwrite paddr
pwdata presetn}]
set_input_delay -clock pclk -min 0.5 [get_ports {psel penable pwrite paddr
pwdata presetn}]

# Saídas APB: o mestre amostra na próxima borda.
# Output consome 20% do período.
set_output_delay -clock pclk -max 2.0 [get_ports {prdata pready pslverr irq}]
set_output_delay -clock pclk -min 0.5 [get_ports {prdata pready pslverr irq}]

set_false_path -from [get_ports presetn]

# Incerteza do clock (jitter + skew ainda desconhecido)
set_clock_uncertainty -setup 0.2 [get_clocks pclk]
set_clock_uncertainty -hold 0.1 [get_clocks pclk]
# Ambiente elétrico
set_input_transition 1.0 [all_inputs]
set_load 0.05 [all_outputs]