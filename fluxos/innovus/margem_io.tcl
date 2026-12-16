## Bloqueia sinal na margem núcleo-borda, exceto num canal na frente de cada pino (chamado no 04)

set MARGEM_CAMADAS $::env(LAYERS_SIGNAL)
set MARGEM_CANAL   1.0             ;# meia largura do canal (um)

# Divide o intervalo [ini, fim] em trechos, tirando [c - canal, c + canal] de cada pino c
proc margem_trechos {ini fim pinos canal} {
    set trechos {}
    set pos $ini
    foreach c [lsort -real $pinos] {
        set a [expr {$c - $canal}]
        set b [expr {$c + $canal}]
        if {$a > $pos} { lappend trechos [list $pos [expr {min($a, $fim)}]] }
        if {$b > $pos} { set pos $b }
    }
    if {$pos < $fim} { lappend trechos [list $pos $fim] }
    return $trechos
}

lassign [lindex [dbGet top.fPlan.box] 0]     dx1 dy1 dx2 dy2   ;# die
lassign [lindex [dbGet top.fPlan.coreBox] 0] cx1 cy1 cx2 cy2   ;# núcleo

# Pinos agrupados pelo lado mais próximo
set esq {}; set dir {}; set baixo {}; set cima {}
foreach t [dbGet top.terms] {
    set x [dbGet $t.pt_x]
    set y [dbGet $t.pt_y]
    set d [list [expr {abs($x - $dx1)}] esq [expr {abs($x - $dx2)}] dir \
                [expr {abs($y - $dy1)}] baixo [expr {abs($y - $dy2)}] cima]
    set lado [lindex [lsort -real -stride 2 -index 0 $d] 1]
    if {$lado eq "esq" || $lado eq "dir"} { lappend $lado $y } else { lappend $lado $x }
}

set n 0
# Laterais com os cantos; embaixo e em cima só entre elas
foreach {lado x1 x2} [list esq $dx1 $cx1 dir $cx2 $dx2] {
    foreach tr [margem_trechos $dy1 $dy2 [set $lado] $MARGEM_CANAL] {
        lassign $tr y1 y2
        createRouteBlk -box [list $x1 $y1 $x2 $y2] -layer $MARGEM_CAMADAS -exceptpgnet -name MARGEM_IO
        incr n
    }
}
foreach {lado y1 y2} [list baixo $dy1 $cy1 cima $cy2 $dy2] {
    foreach tr [margem_trechos $cx1 $cx2 [set $lado] $MARGEM_CANAL] {
        lassign $tr x1 x2
        createRouteBlk -box [list $x1 $y1 $x2 $y2] -layer $MARGEM_CAMADAS -exceptpgnet -name MARGEM_IO
        incr n
    }
}
puts "MARGEM_IO: $n blockages em $MARGEM_CAMADAS (pinos: [llength $esq] esq, [llength $dir] dir, [llength $baixo] baixo, [llength $cima] cima)"