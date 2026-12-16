# Num erro, sai com código 1 (em vez de ficar no prompt), para o run.sh parar a cadeia.
# O synthesis.tcl termina com quit.
foreach _script {
    setup.tcl
    dft.tcl
    synthesis.tcl
} {
    if {[catch {source $_script} _err]} {
        puts "ERRO em $_script: $_err"
        exit 1
    }
}
