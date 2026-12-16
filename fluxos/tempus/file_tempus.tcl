# STA de sign-off (12). Num erro, sai com código 1.
if {[catch {source 12_sta_tempus.tcl} _err]} {
    puts "ERRO em 12_sta_tempus.tcl: $_err"
    exit 1
}

exit
