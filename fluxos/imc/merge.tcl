# Chamado por merge_uvm.sh / merge_sdf.sh (IMC_MERGE_RUNS, IMC_MERGE_OUT)
eval merge $::env(IMC_MERGE_RUNS) -out $::env(IMC_MERGE_OUT) -overwrite
exit