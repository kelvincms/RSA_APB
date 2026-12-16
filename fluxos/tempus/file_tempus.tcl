# STA de sign-off (12). Não precisa de restoreDesign: lê direto o netlist
# pós-rota do 09 e os SPEFs do 11 ($INNOVUS_OUT_DIR).
# Num erro, sai com código 1 (em vez de ficar no prompt), para o run.sh parar a cadeia.
if {[catch {source 12_sta_tempus.tcl} _err]} {
    puts "ERRO em 12_sta_tempus.tcl: $_err"
    exit 1
}

exit
