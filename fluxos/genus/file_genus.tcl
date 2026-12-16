# Num erro, sai com código 1 (o run.sh para a cadeia)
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
