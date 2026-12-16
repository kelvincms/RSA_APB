# Innovus 01 -> 11 numa sessão, com a GUI. Pausa após cada etapa ("resume" + Enter segue);
# sem pausas: PAUSA=0. Num erro, sai com código 1.
set PAUSA [expr {![info exists ::env(PAUSA)] || $::env(PAUSA) ne "0"}]

set _passos {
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
}
set _n [llength $_passos]
set _i 0

# Abre a GUI já no início (por -files ela só abriria no fim)
if {$PAUSA && [catch {win} _err]} {
    puts "AVISO: não foi possível abrir a GUI ($_err). As pausas continuam no prompt."
}

foreach _script $_passos {
    incr _i
    puts "\n=================================================="
    puts ">>> INNOVUS $_i/$_n: $_script"
    if {[catch {source $_script} _err]} {
        puts "ERRO em $_script: $_err"
        if {$PAUSA} {
            puts ">>> Parado no erro. Digite resume (Enter) para fechar o Innovus."
            suspend
        }
        exit 1
    }
    if {$PAUSA} {
        catch {fit}
        if {$_i < $_n} {
            puts ">>> $_script pronto. Próxima etapa: [lindex $_passos $_i]"
            puts ">>> Digite resume (Enter) para continuar."
        } else {
            puts ">>> Fluxo 01 -> 11 completo. Digite resume (Enter) para fechar o Innovus e seguir o fluxo."
        }
        suspend
    }
}

exit
