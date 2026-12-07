# Chamado pelo report.sh (IMC_NAME, IMC_RUN, IMC_RPT_DIR)
set name $::env(IMC_NAME)
set out  $::env(IMC_RPT_DIR)

load -run $::env(IMC_RUN)
# Exclusoes justificadas: so valem pra base UVM (hierarquia top.th)
if {$name eq "uvm" && [file exists $::env(IMC_REFINE)]} {
  load -refinement $::env(IMC_REFINE)
}

report -summary -inst -metrics overall -all -out $out/summary_$name.rpt
report -detail  -metrics all -all -source on -out $out/detail_$name.rpt
report -summary -metrics covergroup -all -out $out/covergroups_$name.rpt
report -detail  -metrics covergroup -all -out $out/covergroups_detail_$name.rpt
report -detail -metrics all        -uncovered -source on -out $out/uncovered_$name.rpt
report -detail -metrics covergroup -uncovered            -out $out/uncovered_cg_$name.rpt
exit