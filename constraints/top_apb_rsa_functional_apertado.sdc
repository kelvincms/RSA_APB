# Clock do barramento APB
# Período numérico: o 10_ir_drop.tcl e o 13_power.tcl leem esse número do SDC (regex)
create_clock -name pclk -period 7.0 [get_ports pclk]

# Entradas APB: chegam do mestre, que as lança na mesma borda de pclk.
# Suposição: o mestre e a interconexão consomem 20% do período (máx) e 10% (mín).
set_input_delay -clock pclk -max 1.4 [get_ports {psel penable pwrite paddr pwdata presetn}]
set_input_delay -clock pclk -min 0.7 [get_ports {psel penable pwrite paddr pwdata presetn}]

# Saídas APB: o mestre amostra na próxima borda.
# Mesma regra das entradas: 20% do período (máx) e 10% (mín).
set_output_delay -clock pclk -max 1.4 [get_ports {prdata pready pslverr irq}]
set_output_delay -clock pclk -min 0.7 [get_ports {prdata pready pslverr irq}]

set_false_path -from [get_ports presetn]

# Incerteza do clock (jitter + skew ainda desconhecido)
set_clock_uncertainty -setup 0.2 [get_clocks pclk]
set_clock_uncertainty -hold 0.1 [get_clocks pclk]

# Ambiente elétrico (unidades: ns e pF)
# Transição das entradas de dados: 0,2 ns.
# O pclk fica de fora: a borda do clock vem do set_clock_transition (vale antes do CTS;
# depois do CTS o clock é propagado e a transição real vem da árvore).
set_input_transition 0.2 [remove_from_collection [all_inputs] [get_ports pclk]]
set_clock_transition 0.1 [get_clocks pclk]
# Carga nas saídas: 0,02 pF = 20 fF (algumas entradas de célula + fio curto até o próximo bloco)
set_load 0.02 [all_outputs]

# Modo funcional: scan desligado. O scan_en (porta criada pelo DFT do Genus) fica em 0,
# o que tira os caminhos de scan (scan_en -> SE, scanin -> SI) da análise funcional.
# Esses caminhos são verificados no modo de teste (top_apb_rsa_scan.sdc).
set_case_analysis 0 [get_ports scan_en]
