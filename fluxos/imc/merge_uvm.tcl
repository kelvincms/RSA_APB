# Chamado pelo merge_uvm.sh (IMC_MERGE_RUNS, UVM_RUN)
eval merge $::env(IMC_MERGE_RUNS) -out $::env(UVM_RUN) -overwrite
exit