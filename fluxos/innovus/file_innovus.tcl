# Fluxo físico no Innovus, do setup até a extração (01 -> 11), numa sessão só.
# O 12 (STA) roda no Tempus (fluxos/tempus/run.sh) e o 13/14 numa sessão nova
# do Innovus (file_innovus_pos.tcl), que parte do banco do 09.
# Num erro, sai com código 1 (em vez de ficar no prompt), para o run.sh parar a cadeia.
foreach _script {
    01_setup.tcl
    02_floorplan.tcl
    03_powerplan.tcl
    04_placement.tcl
    05_cts.tcl
    06_routing.tcl
    07_filler_cell.tcl
    08_verification.tcl
    09_write_outputs.tcl
    10_ir_drop.tcl
    11_extraction.tcl
} {
    if {[catch {source $_script} _err]} {
        puts "ERRO em $_script: $_err"
        exit 1
    }
}

exit
