# Potência (13) e fechamento de timing (14), a partir do banco do 09
# (o 11 troca o RC dos corners pelo do Quantus). Num erro, sai com código 1.
set init_top_cell $::env(TOP_MODULE)
set out_dir       $::env(INNOVUS_OUT_DIR)

if {[catch {restoreDesign $out_dir/write_outputs/L09_write_outputs.enc.dat $init_top_cell} _err]} {
    puts "ERRO no restoreDesign: $_err"
    exit 1
}

foreach _script {
    13_power.tcl
    14_timing_closure.tcl
} {
    if {[catch {source $_script} _err]} {
        puts "ERRO em $_script: $_err"
        exit 1
    }
}

exit
